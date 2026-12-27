"""Engineering source-only geometry envelope analysis; not a rendered game or proposed art.
Usage: python context_projection.py NATIVE_TOWER_TRACE.gz R3_CONTEXT.gz P1_RAW_Z_ID.npz NATIVE_QA.json NATIVE_SCATTER.gz OUTPUT.json
"""
import sys,json,gzip,numpy as np,hashlib,math
from pathlib import Path
tr_path,cam_path,depth_path,qa_path,scatter_path,out=map(Path,sys.argv[1:])
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
assert sha(tr_path)=='ad74e3f2d3ab7669848d2350b6890f895828881673dced2302697cae1c441620'
assert sha(cam_path)=='0e50fd9da11232ce93ea73c2fd7d8886ea592342173f7c8a53a75de314b2f4ee'
assert sha(depth_path)=='c926e286a5cd1ad9959f7a87e57b6315051679527942b03373b6eced0d1037b1'
assert sha(scatter_path)=='a47835f691faf5a338aa20d911940145184b51d766495c1c1eff00f3d4ddc489'
t=json.load(gzip.open(tr_path)); ctx=json.load(gzip.open(cam_path));qa=json.load(open(qa_path))
scatter=json.load(gzip.open(scatter_path)); d=np.load(depth_path)
assert len(t['cottage_rows'])==10 and len(t['horizon_rows'])==4 and t['tower_anchor']==[176.5,0.,55.]
def geom(row):
    return np.concatenate([np.array(m['vertices'])@np.array(row['transform']['basis'])+np.array(row['transform']['p']) for m in t['meshes'][row['mesh']]])
def bounds(v):return [v.min(axis=0).tolist(),v.max(axis=0).tolist()]
def group(rows):return np.concatenate([geom(r) for r in rows])
cottage=[]
for i,r in enumerate(t['cottage_rows']):
    n=group(r['near']);f=group(r['far']);rec=qa['current_collision_rects'][i]
    lo,hi=bounds(n)
    assert np.allclose(r['anchor'][1],0)
    assert lo[0]<=rec['world_min'][0]<=rec['world_max'][0]<=hi[0]
    assert lo[2]<=rec['world_min'][1]<=rec['world_max'][1]<=hi[2]
    cottage.append({'index':i,'variant':r['index'],'anchor':r['anchor'],'near_aabb':bounds(n),'far_aabb':bounds(f),'new_walk_height_geometry_bound_existing_collision_core':rec,'roof_hard_height_cap_for_no_scale_trial':hi[1]})
horizon=bounds(group(t['horizon_rows']))
assert horizon[0][1]>15 and horizon[1][1]<32
tower=t['tower_anchor'];cap=[12500,24.25,-3500]
# The source packed reference is one quarter camera (220 m clip).
# Project the actual original mesh AABBs and hypothetical boxes with the exact
# vertical FOV and rays. Only quarter has a matching rendered raw-depth pass.
W,H=1280,720
xx,yy=np.meshgrid(np.arange(W,dtype=np.float64)+.5,np.arange(H,dtype=np.float64)+.5)
def unit(v):return v/np.linalg.norm(v)
def cam_rays(c):
    eye=np.array(c['eye'],float); forward=unit(np.array(c['focus'],float)-eye)
    right=unit(np.cross(forward,[0,1,0]));up=unit(np.cross(right,forward))
    h=math.tan(math.radians(c['fov'])/2)
    rays=forward+(xx-W/2)[...,None]*(2*h/H)*right+(H/2-yy)[...,None]*(2*h/H)*up
    return eye,rays/np.linalg.norm(rays,axis=-1,keepdims=True),forward
def intersect(eye,rays,box,forward,clip):
    lo,hi=np.array(box)
    with np.errstate(divide='ignore',invalid='ignore'):
        a=(lo-eye)/rays;b=(hi-eye)/rays
    enter=np.max(np.minimum(a,b),axis=-1)
    exit=np.min(np.maximum(a,b),axis=-1)
    dist=np.where((exit>=enter)&(exit>.1),np.maximum(enter,.1),np.inf)
    return np.where(dist*np.einsum('ijk,k->ij',rays,forward)<=clip,dist,np.inf)
def bbox_mask(m):
    y,x=np.where(m)
    return [int(x.min()),int(y.min()),int(x.max()),int(y.max())] if x.size else None
