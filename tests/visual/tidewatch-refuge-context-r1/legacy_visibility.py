"""Exact legacy-triangle identification against Art's independently rendered quarter Z/ID.
Run Blender Python headless; no render generation, no geometry changes.
"""
import sys,gzip,json,hashlib,math,collections
from pathlib import Path
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
p,c,z,output=map(Path,sys.argv[sys.argv.index('--')+1:])
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
assert sha(p)=='a47835f691faf5a338aa20d911940145184b51d766495c1c1eff00f3d4ddc489'
assert sha(c)=='0e50fd9da11232ce93ea73c2fd7d8886ea592342173f7c8a53a75de314b2f4ee'
assert sha(z)=='c926e286a5cd1ad9959f7a87e57b6315051679527942b03373b6eced0d1037b1'
s=json.load(gzip.open(p));cam=next(v for v in json.load(gzip.open(c))['cameras'] if v['name']=='shared_route_quarter')
raw=np.load(z);dep=raw['quarter_baseline_depth'];ids=raw['quarter_baseline_id'];H,W=dep.shape
eye=np.array(cam['eye']);f=np.array(cam['focus'])-eye;f/=np.linalg.norm(f);right=np.cross(f,[0,1,0]);right/=np.linalg.norm(right);up=np.cross(right,f)
V=[];F=[];which=[]
for i,r in enumerate(s['rows']):
 if math.dist(r['p'],cam['eye'])>=250:continue
 m=s['meshes'][str(r['kind'])]
 v=np.array(m['v'])@np.array(r['basis'])+np.array(r['p'])
 off=len(V);V.extend(map(tuple,v))
 ix=m['i']
 for j in range(0,len(ix),3):
  tri=(off+ix[j],off+ix[j+1],off+ix[j+2])
  if len(set(tri))==3:F.append(tri);which.append(i)
tree=BVHTree.FromPolygons(V,F,all_triangles=True)
# Compare both normalized ray and camera-axis distances to the original EXR, not
# a substitute rasterization. Axis projection matches actual geometry; the radial test is a negative control. Nonmatched ID3 may be macro foliage or edge.
ys,xs=np.where(ids==3)
radial_count=collections.Counter();count=collections.Counter();errors=[]
h=math.tan(math.radians(cam['fov'])*.5)
for y,x in zip(ys,xs):
 ray=f+right*((x+.5-W/2)*2*h/H)+up*((H/2-y-.5)*2*h/H)
 ray/=np.linalg.norm(ray)
 hit,normal,index,d=tree.ray_cast(Vector(eye),Vector(ray),320)
 if index is None:continue
 row=which[index];target=float(dep[y,x])
 if abs(d-target)<=.12:radial_count[row]+=1
 error=abs(d*float(np.dot(ray,f))-target)
 if error<=.12:
  count[row]+=1;errors.append(error)
# Match crowns to exact existing trunk position using native source equations.
# Trunk size from native diagonal basis, both inner and outer generators.
# Match predicted origin *and* source scale; no fuzzy relabeling.
trunks=[i for i,r in enumerate(s['rows']) if r['kind']==0]
crowns=[i for i,r in enumerate(s['rows']) if r['kind']==1]
crown_p=np.array([s['rows'][i]['p'] for i in crowns])
crown_scale=np.array([np.linalg.norm(s['rows'][i]['basis'][1]) for i in crowns])
owners={};ambiguous=set();trunk_info={}
for i in trunks:
 r=s['rows'][i];basis=np.array(r['basis']);trunk_y=np.linalg.norm(basis[1])
 for outer in (False,True):
  size=trunk_y/(5.8 if outer else 4.6)
  root=np.array(r['p'])-[0,(2.6 if outer else 2.)*size,0]
  match=[]
  for j in range(3):
   target=root+size*np.array([math.cos(j*2),4.4+j*(1.22 if outer else .72),math.sin(j*2)])
   scale=size*(2. if outer else 1.7)
   ix=np.where((np.linalg.norm(crown_p-target,axis=1)<.001)&(np.abs(crown_scale-scale)<.001))[0]
   if len(ix)==1:match.append(crowns[ix[0]])
  if match:
   if i in trunk_info:ambiguous.add(i)
   trunk_info[i]={'root':root.tolist(),'size':float(size),'outer':outer,'trunk_row':i,'crown_rows':match}
   for k in match:
    if k in owners and owners[k]!=i:ambiguous.add(i);ambiguous.add(owners[k])
    owners[k]=i
groups=collections.Counter()
for i,n in count.items():
 r=s['rows'][i]
 if r['kind']==0:groups[i]+=n
 elif r['kind']==1 and i in owners:groups[owners[i]]+=n
top=[]
for i,n in groups.most_common(24):
 if i in ambiguous or i not in trunk_info:continue
 r=trunk_info[i].copy();r['matched_visible_pixels']=n;r['source_transform_rows']=[s['rows'][j] for j in [i]+r['crown_rows']]
 top.append(r)
bykind={str(i):sum(n for k,n in count.items() if s['rows'][k]['kind']==i) for i in range(4)}
res={'status':'Actual retained legacy triangle ray identity against independently rendered offline Z/ID, no candidate art or native render.',
     'camera':{k:cam[k] for k in ('name','eye','focus','fov','far')},'inputs':{x.name:sha(x) for x in (p,c,z)},
     'raw_id3_pixels':len(ys),'legacy_triangles':len(F),'ray_depth_match_tolerance_m':.12,'matched_legacy_pixels':sum(count.values()),
     'alternative_radial_depth_matches':sum(radial_count.values()),'depth_convention':'camera-axis verified against original mesh triangles','matched_legacy_by_kind':bykind,'matched_depth_error_median':float(np.median(errors)),
     'matched_tree_trunk_groups':len(groups),'crown_owner_matches':len(owners),'unambiguous_trunk_groups':len(trunk_info)-len(ambiguous),
     'ambiguous_trunk_rows':len(ambiguous),'top_existing_tree_groups':top,
     'limits':['Match against Art offline first-hit only. Unmatched ID3 not classified as legacy; antialiasing and macro foliage may differ.',
               'Original actual source rows and inferred exact generator group; rank by matched visible pixels, not art-ready replacement.',
               'No new roots, no deletion, no placement or QA approval. Use exact model-radius/wind/road/collision and LOD tests before broader substitution.']}
output.write_text(json.dumps(res,indent=2,allow_nan=False)+'\n')
print('legacy visible',sum(count.values()),'alternative radial',sum(radial_count.values()),bykind,'tree groups',len(groups),'top 24',sum(v['matched_visible_pixels'] for v in top))
