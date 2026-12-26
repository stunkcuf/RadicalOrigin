extends SceneTree
# Source-only UI/authority fixture. No live realm, no rendering claims.
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const G=preload("res://game.gd")
const Runtime=preload("res://trial_runtime.gd")
const HUD=preload("res://trial_hud.gd")
const S=World.Sim
const Story=S.Story
const R=Story.Regional
var w:=World.new()
var store:=Store.new()
var t:Runtime
var hud:HUD
var g:G
var key_:String
var checks:=0
var faults:=0
func _initialize():run.call_deferred()
func check(ok:bool,label_:String):
	checks+=1
	if not ok:faults+=1;push_error(label_)
func tx(id:int,op:String)->Dictionary:
	return store.transact(key_,op) if id==1 else {}
func p()->Dictionary:return w.players[1]
func sync():
	t.frame=w.snapshot_for(1)
	t.frame.story=p().story.duplicate()
	t.frame.regional_quests=true
	t.supplies=p().supplies.duplicate()
func click(at:Vector2,double:=false):
	var e:=InputEventMouseButton.new()
	e.position=at;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.double_click=double
	t.input_event(e)
func key(code:int):
	var e:=InputEventKey.new()
	e.physical_keycode=code;e.keycode=code;e.pressed=true
	t.input_event(e)
func layout()->Dictionary:
	return HUD.regional_reward_layout(HUD.journal_rect(hud.size))
