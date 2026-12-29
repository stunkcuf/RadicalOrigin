extends SceneTree
const G=preload("res://game.gd")
const T=preload("res://trial_runtime.gd")
const W=preload("res://realm_world.gd")
const S=W.Sim
const Store=preload("res://realm_store.gd")
const Journey=preload("res://realm_journey.gd")
const Protocol=preload("res://trial_protocol.gd")
const Combat=preload("res://enemy_combat.gd")
const Story=S.Story
const PATH="user://r54-first-npc-v17.json"
class FixtureGame extends G:
 func _ready():
  rng.seed=1001;volume=0.;ui=CanvasLayer.new();add_child(ui)
 func _process(_dt):pass
class FixtureRuntime extends T:
 func _ready():set_process(false)
 func local_id()->int:return 1
var world=W.new()
var ledger=Store.new()
var hashes={}
var g:G
var t:T
var last_pressed=0
var rows=[]
var events=[]
var txs=[]
var fails=[]
var notices=[]
var clearance={}
var previous={}
var latest={}
var out=OS.get_environment("QA_SHOTS")
var last_stage=""
var fight_id=-1
var dodges=0
var avoided=0
var duel_seq=-1
var last_attack=0
var first_guard_tick=-1
var state_prev={}
var traveled=0.
func _initialize():call_deferred("run")
func need(ok:bool,msg:String):
 if not ok:fails.append(msg);printerr("FAIL ",msg)
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func r(p:Rect2)->Array:return [p.position.x,p.position.y,p.size.x,p.size.y]
func player()->Dictionary:return world.players[1]
func evt(kind:String,x):
 var row={"tick":world.tick,"kind":kind,"data":x};events.append(row);print("EVENT ",JSON.stringify(row))
func tx(id:int,op:String)->Dictionary:
 if not hashes.has(id):return {}
 var x=ledger.transact(hashes[id],op)
 txs.append({"tick":world.tick,"id":id,"op":op,"ok":not x.is_empty()})
 return x
func receive(data:Dictionary):
 # Authoritative snapshots decoded using the exact wire protocol. Only
 # fixture transport changes: client receipt branch with no RPC/network.
 t.hosting=false;t.receive_local(data.duplicate(true));t.hosting=true
func sync():
 var f=world.snapshot_for(1)
 f.story=player().story.duplicate()
 var d=Protocol.decode(Protocol.encode(f,true),true,true)
 need(not d.is_empty(),"actual wire decode")
 if d.is_empty():return
 for k in ["story","chart","broad","provinces","towns","camp_hearths"]:d[k]=f[k]
 # The actual survey page is separately supplied by the authority; use its
 # exact personal values, not a synthetic discovered map.
 t.my_map={"chart":f.chart,"broad":f.broad,"provinces":f.provinces,"towns":f.towns,"camp_hearths":f.camp_hearths}
 previous=latest
 latest=d.duplicate(true)
 receive(d)
 t.supplies=player().supplies.duplicate()
func key(code:int,pressed:bool,echo:=false):
 var e=InputEventKey.new();e.physical_keycode=code;e.keycode=code;e.pressed=pressed;e.echo=echo
 if code in [KEY_W,KEY_S,KEY_A,KEY_D]:Input.parse_input_event(e);Input.flush_buffered_events()
 else:t.input_event(e)
func tap(code:int):key(code,true);key(code,false)
func walking(code:int):
 if code!=last_pressed:
  if last_pressed:key(last_pressed,false)
  if code:key(code,true)
  last_pressed=code
func stop():walking(0);t.send_move(Vector2.ZERO)
func go(dest:Vector3):
 var dir:Vector3=dest-player().p
 if dir.length()<.01:stop();return
 t.yaw=atan2(-dir.x,-dir.z);walking(KEY_W);t.send_move(t.player_move())
func tick(draw:=false):
 var pos:Vector3=player().p
 world.step();sync()
 traveled+=pos.distance_to(player().p)
 g.clock+=.05
 if draw or world.tick%4==0:t.render(.05 if draw else .2)
 if world.tick%20==0:
  var q=t.route()
  rows.append({"tick":world.tick,"p":v(player().p),"hp":player().hp,"action_id":player().action_id,"commissions":player().commissions,"ore":player().ore,"seal":player().seal,"story":player().story[0],"task":q.get("onboard",{}).get("task",""),"prompt":t.prompt(),"notice":t.gear_notice,"route":v(q.p) if q.get("p") is Vector3 else []})
