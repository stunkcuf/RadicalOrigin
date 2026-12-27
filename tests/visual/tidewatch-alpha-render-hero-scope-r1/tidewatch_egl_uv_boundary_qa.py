"""Actual software GLES 1024² framebuffer sampling of pinned R3 alpha
and deterministic diagnostic BC3 data (not Godot encoder). Fixed explicit
LOD, no anisotropy, no production mount."""
from pathlib import Path
# Reuse identical actual EGL context, uploaded mip chain and compressed block
# encoder; stop before mesh draws. Exact path relative to this source file.
prefix=Path(__file__).with_name('tidewatch_egl_alpha_qa_r2.py')
exec(compile(prefix.read_text().split("arrays=json.load")[0],str(prefix),'exec'),globals())
V="""#version 300 es
precision highp float;
out vec2 uv;
void main(){vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2);uv=p;gl_Position=vec4(p*2.-1.,0.,1.);}"""
frag="""#version 300 es
precision highp float;precision highp int;
uniform sampler2D tex;uniform float lod;in vec2 uv;out vec4 pixel;
void main(){float a=textureLod(tex,uv,lod).a;pixel=vec4(a,a>=.45?1.:0.,0.,1.);}"""
pr=gl('CreateProgram',U)()
for k,src in [(0x8B31,V),(0x8B30,frag)]:gl('AttachShader',None,U,U)(pr,shader(k,src))
gl('LinkProgram',None,U)(pr);ok=I();gl('GetProgramiv',None,U,U,IP)(pr,0x8B82,C.byref(ok));assert ok.value
gl('UseProgram',None,U)(pr);loc=gl('GetUniformLocation',I,U,C.c_char_p);sampleloc=loc(pr,b'tex');lodloc=loc(pr,b'lod')
gl('Uniform1i',None,I,I)(sampleloc,0)
M=1024;f=gen('Framebuffers');gl('BindFramebuffer',None,U,U)(0x8D40,f);rb=gen('Renderbuffers');gl('BindRenderbuffer',None,U,U)(0x8D41,rb);gl('RenderbufferStorage',None,U,U,I,I)(0x8D41,0x8058,M,M);gl('FramebufferRenderbuffer',None,U,U,U,U)(0x8D40,0x8CE0,0x8D41,rb);assert gl('CheckFramebufferStatus',U,U)(0x8D40)==0x8CD5
gl('Viewport',None,I,I,I,I)(0,0,M,M);vao=gen('VertexArrays');gl('BindVertexArray',None,U)(vao)
native=json.load(open(root/'native/native-arrays.json'));mid=float(np.unique(np.array(native['A_Far'][1]['uv'])[:,1])[1])*2
y,x=np.meshgrid((np.arange(M)+.5)/M,(np.arange(M)+.5)/M,indexing='ij');u=(2*x)%1;v=(2*y)%1;half=.5*np.where(v<=mid,v/mid,(1-v)/(1-mid));outside=abs(u-.5)>half+1e-8;inside=~outside
records=[]
for name,t in textures.items():
 bindtex(0x0DE1,t);texparamf(0x0DE1,0x813B,1000.)
 if supports_aniso:texparamf(0x0DE1,0x84FE,1.)
 for lev in np.arange(7,10.001,.125):
  gl('Uniform1f',None,I,F)(lodloc,float(lev));gl('DrawArrays',None,U,I,I)(0x0004,0,3)
  pixels=np.empty((M,M,4),np.uint8)
  gl('ReadPixels',None,I,I,I,I,U,U,P)(0,0,M,M,0x1908,0x1401,ptr(pixels));check('UV sampling')
  threshold=pixels[:,:,1]>0
  records.append({'texture':name,'level':float(lev),'outside_count':int((threshold&outside).sum()),'inside_count':int((threshold&inside).sum()),'max_outside_actual_rgba8_alpha':int(pixels[:,:,0][outside].max())})
report={'status':'Actual software GLES fixed explicit LOD sampling; 1024² pixel centres, native UV domains, no actual Godot compressor/hardware/anisotropic or continuous guarantee. Alpha threshold done in shader before framebuffer quantization.','renderer':renderer,'outside_uv_samples':int(outside.sum()),'inside_samples':int(inside.sum()),'native_uv_mid':mid,'rows':records,'summary':{n:{'levels':len([x for x in records if x['texture']==n]),'max_outside_alpha_byte':max(x['max_outside_actual_rgba8_alpha'] for x in records if x['texture']==n),'total_outside_threshold_pixels':sum(x['outside_count'] for x in records if x['texture']==n),'max_outside_count_single_level':max(x['outside_count'] for x in records if x['texture']==n)} for n in textures}}
(out/'software-uv-boundary.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report['summary']))
