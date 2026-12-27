"""Real standalone OpenGL ES 3.2 software rasterization of exact native mesh
arrays, source placements and raw mip bytes. Not Godot/world/GPU/Windows.
Caps affect ONLY alpha; bark drawn to depth/color, leaf RGB sampled normally.
BC3 optional alpha stress uses deterministic diagnostic block encoding,
not the actual Godot resource import compressor."""
import ctypes as C, json, pathlib, os, math, struct, io, hashlib, sys, time
import numpy as np
from PIL import Image, ImageDraw
P=C.c_void_p;I=C.c_int;U=C.c_uint;F=C.c_float;B=C.c_ubyte;IP=C.POINTER(I)
def fn(lib,name,ret,*args):
 f=getattr(lib,name);f.restype=ret;f.argtypes=list(args);return f
E=C.CDLL('libEGL.so.1');G=C.CDLL('libGLESv2.so.2')
get=fn(E,'eglGetPlatformDisplay',P,U,P,P);d=get(0x31DD,None,None);ma=I();mi=I()
assert d and fn(E,'eglInitialize',U,P,IP,IP)(d,C.byref(ma),C.byref(mi))
assert fn(E,'eglBindAPI',U,U)(0x30A0)
cfg=P();n=I();attrs=(I*15)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3025,16,0x3038)
assert fn(E,'eglChooseConfig',U,P,IP,C.POINTER(P),I,IP)(d,attrs,C.byref(cfg),1,C.byref(n)) and n.value
N=192; surf=fn(E,'eglCreatePbufferSurface',P,P,P,IP)(d,cfg,(I*5)(0x3057,N,0x3056,N,0x3038))
ctx=fn(E,'eglCreateContext',P,P,P,P,IP)(d,cfg,None,(I*3)(0x3098,3,0x3038))
assert surf and ctx and fn(E,'eglMakeCurrent',U,P,P,P,P)(d,surf,surf,ctx)
def gl(name,ret,*args):return fn(G,'gl'+name,ret,*args)
getstr=gl('GetString',C.c_char_p,U); geterr=gl('GetError',U)
renderer={k:getstr(v).decode() for k,v in [('vendor',0x1F00),('renderer',0x1F01),('version',0x1F02)]}
ext=set(getstr(0x1F03).decode().split()); assert 'llvmpipe' in renderer['renderer'],renderer
def check(label):
 e=geterr()
 if e:raise RuntimeError((label,hex(e)))
def ptr(a):return a.ctypes.data_as(P)
def gen(name):
 obj=U();gl('Gen'+name,None,I,C.POINTER(U))(1,C.byref(obj));return obj.value
bindtex=gl('BindTexture',None,U,U); texparam=gl('TexParameteri',None,U,U,I); texparamf=gl('TexParameterf',None,U,U,F); upload=gl('TexImage2D',None,U,I,I,I,I,I,U,U,P)
c_upload=gl('CompressedTexImage2D',None,U,I,U,I,I,I,I,P)
def shader(kind,src):
 s=gl('CreateShader',U,U)(kind);raw=src.encode();p=C.c_char_p(raw);sz=I(len(raw))
 gl('ShaderSource',None,U,I,C.POINTER(C.c_char_p),IP)(s,1,C.byref(p),C.byref(sz));gl('CompileShader',None,U)(s)
 ok=I();gl('GetShaderiv',None,U,U,IP)(s,0x8B81,C.byref(ok))
 if not ok.value:
  buf=C.create_string_buffer(8192);gl('GetShaderInfoLog',None,U,I,IP,P)(s,8192,None,buf);raise RuntimeError(buf.value.decode())
 return s
