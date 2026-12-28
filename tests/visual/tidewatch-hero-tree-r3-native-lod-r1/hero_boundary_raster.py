"""Standalone actual llvmpipe ID raster of Godot-imported macro tree meshes and source shader vertex math. No full world/PBR/shadows/Godot/Windows/GPU claims."""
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
cfg=P();n=I();attrs=(I*15)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3025,24,0x3038)
assert fn(E,'eglChooseConfig',U,P,IP,C.POINTER(P),I,IP)(d,attrs,C.byref(cfg),1,C.byref(n)) and n.value
N=512; surf=fn(E,'eglCreatePbufferSurface',P,P,P,IP)(d,cfg,(I*5)(0x3057,N,0x3056,N,0x3038))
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
import base64
src=json.load(open(sys.argv[1]))
out=pathlib.Path(sys.argv[2]);out.mkdir(exist_ok=True,parents=True)
vs="""#version 300 es
precision highp float;
layout(location=0) in vec3 vertex;
uniform mat4 model,view,proj;
uniform vec3 root_position;
uniform float t;
uniform int surface;
void main(){
 vec3 v=vertex;
 if(surface==1){
  float h=smoothstep(2.4,6.2,v.y);
  float sway=sin(t*1.35+root_position.x*.072+root_position.z*.094);
  float flutter=sin(t*4.2+v.x*3.1+v.z*2.7+root_position.x*.21);
  v.x+=h*.085*(.72*sway+.28*flutter);
  v.z+=h*.085*(.44*sway+.16*flutter);
  vec3 center=(view*model*vec4(.3,4.6,0.,1.)).xyz;
  float reveal=max(smoothstep(2.9,4.1,length(center.xy)),smoothstep(8.,10.5,-center.z));
  v=vec3(.3,4.6,0.)+(v-vec3(.3,4.6,0.))*reveal;
 }
 gl_Position=proj*view*model*vec4(v,1.);
}"""
fs="""#version 300 es
precision highp float;
uniform vec4 id_color;
out vec4 pixel;
void main(){ pixel=id_color; }"""
program=gl('CreateProgram',U)()
for kind,s in [(0x8B31,vs),(0x8B30,fs)]:gl('AttachShader',None,U,U)(program,shader(kind,s))
gl('LinkProgram',None,U)(program)
ok=I();gl('GetProgramiv',None,U,U,IP)(program,0x8B82,C.byref(ok));assert ok.value
gl('UseProgram',None,U)(program)
loc={x:gl('GetUniformLocation',I,U,C.c_char_p)(program,x.encode()) for x in ['model','view','proj','root_position','t','surface','id_color']}
def mat(k,m):
 a=np.ascontiguousarray(m.T,dtype=np.float32)
 gl('UniformMatrix4fv',None,I,I,B,P)(loc[k],1,0,ptr(a))
def f(k,x):gl('Uniform1f',None,I,F)(loc[k],x)
def i(k,x):gl('Uniform1i',None,I,I)(loc[k],x)
def vec3(k,v):gl('Uniform3f',None,I,F,F,F)(loc[k],*v)
def rgba(k,v):gl('Uniform4f',None,I,F,F,F,F)(loc[k],*v)
buffers={}
for key,surfs in src['meshes'].items():
 bs=[]
 for s in surfs:
  v=np.frombuffer(base64.b64decode(s['vertex']),dtype='<f4').reshape(-1,3)
  ix=np.frombuffer(base64.b64decode(s['index']),dtype='<u4')
  assert len(v)==s['vertices'] and len(ix)==s['triangles']*3 and ix.max()<len(v)
  vao=gen('VertexArrays');gl('BindVertexArray',None,U)(vao)
  vb=gen('Buffers');gl('BindBuffer',None,U,U)(0x8892,vb);gl('BufferData',None,U,C.c_ssize_t,P,U)(0x8892,v.nbytes,ptr(v),0x88E4)
  gl('EnableVertexAttribArray',None,U)(0);gl('VertexAttribPointer',None,U,I,U,B,I,P)(0,3,0x1406,0,12,None)
  ib=gen('Buffers');gl('BindBuffer',None,U,U)(0x8893,ib);gl('BufferData',None,U,C.c_ssize_t,P,U)(0x8893,ix.nbytes,ptr(ix),0x88E4)
  bs.append((vao,len(ix)))
 buffers[key]=bs
