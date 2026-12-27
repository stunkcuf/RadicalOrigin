extends SceneTree
## Real UI input dispatch + isolated v17 authority/ledger. Painted regions
## are reproduced from the actual layout in headless mode, not screenshots.
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const G=preload("res://game.gd")
const RT=preload("res://trial_runtime.gd")
const HUD=preload("res://trial_hud.gd")
const S=World.Sim
const Story=S.Story
var w:=World.new()
var ledger:=Store.new()
var g:G
var t:RT
var hud:HUD
var ids:Dictionary={}
var checks:=0
var faults:=0
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:
  faults+=1
  if faults<=25:push_error(msg)
func tx(id:int,op:String)->Dictionary:
 return ledger.transact(ids[id],op) if ids.has(id) else {}
func p()->Dictionary:return w.players[1]
func sync():
 t.frame=w.snapshot_for(1);t.frame.story=p().story.duplicate();t.frame.regional_quests=true;t.supplies=p().supplies.duplicate()
func move_at(at:Vector3):
 p().p=at;p().move=Vector2.ZERO;p().travel_lock=0.;sync()
func advance(n:=12):
 for i in range(n):w.step()
 sync()
func click(at:Vector2,double:=false,modified:=false):
 var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=at;e.double_click=double;e.ctrl_pressed=modified;t.input_event(e)
func key(k:int):
 var e:=InputEventKey.new();e.physical_keycode=k;e.keycode=k;e.pressed=true;t.input_event(e)