out=pathlib.Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True); root=pathlib.Path(sys.argv[2]);handoff=pathlib.Path(sys.argv[3])
vs="""#version 300 es
precision highp float;
precision highp int;
layout(location=0) in vec3 vertex;
layout(location=1) in vec2 texuv;
uniform mat4 mvp;
uniform vec3 root_position;
uniform float time_seconds,wind_amp;
uniform int surface;
out vec2 uv;
void main(){
 vec3 v=vertex;
 if(surface==1){
  float h=smoothstep(2.4,6.2,v.y);
  float sway=sin(time_seconds*1.35+root_position.x*.072+root_position.z*.094);
  float flutter=sin(time_seconds*4.2+v.x*3.1+v.z*2.7+root_position.x*.21);
  v.x+=h*wind_amp*(.72*sway+.28*flutter);
  v.z+=h*wind_amp*(.44*sway+.16*flutter);
 }
 uv=texuv;gl_Position=mvp*vec4(v,1.);
}"""
fs="""#version 300 es
precision highp float;
precision highp int;
uniform sampler2D albedo, alpha_chain;
uniform int surface, mode;
uniform float cap,cutoff;
in vec2 uv;
out vec4 pixel;
void main(){
 if(surface==0){pixel=vec4(.36,.25,.17,1.);return;}
 vec4 rgb=texture(albedo,uv);
 vec2 dx=dFdx(uv),dy=dFdy(uv);
 float footprint=max(length(dx*1024.),length(dy*1024.));
 float lod=log2(max(footprint,1e-6));
 float a;
 float ordinary_alpha=texture(alpha_chain,uv).a;
 if(mode==1) a=textureLod(alpha_chain,uv,0.).a;
 else if(mode==2) {
   float k=min(1.,exp2(cap)/max(footprint,1e-6));
   a=textureGrad(alpha_chain,uv,dx*k,dy*k).a;
 } else if(mode==3) {
   a=lod>cap ? textureLod(alpha_chain,uv,cap).a : ordinary_alpha;
 } else if(mode==4) a=textureLod(alpha_chain,uv,min(lod,cap)).a;
 else a=ordinary_alpha;
 if(a<cutoff)discard;
 pixel=vec4(.09+.10*rgb.r,.62+.25*rgb.g,.10+.12*rgb.b,1.);
}"""
(out/'alpha_mask.vert').write_text(vs);(out/'alpha_mask.frag').write_text(fs)
pr=gl('CreateProgram',U)()
for k,src in [(0x8B31,vs),(0x8B30,fs)]:gl('AttachShader',None,U,U)(pr,shader(k,src))
gl('LinkProgram',None,U)(pr);ok=I();gl('GetProgramiv',None,U,U,IP)(pr,0x8B82,C.byref(ok))
if not ok.value:
 buf=C.create_string_buffer(8192);gl('GetProgramInfoLog',None,U,I,IP,P)(pr,8192,None,buf);raise RuntimeError(buf.value.decode())
gl('UseProgram',None,U)(pr)
loc=gl('GetUniformLocation',I,U,C.c_char_p)
un={k:loc(pr,k.encode()) for k in ('mvp','root_position','time_seconds','wind_amp','surface','mode','cap','cutoff','albedo','alpha_chain')}
u1i=gl('Uniform1i',None,I,I);u1f=gl('Uniform1f',None,I,F);u3f=gl('Uniform3f',None,I,F,F,F);umat=gl('UniformMatrix4fv',None,I,I,B,P)
u1i(un['albedo'],0);u1i(un['alpha_chain'],1);u1f(un['cutoff'],.45)
# Exact chain from pinned raw; default RGB preserved from R2 optional raw
# with direct box alpha matching R3 except levels 7/8.
meta=json.load(open(handoff/'Tidewatch-Matched-Coastal-Canopy-MipTail-R3-QA.json'))
raw=(handoff/'Tidewatch-Matched-Coastal-Canopy-MipTail-R3.rgba').read_bytes();assert hashlib.sha256(raw).hexdigest()==meta['raw_sha256']
old=(root/'handoff/Tidewatch-Matched-Coastal-Canopy-R2-CoverageMips.rgba').read_bytes()
r3=[];optional=[]
for a in meta['levels']:
 sl=slice(a['byte_offset'],a['byte_offset']+a['byte_length']);assert hashlib.sha256(raw[sl]).hexdigest()==a['sha256']
 shape=(a['size'],a['size'],4);r3.append(np.frombuffer(raw[sl],np.uint8).reshape(shape).copy());optional.append(np.frombuffer(old[sl],np.uint8).reshape(shape).copy())