func drawhud():
 t.hud.queue_redraw();await process_frame;await process_frame
 return {"size":[t.hud.size.x,t.hud.size.y],"contact":t.hud.story_contact_drawn.duplicate(true),"rect":r(t.hud.story_contact_drawn_rect),"prompt":t.prompt(),"note":t.hud.contextual_action_note(t.prompt(),t.frame.players[1],true),"task":t.route().get("onboard",{}).duplicate(true),"notice":t.gear_notice,"notice_age":t.gear_notice_age}
func click(pos:Vector2,double:=false):
 var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=pos;e.double_click=double
 t.input_event(e)
func inspect_contact(op:String):
 var p=player()
 var old_action=int(p.action_id)
 var old_seq=t.action_seq
 var prev_state=[p.commission_active,p.ore,p.seal,p.commissions,p.aether,p.max_hp,p.supplies.duplicate()]
 var old=await drawhud()
 need(old.contact.get("op","")==op,"painted contact "+op)
 var rect=t.hud.story_contact_drawn_rect
 need(rect.has_area() and Rect2(Vector2.ZERO,t.hud.size).encloses(rect),"button fits "+op)
 var hud_state=[t.action_seq,t.target_id,t.click_walk.active()]
 click(rect.get_center(),true)
 need(hud_state==[t.action_seq,t.target_id,t.click_walk.active()],"double-click ignored "+op)
 tap(KEY_E)
 key(KEY_E,true,true);key(KEY_E,false)
 need(t.action_seq==old_seq+1 and not t.journal_open,"contextual E sends exactly one "+op)
 # No authority change until actual tick; duplicate fresh E on same frame
 # must not resend and no old contact click can become the new task.
 tap(KEY_E)
 need(t.action_seq==old_seq+1,"same pending E suppressed "+op)
 # Process actual command and client receipt before render overwrites.
 world.step();sync()
 var after=player()
 var receipt={"action_id":after.action_id,"action":after.action,"fx":v(after.fx),"pos":v(after.p),"state":[after.commission_active,after.ore,after.seal,after.commissions,after.aether,after.max_hp,after.supplies.duplicate()]}
 var n0=t.gear_notice
 var age0=t.gear_notice_age
 var action_receipt=latest.players[1].duplicate()
 need(int(after.action_id)==old_action+1 and after.action==5,"actual accepted unique receipt "+op)
 need(int(action_receipt.action_id)==int(after.action_id) and action_receipt.fx.distance_to(after.fx)<.001,"wire receipt parity "+op)
 # Replayed older and same tick snapshots must not revive notice or mutate frame.
 receive(previous);receive(latest)
 need(t.frame.tick==latest.tick and t.gear_notice==n0 and t.gear_notice_age==age0,"replay rejected "+op)
 click(rect.get_center())
 need(t.action_seq==old_seq+1 and not t.click_walk.active(),"stale painted contact consumed "+op)
 g.clock+=.05;t.render(.05)
 var n1=t.gear_notice
 var after_draw=await drawhud()
 if OS.get_environment("R54_CANDIDATE")=="1":
  if op in ["accept","harvest","craft"]:need(n1==n0,"receipt survives render "+op)
  if op=="deliver":
   need(n1=="Seal saved • Ward +6 HP • Wayfarer Knot earned","both actual first delivery rewards visible")
   var after_age=t.gear_notice_age
   receive(previous);receive(latest)
   need(t.gear_notice==n1 and t.gear_notice_age==after_age,"rendered reward not refreshed by replay")
   need(t.apprentice_notice_receipt.is_empty(),"one-render marker consumed")
 notices.append({"op":op,"before":prev_state,"after":receipt,"before_draw":old,"receipt_notice":n0,"rendered_notice":n1,"after_draw":after_draw,"tx_count":txs.size()})
 evt("interaction "+op,{"before":prev_state,"after":receipt,"notice":n0,"rendered_notice":n1,"next":after_draw.task,"before_prompt":old.prompt,"after_prompt":after_draw.prompt})
 for i in range(8):stop();tick()
