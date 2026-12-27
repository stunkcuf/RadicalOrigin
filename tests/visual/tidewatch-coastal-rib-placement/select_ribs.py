import json,gzip,math,numpy as np
from pathlib import Path
from scipy.spatial import cKDTree
import argparse
ap=argparse.ArgumentParser()
ap.add_argument('native_scan',type=Path)
ap.add_argument('exact_context',type=Path)
ap.add_argument('shortlist',type=Path)
args=ap.parse_args()
s=json.load(open(args.native_scan))
c=json.load(gzip.open(args.exact_context))
grid={(int(v['p'][0]),int(v['p'][2])):v['p'][1] for v in c['ground']}
def ground(x,z):
 a,b=math.floor(x/2)*2,math.floor(z/2)*2
 u,v=(x-a)/2,(z-b)/2
 if u+v<=1:return grid[a,b]*(1-u-v)+grid[a+2,b]*u+grid[a,b+2]*v
 return grid[a+2,b+2]*(u+v-1)+grid[a+2,b]*(1-v)+grid[a,b+2]*(1-u)
errors=[abs(ground(r[0],r[1])-r[2]) for r in s['scan']]
print('Ground cross-check',max(errors),np.percentile(errors,[50,90,99]),'within 2cm',sum(e<=.02 for e in errors))
# conservative radii: macro animated sway included in native plan; original cylinder uses full x/z scale plus .1
veg=[]
for k,p,sc in s['scatter']:
 # local rotation of legacy crown could enlarge horizontal projection; conservatively use 3D hypot
 radius=np.linalg.norm(sc) if k in (0,1,2) else math.hypot(sc[0],sc[2])+.10
 if k==0:radius=math.hypot(sc[0],sc[2]) # trunk not tilted
 veg.append((p[0],p[2],radius,k))
for p,r,var in s['macro']:veg.append((p[0],p[2],r,4))
# Maximum all exact retained contextual mesh radius .384m. Pad to .45 plus 5cm.
for modern,p,k,size in s['cover']:veg.append((p[0],p[2],.45*size+.05,5))
veg=np.array(veg); tree=cKDTree(veg[:,:2])
def clearance(x,z):
 ids=tree.query_ball_point([x,z],20.)
 near=veg[ids]
 if len(near)==0:return 20.,20.,20.
 gap=np.linalg.norm(near[:,:2]-[x,z],axis=1)-near[:,2]
 return min(gap), min(gap[near[:,3]<=4],default=20), min(gap[near[:,3]==5],default=20)
def camera_vis(row,cam):
 x,z,y=row[:3];p=np.array([x,y+.32,z]);eye=np.array(cam['eye']);f=np.array(cam['focus'])-eye;f/=np.linalg.norm(f)
 right=np.cross(f,[0,1,0]);right/=np.linalg.norm(right);up=np.cross(right,f)
 delta=p-eye;depth=np.dot(f,delta)
 if not 6<depth<65:return None
 # source context has FOV 64 vertical; conservatively use 4:3 for horizontal fit
 a=np.dot(delta,right)/depth;b=np.dot(delta,up)/depth
 if abs(a)>.72 or abs(b)>.51:return None
 # terrain-only visibility, not full scene.
 for t in np.linspace(.03,.97,max(5,int(depth*2))):
  q=eye+delta*t
  try:
   if ground(q[0],q[2])>q[1]-.07:return None
  except KeyError:return None
 return [cam['name'],round(float(depth),2),round(float(math.degrees(math.atan(a))),2),round(float(math.degrees(math.atan(b))),2)]
rank=[]
for row,e in zip(s['scan'],errors):
 if e>.02:continue
 x,z,y,slope,road,arrival,quest,enemy,n=row
 gap,macro,cover=clearance(x,z)
 if gap<1.3:continue
 cam=[a for a in (camera_vis(row,camera) for camera in c['cameras']) if a]
 if not cam:continue
 # prefer pronounced slope, on-camera size, multiple cameras, conservative vegetation clearance
 score=min(40,slope)*.30+min(4,gap)*3+8*len(cam)+70/min(a[1] for a in cam)
 rank.append((score,row,float(gap),float(macro),float(cover),cam))
rank.sort(reverse=True,key=lambda a:a[0])
print('Eligible with >=1.3m vegetation gap, terrain LOS',len(rank))
chosen=[]
for a in rank:
 if all(math.hypot(a[1][0]-b[1][0],a[1][1]-b[1][1])>=9 for b in chosen):
  chosen.append(a)
  print(a)
  if len(chosen)>=14:break
json.dump(chosen,open(args.shortlist,'w'),indent=2)