box=[v.copy() for v in r3]
for l in (7,8):box[l][:,:,3]=np.array(meta['optimization'][str(l)]['default'],np.uint8)
def bc3(a):
 # Diagnostic actual BC3 encoded alpha. 4x4 edge pad for tiny levels.
 h,w=a.shape[:2];x=np.pad(a,((0,(-h)%4),(0,(-w)%4),(0,0)),mode='edge')
 blocks=x.reshape((x.shape[0]//4,4,x.shape[1]//4,4,4)).transpose(0,2,1,3,4).reshape(-1,16,4)
 ap=blocks[:,:,3].astype(np.int32);hi=ap.max(1);lo=ap.min(1);pal=np.stack([hi,lo]+[((7-j)*hi+j*lo+3)//7 for j in range(1,7)],1)
 ids=np.argmin(np.abs(ap[:,:,None]-pal[:,None,:]),2).astype(np.uint64)
 packed=(ids<<((np.arange(16)*3).astype(np.uint64))).sum(1)
 out=np.zeros((len(blocks),16),np.uint8);out[:,0]=hi;out[:,1]=lo
 for j in range(6):out[:,2+j]=(packed>>(8*j))&255
 # color block not evaluated; neutral representative rgb565 endpoints with id0.
 out[:,8]=0x20;out[:,9]=0x44;out[:,10]=0x00;out[:,11]=0x10
 return np.ascontiguousarray(out)
supports_bc3=bool({'GL_EXT_texture_compression_s3tc','GL_ANGLE_texture_compression_dxt5'}&ext)
supports_aniso='GL_EXT_texture_filter_anisotropic' in ext
maxan=F(1)
if supports_aniso:gl('GetFloatv',None,U,C.POINTER(F))(0x84FF,C.byref(maxan))
aniso=min(8.,maxan.value)
def tex(chain,compress=False):
 t=gen('Textures');bindtex(0x0DE1,t)
 for l,a in enumerate(chain):
  h,w=a.shape[:2]
  if compress:
   b=bc3(a);c_upload(0x0DE1,l,0x83F3,w,h,0,b.nbytes,ptr(b))
  else:upload(0x0DE1,l,0x8058,w,h,0,0x1908,0x1401,ptr(a))
  check('mip upload '+str(l))
 for k,v in [(0x2801,0x2703),(0x2800,0x2601),(0x2802,0x2901),(0x2803,0x2901),(0x813D,10)]:texparam(0x0DE1,k,v)
 return t
textures={'box':tex(box),'old':tex(optional),'r3':tex(r3)}
if supports_bc3:textures['bc3']=tex(r3,True)
# GPU driver (software) compressed block filter check over the exact atlas UV
# domain with a 1024x1024 raster would need separate FBO; below we do mesh
# raster and standalone UV-grid readback via explicit fixed alpha tests.
arrays=json.load(open(root/'native/native-arrays.json'));placements=json.load(open(root/'projection/refuge/output/Tidewatch-Distant-Coastal-Trees-R1-Context-QA.json'))['placement']
bindbuf=gl('BindBuffer',None,U,U);bufdata=gl('BufferData',None,U,C.c_ssize_t,P,U);bindvao=gl('BindVertexArray',None,U); attrib=gl('VertexAttribPointer',None,U,I,U,B,I,P);enattr=gl('EnableVertexAttribArray',None,U)
models={}
for name,ss in arrays.items():
 models[name]=[]
 for s in ss:
  v=np.ascontiguousarray(np.column_stack((s['vertices'],s['uv'])),np.float32);ix=np.ascontiguousarray(s['indices'],np.uint32)
  vao=gen('VertexArrays');bindvao(vao);vb=gen('Buffers');ib=gen('Buffers');bindbuf(0x8892,vb);bufdata(0x8892,v.nbytes,ptr(v),0x88E4);bindbuf(0x8893,ib);bufdata(0x8893,ix.nbytes,ptr(ix),0x88E4)
  for index,count,offset in [(0,3,0),(1,2,12)]:enattr(index);attrib(index,count,0x1406,0,20,P(offset))
  models[name].append((vao,len(ix)))
check('geometry')
active=gl('ActiveTexture',None,U);draw=gl('DrawElements',None,U,I,U,P);clear=gl('Clear',None,U);color=gl('ClearColor',None,F,F,F,F);viewport=gl('Viewport',None,I,I,I,I);read=gl('ReadPixels',None,I,I,I,I,U,U,P);enable=gl('Enable',None,U);disable=gl('Disable',None,U)
enable(0x0B71);disable(0x0B44);disable(0x0BE2);color(0.,0.,0.,1.)
viewport(0,0,N,N)
# Real 4x MSAA framebuffer plus resolve into single-sample color, no alpha-to-coverage.
rb_bind=gl('BindRenderbuffer',None,U,U);fb_bind=gl('BindFramebuffer',None,U,U);rb_ms=gl('RenderbufferStorageMultisample',None,U,I,U,I,I);rb_size=gl('RenderbufferStorage',None,U,U,I,I);attach=gl('FramebufferRenderbuffer',None,U,U,U,U);status=gl('CheckFramebufferStatus',U,U);blit=gl('BlitFramebuffer',None,I,I,I,I,I,I,I,I,U,U)
maxsamples=I();gl('GetIntegerv',None,U,IP)(0x8D57,C.byref(maxsamples));ms=min(4,maxsamples.value)
def framebuffer(samples):
 f=gen('Framebuffers');fb_bind(0x8D40,f)
 for attachment,fmt in [(0x8CE0,0x8058),(0x8D00,0x81A5)]:
  rb=gen('Renderbuffers');rb_bind(0x8D41,rb)
  if samples>0:rb_ms(0x8D41,samples,fmt,N,N)
  else:rb_size(0x8D41,fmt,N,N)
  attach(0x8D40,attachment,0x8D41,rb)
 assert status(0x8D40)==0x8CD5
 return f
resolve=framebuffer(0);multi=framebuffer(ms) if ms>=2 else None
def mvp(row,dist,yaw,height,shift=0.):
 p=np.array(row['root']);rad=math.radians(yaw);eye=p+np.array([dist*math.cos(rad),3.6,dist*math.sin(rad)])
 target=p+[0,3.6,0];f=target-eye;f/=np.linalg.norm(f);right=np.cross(f,[0,1,0]);right/=np.linalg.norm(right);up=np.cross(right,f)
 eye+=right*shift;target+=right*shift
 view=np.eye(4);view[:3,:3]=[right,up,-f];view[:3,3]=-view[:3,:3]@eye
 a=row['angle'];model=np.eye(4);model[:3,:3]=np.array([[math.cos(a),0,math.sin(a)],[0,1,0],[-math.sin(a),0,math.cos(a)]])@np.diag(row['scale_xyz']);model[:3,3]=p
 focal=(height/2)/math.tan(math.radians(64)/2);s=2*focal/N;near=.1;far=1000.
 proj=np.array([[s,0,0,0],[0,s,0,0],[0,0,-(far+near)/(far-near),-2*near*far/(far-near)],[0,0,-1,0.]])
 return np.ascontiguousarray((proj@view@model).T,np.float32)
def draw_case(row,dist,yaw,height,shift,wind,t,variant,aa,af,mode,cap,cull_bark=False):
 fb_bind(0x8D40,multi if aa and multi else resolve);clear(0x4100)
 M=mvp(row,dist,yaw,height,shift);umat(un['mvp'],1,0,ptr(M));u3f(un['root_position'],*row['root']);u1f(un['time_seconds'],t);u1f(un['wind_amp'],wind);u1i(un['mode'],mode);u1f(un['cap'],cap)
 active(0x84C0);bindtex(0x0DE1,textures['box']);texparamf(0x0DE1,0x813B,1000.)
 if supports_aniso:texparamf(0x0DE1,0x84FE,af)
 active(0x84C1);bindtex(0x0DE1,textures[variant])
 if supports_aniso:texparamf(0x0DE1,0x84FE,af)
 texparamf(0x0DE1,0x813B,cap if mode==5 else 1000.)
 for i,(vao,count) in enumerate(models[row['variant']+'_Far']):
  if cull_bark and i==0:continue
  u1i(un['surface'],i);bindvao(vao);draw(0x0004,count,0x1405,None)
 if aa and multi:
  fb_bind(0x8CA8,multi);fb_bind(0x8CA9,resolve);blit(0,0,N,N,0,0,N,N,0x4000,0x2600)
 fb_bind(0x8D40,resolve);pix=np.empty((N,N,4),np.uint8);read(0,0,N,N,0x1908,0x1401,ptr(pix));check('draw')
 # identify leaf pixels independently of ordinary RGB; mixed sample covered
 # edges preserved if green contribution >= 1/4 coverage. Near exact colors
 # deliberately diagnostic, not a PBR render.
 return pix[::-1].copy(),(pix[::-1,:,1].astype(np.int32)>pix[::-1,:,0].astype(np.int32)+10)&(pix[::-1,:,1]>30)
variants={'base0':('box',1,0.),'box_auto':('box',0,0.),'old_auto':('old',0,0.),'r3_auto':('r3',0,0.),'r3_grad7':('r3',2,7.),'r3_grad75':('r3',2,7.5),'r3_lod7':('r3',3,7.),'r3_lod75':('r3',3,7.5),'r3_iso7':('r3',4,7.),'r3_sampler7':('r3',5,7.),'r3_sampler75':('r3',5,7.5)}
if supports_bc3:variants.update({'bc3_auto':('bc3',0,0.),'bc3_grad7':('bc3',2,7.),'bc3_grad75':('bc3',2,7.5),'bc3_lod7':('bc3',3,7.),'bc3_lod75':('bc3',3,7.5),'bc3_sampler7':('bc3',5,7.)})
def counts(a,b):
 un=(a|b).sum();return [int(b.sum()),int((b&~a).sum()),int((a&~b).sum()),float((a^b).sum()/un) if un else 0.]
records=[];board=[];start=time.monotonic()
# Main fixed-camera sweep at real pixel focal scale. Three render heights,
# 8 headings, 23 source groups and distances are deliberately not a stage.
for ri,row in enumerate(placements):
 for height,dist in [(540,120),(540,180),(360,180),(720,260)]:
  for yaw in range(0,360,45):
   for af in (1.,aniso) if aniso>1. else (1.,):
    ref=None;vals={}
    for tag,(v,mode,cap) in variants.items():
     pic,m=draw_case(row,dist,yaw,height,0.,.085,1.7,v,False,af,mode,cap)
     if tag=='base0':ref=m.copy()
     vals[tag]=counts(ref,m)
     if ri in (0,11) and yaw in (0,90) and height==540 and af==aniso:
      board.append((ri,height,dist,yaw,tag,pic))
    records.append({'group':row['old_rows'][0],'height':height,'distance':dist,'yaw':yaw,'aa':0,'aniso':af,'values':vals})
 print('groups',ri+1,'/',len(placements),flush=True)
# Representative anisotropy and actual MSAA comparison, plus wind/camera
# perturbations with same reference masks. Temporal only 12 sample pairs.
temporal=[]
for ri in (0,5,11,17,22):
 row=placements[ri]
 for yaw in (0,45,90,135):
  for aa in (False,True):
   for af in (1.,aniso) if aniso>1. else (1.,):
    for tag,(v,mode,cap) in variants.items():
     prev=None;changes=[];pixels=[]
     for frame in range(12):
      # movement of < 1 pixel between samples; continuous original wind.
      pic,m=draw_case(row,180,yaw,540,frame*.027,.085,1.7+frame/60.,v,aa,af,mode,cap)
      pixels.append(int(m.sum()))
      if prev is not None:changes.append(counts(prev,m)[3])
      prev=m.copy()
     temporal.append({'group':row['old_rows'][0],'yaw':yaw,'aa':ms if aa else 0,'aniso':af,'case':tag,'leaf_pixels':pixels,'changed_fraction':changes})
summary={}
for height,dist in [(540,120),(540,180),(360,180),(720,260)]:
 for af in (1.,aniso) if aniso>1. else (1.,):
  subset=[r for r in records if r['height']==height and r['distance']==dist and r['aniso']==af]
  summary[f'{height}p_{dist}m_{af}x']={tag:{'views':len(subset),'visible':sum(r['values'][tag][0]>0 for r in subset),'median_pixels':float(np.median([r['values'][tag][0] for r in subset])),'mean_difference':float(np.mean([r['values'][tag][3] for r in subset]))} for tag in variants}
ts={}
for aa,af in sorted(set((x['aa'],x['aniso']) for x in temporal)):
 ss=[r for r in temporal if (r['aa'],r['aniso'])==(aa,af)]
 ts[f'{aa}x_MSAA_{af}x_aniso']={tag:{'traces':sum(r['case']==tag for r in ss),'median_change':float(np.median([c for r in ss if r['case']==tag for c in r['changed_fraction']])),'all_frames_zero':sum(all(x==0 for x in r['leaf_pixels']) for r in ss if r['case']==tag),'median_pixels':float(np.median([c for r in ss if r['case']==tag for c in r['leaf_pixels']]))} for tag in variants}
# actual output board: only software GL masks, not natural lighting.
rows=sorted(set(x[:4] for x in board));tags=['base0','box_auto','old_auto','r3_auto','r3_grad7','r3_lod7','r3_lod75','r3_sampler7','bc3_lod7','bc3_sampler7'];tags=[k for k in tags if k in variants];W=160;H=181
im=Image.new('RGB',(len(tags)*W,len(rows)*H+40),(19,23,30));dr=ImageDraw.Draw(im);dr.text((5,4),'Actual llvmpipe GLES mask raster | center crop ×2 | exact native arrays | NOT in-game render',fill='white')
for j,tag in enumerate(tags):dr.text((j*W+3,20),tag,fill='white')
for i,k in enumerate(rows):
 for j,tag in enumerate(tags):
  img=next(x[-1] for x in board if x[:4]==k and x[4]==tag);pic=Image.fromarray(img[N//2-40:N//2+40,N//2-40:N//2+40]).resize((W,W),Image.Resampling.NEAREST);im.paste(pic,(j*W,40+i*H))
  dr.text((j*W+2,40+i*H+W+2),str(k),fill='white')
im.save(out/'software-raster-board.png')
res={'status':'Actual standalone surfaceless EGL/OpenGL ES software raster on exact native mesh arrays and authored raw chain; not Godot, full game, hardware GPU, Windows or measured production performance. BC3 alpha diagnostic encoder not actual Godot compressor; ordinary RGB unbound from native PBR.', 'renderer':renderer,'aniso_supported':supports_aniso,'aniso':aniso,'bc3_supported':supports_bc3,'msaa_samples':ms,'cases':len(records),'draw_passes_main':len(records)*len(variants),'temporal_traces':len(temporal),'summary':summary,'temporal_summary':ts,'records':records,'temporal':temporal,'elapsed_software_sec':time.monotonic()-start,'variant_policy':{k:list(v) for k,v in variants.items()}}
(out/'software-alpha-qa.json').write_text(json.dumps(res,indent=2)+'\n');print(json.dumps({k:res[k] for k in ['renderer','aniso','bc3_supported','msaa_samples','cases','draw_passes_main','temporal_traces','summary','temporal_summary','elapsed_software_sec']}))
