"""Orthographic depth-tested alpha silhouettes at shadow-like pixel density.
Actual llvmpipe shader/filter/raster; no receiver, hardware shadow filtering,
cascade stabilization, engine shadow pass or performance claim."""
from pathlib import Path
prefix=Path(__file__).with_name('tidewatch_egl_alpha_qa_r2.py')
exec(compile(prefix.read_text().split('records=[];board=[];start=')[0],str(prefix),'exec'),globals())
def mvp(row,dist,yaw,height,shift=0.):
 # dist is width in metres of cropped orthographic shadow viewport, height
 # is solar elevation degrees. Original leaf shader wind remains unchanged.
 p=np.array(row['root']);r=math.radians(yaw);e=math.radians(height)
 light=np.array([math.cos(r)*math.cos(e),math.sin(e),math.sin(r)*math.cos(e)])
 center=p+np.array([0.,3.6,0.]);eye=center+light*140;f=-light
 right=np.cross(f,[0.,1.,0.]);right/=np.linalg.norm(right);up=np.cross(right,f);eye+=right*shift
 view=np.eye(4);view[:3,:3]=[right,up,-f];view[:3,3]=-view[:3,:3]@eye
 a=row['angle'];model=np.eye(4);model[:3,:3]=np.array([[math.cos(a),0,math.sin(a)],[0,1,0],[-math.sin(a),0,math.cos(a)]])@np.diag(row['scale_xyz']);model[:3,3]=p
 s=2./dist;near=.1;far=300.
 proj=np.array([[s,0,0,0],[0,s,0,0],[0,0,-2/(far-near),-(far+near)/(far-near)],[0,0,0,1.]])
 return np.ascontiguousarray((proj@view@model).T,np.float32)
tags=['base0','box_auto','r3_auto','r3_grad7','r3_lod7','r3_lod75','r3_sampler7','bc3_lod7']; tags=[k for k in tags if k in variants]
records=[]
for row in placements:
 for px_per_m in [1.5,3.,6.,12.]:
  for elevation in [25.,45.]:
   for yaw in [0.,90.,180.,270.]:
    ref=None;vals={}
    for tag in tags:
     v,mode,cap=variants[tag]
     pic,m=draw_case(row,N/px_per_m,yaw,elevation,0.,.085,1.7,v,False,aniso,mode,cap)
     if tag=='base0':ref=m.copy()
     vals[tag]=counts(ref,m)
    records.append({'group':row['old_rows'][0],'px_per_m':px_per_m,'light_elevation':elevation,'yaw':yaw,'values':vals})
summary={}
for px in [1.5,3.,6.,12.]:
 a=[r for r in records if r['px_per_m']==px]
 summary[str(px)]={t:{'views':len(a),'visible':sum(x['values'][t][0]>0 for x in a),'median_pixels':float(np.median([x['values'][t][0] for x in a])),'mean_difference':float(np.mean([x['values'][t][3] for x in a]))} for t in tags}
(out/'software-shadow-qa.json').write_text(json.dumps({'status':'Actual software GL orthographic depth-tested source geometry alpha silhouette proxy, no world receiver/shadow-map visibility/PCF/cascade/Godot/GPU claim','renderer':renderer,'views':len(records),'passes':len(records)*len(tags),'summary':summary,'records':records},indent=2)+'\n')
print(json.dumps(summary))