func draw_contact()->Vector2:
 var token:=t.story_contact(t.prompt())
 ck(not token.is_empty(),"contact shown for "+t.prompt())
 if token.is_empty():return Vector2(-1,-1)
 hud.story_contact_drawn=token
 hud.story_contact_drawn_rect=HUD.contact_rect(hud.size,hud.font.get_string_size(token.label,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x)
 hud.story_contact_drawn_size=hud.size
 return hud.story_contact_drawn_rect.get_center()
func no_send(at:Vector2,label_:String,double:=false,modified:=false):
 var seq:=t.action_seq
 click(at,double,modified)
 ck(t.action_seq==seq and p().queued.is_empty() and not t.click_walk.active(),label_)
func use_contact(expected:String):
 var at:=draw_contact()
 ck(hud.story_contact_drawn.get("op","")==expected,"exact operation preview "+expected)
 var n:=t.action_seq;var before:=ledger.profiles.duplicate(true)
 click(at)
 ck(t.action_seq==n+1 and p().queued.size()==1 and ledger.profiles==before,"mouse queued plain E only; no client ledger "+expected)
 click(at);ck(t.action_seq==n+1 and p().queued.size()==1,"duplicate before receipt suppressed "+expected)
 advance()
func run():
 if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("contact-qa-"):quit(3);return
 ck(Store.atomic_json("user://contact-ledger.json",{"version":17,"profiles":{}}) and ledger.open("user://contact-ledger.json"),"isolated v17 ledger")
 w.realm_transact=tx
 for i in [1,2]:
  var entry:=ledger.create("Contact "+str(i),0,0);ids[i]=entry.hash
  ck(w.add_player(i,"Contact "+str(i),0,0),"authority admits "+str(i))
  w.apply_profile(w.players[i],entry.profile);w.players[i].regional_quests=true
 g=G.new();t=RT.new(g);root.add_child(t);t.set_process(false)
 t.running=true;t.joined=true;t.hosting=true;t.sim=w;t.realm_build=3256
 hud=HUD.new();hud.trial=t;hud.size=Vector2(1280,720);t.hud=hud
 for size in [Vector2(640,360),Vector2(800,600),Vector2(1280,720),Vector2(1920,1080)]:
  var rect:=HUD.contact_rect(size,220.)
  ck(rect.has_area() and Rect2(Vector2.ZERO,size).encloses(rect),"contact within viewport")
  for n in range(7):ck(not rect.intersects(HUD.action_rect(size,n,7)),"no hotbar overlap")
  var journal:=HUD.journal_rect(size);var close:=HUD.story_close_rect(journal)
  ck(not close.has_area() or journal.encloses(close),"full story close within card")
 ck(not HUD.contact_rect(Vector2(300,320),200).has_area(),"compact view no hidden clickable contact")
 # The opening commission is the actual fresh first-session route.
 t.route_mode="commission";move_at(S.STEWARD)
 var at:=draw_contact()
 ck(t.story_contact("Not the actual displayed prompt").is_empty(),"requires exact displayed instruction")
 no_send(at,"double-click ignored",true)
 no_send(at,"modified click ignored",false,true)
 hud.size=Vector2(800,600);no_send(at,"old geometry consumed after resize");hud.size=Vector2(1280,720)
 for gate in ["map_open","journal_open","armory_open","chat_open","trade_open","party_open","party_mission_open","starting","departing","link_stalled"]:
  t.set(gate,true);ck(t.story_contact(t.prompt()).is_empty(),gate+" blocks context");no_send(at,gate+" blocks click");t.set(gate,false)
 for flag in ["hub_fault","award_state"]:
  t.frame[flag]=true if flag=="hub_fault" else 2
  ck(t.story_contact(t.prompt()).is_empty(),flag+" hides button");no_send(at,flag+" blocks stale click");sync()
 t.drag=MOUSE_BUTTON_RIGHT;no_send(at,"camera owns left click");t.drag=0
 t.intro_token="fixture";no_send(at,"intro owns left click");t.intro_token=""
 t.last_snapshot_age=10.;no_send(at,"stale snapshot");t.last_snapshot_age=0.
 p().hp=0.;sync();no_send(at,"cannot auto-recover downed hero from stale quest button");p().hp=p().max_hp;sync()
 p().travel_lock=3.;sync();no_send(at,"travel lock");p().travel_lock=0.;sync()
 move_at(Vector3(10,0,10));no_send(at,"moved away from steward; no other action")
 move_at(S.STEWARD)
 hud.story_contact_drawn.clear();ck(not hud.story_contact_hit(at),"unpainted contact has no hit box")
 use_contact("accept");ck(p().commission_active and ledger.profiles[ids[1]].commission_active,"commission accepted durably")
 for i in range(S.LUMEN_NODES.size()):
  if p().ore>=3:break
  move_at(S.LUMEN_NODES[i]);use_contact("harvest");ck(p().ore==i+1,"exact personal ore count")
 ck(p().ore==3,"three real Lumenstone harvested")
 move_at(S.WORKSHOP);use_contact("craft");ck(p().seal==1 and p().ore==0,"real conduit seal")
 move_at(S.STEWARD);use_contact("deliver");ck(p().commissions==1 and not p().commission_active and ledger.profiles[ids[1]].commissions==1,"real delivery, personal ward and quest record")
 ck(ledger.profiles[ids[2]].commissions==0,"no partner passive commission credit")
 # Same clickable story flow at the actual first guide, preserving E/L.
 t.route_mode=preload("res://realm_journey.gd").FIRST_MODE
 move_at(Story.Land.SITES[0]+Story.GUIDE)
 at=draw_contact()
 ck(hud.story_contact_drawn.get("op","")=="story_0_1024","guide has exact start operation")
 move_at(Story.Land.SITES[1]+Story.GUIDE);no_send(at,"stale first guide token cannot accept second guide")
 move_at(Story.Land.SITES[0]+Story.GUIDE)
 use_contact("story_0_1024");ck(bool(p().story[0]&Story.TALK),"fresh guide quest accepted")
 ck(ledger.profiles[ids[2]].story==Story.EMPTY,"no passive partner story")
 t.route_mode="free";sync()
 at=draw_contact();ck(hud.story_contact_drawn.mode=="read","accepted guide account read context")
 var before_seq:=t.action_seq;var before:=ledger.profiles.duplicate(true)
 click(at)
 ck(t.journal_open and t.story_page and t.story_contact_site==0 and t.action_seq==before_seq and ledger.profiles==before,"click opens local story without actions")
 hud.story_close_drawn=HUD.story_close_rect(HUD.journal_rect(hud.size));hud.story_close_drawn_size=hud.size
 var close:=hud.story_close_drawn.get_center()
 hud.size=Vector2(800,600);click(close);ck(t.journal_open,"stale close after resize not activated")
 hud.size=Vector2(1280,720);click(close);ck(not t.journal_open and t.story_contact_site==-1 and t.action_seq==before_seq,"mouse closes ordinary journal")
 move_at(Story.Land.SITES[0]+Story.SHARDS[0])
 use_contact("story_0_1");ck(bool(p().story[0]&1),"first evidence recorded by actual contextual click")
 # Remaining guardian/evidence bits are seeded for the reward negative QA,
 # not claimed as fights. The separate journey fixture plays combat.
 for bit in range(10):
  if Story.complete(0)&(1<<bit) and not p().story[0]&(1<<bit):
   ck(not ledger.transact(ids[1],"story_0_"+str(1<<bit)).is_empty(),"seed remaining reward fixture")
 w.apply_profile(p(),ledger.profiles[ids[1]])
 move_at(Story.Land.SITES[0]+Story.GUIDE)
 at=draw_contact();ck(hud.story_contact_drawn.mode=="reward","quest completion offers mouse reward entry")
 before_seq=t.action_seq;before=ledger.profiles.duplicate(true)
 click(at);ck(t.journal_open and t.story_page and t.action_seq==before_seq and ledger.profiles==before,"opening reward never claims")
 var boxes:=HUD.regional_reward_layout(HUD.journal_rect(hud.size));hud.reward_drawn_site=0;hud.reward_drawn_boxes=boxes
 click(boxes.rows[1].get_center());ck(t.story_choice==1 and t.action_seq==before_seq and ledger.profiles==before,"separate mouse gift selection")
 click(boxes.claim.get_center());ck(t.action_seq==before_seq+1,"separate explicit mouse claim")
 advance();ck(bool(p().story[0]&Story.CLAIM),"authority saved actual reward")
 var cold:=Store.new();ck(cold.open("user://contact-ledger.json"),"v17 cold reopen")
 ck(cold.profiles[ids[1]].story==p().story and cold.profiles[ids[1]].commissions==1 and cold.profiles[ids[2]]==ledger.profiles[ids[2]],"exact local story, commission, partner and reward persisted")
 # Existing E/L remains as an alternate at another guide.
 t.journal_open=false;t.story_choice=-1
 move_at(Story.Land.SITES[1]+Story.GUIDE)
 before_seq=t.action_seq;key(KEY_E);ck(t.action_seq==before_seq+1,"legacy keyboard E still queues");advance();ck(bool(p().story[1]&Story.TALK),"keyboard accept remains authoritative")
 key(KEY_L);ck(t.journal_open and t.story_page and t.story_contact_site==-1,"ordinary L retains existing journal behavior")
 key(KEY_ESCAPE);ck(not t.journal_open,"keyboard Esc still closes")
 hud.free();t.queue_free();await process_frame;g.free()
 print("Context contact checks ",checks," failures ",faults," authority tick ",w.tick)
 quit(0 if faults==0 else 1)
