import ctypes as c
E=c.CDLL('libEGL.so.1');G=c.CDLL('libGLESv2.so.2')
def fun(lib,name,ret,*args):
 f=getattr(lib,name);f.restype=ret;f.argtypes=list(args);return f
P=c.c_void_p;I=c.c_int;U=c.c_uint;IP=c.POINTER(I)
get=fun(E,'eglGetPlatformDisplay',P,U,P,P);init=fun(E,'eglInitialize',U,P,IP,IP);err=fun(E,'eglGetError',U)
d=get(0x31DD,None,None);a=I();b=I()
print('display',bool(d),'initialize',init(d,c.byref(a),c.byref(b)) if d else False,'error',hex(err()),'EGL',a.value,b.value)
if not d or not a.value:raise SystemExit(2)
bind=fun(E,'eglBindAPI',U,U);choose=fun(E,'eglChooseConfig',U,P,IP,c.POINTER(P),I,IP)
assert bind(0x30A0)
cfg=P();n=I();attrs=(I*15)(0x3033,1,0x3040,0x40,0x3024,8,0x3023,8,0x3022,8,0x3021,8,0x3025,16,0x3038)
assert choose(d,attrs,c.byref(cfg),1,c.byref(n)) and n.value
surf=fun(E,'eglCreatePbufferSurface',P,P,P,IP)(d,cfg,(I*5)(0x3057,128,0x3056,128,0x3038))
ctx=fun(E,'eglCreateContext',P,P,P,P,IP)(d,cfg,None,(I*3)(0x3098,3,0x3038))
print('surface',bool(surf),'context',bool(ctx),'error',hex(err()))
assert surf and ctx
assert fun(E,'eglMakeCurrent',U,P,P,P,P)(d,surf,surf,ctx)
s=fun(G,'glGetString',c.c_char_p,U)
for key,k in [('vendor',0x1F00),('renderer',0x1F01),('version',0x1F02)]:print(key,s(k))
