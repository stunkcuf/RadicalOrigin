"""Engineering point-visibility study. Actual source terrain/cottages, not a render.
Proposed envelope is NOT an asset, locator in game, collision, or authority change.
No reconstructed missing geometry. Tree swept-canopy cylinder overestimates obstruction;
ground cover, actors, weather and unavailable meshes not tested. Camera FOV vertical 64°.
"""
import json, math, sys
from pathlib import Path
import numpy as np
plan,ctx,native,prior,out=map(Path,sys.argv[1:])
d=json.loads(ctx.read_text()); t=json.loads(native.read_text()); p=json.loads(plan.read_text()); b=json.loads(prior.read_text())
ground=np.array([r['p'] for r in d['ground']]); groundtri=ground[np.array(d['triangles'])]
cams=[{'name':'art_'+c['name'],'eye':c['eye'],'focus':c['focus']} for c in d['cameras']]
names={c['name'] for c in d['cameras']}
cams += [{'name':'actual_'+c['camera'],'eye':c['eye'],'focus':c['focus']} for c in b['cameras'] if c['lighting']=='day' and c['camera'] in names]
def mesh_rows(rows):
 for row in rows:
  transform=row['transform']; m=np.array(transform['basis']).T; o=np.array(transform['p'])
  for s in t['meshes'][row['mesh']]:
   v=np.array(s['vertices'])@m.T+o; ix=np.array(s['indices']).reshape(-1,3)
   if ix.size: yield v[ix]
def prep(tris):
 return (tris,tris.min(axis=1),tris.max(axis=1))
def hit(a,b,g):
 tri,lo,hi=g
 mask=np.all(hi>=np.minimum(a,b)-1e-5,axis=1)&np.all(lo<=np.maximum(a,b)+1e-5,axis=1)
 tri=tri[mask]
 if not len(tri):return False
 ray=b-a;e1=tri[:,1]-tri[:,0];e2=tri[:,2]-tri[:,0];v=np.cross(ray,e2);det=np.einsum('ij,ij->i',e1,v)
 ok=np.abs(det)>1e-12; inv=np.divide(1.,det,out=np.zeros_like(det),where=ok)
 tv=a-tri[:,0]; u=np.einsum('ij,ij->i',tv,v)*inv; q=np.cross(tv,e1); w=np.einsum('ij,j->i',q,ray)*inv; dist=np.einsum('ij,ij->i',e2,q)*inv
 return bool(np.any(ok&(u>=-1e-7)&(w>=-1e-7)&(u+w<=1+1e-7)&(dist>1e-6)&(dist<.9999)))
def project(a,f,b):
 z=f-a; z/=np.linalg.norm(z); x=np.cross(z,[0,1,0]);x/=np.linalg.norm(x);y=np.cross(x,z)
 v=b-a; forward=v@z; k=math.tan(math.radians(32))
 if forward<=0:return None
 return [.5+.5*(v@x)/(forward*k*16/9),.5-.5*(v@y)/(forward*k)]
ground_geom=prep(groundtri)
# Art and actual camera sets are separately labelled; reproduce the existing tower
# occlusion via identical per-camera cottage geometry and original horizon rows.
geoms=[]
for c in cams:
 eye=np.array(c['eye']); rows=t['static_rows']+t['horizon_rows']
 for cot in t['cottage_rows']:
  dist=np.linalg.norm(np.array(cot['anchor'])-eye)
  if dist<242: rows+=cot['far' if dist>70 else 'near']
 geoms.append(prep(np.concatenate(list(mesh_rows(rows)))))
def point(a,f,b,g):
 uv=project(a,f,b);in_frame=uv is not None and all(0<=q<=1 for q in uv)
 ground_hit=hit(a,b,ground_geom);town_hit=hit(a,b,g)
 return {'in_frame':bool(in_frame),'ground_hit':ground_hit,'town_hit':town_hit,'clear_in_frame':bool(in_frame and not ground_hit and not town_hit),'uv':uv}
def views(root,heights):
 result=[]
 for c,g in zip(cams,geoms):
  a=np.array(c['eye']);f=np.array(c['focus']);r=np.array(root)
  rows=[point(a,f,r+np.array([0,h,0]),g) for h in heights]
  result.append({'camera':c['name'],'distance':float(np.linalg.norm(r-a)),'features':rows,'visible':sum(x['clear_in_frame'] for x in rows)})
 return result
tower=views(t['tower_anchor'],[6.725,5.45,4.55,2.45])
result=[]
# Height options are geometric probes, not an asset request to enlarge the tower.
# Require a useful sightline through lower + upper center; don't rank single pixels.
for c in p['candidates']:
 v=views(c['root'],[1.4,2.8,4.2])
 target={'art_authored_road_crest','art_authored_road_turn','art_shared_route_mid','art_shared_route_three_quarter','actual_authored_road_crest','actual_authored_road_turn','actual_shared_route_mid','actual_shared_route_three_quarter'}
 score=sum(x['visible']>=2 for x in v if x['camera'] in target)
 approach=sum(x['visible']>=2 for x in v if x['camera'] in {'art_authored_crossroads','actual_authored_crossroads','art_shared_route_approach','actual_shared_route_approach'})
 result.append({**c,'route_views_at_least_two':score,'approach_views_at_least_two':approach,'footprint_has_cover_roots':c['cover_root_margin_m']<p['radius_m'],'views':v})
result.sort(key=lambda c:(-c['route_views_at_least_two'],-c['approach_views_at_least_two'],c['footprint_has_cover_roots'],-c['cover_root_margin_m'],c['root']))
r={'status':'native source triangle point projection only, no renders or visibility with vegetation/actors; candidate envelopes only, no placement change','camera_count':len(cams),'existing_tower':tower,'candidate_height_probes_m':[1.4,2.8,4.2],'radius_m':p['radius_m'],'candidates':result}
out.write_text(json.dumps(r,indent=2)+'\n')
print('Views',len(cams),'sites',len(result))
print('Existing tower',[(x['camera'],x['visible']) for x in tower])
for x in result[:8]:print('Candidate',x['root'],'route',x['route_views_at_least_two'],'approach',x['approach_views_at_least_two'],'cover root',round(x['cover_root_margin_m'],2),[(v['camera'],v['visible']) for v in x['views'] if v['visible']>=2])
