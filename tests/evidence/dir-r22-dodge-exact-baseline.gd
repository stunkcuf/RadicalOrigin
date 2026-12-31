extends SceneTree
func _initialize():call_deferred("run")
func run():
 if OS.get_cmdline_user_args()!=PackedStringArray(["--isolated-local-qa"]) or not OS.get_environment("XDG_DATA_HOME").contains("/r97/"):quit(1);return
 var f=OS.get_environment("QA_PACK")
 if not ProjectSettings.load_resource_pack(f,true):quit(2);return
 var W=load("res://realm_world.gd");var build=load("res://release_info.gd").BUILD
 var cases={}
 for mode in ["single","repeated","travel","peer","combat","held_one_press","rejoin","travel_no_dodge","low_hp"]:
  var w=W.new();w.add_player(1,"SyntheticQA",0,0);w.add_player(2,"SyntheticPeer",0,0)
  var p=w.players[1];var q=w.players[2];var z=w.zones[0]
  p.p=Vector3(32,0,-35);q.p=Vector3(-32,0,-35)
  if mode=="low_hp":p.hp=1.
  var rows=[];var starts=[];var seq=0;var peer_seq=0;var prev=int(p.action_id);var ps=int(q.action_id);var peer_starts=[]
  var bad=[];var inv_ticks=0;var moved=0.;var max_step=0.;var blocked=0;var hp_min=float(p.hp);var last=p.p
  for i in range(180):
   if mode=="rejoin" and i==2:
    w.remove_player(1);w.add_player(1,"SyntheticQA",0,0);p=w.players[1];p.p=Vector3(32,0,-35);prev=int(p.action_id);seq=0;last=p.p
   if mode in ["travel","travel_no_dodge"]:w.movement(1,i+1,Vector2(0,-1))
   if mode!="travel_no_dodge" and (i==0 or mode in ["repeated","travel","combat","rejoin","low_hp"]):
    seq+=1;var ingress=w.action(1,seq,4)
    if not ingress:blocked+=1
    if i==0:bad.append(["duplicate",w.action(1,seq,4)]);bad.append(["unknown_peer",w.action(987,seq,4)])
   if mode=="peer":
    peer_seq+=1;w.action(2,peer_seq,4)
   w.step()
   if mode=="combat" and i%10==0:
    z.hit_player(p,1.);hp_min=minf(hp_min,p.hp)
   if p.invuln>0:inv_ticks+=1
   var delta=p.p.distance_to(last);moved+=delta;max_step=maxf(max_step,delta);last=p.p
   if int(p.action_id)!=prev:
    starts.append([i+1,p.action,p.dodge,p.invuln,delta,p.hp]);prev=int(p.action_id)
   if int(q.action_id)!=ps:peer_starts.append([i+1,q.action,q.dodge]);ps=int(q.action_id)
   rows.append([i+1,p.dodge,p.invuln,p.hp,p.action_id,p.queued.size(),delta])
  cases[mode]={"starts":starts,"peer_starts":peer_starts,"ingress_blocked":blocked,"bad":bad,"invuln_ticks":inv_ticks,"path_m":moved,"max_step_m":max_step,"hp_min":hp_min,"rows":rows}
 var r={"build":build,"native_pack_sha":FileAccess.get_sha256(f),"scope":"exact compiled isolated authoritative world, direct action/movement intent, 20Hz scripted; not physical human controls or WAN","cases":cases}
 var o=FileAccess.open(OS.get_environment("QA_OUT"),FileAccess.WRITE);o.store_string(JSON.stringify(r));o.close()
 print("DODGE ",build," ",JSON.stringify(cases.keys()));quit(0)
