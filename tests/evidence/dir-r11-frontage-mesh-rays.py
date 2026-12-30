"""Offline geometry diagnostic: reads exact Art HOLD scene and native camera
samples. Does not import the proposal into Godot or change any game files."""
import bpy,sys,json,math,hashlib,collections
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
base=Path(sys.argv[sys.argv.index('--')+1])
native=json.loads((base/'out/native.json').read_text())
plan=json.loads((base/'inspection/tidewatch_approach_r1/qa/placement-plan.json').read_text())
assert hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest()=="45877daeb66fda8d1c55f5cfd3561770b38b16233e300d9316dde8f9b6085471"
assert native["plan_sha"]=="41601898d3b572998c87a46ee4d6b2a802f68659e45537f443a41849a0b21b65"
def cv(a):return Vector((a[0],-a[2],a[1]))
def uncv(a):return [a.x,a.z,-a.y]
def coll(prefix):return next(c for c in bpy.data.collections if c.name.startswith(prefix))
def bvh(objects,group):
 verts=[];faces=[];tags=[];deg=0
 for o in objects:
  if o.type!='MESH':continue
  ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());m=ev.to_mesh();m.calc_loop_triangles();off=len(verts)
  verts.extend(ev.matrix_world@v.co for v in m.vertices)
  for tri in m.loop_triangles:
   if tri.area<=1e-12:deg+=1;continue
   faces.append(tuple(off+i for i in tri.vertices));tags.append((group(o),o.name))
  ev.to_mesh_clear()
 assert faces
 return BVHTree.FromPolygons(verts,faces,all_triangles=True),tags,len(faces),deg
def ray(tree,origin,endpoint):
 d=endpoint-origin;l=d.length
 if l<.001:return None
 pos,n,idx,dist=tree[0].ray_cast(origin,d/l,l-.001)
 if pos is None:return None
 return (tree[1][idx],uncv(pos),dist)
def near(a,b):return (a-b).length
scene=bpy.context.scene
stock_names={'near':'11 STOCK near','far':'12 STOCK far'}
work_names={'near':'21 PROPOSAL near','far':'22 PROPOSAL far'}
tree_objects=[o for c in [coll('23 PROPOSAL visual'),coll('24 PROPOSAL incomplete')] for o in c.objects if o.type=='MESH']
groups={r['id'] for r in plan['trees']}|{'W01'}
assert all(sum(o.name.startswith(t['id']+' | ') for o in tree_objects)==4 for t in plan['trees'])
points=native['route_points']
assert len(native['camera_records'])==len(points)*300
outputs={}
for mode in ['near','far']:
 bpy.context.window.view_layer=scene.view_layers['02 PROPOSAL near (HOLD)' if mode=='near' else '03 PROPOSAL far (HOLD)']
 bpy.context.view_layer.update()
 work=list(coll(work_names[mode]).objects)
 assert len(work)==(94 if mode=='near' else 28)
 stock=bvh(coll(stock_names[mode]).objects,lambda o:'stock')
 proposal=bvh(work+tree_objects,lambda o:'W01' if o.get('source_stage_object') is not None else o.name.split(' | ')[0])
 print(mode,'stock triangles',stock[2:],'proposal triangles',proposal[2:],flush=True)
 assert stock[2]+stock[3]==(183518 if mode=='near' else 60710)
 assert proposal[2]+proposal[3]==(15800 if mode=='near' else 7316), 'evaluated triangle count must match Art exact plan'
 class_results=collections.defaultdict(lambda:{'rays':0,'newly_blocked':0,'proposal_hits':0,'stock_hits':0,'new_group_hits':collections.Counter(),'witnesses':[],'group_examples':{}})
 def assess(key,cam,dest,record,pt):
  e=class_results[key];e['rays']+=1
  s=ray(stock,cam,dest);p=ray(proposal,cam,dest)
  if s:e['stock_hits']+=1
  if not p:return
  e['proposal_hits']+=1
  # Compare exact architecture geometry baseline only; all other stock geometry
  # is not included in this BVH (native structural screen is separate).
  if s:return
  e['newly_blocked']+=1
  group,part=p[0]
  e['new_group_hits'][group]+=1
  ex={'group':group,'part':part,'point':pt,'yaw_sample':record[1],'yaw_rad':record[2],'distance':record[3],'pitch':record[4],'camera':record[5],'focus':record[6],'endpoint':uncv(dest),'hit':p[1],'hit_distance':p[2]}
  if group not in e['group_examples']:e['group_examples'][group]=ex
  if len(e['witnesses'])<4:e['witnesses'].append(ex)
 for rec in native['camera_records']:
  i,yaw_idx,yaw,zoom,pitch,c,f=rec;pt=points[i];p=pt['p'];cam=cv(c);focus=cv(f)
  # Primary camera arm and torso/face targets, not pixels or actual video.
  assess('orbit_focus_all',cam,focus,rec,pt)
  if zoom==10 and pitch==5.2:
   assess('orbit_default_10m_5_2_all_yaw',cam,focus,rec,pt)
  if yaw_idx==24 and zoom==10 and pitch==5.2:
   assess('ordinary_heading_default_focus',cam,focus,rec,pt)
   assess('ordinary_heading_default_body',cam,cv([p[0],p[1]+.8,p[2]]),rec,pt)
   assess('ordinary_heading_default_face',cam,cv([p[0],p[1]+2.0,p[2]]),rec,pt)
  # Actual contact points from exact prior accepted E events. Central 25 degree
  # viewing cone is conservative within 64 degree FOV; no claim of screen pixels.
  if pt['stage'] in ('Meet the Lost Wayfarer','Speak to Tidekeeper Orin'):
   npc=[184,3.15,58] if pt['stage'].startswith('Meet') else [169,3.05,39]
   target=cv(npc)
   if (target-cam).normalized().dot((focus-cam).normalized())>=math.cos(math.radians(25)):
    assess('E_'+pt['stage'],cam,target,rec,pt)
    if zoom==10 and pitch==5.2:assess('default_E_'+pt['stage'],cam,target,rec,pt)
  if yaw_idx==24 and zoom==10 and pitch==5.2:
   # Approach destination tower (roughly top/roof; stated sample point, exact
   # anchor). When within central cone, screen line, not landmark visual quality.
   target=cv([176.5,5.5,55])
   if (target-cam).normalized().dot((focus-cam).normalized())>=math.cos(math.radians(25)):
    assess('ordinary_heading_tower_sample',cam,target,rec,pt)
 outputs[mode]={'stock_triangle_faces':stock[2],'stock_degenerate_skipped':stock[3],'proposal_triangle_faces':proposal[2],'proposal_degenerate_skipped':proposal[3],'ray_classes':class_results}
 print(mode,[(k,v['rays'],v['newly_blocked'],dict(v['new_group_hits'])) for k,v in class_results.items()],flush=True)
report={'classification':'offline exact geometry BVH diagnostic; native exact static camera equations, discrete samples, no engine proposal mount, full stock world or live gameplay/target GPU visual proof','native_sha256':hashlib.sha256((base/'out/native.json').read_bytes()).hexdigest(),'blend_sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'camera_samples':len(native['camera_records']),'route_points':len(points),'modes':outputs}
(base/'out/mesh-rays.json').write_text(json.dumps(report,indent=2))
