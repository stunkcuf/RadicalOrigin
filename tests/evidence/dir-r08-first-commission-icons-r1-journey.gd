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
const Wayfinder=preload("res://realm_wayfinder.gd")
const PATH="user://r56-first-npc-v17.json"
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
var optional=OS.get_environment("R55_OPTIONAL")=="1"
var guidance_checks=[]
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
 # Exact authoritative reliable-view packets, only transport substituted.
 # This was missing from the earlier fixture and does not change production.
 var zone=world.zone_of(1)
 var zone_world=world.zones[zone]
 t.hosting=false
 t.receive_map(S.Gear.safety_packet(zone_world.relic_safe(player())))
 t.receive_map(S.Charms.packet(zone,zone_world.players,1))
 t.hosting=true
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
func hint_key(pressed:bool,echo:=false,ctrl:=false):
 var e=InputEventKey.new();e.keycode=KEY_T;e.physical_keycode=KEY_T;e.pressed=pressed;e.shift_pressed=true;e.echo=echo;e.ctrl_pressed=ctrl
 t.input_event(e)
func toggle_hint():hint_key(true);hint_key(false)
func world_guide_visible()->bool:return is_instance_valid(t.route_art) and t.route_art.visible
func guide_check(label:String):
 t.update_wayfinder()
 var q=t.route()
 var raw=t.raw_route()
 var note=t.prompt()
 var row={"label":label,"mode":t.current_route(),"target":v(q.p) if q.get("p") is Vector3 else [],"raw_target":v(raw.p) if raw.get("p") is Vector3 else [],"world_guide":world_guide_visible(),"controls":q.get("onboard",{}).get("controls",""),"prompt":note,"context_note":t.hud.contextual_action_note(note,t.frame.players[1],true),"action_seq":t.action_seq,"tx_count":txs.size(),"map":t.map_open,"journal":t.journal_open}
 if optional:
  row["hints"]=t.get("starter_quest_directions");row["directional"]=t.call("quest_direction_hints")
 guidance_checks.append(row);evt("guidance "+label,row)
 return row
func guide_test():
 var first=guide_check("initial default")
 var initial_goal=t.route().p
 var raw_goal=t.raw_route().p
 var original_state=[t.action_seq,txs.size(),player().action_id,player().p]
 need(first.world_guide==not optional,"default world guide visibility")
 if optional:
  need(not first.directional and first.controls.begins_with("M map • ") and first.context_note=="","default quiet and duplicate far strip suppressed")
  toggle_hint();var on=guide_check("Shift+T on")
  need(on.hints and on.directional and on.world_guide,"optional hints restore actual 3D ring/diamond")
  need(t.route().p==initial_goal and t.raw_route().p==raw_goal and original_state==[t.action_seq,txs.size(),player().action_id,player().p],"hint toggle presentation only")
  hint_key(true,true);hint_key(false);hint_key(true,false,true);hint_key(false,false,true)
  need(t.get("starter_quest_directions")==true,"echo and modified shortcut ignored")
  tap(KEY_J);toggle_hint()
  need(t.journal_open and t.get("starter_quest_directions")==true,"Shift+T cannot close Journal or toggle")
  tap(KEY_J)
  toggle_hint();var off=guide_check("Shift+T off")
  need(not off.world_guide and not off.directional,"existing world marker hidden again")
  for view in [Vector2(1024,576),Vector2(1280,720),Vector2(1920,1080)]:
   t.hud.size=view
   tap(KEY_F1)
   await process_frame;await process_frame
   need(t.controls_open and is_instance_valid(t.hud.adventure_controls),"real F1 settings open "+str(view))
   if not is_instance_valid(t.hud.adventure_controls):continue
   var toggle:CheckButton=t.hud.adventure_controls.find_child("StarterDirections",true,false)
   need(is_instance_valid(toggle),"settings contains named direction control "+str(view))
   if is_instance_valid(toggle):
    need(not toggle.button_pressed,"setting reflects shortcut off")
    toggle.button_pressed=true
    need(t.get("starter_quest_directions")==true,"actual CheckButton signal changes directions")
    toggle.button_pressed=false
    need(t.get("starter_quest_directions")==false,"actual CheckButton signal restores quiet")
    var scroll:ScrollContainer=toggle.get_parent().get_parent()
    scroll.ensure_control_visible(toggle)
    await process_frame;await process_frame
    var rect=toggle.get_global_rect()
    var viewport=scroll.get_global_rect()
    need(viewport.encloses(rect),"direction setting scroll-visible "+str(view))
    evt("settings layout",{"logical_size":v(Vector3(t.hud.size.x,t.hud.size.y,0)),"toggle":r(rect),"scroll":r(viewport)})
   tap(KEY_ESCAPE)
   need(not t.controls_open,"settings closes")
   # Live process polls this every frame; fixture deliberately disables it.
   # Exercise both the held-key guard and the released polling interval.
   key(KEY_W,true)
   need(t.physical_move()==Vector2.ZERO,"held key blocked after F1")
   key(KEY_W,false)
   need(t.physical_move()==Vector2.ZERO and not t.controls_release_guard,"released keys clear guard")
   key(KEY_W,true)
   need(t.physical_move().length()>.99,"new movement allowed after released guard")
   key(KEY_W,false)
  t.hud.size=Vector2(1024,576)
 tap(KEY_M)
 need(t.map_open,"M map retained")
 if optional:
  toggle_hint()
  need(t.map_open and t.get("starter_quest_directions")==false,"map retains modal and no hint toggle")
 var layout=t.hud.wayfinder_layout(t.hud.size)
 var i=Wayfinder.KEYS.find("free")
 need(i>=0 and i<layout.rows.size(),"map free exploration choice present")
 if i>=0 and i<layout.rows.size():click(layout.rows[i].get_center())
 need(not t.map_open and t.current_route()=="free","map selects free exploration")
 if optional:need(t.call("quest_direction_hints"),"non-starter free route not modified")
 tap(KEY_T)
 need(t.current_route()==Journey.FIRST_MODE and t.route().p==initial_goal,"T restores original tracked starter goal")
 var after=guide_check("T restores tracking")
 need(after.world_guide==not optional,"T restores tracking without forcing directions")
 need(original_state==[t.action_seq,txs.size(),player().action_id,player().p],"route and settings no authority actions")
