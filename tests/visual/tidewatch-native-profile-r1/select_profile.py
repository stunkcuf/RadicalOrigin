#!/usr/bin/env python3
"""Shortlist broad native relief trial envelopes using retained actual terrain and placement traces.
Not a rendered scene, not approval to mount or change terrain.
"""
import json,gzip,math,sys,numpy as np
from scipy.spatial import cKDTree
from pathlib import Path
scan,sample,output=map(Path,sys.argv[1:4])
s=json.load(open(scan))
c=json.load(gzip.open(sample))
grid={(int(v["p"][0]),int(v["p"][2])):v["p"][1] for v in c["ground"]}
road_grid={(int(v["p"][0]),int(v["p"][2])):v["road"] for v in c["ground"]}
def ground(x,z):
 a,b=math.floor(x/2)*2,math.floor(z/2)*2
 u,v=(x-a)/2,(z-b)/2
 if u+v<=1:return grid[a,b]*(1-u-v)+grid[a+2,b]*u+grid[a,b+2]*v
 return grid[a+2,b+2]*(u+v-1)+grid[a+2,b]*(1-v)+grid[a,b+2]*(1-u)
# Preserve all old macro tree trunks, canopies and crystal shapes. Loose low scatter and cover
# must be reseated, not moved or changed in x/z, verified separately by native script.
protected=[]
for kind,p,sc in s['scatter']:
 if kind==3: continue
 r=math.hypot(sc[0],sc[2]) if kind==0 else np.linalg.norm(sc)
 protected.append((p[0],p[2],r))
for p,r,_ in s['macro']: protected.append((p[0],p[2],r))
protected=np.asarray(protected)
def clearance(x,z): return min(np.linalg.norm(protected[:,:2]-[x,z],axis=1)-protected[:,2])
def visible(x,z,y,cam):
 eye=np.array(cam['eye']); f=np.array(cam['focus'])-eye; f/=np.linalg.norm(f)
 right=np.cross(f,[0,1,0]);right/=np.linalg.norm(right); up=np.cross(right,f)
 delta=np.array([x,y,z])-eye; depth=np.dot(f,delta)
 if not 8<depth<170: return None
 ax=np.dot(delta,right)/depth; ay=np.dot(delta,up)/depth
 if abs(ax)>.8 or abs(ay)>.56:return None
 for t in np.linspace(.04,.97,int(depth*1.5)):
  q=eye+delta*t
  try:
   if ground(q[0],q[2])>q[1]-.06:return None
  except KeyError:return None
 return [cam['name'],float(depth),float(ax),float(ay)]
from scipy.ndimage import binary_erosion, distance_transform_edt
rows=np.array(s['scan'],dtype=float)
xmin,zmin=map(int,rows[:,:2].min(axis=0)); xmax,zmax=map(int,rows[:,:2].max(axis=0))
shape=(xmax-xmin+1,zmax-zmin+1)
xx,zz=np.mgrid[xmin:xmax+1,zmin:zmax+1]
row_grid=rows.reshape(*shape,-1)
veg_gap=np.full(shape,100.)
for px,pz,r in protected:veg_gap=np.minimum(veg_gap,np.hypot(xx-px,zz-pz)-r)
# Sample margin at 1m and use expanded support to include neighbouring triangles.
allowed=(row_grid[:,:,2]>=.65)&(row_grid[:,:,4]>=9.0)&(row_grid[:,:,5]>=10.75)&(row_grid[:,:,6]>=12.75)&(row_grid[:,:,7]>=12.75)&(row_grid[:,:,8]>=5.25)&(row_grid[:,:,9]>=5.75)&(row_grid[:,:,10]>=8.75)&(row_grid[:,:,11]>=48.75)&(row_grid[:,:,12]>=14.75)&(row_grid[:,:,13]<.015)&(row_grid[:,:,14]>0)&(veg_gap>=.75)
# Include native mesh UV2 road paint, not just authored Trail centerline.
# An earlier candidate (56,4) changed five legacy inner-path vertices,
# despite passing the Trail clearance; reject every weighted support vertex.
paint=np.array([[max(road_grid.get((int(x//2*2+dx),int(z//2*2+dz)),1.) for dx in (0,2) for dz in (0,2)) for z in range(zmin,zmax+1)] for x in range(xmin,xmax+1)])
allowed &= paint<1e-6
# Existing reserveds are included in first sampling; 1m grid only shortlist.
rank=[]
attempts=[]
for rx,rz,h in [(14.,7.,2.1),(7.,14.,2.1),(12.,6.,1.8),(6.,12.,1.8),(10.,8.,2.0),(8.,10.,2.0),(10.,5.,1.5),(5.,10.,1.5),(9.,5.,1.5),(5.,9.,1.5),(8.,3.5,1.1),(6.,4.,1.2),(8.,4.,1.3),(3.5,8.,1.1),(4.,6.,1.2),(6.,3.,.95),(3.,6.,.95),(5.,3.,.9),(3.,5.,.9)]:
 m=int(math.ceil(max(rx,rz)+4))
 ox,oz=np.mgrid[-m:m+1,-m:m+1]
 ellipse=(ox/rx)**2+(oz/rz)**2<=1.
 support=distance_transform_edt(~ellipse)<=3.0
 centers=binary_erosion(allowed,structure=support)
 ct=np.count_nonzero(centers)
 vv=0
 for ix,iz in np.argwhere(centers):
  x,z=ix+xmin,iz+zmin
  if x<36 or x>249 or z<-48 or z>91:continue
  y=ground(x,z)
  v=[p for p in (visible(x,z,y+h,cam) for cam in c['cameras']) if p]
  if not v:continue
  vv+=1
  slope=row_grid[ix,iz,3]
  score=sum(10+60/a[1]+250*rx*rz/a[1]**2 for a in v if a[0].startswith("shared_"))+sum(3+24/a[1]+90*rx*rz/a[1]**2 for a in v if not a[0].startswith("shared_"))+rx+rz-min(20,slope)*.1
  rank.append({'center':[int(x),int(z)],'radius_x':rx,'radius_z':rz,'height':h,'macro_and_large_scatter_clearance':float(veg_gap[ix,iz]),'camera_hits':v,'score':float(score),'base_height':y})
 attempts.append([rx,rz,h,int(ct),vv])
rank.sort(key=lambda e:e['score'],reverse=True)
out=[]
for q in rank:
 if all(math.dist(q['center'],old['center'])>9 for old in out):out.append(q)
 if len(out)>=10:break
print('allowed points',int(allowed.sum()),'attempts',attempts,'eligible',len(rank),'non-overlap shortlist',len(out))
for q in out: print(q)
# Exact negative control, previously attractive but crosses the legacy painted path.
out.append({"center":[56,4],"radius_x":6,"radius_z":4,"height":1.2,"id":"NEGATIVE_CONTROL_LEGACY_PAINTED_ROAD"})
output.write_text(json.dumps({'status':'point-ray shortlist only; full native and camera volume tests pending','allowed_points':int(allowed.sum()),'attempts':attempts,'shortlist':out},indent=2))
