"""Create source authoring masks from exact connected envelope, never a gameplay capture.
No dependencies on GPU, native runtime mutation or a new packed game build."""
import collections,hashlib,json,math
from pathlib import Path
from PIL import Image
import numpy as np
HERE=Path(__file__).resolve().parent
ROOT=HERE.parent
c=json.loads((HERE/'out/connected-envelope.json').read_text())
s=json.loads((ROOT/'recovery68/out/scatter.json').read_text())
p=c['geometry'];rows=p['mask_rows_z_increasing'];assert len(rows)==65 and all(len(r[0])==len(r[1])==141 for r in rows)
road=np.array(p['road_trace_segs'])
ra=np.array(road[:,0]);rd=road[:,1]-ra
def signed(x,z,rect):return min(x-rect[0],rect[2]-x,z-rect[1],rect[3]-z)
def region_weights(x,z):
    q=np.array([x,z])
    a=np.clip(np.sum((q-ra)*rd,axis=1)/np.maximum(np.sum(rd*rd,axis=1),1e-14),0.,1.)
    d=np.min(np.linalg.norm(q-ra-rd*a[:,None],axis=1))
    sides=np.array([signed(x,z,p['arrival_rect']),p['road_radius_m']-d,signed(x,z,p['town_field_rect'])])
    w=np.clip(sides/8.,0.,1.)
    return w
