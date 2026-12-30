#!/usr/bin/env python3
"""Read-only sampled contact audit + conservative upper-chain reach test.
Usage: python ... GUIDE.zip R14_RECOVERY_DIR > result.json
No Godot scripts or archive executables run. No new pose or geometry is generated.
R14_RECOVERY_DIR contains contact-rows.json, guardian-pose-contract.json,
trace/report-{case}.json and camresult/{case}/guardian-{case}.json (original native
headless extraction). Only numerical summaries, not source assets, are output.
"""
import hashlib, json, sys, zipfile
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation

def sha(blob):
    return hashlib.sha256(blob).hexdigest()

def array(x): return np.asarray(x, dtype=np.float64)
def norm(x): return float(np.linalg.norm(x))
def tf(v):
    m = np.eye(4)
    m[:3,:3] = Rotation.from_quat(v['q']).as_matrix() @ np.diag(v['s'])
    m[:3,3] = v['p']
    return m

guide_path, root = Path(sys.argv[1]), Path(sys.argv[2])
archive_sha = sha(guide_path.read_bytes())
assert archive_sha == 'e8a0df69e268304b107e95153b4132e7545795503ae0e67200a07002b4a6f5e4'
z = zipfile.ZipFile(guide_path)
assert z.testzip() is None
pins = {}
def read_zip(name, retained=None):
    b = z.read(name); pins[name] = sha(b)
    if retained: assert b == (root/retained).read_bytes(), name
    return json.loads(b)

guide = read_zip('qa/action-guide.json')
keys = read_zip('input/pax/output/PAX-Trajectory-Contact-R1-Keys.json')
native_contact = read_zip('input/guardian/contact-rows.json', 'contact-rows.json')
contract = read_zip('input/guardian/guardian-pose-contract.json', 'guardian-pose-contract.json')
assert len(guide) == len(keys['clips']) == 6
bones = keys['source_bones']; names = [b['name'] for b in bones]
base = {b['name']:b['base'] for b in bones}
chain = ['Root','Pelvis','Spine','Chest','Clavicle.R','UpperArm.R','Forearm.R','Hand.R']
for parent, child in zip(chain, chain[1:]):
    assert names[bones[names.index(child)]['parent']] == parent
blade = (tf(keys['rig']['socket']) @ tf(keys['rig']['weapon_local']) @
         array([[0,.19,0,1],[0,.93,0,1]]).T).T
def local(row,name): return row['pose'].get(name,base[name])
def fk_and_radius(row):
    r = np.eye(4); r[:3,:3] = Rotation.from_rotvec([0,row['display_yaw']+np.pi,0]).as_matrix()
    r[:3,3] = row['display']; world = {}
    for b in bones:
        world[b['name']] = (r if b['parent']==-1 else world[names[b['parent']]]) @ tf(local(row,b['name']))
    # Upper rotation cannot move its own Spine origin. Triangle inequality,
    # local operator norm and the maximum of the two blade endpoint lengths
    # bound EVERY point on the centerline for ANY upper-joint rotations.
    reach = max(norm(blade[0,:3]),norm(blade[1,:3]))
    for name in reversed(chain[2:]):
        v=local(row,name); reach *= np.max(np.abs(v['s']))
        if name!='Spine': reach += norm(v['p'])
    reach *= np.prod([np.max(np.abs(local(row,n)['s'])) for n in chain[:2]])
    return world['Spine'][:3,3], float(reach), (world['Hand.R'] @ blade.T).T[:,:3]