gl('Viewport',None,I,I,I,I)(0,0,N,N)
gl('Enable',None,U)(0x0B71)
gl('Disable',None,U)(0x0B44)
gl('Disable',None,U)(0x0BD0) # no dithering for ID colors
gl('ClearColor',None,F,F,F,F)(0,0,0,1)
def normalized(v):return v/np.linalg.norm(v)
def view_matrix(eye,target):
 forward=normalized(target-eye);right=normalized(np.cross(forward,[0,1,0]));up=np.cross(right,forward)
 m=np.eye(4);m[:3,:3]=[right,up,-forward];m[:3,3]=-m[:3,:3]@eye
 return m
def proj_matrix():
 q=1/math.tan(math.radians(64)/2);n=.1;far=120
 return np.array([[q,0,0,0],[0,q,0,0],[0,0,(far+n)/(n-far),2*far*n/(n-far)],[0,0,-1,0]])
def model(r):
 a=r['yaw'];s=r['scale'];c=math.cos(a);b=math.sin(a)
 m=np.eye(4);m[:3,:3]=s*np.array([[c,0,b],[0,1,0],[-b,0,c]]);m[:3,3]=r['root'];return m
rows={r['id']:r for r in src['rows']};groups={g['cell']:g for g in src['groups']}
def render(group,eye,lod,t,candidate):
 center=np.array(group['center'])
 mat('view',view_matrix(np.array(eye),center+[0,3.8,0]));mat('proj',proj_matrix());f('t',t)
 gl('Clear',None,U)(0x4000|0x0100)
 for rid in group['ids']:
  r=rows[rid];key=('R3' if candidate and r['hero'] and lod<2 else 'R2')+'_'+r['variant']+'_'+str(lod)
  mat('model',model(r));vec3('root_position',r['root'])
  for surf,(vao,n) in enumerate(buffers[key]):
   i('surface',surf);rgba('id_color',((rid+1)/255.,(surf+1)/255.,0,1))
   gl('BindVertexArray',None,U)(vao);gl('DrawElements',None,U,I,U,P)(0x0004,n,0x1405,None)
 pixels=np.empty((N,N,4),dtype=np.uint8)
 gl('ReadPixels',None,I,I,I,I,U,U,P)(0,0,N,N,0x1908,0x1401,ptr(pixels));check('read')
 return pixels[::-1].copy()
def mask(a,rid):return a[:,:,0]==rid+1
def compare(a,b,rid):
 x,y=mask(a,rid),mask(b,rid);p=int(x.sum());q=int(y.sum());union=int((x|y).sum())
 return dict(before=p,after=q,area_delta_pct=(q-p)*100/max(p,1),iou=int((x&y).sum())/max(union,1),changed_first_hit=int((a[:,:,0]!=b[:,:,0]).sum()))
def colorize(a,group):
 im=np.zeros((*a.shape[:2],3),dtype=np.uint8)+22
 for rid in group['ids']:
  m=mask(a,rid)
  im[m&(a[:,:,1]==1)]=[132,91,54]
  im[m&(a[:,:,1]==2)]=[125,186,84] if rows[rid]['hero'] else [84,130,73]
 return Image.fromarray(im)
