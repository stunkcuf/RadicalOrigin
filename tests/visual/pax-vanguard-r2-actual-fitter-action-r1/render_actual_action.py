"""Original/revised GLB editable source and exact native fitted pose studio renders (not gameplay)."""
import bpy,sys,json,numpy as np,math
from pathlib import Path
from mathutils import Vector,Matrix
base=Path(__file__).resolve().parents[2];out=base/'pax7/output';qa=base/'pax7/render';project=base/'pax3/native'
sys.path.insert(0,str(base/'pax6/src'))
from pax_receipt_surface_r3 import *
# separate exact native posed scene, original rig at pinned source pose.
bpy.ops.wm.read_factory_settings(use_empty=True);scene=bpy.context.scene
bpy.ops.import_scene.gltf(filepath=str(project/'pax-rig-v1.glb'));rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
if rig.animation_data:rig.animation_data_clear()
C=np.array([[1,0,0],[0,0,-1],[0,1,0]]);c4=np.eye(4);c4[:3,:3]=C;ci=np.linalg.inv(c4)
geo=json.load(open(base/'pax3/qa/continuity-fresh.json.geometry.json'));data=json.load(open(base.parent/'evidence/fitter-base.action.json'));rest=np.array([tr(x) for x in geo['bone_global_rest']])
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
def light(name,energy,loc,size):
 d=bpy.data.lights.new(name,'AREA');d.energy=energy;d.shape='DISK';d.size=size;o=bpy.data.objects.new(name,d);scene.collection.objects.link(o);o.location=loc;aim(o,(0,0,1))
light('Key',500,(-3,-4,4),3);light('Fill',450,(4,-2,3),3);light('Rim',700,(1,4,4),3)
scene.world=bpy.data.worlds.new('Studio');scene.world.use_nodes=True;scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.18,.19,.21,1)
cam=bpy.data.objects.new('Preview',bpy.data.cameras.new('Preview'));scene.collection.objects.link(cam);scene.camera=cam;cam.data.type='ORTHO'
scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=24;scene.cycles.use_denoising=False
scene.render.resolution_x=480;scene.render.resolution_y=480;scene.render.resolution_percentage=100;scene.render.image_settings.file_format='PNG';scene.view_settings.view_transform='AgX'
def mat(s):
 name='Native '+s['material']+' '+str(s['albedo'])
 m=bpy.data.materials.get(name)
 if m:return m
 m=bpy.data.materials.new(name);m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=s['albedo'];p.inputs['Metallic'].default_value=s['metallic'];p.inputs['Roughness'].default_value=s['roughness']
 if s['texture']:
  img=project/s['texture'].removeprefix('res://');assert img.exists(),img
  t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(img),check_existing=True);mix=m.node_tree.nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1;mix.inputs[2].default_value=s['albedo'];m.node_tree.links.new(t.outputs['Color'],mix.inputs[1]);m.node_tree.links.new(mix.outputs[0],p.inputs['Base Color'])
 return m
def mesh(s,vs,name):
 v=np.array(vs);f=np.array(s['indices']).reshape(-1,3)[:,::-1];d=bpy.data.meshes.new(name);d.from_pydata((v@C.T).tolist(),[],f.tolist());d.update();o=bpy.data.objects.new(name,d);scene.collection.objects.link(o);d.materials.append(mat(s));d.polygons.foreach_set('use_smooth',np.ones(len(f),dtype=bool))
 uv=np.array(s['uv']);uv[:,1]=1-uv[:,1];lay=d.uv_layers.new();lay.data.foreach_set('uv',uv[f.ravel()].astype(np.float32).ravel());return o
def render(name,center,eye,scale):
 cam.location=eye;aim(cam,center);cam.data.ortho_scale=scale;scene.render.filepath=str(qa/(name+'.png'));bpy.ops.render.render(write_still=True)

# Same-camera offline diagnostic on two actual source controller/authority sample rows.
# Tier 1, choice 2: actual wired basic -> right dodge. No trial body root or animation library added.
fits={rev:json.load(open(base.parent/'evidence'/f'fitter-{rev}.geometry.json'))['gear'] for rev in ('base','r2')}
track=next(x for x in data['traces'] if x['tier']==1 and x['choice']==2 and x['prior_action']==1)
gear=geo['gear']['0:2']
rest_bl=[np.array(rig.matrix_world@rig.data.bones[n].matrix_local) for n in geo['bone_names']]
verify=[]
for kind,tm in [('prior',.128),('dodge',.1666667)]:
 row=min([r for r in track['rows'] if r['kind']==kind],key=lambda r:abs(r['t']-tm))
 glob=pose(row['pose'],geo['parents'])
 m=tr(row['socket'])@tr(fits['base']['0:1:2']['weapon_root'])@tr(fits['base']['0:1:2']['mesh_transform'])
 for i,n in enumerate(geo['bone_names']):
  goal=c4@glob[i]@np.linalg.inv(rest[i])@ci@rest_bl[i];rig.pose.bones[n].matrix=rig.matrix_world.inverted()@Matrix(goal.tolist());bpy.context.view_layer.update()
 err=max(np.linalg.norm(np.array(rig.matrix_world@rig.pose.bones[n].head)-C@glob[i,:3,3]) for i,n in enumerate(geo['bone_names']));assert err<.002,err
 chest=geo['gear']['chest:2'];chs=[]
 for s in chest['surfaces']:
  v=np.array(s['vertices']);j=np.array(s['bones']).reshape(len(v),-1);w=np.array(s['weights']).reshape(len(v),-1);chs.append(mesh(s,skin(v,j,w,glob@np.linalg.inv(rest)),'Existing chest '+s['material']))
 for label in ['base','r2']:
  obs=[]
  for i,s in enumerate(fits[label]['0:1:2']['surfaces']):
   ss=dict(s);ss.update(s['active']);ss['texture']=gear['weapon']['surfaces'][i]['texture'];obs.append(mesh(ss,transform(np.array(s['vertices']),m),label+' '+s['material']))
  target=C@transform(np.array([[.0,-.054,.0]]),m)[0]
  direction=C@m[:3,:3]@np.array([.8,.2,.8]);render(f'action-{kind}-{label}-grip',target,target+direction*1.2,.30)
  render(f'action-{kind}-{label}-context',[0,0,1.0],[3,-5,2.4],2.4)
  for o in obs:bpy.data.objects.remove(o,do_unlink=True)
 for o in chs:bpy.data.objects.remove(o,do_unlink=True)
 verify.append({'kind':kind,'t':row['t'],'serial':row['serial'],'clip':row['clip'],'bone_origin_max_m':float(err),'status':'Actual accepted controller receipt native pose, CPU studio render only; not in-game or GPU.'})
(qa/'actual-action-render-pose-verification.json').write_text(json.dumps(verify,indent=2))