func click(pos:Vector2,double:=false):
 var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=pos;e.double_click=double
 t.input_event(e)
var inventory_checks=[]
func view_at(bag,logical:Vector2)->Vector2:
 return (logical-bag.SIZE*.5)*bag.zoom(t.hud.size)+t.hud.size*.5
func draw_inventory():
 var bag=t.hud.bag
 bag.qa_icon_draws.clear();bag.qa_stock_draws.clear()
 t.hud.queue_redraw();await process_frame;await process_frame
 var glyphs={}
 for a in bag.qa_icon_draws:glyphs[a.scope+":"+a.id]=a
 return {"glyphs":glyphs,"stock":bag.qa_stock_draws.duplicate(true)}
func icon_check(stage:String,enabled:bool,scope:String,id:String,count:int=-1):
 var bag=t.hud.bag
 var snapshot=await draw_inventory()
 var row=snapshot.glyphs.get(scope+":"+id,{})
 need(not row.is_empty(),"actual inventory draw "+stage+" "+scope+":"+id)
 if row.is_empty():return
 need(row.replacement==enabled,"exact eligible replacement "+stage+" "+id)
 if count>=0:need(row.n==count,"exact authority count "+stage+" "+id)
 var point=Vector2(row.center[0],row.center[1])
 var scaled=bag.zoom(t.hud.size)
 var rect=Rect2(view_at(bag,point-Vector2(18,18)),Vector2.ONE*36*scaled)
 need(Rect2(Vector2.ZERO,t.hud.size).encloses(rect),"icon box fits actual HUD "+stage)
 if enabled:need(row.path==bag.FIRST_COMMISSION_ICON_DIR+id+".png","exact texture resource "+stage)
 else:need(snapshot.stock.any(func(a):return a.id==id and a.center==row.center),"stock fallback actually drawn "+stage)
 inventory_checks.append({"stage":stage,"viewport":[t.hud.size.x,t.hud.size.y],"row":row,"box":r(rect)})
func same_inventory_state()->Array:
 var p=player()
 return [p.commissions,p.ore,p.seal,p.supplies.duplicate(),p.aether,p.max_hp,S.Charms.current(p),p.action_id,t.action_seq,txs.size(),t.target_id,t.click_walk.active(),ledger.profiles.duplicate(true)]
