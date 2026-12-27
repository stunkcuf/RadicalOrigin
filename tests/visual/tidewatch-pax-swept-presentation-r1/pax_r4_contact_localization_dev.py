"""Dev diagnostic, exact native fitted surface indices, no geometry edits.
Original BVH triangle crossings only; no depth/contact acceptability claim.
Command: blender -b -t 4 --python this.py -- rig geometry trace out
"""
import json,sys
from pathlib import Path
from collections import Counter,defaultdict
sys.path.insert(0,str(Path(__file__).resolve().parent))
from pax_signed_surface_r4 import *
rig,geometry,trace,out=sys.argv[-4:]
g,geo,traces,parts,inv,rest,err=sources(rig,geometry,trace)
meta=json.load(open(trace))['case_metadata']; rest_inv=np.linalg.inv(rest)
selection=json.load(open(str(Path(trace).parent/'screen-selection.json')))
grip={'Black leather','Leather wrap bevel','Grip seam stitch'}
def tagged_tree(v,f,lo,hi):
 pts=v[f]; ids=np.flatnonzero((pts.max(1)>=lo).all(1)&(pts.min(1)<=hi).all(1))
 if not len(ids):return None,ids
 verts,faces=np.unique(f[ids],return_inverse=True)
 return BVHTree.FromPolygons(v[verts].tolist(),faces.reshape((-1,3)).tolist(),all_triangles=True,epsilon=0.),ids
def crossing(v,f,w,k):
 lo=np.maximum(v.min(0),w.min(0));hi=np.minimum(v.max(0),w.max(0))
 if (lo>hi).any():return []
 a,ai=tagged_tree(v,f,lo,hi);b,bi=tagged_tree(w,k,lo,hi)
 return [(int(ai[i]),int(bi[j])) for i,j in a.overlap(b)] if a and b else []
def native_surface(s):
 v=np.array(s['vertices']);f=np.array(s['indices']).reshape(-1,3)
 return v,f
def dump(c):
 return [{'surface':k[0],'material':k[1],'pair_count':sum(v.values()),'unique_faces':len(v),'top_faces':v.most_common(40),'all_hit_faces':v.most_common()} for k,v in sorted(c.items())]
weapon_hits=defaultdict(lambda:defaultdict(Counter)); hand_hits=defaultdict(lambda:defaultdict(Counter)); chest_hits=defaultdict(lambda:defaultdict(Counter))
rows=[]
for key in selection:
 st,ch=meta[key]['style'],meta[key]['choice'];gear=geo['gear'][f'{st}:{ch}'];chest=geo['gear'].get(f'chest:{ch}')
 for time in [0.,.10,.15,.25,.32,.38]:
  row=min(traces[key],key=lambda r:abs(r['t']-time));mode='directional'
  glob=pose(row[mode],geo['parents']);delta=glob@inv;native_delta=glob@rest_inv
  hand=[(skin(p['v'],p['j'],p['w'],delta),p['f'],p['mat']) for p in parts['PAX_Hand_R']]
  body=original({'PAX_Body_R2':parts['PAX_Body_R2']},delta)['PAX_Body_R2']
  matrix=tr(row[mode+'_socket'])@tr(gear['weapon_root'])@tr(gear['weapon']['mesh_transform'])
  wr=[];cr=[]
  for si,s in enumerate(gear['weapon']['surfaces']):
   if s['material'] in grip:continue
   v,f=native_surface(s);v=transform(v,matrix); count=0
   for hi,(w,k,hmat) in enumerate(hand):
    pairs=crossing(v,f,w,k);count+=len(pairs)
    weapon_hits[(st,ch)][(si,s['material'])].update(i for i,j in pairs)
    hand_hits[(st,ch)][(hi,hmat)].update(j for i,j in pairs)
   if count:wr.append([si,s['material'],count])
  if chest:
   for si,s in enumerate(chest['surfaces']):
    v,f=native_surface(s);j=np.array(s['bones']).reshape(len(v),-1);w=np.array(s['weights']).reshape(len(v),-1)
    vv=skin(v,j,w,native_delta);pairs=crossing(vv,f,*body)
    if pairs:
     chest_hits[ch][(si,s['material'])].update(i for i,j in pairs);cr.append([si,s['material'],len(pairs)])
  rows.append({'trace':key,'t':row['t'],'style':st,'choice':ch,'weapon':wr,'chest':cr})
 print(key,flush=True)
 def summary(d):return {str(k):dump(c) for k,c in d.items()}
 Path(out).write_text(json.dumps({'status':'R4 directional 102 sampled poses, exact original rigid weapon and skinned hand/chest source face IDs; pair counts, not depth or fit approval','rows':rows,'weapon_faces':summary(weapon_hits),'hand_faces':summary(hand_hits),'chest_faces':summary(chest_hits)},indent=2))