func journal():
 stop()
 var prior=[t.action_seq,txs.size(),player().action_id]
 tap(KEY_J)
 need(t.journal_open and t.adventure_log_page and not t.memory_page and not t.story_page,"J exclusively Journal")
 tap(KEY_E)
 need(prior==[t.action_seq,txs.size(),player().action_id],"E guarded in Journal")
 tap(KEY_J)
 need(not t.journal_open and prior==[t.action_seq,txs.size(),player().action_id],"J closes without authority action")
 evt("Journal toggle",{"route":t.current_route(),"story":player().story[0],"actions":t.action_seq})
func bounds(n:Node3D)->Dictionary:
 var aabb=AABB()
 var count=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  if not m.visible or not m.is_visible_in_tree() or m.mesh==null:continue
  var b: AABB=m.global_transform*m.get_aabb()
  aabb=b if count==0 else aabb.merge(b);count+=1
 return {"min":v(aabb.position),"max":v(aabb.end),"meshes":count}
func encounter():
 var e:Dictionary={}
 for a in world.zones[0].foes.values():
  if a.get("chapter",-1)==0 and a.get("site",-1)==0:e=a;break
 return e
func fight():
 var p=player()
 var e=encounter()
 if e.is_empty():return
 if fight_id<0:fight_id=e.id;evt("first actual guardian",{"id":e.id,"name":Story.Lore.REGIONS[0].enemy,"p":v(e.p),"hp":e.hp})
 var d:Vector3=e.p-p.p
 t.yaw=atan2(-d.x,-d.z)
 if t.target_id!=e.id and d.length()<7 and t.foe_art.has(e.id):
  var a:Node3D=t.foe_art[e.id]
  var picked=t.click_target(g.cam.unproject_position(a.global_position+Vector3.UP*1.4))
  if picked==e.id:evt("target selected",picked)
 var cast:Dictionary=e.get("cast",{})
 if not cast.is_empty() and e.wind<=.45 and Combat.contains(cast,p.p) and p.dodge<=0. and e.sequence!=duel_seq:
  walking(KEY_S);tap(KEY_SHIFT);walking(0);t.send_move(Vector2.ZERO);duel_seq=e.sequence;return
 if not cast.is_empty():
  if Combat.contains(cast,p.p) and e.wind<.45:walking(KEY_S);t.send_move(t.player_move());return
  stop()
 elif d.length()>2.25:go(e.p)
 else:stop()
 if t.target_id==e.id and d.length()<3.8 and world.tick>=last_attack:
  var code=KEY_2 if p.power<=0. else KEY_1 if p.basic<=0. else 0
  if code:tap(code);last_attack=world.tick+3