if __name__=='__main__':
    family=Image.new('RGBA',(141,65))
    protect=Image.new('RGBA',(141,65))
    for iz,(codes,weights) in enumerate(rows):
        for ix,(code,w) in enumerate(zip(codes,weights)):
            x,z=-32+ix*2,-32+iz*2
            if code=='0':
                family.putpixel((ix,iz),(0,0,0,0));protect.putpixel((ix,iz),(0,0,0,0));continue
            f=region_weights(x,z)
            assert f.max()>0
            # Quantize to 8-bit editable linear data; RGB components sum to
            # alpha exactly so interpolation retains this equality.
            total=round(min(1.,f.max())*255)
            if total==0:total=1
            rgb=np.floor(f/f.sum()*total).astype(int)
            # Put remaining 0-2 units in strongest family.
            rgb[f.argmax()]+=total-int(rgb.sum())
            family.putpixel((ix,iz),tuple(rgb.tolist())+(total,))
            protect.putpixel((ix,iz),(255 if code=='P' else 0,255 if code=='F' else 0,255 if code!='0' else 0,255))
    # Verify roundtrip PNG bytes and exact pixel meanings; no gamma profile.
    fam_path=HERE/'out/terrain_family_mask.png'
    pro_path=HERE/'out/terrain_protected_mask.png'
    family.save(fam_path,optimize=False)
    protect.save(pro_path,optimize=False)
    fm=Image.open(fam_path).convert('RGBA')
    pr=Image.open(pro_path).convert('RGBA')
    assert list(fm.getdata())==list(family.getdata()) and list(pr.getdata())==list(protect.getdata())
    n=collections.Counter();feather_shared=0
    for iz,(codes,weights) in enumerate(rows):
        for ix,code in enumerate(codes):
            f=fm.getpixel((ix,iz));q=pr.getpixel((ix,iz))
            assert f[0]+f[1]+f[2]==f[3]
            if code=='0':assert f==q==(0,0,0,0)
            else:
                assert f[3]>0 and q[2:]==(255,255)
                assert q[0]==(255 if code=='P' else 0) and q[1]==(255 if code=='F' else 0)
                if sum(v>0 for v in f[:3])>1:feather_shared+=1
            n[code]+=1
    # Material-only scatter edit scope: exact original per-instance color
    # array slots, no new instance or geometry, no donor; preserve any slot
    # with AABB outside active mask or touching semantic/quest protected
    # regions. All stock target assets unaffected. Group scope separate from
    # source-selected geometry candidate, which is NOT assigned.
    foliage=[]
    for k,b in enumerate(s['batches']):
        lo,hi=np.array(s['counts'][k]['bounds'])
        eligible=[]
        for slot in b:
            tf=np.array(slot['transform'])
            xyz=tf[3]
            ix,iz=round((xyz[0]+32)/2),round((xyz[2]+32)/2)
            if not (0<=ix<141 and 0<=iz<65):continue
            # Preserve route/field silhouettes and haze against readable
            # NPCs/gatherable objects. Palette work restricted to active A/R/T.
            if rows[iz][0][ix] not in 'ART':continue
            corners=np.array([[x,y,z] for x in [lo[0],hi[0]] for y in [lo[1],hi[1]] for z in [lo[2],hi[2]]])@tf[:3]+xyz
            clo,chi=corners.min(0),corners.max(0)
            keep=True
            for x in range(math.floor((clo[0]+32)/2),math.ceil((chi[0]+32)/2)+1):
                for z in range(math.floor((clo[2]+32)/2),math.ceil((chi[2]+32)/2)+1):
                    if not(0<=x<141 and 0<=z<65) or rows[z][0][x] not in 'ART':keep=False
            if not keep:continue
            if k==0 and slot['id'] in c['foliage']['unchanged_reserved_trunks']:continue
            eligible.append(slot['id'])
        foliage.append({'batch':k,'original_count':len(b),'color_only_slots':eligible})
    # Reject color mismatch for a protected original tree as a whole: if a
    # trunk/crown set was in the earlier R12 protected exemplar list, preserve
    # all its parts, and never selectively recolor a mismatched partial group.
    can=np.array([x['transform'][3] for x in s['batches'][1] ])
    tset=set(foliage[0]['color_only_slots']);cset=set(foliage[1]['color_only_slots'])
    matched=set();reserve=set(c['foliage']['unchanged_reserved_trunks'])
    for tr in s['batches'][0]:
        tf=np.array(tr['transform']);h=np.linalg.norm(tf[1]);big=abs(np.linalg.norm(tf[0])/h-.43/5.8)<1e-5
        scale=h/(5.8 if big else 4.6);root=tf[3]-np.array([0,2.6 if big else 2,0])*scale
        ids=[];gaps=[]
        for j in range(3):
            pos=root+np.array([math.cos(j*2),4.4+j*(1.22 if big else .72),math.sin(j*2)])*scale
            d=np.linalg.norm(can-pos,axis=1);idx=int(d.argmin());ids.append(idx);gaps.append(float(d[idx]))
        exact=max(gaps)<.002 and len(set(ids))==3
        if exact and tr['id'] not in reserve and tr['id'] in tset and set(ids)<=cset:matched.add(tr['id'])
    # Only allow complete groups plus separate grass/crystal original slots.
    cids=set()
    for idx in matched:
        tf=np.array(s['batches'][0][idx]['transform']);h=np.linalg.norm(tf[1]);big=abs(np.linalg.norm(tf[0])/h-.43/5.8)<1e-5
        scale=h/(5.8 if big else 4.6);root=tf[3]-np.array([0,2.6 if big else 2,0])*scale
        for j in range(3):
            pos=root+np.array([math.cos(j*2),4.4+j*(1.22 if big else .72),math.sin(j*2)])*scale
            cids.add(int(np.argmin(np.linalg.norm(can-pos,axis=1))))
    foliage[0]['color_only_slots']=sorted(matched)
    foliage[1]['color_only_slots']=sorted(cids)
    report={'scope':'surface/material authoring utility only; existing native vertex grid; no geometry changed or asset mounted',
        'connected_contract_sha256':hashlib.sha256((HERE/'out/connected-envelope.json').read_bytes()).hexdigest(),
        'mapping':{'world_xz_origin_m':[-32,-32],'spacing_m':2,'width':141,'height':65,'row_order':'increasing world Z, not flipped','texel_center_uv':'((world_xz - vec2(-32,-32))/2.0 + vec2(0.5))/vec2(141.0,65.0)','family_rgba':'linear R arrival / G road / B Tidewatch field-settlement, A total coverage (RGB sum = A); inclusive vertex domain; outside vertex-domain rectangle or nearest B guard=0, wet y<=-0.235, and all-zero support remain stock. No sRGB or lossy compression, clamp UV, no mip bleed. Positive nearest-vertex cells define the exact continuous edit volume; linear family mask is clipped by categorical guard.','protected_rgba':'R exact protected route/path source P; G protected contact/field F; B/A active vertex flags; sample nearest for categorical guard; additionally remap using exact continuous authority path/anchors and water threshold. No opacity, geometry or collision changes.'},
        'masks':{f.name:{'bytes':f.stat().st_size,'sha256':hashlib.sha256(f.read_bytes()).hexdigest()} for f in [fam_path,pro_path]},
        'connected_grid_counts':dict(n),'mixed_family_vertex_count':feather_shared,'native_scatter_sha256':c['inputs']['r12_native_scatter_sha256'],'foliage_color_only':foliage,
        'hold':'No foliage geometry assignment. Four screened boxes not worth another tiny iteration; all stock geometry remains, no separate canopy variant, no alteration of existing camera-dependent leaf shrink, alpha/silhouette/cast shadow or instance IDs. Color-only existing complete groups and nonprotected grass/crystal slots direct exact scope; apply color replacement via exact source setter only and preserve unaffected slot bytes, no new draw.'}
    (HERE/'out/authoring-masks.json').write_text(json.dumps(report,separators=(',',':'))+'\n')
    print(json.dumps({k:v for k,v in report.items() if k not in ['foliage_color_only','mapping','hold']},indent=2))
    print('color-only slots per batch:',[len(a['color_only_slots']) for a in foliage])
