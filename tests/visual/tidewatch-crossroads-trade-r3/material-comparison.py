"""Compare scalar blend envelopes only (float64 CPU approximation of shader noise).
No shading, shader execution, frame or GPU timing claim. Prior dry-apron QA sampled
the exact native surface positions; compare the two mutually exclusive strategies.
"""
import json,math,sys
from pathlib import Path
def smooth(a,b,v):
    t=min(1.,max(0.,(v-a)/(b-a)));return t*t*(3.-2.*t)
def seg(p,a,b):
    dx=b[0]-a[0];dz=b[1]-a[1]
    t=min(1,max(0,((p[0]-a[0])*dx+(p[1]-a[1])*dz)/(dx*dx+dz*dz)))
    return math.hypot(p[0]-a[0]-t*dx,p[1]-a[1]-t*dz)
def grain(x,z):
    a=x*.1071%1;b=z*.1032%1;d=a*(b+19.9)+b*(a+19.9)
    return ((a+d)*(b+d))%1
def patch(x,z):
    i=math.floor(x);j=math.floor(z);fx=smooth(0,1,x-i);fz=smooth(0,1,z-j)
    mix=lambda a,b,t:a+(b-a)*t
    return mix(mix(grain(i,j),grain(i+1,j),fx),mix(grain(i,j+1),grain(i+1,j+1),fx),fz)
road=[(14,24),(26,24),(82,17),(134,24),(188,24),(188,46)]
def compare(p,d):
    x,y,z=p;q=(x,z)
    ed=min(seg(q,a,b) for a,b in zip(road,road[1:])) if -16<x<218 and -13<z<76 else 1000.
    east=1-smooth(14,30,ed);region=max(east,1-smooth(44,76,seg(q,(121,-52),(188,24))))
    exposed=smooth(-.23,.12,y);near=1-smooth(50,110,d)
    old=region*exposed*near
    win=east*smooth(108,132,x)*(1-smooth(188,210,x))
    dev=region*(exposed+(max(exposed,smooth(-.19,-.075,y))-exposed)*win)*near
    broken=(patch(x*.087+4,z*.087+15)-.5)*9
    late=smooth(112,130,x)*(1-smooth(201,214,x))*(1-smooth(15,39,ed+broken))*smooth(-.15,-.06,y)
    late*=1-smooth(90,155,d)
    art=max(old,late*.95)
    return old,dev,art,max(art*.70,late*.79)
data=json.load(open(sys.argv[1]));samples=[];checks=0
for item in data['samples']:
    p=item['p']
    for d in [8,50,90,110,130,155,220]:
        old,dev,art,albedo=compare(p,d)
        assert -1e-8<=old<=1 and old-1e-8<=dev<=1 and old-1e-8<=art<=1 and 0<=albedo<=.790001
        checks+=1
        if p[1]<=-.19 or d>=155:
            assert abs(old-dev)<1e-9 and abs(old-art)<1e-9;checks+=1
        if d==8:
            assert abs(old-item['old'])<1e-5 and abs(dev-item['prototype'])<1e-5;checks+=1
        samples.append({'p':p,'distance_m':d,'r2_pbr':old,'separate_dev_pbr':dev,'art_r3_pbr':art,'art_r3_albedo_mix':albedo})
print(json.dumps({'status':'CPU_SCALAR_COMPARISON_NOT_RENDERED','checks':checks,'samples':samples,'selection':'Exact Art R3 only in cumulative fixture; independent Dev exposure-only kept separate. Art wider distance envelope requires GPU testing.'},indent=2))