func run():
 if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("recovery54"):quit(3);return
 need(Store.atomic_json(PATH,{"version":17,"profiles":{}}) and ledger.open(PATH),"fresh isolated v17")
 var h=ledger.create("R08 QA",0,0)
 hashes[1]=h.hash
 need(world.add_player(1,"R08 QA",0,0),"fresh hero admitted")
 need(world.personal[1].open("user://r54-survey.json"),"isolated survey")
 world.apply_profile(player(),h.profile);player().regional_quests=true;world.realm_transact=tx
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.hud.size=Vector2(1024,576)
 tick(true)
 evt("actual arrival",{"p":v(player().p),"goal":t.route().get("onboard",{}),"build":t.realm_build})
 need(player().p.distance_to(S.arrival_position(0))<.001,"real arrival no teleport")
 var steward:Node3D=t.outpost_art.steward
 clearance={"steward":v(steward.global_position),"rest_bounds":bounds(steward),"label":v(t.outpost_art.steward_label.global_position),"reach":S.USE_REACH}
 evt("Ilyra native contract",clearance)
 journal()
 var traveled_first=0.
 var stage_t=0
 while world.tick<6000 and player().hp>0 and first_guard_tick<0:
  var p=player()
  var route=t.route()
  var task:String=route.get("onboard",{}).get("task","")
  if task!=last_stage:
   last_stage=task;stage_t=world.tick
   evt("objective",{"task":task,"goal":v(route.p) if route.get("p") is Vector3 else [],"progress":route.get("onboard",{}).get("progress",""),"p":v(p.p),"note":t.prompt()})
  if not route.get("p") is Vector3:
   stop();tick();continue
  var contact=t.story_contact(t.prompt())
  if p.commissions==0 and contact.get("op","") in ["accept","harvest","craft","deliver"]:
   stop()
   var op:String=contact.op
   await inspect_contact(op)
   if op=="deliver":
    need(player().commissions==1 and player().aether==1 and player().max_hp==156 and player().supplies[2]==1,"one exact first reward")
    var cold=Store.new();need(cold.open(PATH) and cold.profiles==ledger.profiles,"cold commission reward persists")
    journal()
   continue
  # Demonstrate route prompt suppression when not at a local contact;
  # actual readiness remains in the objective card.
  if t.prompt().begins_with("Follow the gold arrow • "):
   var note=t.hud.contextual_action_note(t.prompt(),t.frame.players[1],true)
   need(note!=t.prompt(),"duplicate far route instruction suppressed")
  if route.get("hostile",false) and int(p.story[0])&Story.TALK:
   var enemy=encounter()
   if enemy.is_empty():
    go(route.p);tick(true);continue
   if p.p.distance_to(enemy.p)>15:
    go(route.p);tick();continue
   var old=enemy.duplicate(true)
   var action=int(p.action_id)
   var hp=float(p.hp)
   fight();tick(true)
   var new=encounter()
   if int(p.action_id)!=action and p.action==4:dodges+=1
   if not old.cast.is_empty() and not new.is_empty() and new.cast.is_empty() and p.hp==hp and not Combat.contains(old.cast,p.p):avoided+=1;evt("real dodge avoided cast",{"seq":old.sequence,"hp":p.hp})
   if (p.story[0]&8)!=0:first_guard_tick=world.tick;evt("first guardian earned",{"tick":world.tick,"story":p.story[0],"hp":p.hp,"target":t.target_id})
   continue
  var dest:Vector3=route.p
  if p.p.distance_to(dest)>(1.0 if route.get("detour",false) else 2.0):
   go(dest);tick()
  else:
   stop()
   if not route.get("detour",false) and not route.get("trail",false) and p.hub_cd<=0.:
    var seq=t.action_seq
    tap(KEY_E);tick(true)
    if t.action_seq!=seq:evt("story E",{"prompt":t.prompt(),"story":p.story[0],"route":task,"p":v(p.p)})
    if t.journal_open:tap(KEY_J)
   else:tick()
  if world.tick-stage_t>2200:evt("stalled stage",{"task":task,"p":v(p.p),"goal":v(dest),"note":t.prompt()});break
 stop()
 for i in range(10):tick(true)
 var cold=Store.new();need(cold.open(PATH) and cold.profiles==ledger.profiles,"cold v17 final")
 var ops=txs.filter(func(x):return x.ok).map(func(x):return x.op)
 need(ops.count("accept")==1 and ops.count("harvest")==3 and ops.count("craft")==1 and ops.count("deliver")==1,"one commission chain")
 need(ops.count("story_0_8")==1 and first_guard_tick>0 and player().hp>0,"real guardian credit exactly once")
 need(dodges>0 and avoided>0,"actual accepted defensive receipt")
 need(t.target_id==0,"dead target clears")
 var f=FileAccess.open(out+"/report.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"scope":"isolated exact cumulative source and protocol, no hardware/footage", "events":events,"rows":rows,"tx":txs,"notices":notices,"clearance":clearance,"travel_m":traveled,"ticks":world.tick,"first_guard_tick":first_guard_tick,"dodges":dodges,"avoided":avoided,"final":v(player().p),"hp":player().hp,"fails":fails}, "  "));f.close()
 print("R54 JOURNEY ",world.tick," m ",traveled," guard ",first_guard_tick," dodges ",dodges," avoid ",avoided," failures ",fails)
 t.running=false;quit(0 if fails.is_empty() else 6)