func inventory_open_at(screen:Vector2):
 t.hud.size=screen
 tap(KEY_I)
 need(t.armory_open and t.inventory_open,"I opens real inventory")
 await draw_inventory()
func select_filter(category:int):
 var bag=t.hud.bag
 click(view_at(bag,bag.filter_rect(category).get_center()))
 need(bag.category==category,"stock filter hit")
func select_card(id:String,scope:String):
 var bag=t.hud.bag
 var snapshot=await draw_inventory()
 var row=snapshot.glyphs.get(scope+":"+id,{})
 if row.is_empty():need(false,"no actual clickable tile "+id);return
 click(view_at(bag,Vector2(row.center[0],row.center[1])))
 if scope=="tile":need(bag.selected==id,"actual tile retains hit and selection "+id)
 elif scope=="charm_card":need(bag.charm_choice==1,"actual charm card retains selection")
func inventory_close():
 tap(KEY_I)
 need(not t.armory_open,"I closes inventory")
 var bag=t.hud.bag
 var snapshot=await draw_inventory()
 need(snapshot.glyphs.is_empty(),"no replacement calls outside inventory")
 need(snapshot.stock.any(func(x):return x.id=="tonic"),"5/action glyph still uses original stock icon")
func initial_inventory():
 var bag=t.hud.bag
 need(not bag.first_commission_icons_enabled and not bag.first_commission_icons_loaded and bag.first_commission_icons.is_empty(),"default-off no texture cache")
 var state=same_inventory_state()
 for resolution in [Vector2(1024,576),Vector2(1280,720),Vector2(1920,1080)]:
  await inventory_open_at(resolution)
  select_filter(1)
  await icon_check("initial default",false,"tile","dawnleaf",0)
  if resolution==Vector2(1024,576):need(not bag.first_commission_icons_loaded,"default-off draw does not load")
  bag.first_commission_icons_enabled=true
  for id in ["dawnleaf","sunresin","tonic","aether"]:
   await icon_check("initial zero material",true,"tile",id,0)
  click(view_at(bag,bag.CHARM_TAB.get_center()))
  await icon_check("initial unowned",false,"charm_card","charm1")
  await select_card("charm1","charm_card")
  await inventory_close()
  bag.first_commission_icons_enabled=false
 need(state==same_inventory_state(),"all initial inventory inputs preserve authority and progression")
 need(bag.first_commission_icons.size()==7,"seven native textures cached once")
 var decoded=0
 for id in bag.first_commission_icons:
  var tex=bag.first_commission_icons[id]
  var img=tex.get_image()
  decoded+=img.get_data().size()
  need(img.get_format()==Image.FORMAT_RGBA8 and img.get_size()==Vector2i(64,64) and img.get_mipmap_count()==6,"native image format/mips "+id)
 need(decoded==152908,"exact decoded budget")
 bag.first_commission_icons_enabled=true
 need(bag.first_commission_texture({"id":"tonic"},"action_bar")==null,"wrong scope rejected")
 need(bag.first_commission_texture({"id":"charm1","status":"Unowned"},"charm_card")==null,"unowned card rejected")
 need(bag.first_commission_texture({"id":"weapon"},"tile")==null,"wrong ID rejected")
 need(bag.first_commission_texture({"id":"charm1","status":"Owned"},"charm_slot")==null,"unfitted charm slot rejected")
 bag.first_commission_icons_enabled=false
 inventory_checks.append({"native_cached_textures":bag.first_commission_icons.size(),"decoded_mip_bytes":decoded})
 t.hud.size=Vector2(1024,576)
func earned_tile(stage:String,id:String,count:int):
 var bag=t.hud.bag
 var state=same_inventory_state()
 for resolution in [Vector2(1024,576),Vector2(1280,720)]:
  await inventory_open_at(resolution)
  select_filter(0)
  bag.first_commission_icons_enabled=false
  await icon_check(stage+" stock",false,"tile",id,count)
  bag.first_commission_icons_enabled=true
  await icon_check(stage+" R1",true,"tile",id,count)
  await select_card(id,"tile")
  var tex=bag.first_commission_icons[id]
  bag.first_commission_icons.erase(id)
  await icon_check(stage+" simulated missing cache entry",false,"tile",id,count)
  bag.first_commission_icons[id]=tex
  await inventory_close()
  bag.first_commission_icons_enabled=false
 need(state==same_inventory_state(),"earned item selection and fallback preserve authoritative state "+stage)
 t.hud.size=Vector2(1024,576)