def index(r): return int(r['tick']),int(r['sub'])
case_out={}; source_meta={}
plans={p['name']:p['plan'] for p in keys['plans']}
for case in ('continuation','stop','interrupt'):
    s=read_zip(f'input/stock/report-{case}.json',f'trace/report-{case}.json')
    orig={(r['id'],*index(r)):r for r in s['rows']}
    geometry=json.loads((root/f'camresult/{case}/guardian-{case}.json').read_bytes())
    assert geometry['rows']==contract[case]['samples']
    exact_parts=contract[case]['native_part_pins']
    assert set(geometry['geometry'])==set(exact_parts) and len(exact_parts)==24
    local_triangles={}
    triangles=0
    for part, pin in exact_parts.items():
        g=geometry['geometry'][part]; v=array(g['faces']).reshape(-1,3)
        assert not g['skin'] and not pin['skin']
        assert g['resource']==pin['resource'] and len(v)==3*pin['triangles']==3*g['triangles']
        assert sha(v.astype('<f8').tobytes())==pin['faces_f64le_sha256']
        local_triangles[part]=v.reshape(-1,3,3)
        triangles+=pin['triangles']
    source_meta[case]={'geometry_sha256':sha((root/f'camresult/{case}/guardian-{case}.json').read_bytes()),'parts':len(exact_parts),'triangles':triangles}
    frames={index(r):r for r in geometry['rows']}
    for clip in (c for c in keys['clips'] if c['scenario']==case):
        name=clip['name']; actor=clip['actor']; seq=guide[name]['source_sequence']
        assert len(seq)==len(clip['keys'])
        by_contact={index(r):r for r in native_contact[name]}
        max_fk_err=0.; rows=[]
        for i,(row, k) in enumerate(zip(seq,clip['keys'])):
            ix=index(row); o=orig[(actor,*ix)]; target=frames[ix]
            assert index(k)==ix and k['display']==row['display']==o['display']
            assert k['display_yaw']==row['display_yaw']==o['display_yaw']
            assert k['target_display']==row['target_display']==o['target_display']==target['display']
            ref=by_contact[ix]
            assert abs(ref['distance_m']-row['distance_m'])<1e-9
            assert ref['part']==row['closest_part'] and ref['triangle']==row['closest_triangle']
            assert norm(array(ref['blade_start'])-array(row['blade_start']))<.0001 and norm(array(ref['blade_tip'])-array(row['blade_tip']))<.0001
            assert ref['surface_point']==row['surface_point']
            if not (1<=i<=plans[name]['end_basic'] and row['serial']==1 and row['skill']==1): continue
            center, radius, endpoints=fk_and_radius(k)
            err=float(np.max(np.linalg.norm(endpoints-array([row['blade_start'],row['blade_tip']]),axis=1)))
            max_fk_err=max(max_fk_err,err); assert err < .0001
            # Actual sampled target pose: each of the 93,174 transformed
            # triangles lies in its own outward-conservative world AABB.
            # Distance to this union of supersets is a LOWER bound.
            lo_parts,hi_parts=[],[]
            for part, tr in target['parts'].items():
                m=array(tr); pts=local_triangles[part]@m[:3]+m[3]
                lo_parts.append(pts.min(axis=1)); hi_parts.append(pts.max(axis=1))
            lo,hi=np.concatenate(lo_parts),np.concatenate(hi_parts)
            def box_gap(shift):
                a,b=lo+shift,hi+shift
                distance=np.linalg.norm(np.maximum(np.maximum(a-center,center-b),0),axis=1)
                return float(distance.min()-radius)
            # R16 hypothetical contact C only. Translate the *whole* guardian
            # on the existing server-horizontal bearing, preserving its pose
            # and render offset. 3.35m is inside nominal 3.4m reach but no
            # claim of accepted input, line of sight, AI motion or legal hit.
            shift=None
            if ix==(31,0):
                v=array(o['target_p'])-array(o['p']); v[1]=0
                if norm(v)>1e-8: shift=v/norm(v)*(3.35-norm(v))
            d={'tick':ix[0],'sub':ix[1],'seconds_from_predecessor':row['source_time_s'],
               'actual_surface_gap_m':row['distance_m'],'authority_range_m':o['target_distance_authority'],
               'spine_radius_upper_m':radius,'all_triangle_box_gap_lower_m':box_gap(np.zeros(3)),
               'locked_anchor_gap_lower_m':norm(array(row['locked_receipt_surface_point'])-center)-radius}
            if shift is not None: d['hypothetical_3_35m_triangle_box_gap_lower_m']=box_gap(shift)
            # Guarantee lower bound did not exclude the original blade witness.
            assert d['all_triangle_box_gap_lower_m']<=d['actual_surface_gap_m']+.0001
            rows.append(d)
        case_out[name]={'scenario':case,'actor':actor,'phase_samples':len(rows),'max_fk_endpoint_error_m':max_fk_err,
           'phase_contact_1um':[[r['tick'],r['sub']] for r in rows if r['actual_surface_gap_m']<=1e-6],
           'phase_near_1mm':[[r['tick'],r['sub']] for r in rows if r['actual_surface_gap_m']<=.001],
           'min_actual_gap':min(rows,key=lambda r:r['actual_surface_gap_m']),
           'next_boundary':{k:seq[plans[name]['end_basic']+1][k] for k in ('tick','sub','action_elapsed_s','serial','skill','distance_m')},
           'first_nominal_range_exit':next((r for r in rows if r['authority_range_m']>3.4),None),
           'at_next_server_tick_after_C':next((r for r in rows if index(r)==(32,0)),None),
           'at_hypothetical_contact_C':next((r for r in rows if index(r)==(31,0)),None),
           'disproved_sampled_authority_in_range':[[r['tick'],r['sub']] for r in rows if r['authority_range_m']<=3.4 and r['all_triangle_box_gap_lower_m']>.001],
           'rows':rows}
sets=[set(map(tuple,v['phase_near_1mm'])) for v in case_out.values() if v['scenario']!='interrupt']
print(json.dumps({'scope':'read-only R14 old instantaneous-impact trace; not phase replay, legal hit or new clip. Sampled, centerline, not swept/thickness. 1mm diagnostic only. Positive lower bounds disprove reach with fixed lower chain, local scales/translations and socket; nonpositive is inconclusive.',
 'guide_archive_sha256':archive_sha,'input_pins':pins,'native_geometry':source_meta,
 'common_noninterrupted_samples_within_1mm':[list(x) for x in sorted(set.intersection(*sets))],
 'cases':case_out},indent=2))