records=[];steps=[];examples=[];last={};adjacent=[];raw_switches={}
for index,s in enumerate(src['steps']):
 key=(s['profile'],s['focus_cell'])
 g=groups[s['focus_cell']];k=s['focus_cell'];old=s['old_tiers'][k];new=s['tiers'][k]
 # Native sequence is sampled at 0.2s update cadence; distant samples are not
 # a movement-speed claim. Each true switch gets a frozen camera/time
 # outgoing-vs-incoming render, separating LOD from camera or wind motion.
 t=index*.2
 aa=render(g,s['eye'],new,t,False);bb=render(g,s['eye'],new,t,True)
 for rid in g['ids']:
  steps.append({'step':index,'root':rid,'hero':rows[rid]['hero'],'profile':s['profile'],'cell':k,'distance':s['distance'],'tier':new,'same_frame_R2_to_R3':compare(aa,bb,rid)})
 previous=last.get(key)
 if previous is not None and abs(abs(s['distance']-previous[0])-.5)<1e-5:
  for rid in g['ids']:
   adjacent.append({'step':index,'root':rid,'hero':rows[rid]['hero'],'profile':s['profile'],'cell':k,'distance':s['distance'],'tier_changed':old!=new,'R2':compare(previous[1],aa,rid),'R3':compare(previous[2],bb,rid)})
 last[key]=(s['distance'],aa,bb)
 if old==new:continue
 olda=render(g,s['eye'],old,t,False);oldb=render(g,s['eye'],old,t,True)
 raw_switches[str(index)]=np.stack([olda[:,:,:2],aa[:,:,:2],oldb[:,:,:2],bb[:,:,:2]])
 for rid in g['ids']:
  a=compare(olda,aa,rid);b=compare(oldb,bb,rid)
  records.append({'step':index,'root':rid,'hero':rows[rid]['hero'],'profile':s['profile'],'cell':k,'distance':s['distance'],'from':old,'to':new,'R2':a,'R3':b})
 if s['profile']==2 and old==1 and new==2:
  examples.append((g,s,[olda,aa,oldb,bb]))
# Raw masks for inspected high-profile outgoing Mid to same exact Far frames.
board=Image.new('RGB',(4*300, len(examples)*250+52),(18,21,23));draw=ImageDraw.Draw(board)
draw.text((12,8),'Actual 512px software ID raster | exact same camera/time | shared crop enlarged, nearest-neighbor | not gameplay',fill='white')
for row,(g,s,ims) in enumerate(examples):
 y=45+row*250
 union=np.any(np.stack([im[:,:,0]>0 for im in ims]),axis=0)
 yy,xx=np.nonzero(union)
 x0,x1,y0,y1=int(xx.min()),int(xx.max()),int(yy.min()),int(yy.max())
 side=max(x1-x0+1,y1-y0+1)+10;cx=(x0+x1)//2;cy=(y0+y1)//2
 bbox=(cx-side//2,cy-side//2,cx-side//2+side,cy-side//2+side)
 for col,(label,im) in enumerate(zip(['R2 MID','R2 FAR','R3 MID','same exact FAR'],ims)):
  draw.text((col*300+7,y),label+' | cell '+str(g['cell'])+' | IDs '+','.join(map(str,g['ids'])),fill='white')
  raw=colorize(im,g)
  board.paste(raw.crop(bbox).resize((220,220),Image.Resampling.NEAREST),(col*300+40,y+18))
  raw.save(out/f'high-mid-far-cell-{g["cell"]}-{col}.png')
board.save(out/'hero-lod-mid-far-board.png')
np.savez_compressed(out/'raw-switch-first-hit-ids.npz',**raw_switches)
report={'status':'Actual standalone llvmpipe source vertex math ID raster, 512px 64deg perspective. Exact native geometry and root transform, original shader vertex wind and near-camera reveal. No PBR, terrain, shadow, actor, Godot viewport, physical GPU, timing or real traversal proof. Each transition comparison holds camera/time identical.','renderer':renderer,'native_samples':len(src['steps']),'root_samples':len(steps),'transitions':records,'samples':steps,'adjacent_half_meter_point_two_second_samples':adjacent}
(out/'hero-switch-qa.json').write_text(json.dumps(report,indent=2))
print(renderer,'samples',len(steps),'switches',len(records))
for a,b in [(0,1),(1,2),(2,1),(1,0)]:
 rr=[r for r in records if r['hero'] and (r['from'],r['to'])==(a,b)]
 print(a,b,'n',len(rr),'R2 range',min(x['R2']['area_delta_pct'] for x in rr),max(x['R2']['area_delta_pct'] for x in rr),'R3 range',min(x['R3']['area_delta_pct'] for x in rr),max(x['R3']['area_delta_pct'] for x in rr))