func drawn(site:=0):
	# Simulate the exact published layout token, not a visible draw.
	hud.reward_drawn_site=site;hud.reward_drawn_boxes=layout()
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("reward-qa-"):quit(3);return
	check(Store.atomic_json("user://reward-mouse-test.json",{"version":17,"profiles":{}}) and store.open("user://reward-mouse-test.json"),"empty isolated v17")
	var e:=store.create("Reward QA",0,0)
	key_=e.hash
	for region in [0,1]:
		check(not store.transact(key_,"story_%d_%d"%[region,Story.TALK]).is_empty(),"seed guide testimony")
		for bit in range(10):
			if Story.complete(region)&(1<<bit):
				check(not store.transact(key_,"story_%d_%d"%[region,1<<bit]).is_empty(),"seed isolated evidence")
	w.realm_transact=tx
	check(w.add_player(1,"Reward QA",0,0),"actual authority admits hero")
	w.apply_profile(p(),store.profiles[key_])
	p().regional_quests=true
	p().p=Story.Land.SITES[0]+Story.GUIDE;p().travel_lock=0.
	g=G.new()
	t=Runtime.new(g);root.add_child(t);t.set_process(false)
	t.running=true;t.joined=true;t.hosting=true;t.sim=w;t.realm_build=3256
	hud=HUD.new();hud.trial=t;hud.size=Vector2(1280,720);t.hud=hud
	sync()
	check(t.regional_reward_site()==0,"ready site at real guide")
	for size in [Vector2(640,360),Vector2(800,600),Vector2(1280,720),Vector2(1920,1080)]:
		var r:=HUD.journal_rect(size)
		var b:=HUD.regional_reward_layout(r)
		check(not b.is_empty(),"supported layout")
		var rects:Array=b.rows.duplicate()
		rects.append(b.claim);rects.append(b.close)
		for i in range(rects.size()):
			check(r.encloses(rects[i]),"control within card")
			for j in range(i):check(not rects[i].intersects(rects[j]),"no control overlap")
	check(HUD.regional_reward_layout(HUD.journal_rect(Vector2(300,320))).is_empty(),"very narrow view no hidden hit boxes")
	key(KEY_E)
	check(t.journal_open and t.story_page,"existing E opens reward choices")
	var b:=layout()
	click(b.rows[1].get_center())
	check(t.story_choice==-1 and p().queued.is_empty(),"not drawn cannot select")
	drawn()
	var initial:=store.profiles.duplicate(true)
	click(b.claim.get_center())
	check(p().queued.is_empty(),"claim disabled until deliberate selection")
	click(b.rows[1].get_center())
	check(t.story_choice==1 and t.story_choice_site==0 and p().queued.is_empty() and store.profiles==initial,"click selects without claim or write")
	click(b.rows[1].get_center(),true)
	check(p().queued.is_empty(),"double click card does not claim")
	click(b.close.get_center())
	check(not t.journal_open and t.story_choice==-1 and store.profiles==initial,"close leaves ledger untouched")
	key(KEY_E);drawn()
	click(b.rows[1].get_center())
	hud.size=Vector2(800,600)
	click(b.claim.get_center())
	check(p().queued.is_empty(),"resize invalidates old hit target")
	hud.size=Vector2(1280,720);drawn(1)
	click(b.claim.get_center());check(p().queued.is_empty(),"old drawn site rejected")
	drawn()
	for flag in ["map_open","armory_open","party_open","party_mission_open","trade_open"]:
		t.set(flag,true)
		click(b.claim.get_center())
		check(p().queued.is_empty(),flag+" blocks reward")
		t.set(flag,false)
	t.chat_open=true
	click(b.claim.get_center());check(p().queued.is_empty(),"chat owns reward click")
	t.chat_open=false
	t.drag=MOUSE_BUTTON_RIGHT
	click(b.claim.get_center());check(p().queued.is_empty(),"camera owns click")
	t.drag=0
	t.intro_token="fixture"
	click(b.claim.get_center());check(p().queued.is_empty(),"intro owns click")
	t.intro_token=""
	t.last_snapshot_age=10.
	click(b.claim.get_center());check(p().queued.is_empty(),"stale snapshot")
	t.last_snapshot_age=0.
	t.link_stalled=true
	click(b.claim.get_center());check(p().queued.is_empty(),"stalled link")
	t.link_stalled=false
	var aether:int=p().aether
	p().aether=S.Gear.MAX_AETHER-1;sync()
	click(b.claim.get_center());check(p().queued.is_empty(),"insufficient Aether capacity")
	p().aether=aether;sync()
	var stock:Array=t.supplies.duplicate()
	t.supplies=S.Supplies.LIMITS.duplicate()
	click(b.claim.get_center());check(p().queued.is_empty(),"pouch capacity")
	t.supplies=stock
	var old_pos:Vector3=p().p
	p().p+=Vector3(12,0,0);sync()
	click(b.claim.get_center());check(p().queued.is_empty(),"walk away before claim")
	p().p=old_pos;p().travel_lock=1.;sync()
	click(b.claim.get_center());check(p().queued.is_empty(),"travel lock")
	p().travel_lock=0.;p().hp=0.;sync()
	click(b.claim.get_center());check(p().queued.is_empty(),"downed")
	p().hp=p().max_hp;sync()
	drawn()
	click(b.claim.get_center(),true)
	check(p().queued.is_empty(),"double click event does not send")
	click(b.claim.get_center())
	check(p().queued==[R.patron_action(0,1)] and store.profiles==initial,"exact existing authority action only")
	click(b.claim.get_center())
	check(p().queued.size()==1,"repeat cannot double queue")
	w.step()
	sync()
	check(bool(p().story[0]&Story.CLAIM) and p().aether==aether+2 and p().supplies[1]==stock[1]+3,"actual v17 transaction reward and memory")
	check(t.regional_reward_site()==-1,"claimed site no longer available")
	click(b.claim.get_center());check(p().queued.is_empty(),"claimed replay blocked")
	var after_mouse:=store.profiles.duplicate(true)
	# Independent second chapter comparison through actual retained keyboard path.
	p().p=Story.Land.SITES[1]+Story.GUIDE;p().travel_lock=0.;p().hub_cd=0.
	sync();t.open_story();drawn(1)
	key(KEY_3)
	check(t.story_choice==2 and t.story_choice_site==1 and p().queued.is_empty(),"keyboard selection retained")
	key(KEY_ENTER)
	check(p().queued==[R.patron_action(1,2)],"keyboard same authority path")
	w.step();sync()
	check(bool(p().story[1]&Story.CLAIM) and p().aether==aether+4,"keyboard reward")
	var cold:=Store.new()
	check(cold.open("user://reward-mouse-test.json") and cold.disk_version==17 and cold.profiles==store.profiles,"cold v17 exact reload")
	check(bool(cold.profiles[key_].story[0]&Story.CLAIM) and bool(cold.profiles[key_].story[1]&Story.CLAIM),"both choices persisted")
	check(not after_mouse.is_empty(),"first commit captured")
	t.hud=null;hud.free();t.free();g.free();w.close()
	print("Regional reward mouse: %d/%d checks passed"%[checks-faults,checks])
	quit(2 if faults else 0)