func earned_charm():
 var bag=t.hud.bag
 var state=same_inventory_state()
 need(S.Charms.owns(player(),1),"actual first commission earned charm")
 for resolution in [Vector2(1024,576),Vector2(1280,720)]:
  await inventory_open_at(resolution)
  bag.first_commission_icons_enabled=false
  click(view_at(bag,bag.CHARM_TAB.get_center()))
  await icon_check("reward stock",false,"charm_card","charm1")
  bag.first_commission_icons_enabled=true
  await icon_check("reward R1",true,"charm_card","charm1")
  await select_card("charm1","charm_card")
  await icon_check("other unowned",false,"charm_card","charm2")
  if S.Charms.current(player())==1:
   await icon_check("reward fitted",true,"charm_slot","charm1")
  await inventory_close()
  bag.first_commission_icons_enabled=false
 need(state==same_inventory_state(),"charm inspection alone changes no authority")
 # Real safe fitting through stock UI and authority, if not already auto-fitted.
 if S.Charms.current(player())!=1:
  await inventory_open_at(Vector2(1024,576))
  click(view_at(bag,bag.CHARM_TAB.get_center()))
  await select_card("charm1","charm_card")
  need(t.can_swap_relics(),"authoritative fit is safe at Ilyra")
  var old=t.action_seq
  click(view_at(bag,bag.PRIMARY.get_center()))
  need(t.action_seq==old+1,"stock equip click dispatches exact action")
  for i in range(4):tick(true)
  need(S.Charms.current(player())==1 and S.Charms.current(t.frame.players[1])==1,"real equip accepted and replicated")
  bag.first_commission_icons_enabled=true
  await icon_check("authority fitted slot",true,"charm_slot","charm1")
  await icon_check("authority equipped card",true,"charm_card","charm1")
  click(view_at(bag,bag.CHARM_SLOT.get_center()))
  need(bag.category==5 and bag.charm_choice==1,"fitted slot hit retained")
  await inventory_close()
  bag.first_commission_icons_enabled=false
 # Fit is now an accepted authority record. Verify it in both remaining
 # common viewports and the actual earned Aether in the Materials catalog.
 var fitted_state=same_inventory_state()
 for resolution in [Vector2(1280,720),Vector2(1920,1080)]:
  await inventory_open_at(resolution)
  bag.first_commission_icons_enabled=true
  click(view_at(bag,bag.CHARM_SLOT.get_center()))
  need(bag.category==5 and bag.charm_choice==1,"common viewport fitted-slot hit")
  await icon_check("authority fitted slot common",true,"charm_slot","charm1")
  await icon_check("authority fitted card common",true,"charm_card","charm1")
  await inventory_close()
  bag.first_commission_icons_enabled=false
 for resolution in [Vector2(1024,576),Vector2(1280,720)]:
  await inventory_open_at(resolution)
  select_filter(1)
  bag.first_commission_icons_enabled=true
  await icon_check("earned Aether material",true,"tile","aether",1)
  await select_card("aether","tile")
  await inventory_close()
  bag.first_commission_icons_enabled=false
 need(fitted_state==same_inventory_state(),"post-fit layout and selection are presentation only")
 t.hud.size=Vector2(1024,576)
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
 if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("recovery56"):quit(3);return
 need(Store.atomic_json(PATH,{"version":17,"profiles":{}}) and ledger.open(PATH),"fresh isolated v17")
 var h=ledger.create("R08 QA",0,0)
 hashes[1]=h.hash
 need(world.add_player(1,"R08 QA",0,0),"fresh hero admitted")
 need(world.personal[1].open("user://r56-survey.json"),"isolated survey")
 world.apply_profile(player(),h.profile);player().regional_quests=true;player().charm_view=true;world.realm_transact=tx
 g=FixtureGame.new();root.add_child(g);t=FixtureRuntime.new(g);g.trial=t;g.add_child(t)
 t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.hud.size=Vector2(1024,576)
 tick(true)
 evt("actual arrival",{"p":v(player().p),"goal":t.route().get("onboard",{}),"build":t.realm_build})
 need(player().p.distance_to(S.arrival_position(0))<.001,"real arrival no teleport")
 await guide_test()
 await initial_inventory()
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
   if op=="harvest" and player().ore==1:await earned_tile("first gathered Lumenstone","ore",1)
   if op=="craft":await earned_tile("forged Conduit Seal","seal",1)
   if op=="deliver":
    var next=guide_check("post-delivery next route")
    if optional:need(not next.directional and not next.world_guide,"next route remains quietly tracked")
    need(player().commissions==1 and player().aether==1 and player().max_hp==156 and player().supplies[2]==1,"one exact first reward")
    await earned_tile("earned tonic","tonic",1)
    await earned_charm()
    var cold=Store.new();need(cold.open(PATH) and cold.profiles==ledger.profiles,"cold commission reward persists")
    journal()
   continue
  # Demonstrate route prompt suppression when not at a local contact;
  # actual readiness remains in the objective card.
  if t.prompt().begins_with("Follow the gold arrow • ") or t.prompt().begins_with("M map • "):
   var note=t.hud.contextual_action_note(t.prompt(),t.frame.players[1],true)
   need(note!=t.prompt(),"duplicate far route instruction suppressed")
  if route.get("hostile",false) and int(p.story[0])&Story.TALK:
   if fight_id<0 and not guidance_checks.any(func(x):return x.label=="first combat guidance"):guide_check("first combat guidance")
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
 var summary={"scope":"isolated exact cumulative source and protocol, no hardware/footage","guidance":guidance_checks.duplicate(true),"events":events.duplicate(true),"rows":rows.duplicate(true),"tx":txs.duplicate(true),"notices":notices,"clearance":clearance,"travel_m":traveled,"ticks":world.tick,"first_guard_tick":first_guard_tick,"dodges":dodges,"avoided":avoided,"final":v(player().p),"hp":player().hp}
 summary["inventory"]=inventory_checks
 var durable_charm=S.Charms.current(player())
 var durable_state=[player().commissions,player().aether,player().ore,player().seal,player().supplies.duplicate(),player().story.duplicate(),player().max_hp]
 if optional:
  toggle_hint()
  need(t.get("starter_quest_directions")==true,"explicit choice enabled before leaving")
 t.leave("",true)
 if optional:need(t.get("starter_quest_directions")==false,"leave resets presentation session choice")
 await process_frame;await process_frame
 var entry=cold.resume(h.key)
 need(not entry.is_empty() and entry.get("hash","")==h.hash and entry.get("profile",{})==ledger.profiles[h.hash],"actual v17 cold key/profile resume")
 if not entry.is_empty():
  ledger=cold
  world=W.new()
  need(world.add_player(1,"R08 QA",0,0),"resumed hero admitted to new isolated world")
  need(world.personal[1].open("user://r56-survey.json"),"resumed isolated survey")
  world.apply_profile(player(),entry.profile);player().regional_quests=true;player().charm_view=true;world.realm_transact=tx
  t.sim=world;t.wants_realm=true;t.realm_build=3257;t.hosting=true;t.running=true;t.joined=true;t.enter_world();t.hud.size=Vector2(1024,576)
  tick(true)
  var state=[player().commissions,player().aether,player().ore,player().seal,player().supplies.duplicate(),player().story.duplicate(),player().max_hp]
  need(S.Charms.current(player())==durable_charm,"v17 cold resume retains actual fitted charm")
  need(not t.hud.bag.first_commission_icons_enabled and not t.hud.bag.first_commission_icons_loaded,"resumed HUD default-off and no cache")
  need(state==durable_state,"fresh world retains commission, HP, reward, first guardian credit")
  need(txs.size()==summary.tx.size(),"resume grants no duplicate rewards")
  var restored=guide_check("resumed v17")
  if optional:need(not restored.hints and not restored.directional,"resumed starter quest defaults quiet without changing objective")
  summary["resume"]={"state":state,"goal":restored,"fresh_world_position":v(player().p),"tx_count":txs.size()}
 summary["fails"]=fails
 var f=FileAccess.open(out+"/report.json",FileAccess.WRITE)
 f.store_string(JSON.stringify(summary,"  "));f.close()
 print("R56 JOURNEY ",summary.ticks," m ",summary.travel_m," guard ",first_guard_tick," dodges ",dodges," avoid ",avoided," failures ",fails)
 t.running=false;quit(0 if fails.is_empty() else 6)
