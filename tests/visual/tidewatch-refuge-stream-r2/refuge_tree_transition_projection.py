"""CPU-only silhouette continuity diagnostic for exact native mesh arrays.
Projection 960x540-equivalent, 64deg vertical FOV, crop 256x256;
same view/zero wind. No native graphics, shadow, mip selection, frustum,
world occlusion or frame-time claim. Base alpha and box-mip4 estimate.
"""
import json,struct,io,math,sys
from pathlib import Path
from PIL import Image,ImageDraw
import numpy as np
mesh,ctx,glb,out=map(Path,sys.argv[1:])
data=json.loads(mesh.read_text()); placements=json.loads(ctx.read_text())['placement']
b=glb.read_bytes(); n=struct.unpack_from('<I',b,12)[0]; g=json.loads(b[20:20+n]); bin_off=20+n+8
m=next(x for x in g['materials'] if x.get('alphaMode')=='MASK')
tex=g['textures'][m['pbrMetallicRoughness']['baseColorTexture']['index']]
v=g['bufferViews'][g['images'][tex['source']]['bufferView']]
atlas=Image.open(io.BytesIO(b[bin_off+v.get('byteOffset',0):bin_off+v.get('byteOffset',0)+v['byteLength']])).convert('RGBA').getchannel('A')
alpha0=np.asarray(atlas)/255
alpha4=np.asarray(atlas.resize((atlas.width//16,atlas.height//16),Image.Resampling.BOX))/255
def prepare(arr):
    return [(np.array(x['vertices']),np.array(x['indices']).reshape(-1,3),np.array(x['uv'])) for x in arr]
old=[prepare(x) for x in data['legacy']]
cand={k:prepare(x) for k,x in data['candidate'].items()}
N=256; f=270/math.tan(math.radians(64)/2)
def proj(v,eye,target):
    forward=target-eye;forward/=np.linalg.norm(forward)
    right=np.cross(forward,[0,1,0]);right/=np.linalg.norm(right)
    up=np.cross(right,forward);p=v-eye
    d=p@forward
    return np.column_stack((N/2+f*(p@right)/d,N/2-f*(p@up)/d)),d
def opaque(mask,verts,faces):
    im=Image.fromarray(mask);dr=ImageDraw.Draw(im)
    for tri in faces:dr.polygon([tuple(verts[i]) for i in tri],fill=1)
    return np.array(im)
def sample(alpha,u,v):
    # native texture is top-left UV; repeat sampler. Test approximate linear alpha.
    h,w=alpha.shape;x=(u%1)*w-.5;y=(v%1)*h-.5
    ix=np.floor(x).astype(int);iy=np.floor(y).astype(int);fx=x-ix;fy=y-iy
    return (1-fx)*(1-fy)*alpha[iy%h,ix%w]+fx*(1-fy)*alpha[iy%h,(ix+1)%w]+(1-fx)*fy*alpha[(iy+1)%h,ix%w]+fx*fy*alpha[(iy+1)%h,(ix+1)%w]
def cutout(masks,xy,d,faces,uv):
    # CPU per-pixel perspective-correct UV; no antialiasing, no scene depth.
    for tri in faces:
        q=xy[tri]; lo=np.maximum(0,np.floor(q.min(axis=0)).astype(int));hi=np.minimum(N-1,np.ceil(q.max(axis=0)).astype(int))
        if np.any(hi<lo):continue
        x,y=np.meshgrid(np.arange(lo[0],hi[0]+1)+.5,np.arange(lo[1],hi[1]+1)+.5)
        a,b,c=q;den=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
        if abs(den)<1e-9:continue
        s=((b[1]-c[1])*(x-c[0])+(c[0]-b[0])*(y-c[1]))/den
        t=((c[1]-a[1])*(x-c[0])+(a[0]-c[0])*(y-c[1]))/den
        z=1-s-t; inside=(s>=0)&(t>=0)&(z>=0)
        if not np.any(inside):continue
        # Only base alpha / mip4 bracket, not claiming selected hardware mip.
        w=np.stack([s,t,z],axis=-1)/d[tri]
        w/=w.sum(axis=-1,keepdims=True)
        coords=w@uv[tri];xv=coords[:,:,0];yv=coords[:,:,1]
        for i,alpha in enumerate([alpha0,alpha4]):
            masks[i][lo[1]:hi[1]+1,lo[0]:hi[0]+1]|=(inside&(sample(alpha,xv,yv)>=.45)).astype(np.uint8)
records=[]
for row in placements:
    root=np.array(row['root']);scale=np.array(row['scale_xyz']);a=row['angle'];basis=np.array([[math.cos(a),0,-math.sin(a)],[0,1,0],[math.sin(a),0,math.cos(a)]])
    # Godot Basis columns as rows, using same multiplication as native source transform.
    old_geom=[]
    for r in row['old_exact_rows']:
        for v,ix,uv in old[r['kind']]:old_geom.append((v@np.array(r['basis'])+np.array(r['p']),ix,uv))
    new_geom=[((v*scale)@basis+root,ix,uv) for v,ix,uv in cand[row['variant']]]
    for dist in [60,68]:
        for yaw in range(8):
            a=2*math.pi*yaw/8;eye=root+np.array([dist*math.cos(a),3.6,dist*math.sin(a)]);focus=root+np.array([0,3.6,0])
            old_mask=np.zeros((N,N),np.uint8)
            for v,ix,uv in old_geom:
                q,d=proj(v,eye,focus);old_mask=opaque(old_mask,q,ix)
            v,ix,uv=new_geom[0];q,d=proj(v,eye,focus)
            bark=opaque(np.zeros_like(old_mask),q,ix)
            masks=[bark.copy(),bark.copy()]
            v,ix,uv=new_geom[1];q,d=proj(v,eye,focus)
            cutout(masks,q,d,ix,uv)
            rec={'group':row['old_rows'][0],'distance_m':dist,'yaw_deg':yaw*45,'legacy_pixels':int(old_mask.sum())}
            for label,new_mask in zip(['base_alpha','box_mip4'],masks):
                union=np.count_nonzero(old_mask|new_mask);overlap=np.count_nonzero(old_mask&new_mask);diff=np.count_nonzero(old_mask^new_mask)
                rec[label]={'pixels':int(new_mask.sum()),'intersection_over_union':overlap/union,'changed_fraction_of_union':diff/union,'changed_pixels':int(diff)}
            records.append(rec)
def summary(records,label):
    vals=np.array([r[label]['changed_fraction_of_union'] for r in records]); pix=np.array([r[label]['changed_pixels'] for r in records])
    return {'views':len(vals),'changed_fraction_min_median_max':[float(vals.min()),float(np.median(vals)),float(vals.max())],'changed_pixels_min_median_max':[int(pix.min()),float(np.median(pix)),int(pix.max())],'views_over_half_changed':int((vals>.5).sum())}
# Alpha coverage of atlas in four equal tiles across approximate box mip levels.
mips={}
for level in [0,1,2,3,4,5,6,7,8,9,10]:
    size=max(1,atlas.width>>level)
    a=np.asarray(atlas.resize((size,size),Image.Resampling.BOX))/255
    mips[str(level)]={'size':size,'coverage_above_cutoff':float((a>=.45).mean())}
report={'status':'Offline CPU exact triangle silhouette projection; alpha base/box-mip4 approximate; no runtime render or performance proof',
 'summary':{str(d):{label:summary([r for r in records if r['distance_m']==d],label) for label in ['base_alpha','box_mip4']} for d in [60,68]},'atlas_alpha_mips':mips,'records':records}
out.write_text(json.dumps(report,indent=2,default=lambda n:n.item())+'\n')
print(json.dumps(report['summary'],indent=2));print(mips)
