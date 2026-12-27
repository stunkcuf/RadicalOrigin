"""Offline triangle overlap of exact Godot-imported R3 and proposed R2 workfront surfaces.
Run blender -b -t 2 --python script -- native-mesh-dump.json output.json.
No gameplay mount; triangle intersections are concrete co-composition defects, not authority.
"""
import argparse,json,sys,collections,itertools,math
from pathlib import Path
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
p,out=map(Path,sys.argv[sys.argv.index('--')+1:])
data=json.loads(p.read_text())
def flatten(surfaces):
    vs=[];fs=[];names=[]
    for s in surfaces:
        off=len(vs);vs.extend(s['vertices']); ix=s['indices']
        for i in range(0,len(ix),3):
            fs.append(tuple(off+q for q in ix[i:i+3]));names.append(s['material'])
    return np.array(vs),np.array(fs),names
def segment_tri(a,b,tri):
    # independent non-coplanar segment-triangle test; positive length not just face AABB.
    v0,v1,v2=tri; d=b-a; e1=v1-v0;e2=v2-v0;p=np.cross(d,e2);det=np.dot(e1,p)
    if abs(det)<1e-10:return None
    f=1/det;t=a-v0;u=f*np.dot(t,p)
    if u<-1e-6 or u>1+1e-6:return None
    q=np.cross(t,e1);v=f*np.dot(d,q)
    if v<-1e-6 or u+v>1+1e-6:return None
    t0=f*np.dot(e2,q)
    if t0<-1e-6 or t0>1+1e-6:return None
    return a+t0*d
def points(ta,tb):
    pp=[]
    for a,b in [(ta,tb),(tb,ta)]:
        for i in range(3):
            hit=segment_tri(a[i],a[(i+1)%3],b)
            if hit is not None:pp.append(hit)
    return pp
report={}
for key,entry in data.items():
    va,fa,ma=flatten(entry['workfront']);vb,fb,mb=flatten(entry['frontage'])
    t1=BVHTree.FromPolygons(va.tolist(),fa.tolist(),all_triangles=True)
    t2=BVHTree.FromPolygons(vb.tolist(),fb.tolist(),all_triangles=True)
    pairs=t1.overlap(t2)
    verified=[];pts=[];mat=collections.Counter()
    for a,b in pairs:
        pp=points(va[fa[a]],vb[fb[b]])
        if pp:
            verified.append((a,b));pts.extend(pp);mat[(ma[a],mb[b])]+=1
    pp=np.array(pts)
    report[key]={'workfront_triangles':len(fa),'frontage_triangles':len(fb),'bvh_pairs':len(pairs),
      'independently_verified_intersecting_pairs':len(verified),
      'unique_workfront_triangles':len({a for a,b in verified}),'unique_frontage_triangles':len({b for a,b in verified}),
      'intersection_bounds_local_m':{'min':pp.min(axis=0).tolist(),'max':pp.max(axis=0).tolist()} if len(pp) else None,
      'materials':[{'workfront':a,'frontage':b,'pairs':n} for(a,b),n in mat.most_common()],
      'examples':[{'workfront_triangle':int(a),'frontage_triangle':int(b),'intersection_points':[v.tolist() for v in points(va[fa[a]],vb[fb[b]])]} for a,b in verified[:10]]}
out.write_text(json.dumps({'status':'Offline exact native imported local mesh triangles; no native graphics, no production mount; non-coplanar intersections independently confirmed','records':report},indent=2)+'\n')
for k,v in report.items():print(k,v['bvh_pairs'],v['independently_verified_intersecting_pairs'],v['unique_workfront_triangles'],v['materials'][:3],v['intersection_bounds_local_m'])
