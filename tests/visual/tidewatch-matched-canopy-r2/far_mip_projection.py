"""CPU diagnostic only: exact native Far mesh, explicit fixed mip levels, not GPU LOD/AA/shadows."""
import json,sys,math,pathlib,hashlib,numpy as np
from PIL import Image
root=pathlib.Path(sys.argv[1]).resolve()
old=root/'projection/canopy2/input/evidence/refuge_tree_transition_projection.py'
ctx=root/'projection/refuge/output/Tidewatch-Distant-Coastal-Trees-R1-Context-QA.json'
glb=root/'handoff/Tidewatch-Matched-Coastal-Canopy-R2.glb'
sys.argv=[str(old),str(root/'projection/canopy2/input/evidence/refuge-stream-qa.json.trees.json'),str(ctx),str(glb),str(root/'unused.json')]
exec(compile(old.read_text().split('records=[]')[0],str(old),'exec'),globals())
data=json.loads((root/'native/native-arrays.json').read_text())
meta=json.loads((root/'handoff/Tidewatch-Matched-Coastal-Canopy-R2-CoverageMips-QA.json').read_text())
raw=(root/'handoff/Tidewatch-Matched-Coastal-Canopy-R2-CoverageMips.rgba').read_bytes()
assert hashlib.sha256(raw).hexdigest()==meta['raw_sha256']
levels=[4,6,7,8,9,10]
default={};optional={}
for lev in meta['levels']:
 n=lev['level'];s=lev['size'];a=raw[lev['byte_offset']:lev['byte_offset']+lev['byte_length']]
 assert hashlib.sha256(a).hexdigest()==lev['sha256']
 default[n]=np.asarray(atlas.resize((s,s),Image.Resampling.BOX))/255.
 optional[n]=np.frombuffer(a,np.uint8).reshape(s,s,4)[:,:,3]/255.
assert np.array_equal(default[0],optional[0])
# compute UV of every covered pixel once; then evaluate all fixed mip alternatives.
def pixels(xy,d,faces,uv):
 for tri in faces:
  q=xy[tri];lo=np.maximum(0,np.floor(q.min(0)).astype(int));hi=np.minimum(N-1,np.ceil(q.max(0)).astype(int))
  if np.any(hi<lo):continue
  x,y=np.meshgrid(np.arange(lo[0],hi[0]+1)+.5,np.arange(lo[1],hi[1]+1)+.5)
  a,b,c=q;den=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
  if abs(den)<1e-9:continue
  s=((b[1]-c[1])*(x-c[0])+(c[0]-b[0])*(y-c[1]))/den
  t=((c[1]-a[1])*(x-c[0])+(a[0]-c[0])*(y-c[1]))/den
  z=1-s-t; inside=(s>=0)&(t>=0)&(z>=0)
  if not np.any(inside):continue
  w=np.stack([s[inside],t[inside],z[inside]],axis=-1)/d[tri];w/=w.sum(axis=-1,keepdims=True)
  uvp=w@uv[tri];yield y[inside].astype(int),x[inside].astype(int),uvp[:,0],uvp[:,1]
def stats(a,b):
 union=int((a|b).sum())
 return float((a^b).sum()/union) if union else 0.
def wind(v,world,amp,time):
 # exact foliage shader formula (far camera reveal fixed to 1); GPU time not measured.
 out=v.copy();h=np.clip((v[:,1]-2.4)/(6.2-2.4),0,1);h=h*h*(3-2*h)
 sway=np.sin(time*1.35+world[0]*.072+world[2]*.094)
 flutter=np.sin(time*4.2+v[:,0]*3.1+v[:,2]*2.7+world[0]*.21)
 out[:,0]+=h*amp*(.72*sway+.28*flutter);out[:,2]+=h*amp*(.44*sway+.16*flutter)
 return out
rec=[]
for row in placements:
 p=np.array(row['root']);scale=np.array(row['scale_xyz']);angle=row['angle'];basis=np.array([[math.cos(angle),0,-math.sin(angle)],[0,1,0],[math.sin(angle),0,math.cos(angle)]])
 b,l=prepare(data[row['variant']+'_Far'])
 bv,bi,bu=b;lv,li,lu=l
 for dist in [120,180]:
  for yaw in range(8):
   a=yaw*math.pi/4;eye=p+np.array([dist*math.cos(a),3.6,dist*math.sin(a)]);focus=p+np.array([0,3.6,0])
   q,d=proj((bv*scale)@basis+p,eye,focus);bark=opaque(np.zeros((N,N),np.uint8),q,bi).astype(bool)
   for amp in [0.,.085,.16]:
    q,d=proj((wind(lv,p,amp,1.7)*scale)@basis+p,eye,focus)
    masks={k:np.zeros((N,N),bool) for k in ['base']+[f'{typ}_{i}' for typ in ('default','optional') for i in levels]+['default_7.5','optional_7.5','default_8.5','optional_8.5']}
    for y,x,u,v in pixels(q,d,li,lu):
     masks['base'][y,x]|=sample(default[0],u,v)>=.45
     for typ,chain in [('default',default),('optional',optional)]:
      for i in levels:masks[f'{typ}_{i}'][y,x]|=sample(chain[i],u,v)>=.45
      for i in [7,8]:masks[f'{typ}_{i}.5'][y,x]|=(sample(chain[i],u,v)+sample(chain[i+1],u,v))*.5>=.45
    # Report visible foliage outside the opaque bark proxy; base alpha is comparison, not truth.
    masks={k:v&~bark for k,v in masks.items()};base=masks.pop('base')
    values={}
    for key,m in masks.items():values[key]={'leaf_pixels':int(m.sum()),'difference_from_base':stats(base,m)}
    rec.append({'group':row['old_rows'][0],'distance':dist,'yaw':yaw*45,'wind':amp,'base_leaf_pixels':int(base.sum()),'values':values})
 print(row['old_rows'][0],'done',flush=True)
summary={}
for dist in [120,180]:
 rows=[r for r in rec if r['distance']==dist]
 for i in [*levels,7.5,8.5]:
  d=f'default_{i}';o=f'optional_{i}';dv=[r['values'][d]['leaf_pixels'] for r in rows];ov=[r['values'][o]['leaf_pixels'] for r in rows]
  summary[f'{dist}_{i}']={'views':len(rows),'base_visible_views':sum(r['base_leaf_pixels']>0 for r in rows),'default_visible_views':sum(v>0 for v in dv),'optional_visible_views':sum(v>0 for v in ov),'default_median_leaf_pixels':float(np.median(dv)),'optional_median_leaf_pixels':float(np.median(ov)),'optional_closer_to_base':sum(r['values'][o]['difference_from_base']<r['values'][d]['difference_from_base'] for r in rows),'optional_farther_from_base':sum(r['values'][o]['difference_from_base']>r['values'][d]['difference_from_base'] for r in rows)}
report={'status':'CPU approximate pixel-center projection of actual native exact far mesh; fixed mip levels and fixed shader-time local wind; no GPU selected mip, antialiasing, shadows, context visibility or performance result','views':len(rec),'wind_strengths':[0,.085,.16],'fixed_time':1.7,'summary':summary,'records':rec}
(root/'evidence/far-mip-projection.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(summary,indent=2))