def stats(m):return {'pixels':int(m.sum()),'bbox_pixel_xyxy':bbox_mask(m)}
cams=[];quarter_depth=d['quarter_baseline_depth'];quarter_id=np.rint(d['quarter_baseline_id']).astype(int)
for c in ctx['cameras']:
    eye,rays,forward=cam_rays(c)
    boxes=[k['near_aabb'] if np.linalg.norm(eye-np.array(k['anchor']))<=70 else k['far_aabb'] for k in cottage]
    masks=[np.isfinite(intersect(eye,rays,k,forward,c['far'])) for k in boxes]
    all_cottages=np.logical_or.reduce(masks)
    tm=np.array(t['tower']['old_near' if np.linalg.norm(eye-tower)<=70 else 'old_far']['aabb'])
    tb=[(tm[0]+tower).tolist(),(tm[0]+tm[1]+tower).tolist()]
    horizon_hit=intersect(eye,rays,horizon,forward,c['far']); horizon_m=np.isfinite(horizon_hit)
    item={'name':c['name'],'eye':c['eye'],'focus':c['focus'],'fov':c['fov'],'clip':c['far'],
          'capital_distance_m':float(np.linalg.norm(eye-cap)), 'existing_horizon_aabb_projection':stats(horizon_m),
          'existing_cottages_aabb_union_projection':stats(all_cottages),
          'existing_tower_aabb_projection':stats(np.isfinite(intersect(eye,rays,tb,forward,c['far']))),
          'projections_are_unoccluded_upper_bounds':True,'support_test_only':[]}
    if c['name']=='shared_route_quarter':
        # The original rendered first-hit depth and ID evidence are independent
        # of this slab test. Some id-4 pixels at the periphery are non-horizon.
        item['raw_baseline_settlement_or_horizon_pixels']=int((quarter_id==4).sum())
        item['raw_baseline_id4_inside_existing_horizon_AABB']=int(((quarter_id==4)&horizon_m).sum())
        item['raw_baseline_id4_inside_existing_cottages_AABB']=int(((quarter_id==4)&all_cottages).sum())
        # For exact original silhouette metadata and error check, raw depth
        # inside projected bounding envelope cannot be nearer than envelope.
        # Actual source triangle audit (legacy_visibility.py) independently identifies
        # the Blender Z convention as camera-axis; radial comparison is a stricter
        # secondary bound, NOT a rendered candidate.
    for hsize in [1,2,3]:
        # No arbitrary height increase: one continuous existing observatory's
        # test support joins at ORIGINAL body pivot y24; max original y31.979.
        box=[[237-hsize,qa['horizon'][hsize-1]['terrain'][0],26-hsize],[237+hsize,24.,26+hsize]]
        hit=intersect(eye,rays,box,forward,c['far']);m=np.isfinite(hit)
        entry={'half_size_m':hsize,'box':box,'unoccluded_projection':stats(m)}
        if c['name']=='shared_route_quarter':
            # Count possible visible upper bound, require >25cm ahead of actual
            # camera-axis depth; separately show stricter radial-distance filter.
            axial=hit*np.einsum('ijk,k->ij',rays,forward)
            closer=m&(hit+.25<quarter_depth)
            optimistic=m&(axial+.25<quarter_depth)
            entry.update({'radial_distance_stricter_bound':stats(closer),
                          'actual_baseline_camera_axis_depth_upper_bound':stats(optimistic),
                          'new_sky_pixels_camera_axis':int((optimistic&(quarter_id==0)).sum()),
                          'existing_ground_pixels_camera_axis':int((optimistic&(quarter_id==1)).sum()),
                          'existing_vegetation_pixels_camera_axis':int((optimistic&(quarter_id==3)).sum()),
                          'existing_settlement_horizon_pixels_camera_axis':int((optimistic&(quarter_id==4)).sum()),
                          'potential_visible_pixels_not_a_render':True})
        item['support_test_only'].append(entry)
    cams.append(item)
# Existing vegetation near a possible support: the center footprint is already
# walkable; check full native root centers and trunk/geometry bounds separately.
rows=[r for r in scatter['rows'] if r['kind'] in [0,1,2,3]]
def footprint_hits(center,half):
    x,z=center
    roots=[r for r in rows if abs(r['p'][0]-x)<=half and abs(r['p'][2]-z)<=half]
    return {str(i):sum(r['kind']==i for r in roots) for i in range(4)}
def root_dist(center,kind):
    a=np.array(center)
    return min(float(np.linalg.norm(np.array([r['p'][0],r['p'][2]])-a)) for r in rows if r['kind']==kind)
actual_statics=[]
# Check conservative low geometry AABBs from actual static and near streams
# plus original tower near AABB for existing social/open space. Not new props.
for r in t['static_rows']:
    v=geom(r);lo,hi=bounds(v)
    if lo[1]<2.2 and hi[1]>0:actual_statics.append((r['name'],lo,hi))
for r in t['cottage_rows']:
    for m in r['near']:
        lo,hi=bounds(geom(m))
        if lo[1]<2.2 and hi[1]>0:actual_statics.append(('cottage '+str(r['anchor'])+' '+m['name'],lo,hi))
for pad in qa['pads']:
    x,_,z=pad['center']
    pad['near_mesh_aabb_intersections_at_walk_height']=[name for name,lo,hi in actual_statics if lo[0]<x+2 and hi[0]>x-2 and lo[2]<z+2 and hi[2]>z-2]
    pad['legacy_root_counts']=footprint_hits((x,z),2)
for h in qa['horizon']:
    half=h['half_size']
    h['native_legacy_root_counts']=footprint_hits((237,26),half)
    h['nearest_native_legacy_root_center_m']={str(i):root_dist((237,26),i) for i in range(4)}
    h['nearest_macro_root_center_m']=min(math.hypot(r['root'][0]-237,r['root'][2]-26) for r in scatter['roots'])
result={'status':'SOURCE ONLY: design-test envelopes, no mesh authored or mounted, no native render or performance claim',
        'inputs_sha256':{p.name:sha(p) for p in [tr_path,cam_path,depth_path,qa_path,scatter_path]},
        'actual_horizon_pivot':[237,24,26],'actual_horizon_mesh_aabb':horizon,'actual_capital_center_and_base_y':cap,
        'actual_tower_anchor':tower,'actual_tower_near_far_aabb':{k:v['aabb'] for k,v in t['tower'].items()},
        'cottage':cottage,'camera':cams,'social_pads':qa['pads'],'horizon_support':qa['horizon'],
        'limits':['Exact native trace geometry and camera metadata; only quarter has a matched actual Blender raw Z/ID pass, treated as offline baseline, no new candidate image.',
                  'AABB ray intersections are permissive upper bounds; do not treat them as actual candidate geometry, visual fidelity, or native GPU measurements.',
                  'Other cameras only unoccluded projection, not first-hit evidence.',
                  'Support tests are hypothetical new shared collision; current authority explicitly permits passage; no positive production approval.',
                  '4x4 pads must remain walkable; static low-AABB intersections and actual runtime character/quest occupancy need visual verification. No fixture placement authorized here.']}
out.write_text(json.dumps(result,indent=2,allow_nan=False)+'\n')
