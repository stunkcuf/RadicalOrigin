"""Triangle-centroid ray diagnostic against the exact streamed trade cottage,
with and without the R3 overlay (old R2 sacks preserved). Not a render.
"""
import sys,json,math,collections
from pathlib import Path
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
p,ctx,out=map(Path,sys.argv[sys.argv.index('--')+1:])
data=json.loads(p.read_text());cams=json.loads(ctx.read_text())['cameras']
def flatten(surfaces):
    vs=[];fs=[];names=[]
    for s in surfaces:
        off=len(vs);vs.extend(s['vertices'])
        ix=s['indices']
        for i in range(0,len(ix),3):fs.append(tuple(off+j for j in ix[i:i+3]));names.append(s['material'])
    return np.asarray(vs),np.asarray(fs),names
def bvh(v,f):return BVHTree.FromPolygons(v.tolist(),f.tolist(),all_triangles=True)
def occluded(tree,eye,center):
    r=center-eye;d=np.linalg.norm(r)
    hit,n,i,t=tree.ray_cast(Vector(eye),Vector(r/d),float(max(0,d-.003)))
    return i is not None
results=[]
for role in ['Mending','Provisions']:
    for cam in cams:
        # existing stream initial selection uses >70, source camera order not implied
        anchor=np.array(data[role+'_Near']['anchor']);dist=np.linalg.norm(np.array(cam['eye'])-anchor)
        far=dist>70;key=role+('_Far' if far else '_Near');x=data[key]
        yaw=x['rotation_y'];basis=np.array([[math.cos(yaw),0,-math.sin(yaw)],[0,1,0],[math.sin(yaw),0,math.cos(yaw)]])
        eye=(np.array(cam['eye'])-anchor)@basis.T;focus=(np.array(cam['focus'])-anchor)@basis.T
        forward=focus-eye;forward/=np.linalg.norm(forward);right=np.cross(forward,[0,1,0]);right/=np.linalg.norm(right);up=np.cross(right,forward)
        hf=math.tan(math.radians(cam['fov']/2));wf=hf*960/540
        v,f,n=flatten(x['workfront']); w=bvh(v,f)
        ov,of,_=flatten(x['original_without_frontage']);old=bvh(ov,of)
        nv,nf,_=flatten(x['original_with_frontage']);new=bvh(nv,nf)
        rr,rf,_=flatten(x['frontage']);front=bvh(rr,rf)
        totals=collections.defaultdict(lambda:collections.Counter())
        for i,tri in enumerate(f):
            vs=v[tri];c=vs.mean(axis=0);ray=c-eye;length=np.linalg.norm(ray);depth=np.dot(ray,forward)
            if depth<=0 or abs(np.dot(ray,right)/depth)>wf or abs(np.dot(ray,up)/depth)>hf:continue
            normal=np.cross(vs[1]-vs[0],vs[2]-vs[0])/2
            weight=abs(np.dot(normal,ray/length))/(length*length)
            if weight<1e-10:continue
            if occluded(w,eye,c):continue
            old_vis=not occluded(old,eye,c)
            new_vis=not occluded(new,eye,c)
            t=totals[n[i]]
            t['samples']+=1;t['projected_weight']+=weight
            if old_vis:t['without_r3_visible']+=1;t['without_r3_weight']+=weight
            if new_vis:t['with_r3_visible']+=1;t['with_r3_weight']+=weight
            if old_vis and not new_vis and occluded(front,eye,c):t['r3_blocked']+=1;t['r3_blocked_weight']+=weight
            if new_vis and not old_vis:t['r3_unblocked']+=1;t['r3_unblocked_weight']+=weight
        rec={'role':role,'camera':cam['name'],'lod':'far' if far else 'near','distance_m':float(dist),'surfaces':dict(totals)}
        all_=collections.Counter()
        for v in totals.values():all_.update(v)
        rec['totals']=dict(all_)
        rec['visibility_loss_fraction_of_old_projected_weight']=all_['r3_blocked_weight']/all_['without_r3_weight'] if all_['without_r3_weight'] else None
        results.append(rec)
out.write_text(json.dumps({'status':'Offline native imported triangle centroid rays; approximate projected area weights; actual stream LOD initial state; not real rasterization or GPU visibility','records':results},indent=2)+'\n')
for r in results:
    if r['camera'].startswith('diagnostic') or r['camera'] in ('shared_route_approach','authored_crossroads'):
        print(r['role'],r['camera'],r['lod'],r['totals'],r['visibility_loss_fraction_of_old_projected_weight'])
