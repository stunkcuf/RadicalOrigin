extends SceneTree
const S=preload("res://trial_sim.gd")
const L=S.Loadouts
const Bag=preload("res://realm_inventory.gd")
var errors:=0
func _initialize(): run.call_deferred()
func check(ok:bool,msg:String):
	if not ok: errors+=1;push_error(msg)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args(): quit(3);return
	var sim:=S.new();sim.realm=true;sim.managed=true
	sim.add_player(1,"Aster",4,1);sim.add_player(2,"Rook",0,1);sim.phase="wave";sim.wave=1
	var p:Dictionary=sim.players[1];var old:Dictionary=sim.players[2]
	p.commissions=2;p.advancement=[600,1,1,1];p.tidal=1
	old.commissions=2;old.armor=[3,2];old.weapon_choice=[3,1]
	for style in range(4):
		p.style=style
		for rank_ in range(1,5):
			p.armor=[3,L.chest(rank_)];p.weapon_choice=[3,L.weapon(rank_)]
			for capable in [false,true]:
				p.loadout_view=capable
				var active:=rank_ if capable else 0
				check(L.active(p)==active,"acknowledged active pair")
				p.invuln=0.;p.hp=p.max_hp
				sim.hit_player(p,50.)
				check(is_equal_approx(p.hp,p.max_hp-50.*S.Armor.incoming(p)*L.incoming_factor(active)),"actual armor and set stack")
				p.hp=p.max_hp-50.;p.heal=0.;p.invuln=0.;p.dodge=0.;p.p=Vector3.ZERO;p.move=Vector2(1,0)
				sim.perform(p,3)
				check(is_equal_approx(p.heal,[8.,7.,6.,10.][style]*L.sustain_factor(active)),"actual sustain cooldown")
				p.supplies=[0,0,1];p.hp=p.max_hp-50.;p.heal=0.
				sim.realm_transact=func(_id,_op):return {"supplies":[0,0,0]}
				sim.perform(p,S.Supplies.DRINK)
				check(is_equal_approx(p.heal,S.Supplies.RECOVERY),"tonic recovery unchanged")
				p.p=Vector3.ZERO;p.dodge=0.;p.invuln=0.;p.move=Vector2(1,0);p.travel_lock=0.
				sim.perform(p,4)
				check(is_equal_approx(p.dodge,(1.8-S.Reservoir.dodge_bonus(p.tidal))*S.Progress.factor(p.advancement,2)*L.dodge_factor(active)),"actual dodge cooldown")
				check(is_equal_approx(p.invuln,S.Armguard.guard(p)),"dodge guard unchanged")
				for code in [2,S.Kit.ALTERNATE]:
					p.p=Vector3.ZERO;p.hp=p.max_hp-50.;p.power=0.
					var e:Dictionary={"id":1,"profile":S.Combat.profile(1,0),"p":Vector3(0,0,-1),"home":Vector3.ZERO,"hp":200.,"max_hp":200.,"yaw":0.,"cast":{},"wind":0.,"cd":2.,"sequence":1,"alert":true,"contributors":{},"site":0}
					sim.foes={1:e}
					sim.perform(p,code)
					check(is_equal_approx(p.power,S.Kit.cd(style,2)*S.Progress.factor(p.advancement,1)*L.signature_factor(active)),"actual shared signature "+str([style,rank_,capable,code]))
					var timer:float=p.power
					sim.perform(p,2 if code==S.Kit.ALTERNATE else S.Kit.ALTERNATE)
					check(timer==p.power,"shared timer not reset")
	p.armor=[1,2];check(L.active(p)==0,"unowned chest rejected")
	p.armor=[3,2];p.weapon_choice=[1,2];check(L.active(p)==0,"unowned weapon rejected")
	p.weapon_choice=[3,2];p.commissions=1;check(L.active(p)==0,"tier gate")
	p.commissions=2;p.loadout_view=true
	var view:=L.read(L.packet(0,sim.players),1)
	check(view.roster=={1:4,2:0},"mixed roster only opted in")
	check(not sim.snapshot().players[1].has("gear_set"),"no snapshot schema changed")
	for bad in [[L.FEATURE,0,1,1,5],[L.FEATURE,0,2,1,3,1,4],[L.FEATURE,5,1,1,1],[L.FEATURE,0,1,2,1]]:
		check(L.read(PackedInt32Array(bad),1).is_empty(),"invalid packet")
	p.gear_set=4;p.armor=[1,1];p.weapon_choice=[0,0]
	check(Bag.set_need(p,3)==[6,5] and Bag.set_need(p,2)==[3,2],"aggregate material need")
	p.armor=[3,2];p.weapon_choice=[3,2]
	check(Bag.set_need(p,4)==[0,0] and Bag.set_status(p,4)=="Active","owned and accepted")
	for size in [Vector2(800,600),Vector2(960,540),Vector2(1280,720),Vector2(1920,1080)]:
		var z:=Bag.zoom(size)
		for rank_ in range(1,5):
			var r:=Bag.set_rect(rank_)
			check(Rect2(Vector2.ZERO,size).encloses(Rect2((size-Bag.SIZE*z)*.5+r.position*z,r.size*z)),"card fits")
			for other in range(rank_+1,5):check(not r.intersects(Bag.set_rect(other)),"cards distinct")
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g);await process_frame
	for people in range(5):
		for style in range(4):
			var actor:Node3D=g.FactionArt.create(g,Vector3.ZERO,people,S.STYLES[style])
			var torso:=actor.get_node("Rig/Torso")
			for rank_ in [1,2,3,4,0]:
				S.Armor.equip(actor,L.chest(rank_));L.equip(g,actor,rank_)
				var node:Node=torso.get_node_or_null("MatchedSet")
				check((node!=null)==(rank_>0) and torso.get_meta("matched_set")==rank_,"actual crest attachment/reversion")
				if node:
					L.equip(g,actor,rank_);check(torso.get_node("MatchedSet")==node,"no duplicate crest")
			actor.free()
	g.queue_free();await process_frame
	print("Matched loadouts QA: ",errors," errors; four sets across all classes, actual authority damage/cooldowns/tonics, mixed peer, malformed packet, material planner, bounds, and 20 race/class crest variants.")
	quit(2 if errors else 0)
