#!/usr/bin/env python3
import gzip,json,sys,subprocess,pathlib
src,plan,exe,out=map(pathlib.Path,sys.argv[1:5])
d=json.load(gzip.open(src));r=json.load(open(plan))
g={(int(p['p'][0]),int(p['p'][2])):p['p'][1] for p in d['ground']}
xs=sorted(set(i for i,j in g));zs=sorted(set(j for i,j in g))
assert len(g)==len(xs)*len(zs) and all(b-a==2 for t in (xs,zs) for a,b in zip(t,t[1:]))
rows=[f'{len(xs)} {len(zs)} {xs[0]} {zs[0]}',' '.join(str(g[x,z]) for x in xs for z in zs),str(len(d['cameras']))]
for c in d['cameras']:rows.append(' '.join(map(str,[c['name'],*c['eye'],*c['focus'],c['fov'],c['far']])))
rows.append(str(len(r['shortlist'])))
for c in r['shortlist']:rows.append(' '.join(map(str,[*c['center'],c['radius_x'],c['radius_z'],c['height']])))
p=subprocess.run([str(exe.resolve())],input='\n'.join(rows),text=True,stdout=subprocess.PIPE,check=True)
res=json.loads(p.stdout)
out.write_text(json.dumps({'status':'Terrain-only sampled screen rays, not graphics, silhouette and scene occlusion unavailable outside sample','resolution':[640,360],'step_m':.125,'hits':res},indent=2))
for e in res:
 print(e['center'],e['radii'],e['height'])
 for v in e['views']:
  if v['profile_visible_1cm']:print(v['camera'],round(100*v['profile_visible_10cm']/v['pixels'],3),'% surface coverage','nearer',v['nearer_25cm'],'new local',v['new_local_terrain_hit'])
