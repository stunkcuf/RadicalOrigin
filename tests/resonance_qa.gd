extends SceneTree
const S=preload("res://trial_sim.gd")
const R=S.Resonance
const L=S.Loadouts
const C=S.Counter
const Bag=preload("res://realm_inventory.gd")
var errors:=0
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	if not ok: errors+=1;push_error(msg)
func foe(id:int,p:Vector3)->Dictionary:
	return {"id":id,"profile":S.Combat.profile(1,0),"p":p,"home":p,"hp":500.,"max_hp":500.,"yaw":PI,"cast":S.Combat.cast("root",p,p),"wind":.05,"cd":2.,"sequence":1,"alert":true,"contributors":{},"site":0}
func equip(p:Dictionary,rank_:int):
	p.commissions=2;p.armor=[3,L.chest(rank_)];p.weapon_choice=[3,L.weapon(rank_)];p.relics=7;p.relic=R.RELICS[rank_]
	p.advancement=[300,0,0,0];p.advancement[R.RANK_INDEX[rank_]]=2
	p.loadout_view=true;p.counter_view=true;p.resonance_view=true
func open_counter(sim,p:Dictionary,e:Dictionary):
	p.p=e.p+Vector3(0,0,1);p.hp=p.max_hp-20.;p.basic=0.;p.dodge=0.;p.heal=3.;p.invuln=0.;p.travel_lock=0.;p.move=Vector2(0,-1)
	p.last_input_tick=sim.tick
	C.clear(p);sim.perform(p,4);sim.step()
func damage(p:Dictionary)->float:
	return S.Kit.base_damage(p.style,1)*S.Progress.factor(p.advancement,0)*S.Weapon.factor(p)*S.Choices.factor(p,1)*S.Kit.damage_multiplier(S.sigil_bonus(p.expeditions)+S.Gear.damage(p.relic)+S.Armor.damage(p))
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args():quit(3);return
	var sim:=S.new();sim.realm=true;sim.managed=true;sim.add_player(1,"Aster",4,1);sim.add_player(2,"Rook",0,1);sim.phase="wave";sim.wave=1
	var p:Dictionary=sim.players[1];var old:Dictionary=sim.players[2]
	old.p=Vector3(14,0,14);old.invuln=100.
	for style in range(4):
		p.style=style
		for rank_ in range(1,5):
			equip(p,rank_)
			p.max_hp=S.base_hp(style)+S.ward_bonus(p.commissions)+S.Gear.health(p.relic)
			check(R.active(p)==rank_,"Valid resonance "+str([style,rank_]))
			for capability in ["counter_view","loadout_view","resonance_view"]:
				p[capability]=false;check(R.active(p)==0,"Missing capability "+capability);p[capability]=true
			p.advancement[R.RANK_INDEX[rank_]]=1;check(R.active(p)==0,"Rank one denied");p.advancement[R.RANK_INDEX[rank_]]=2
			p.relic=0;check(R.active(p)==0,"Unequipped relic");p.relic=R.RELICS[rank_]
			p.relics=0;check(R.active(p)==0,"Unowned relic");p.relics=7
			var e:=foe(1,Vector3.ZERO);var other:=foe(2,Vector3(0,0,-2));other.cast={};other.wind=0.
			sim.foes={1:e,2:other}
			open_counter(sim,p,e)
			check(C.ready(p,e,sim.tick),"Real dodge opening "+str([style,rank_]))
			var hp:float=p.hp;var sustain:float=p.heal;var dodge:float=p.dodge
			sim.perform_reported(p,S.Target.encode(1,other.id))
			check(C.ready(p,e,sim.tick) and p.hp==hp and p.heal==sustain and p.dodge==dodge,"Other foe no refund")
			var base:=damage(p)
			p.basic=0.
			sim.perform_reported(p,S.Target.encode(1,e.id))
			check(is_equal_approx(e.hp,500.-base*R.counter_factor(rank_)),"Actual boosted HP delta "+str([style,rank_,e.hp,base]))
			check(is_equal_approx(p.hp,minf(p.max_hp,hp+12.) if rank_==1 else hp),"Ward once")
			check(is_equal_approx(p.heal,maxf(0.,sustain-1.25) if rank_==2 else sustain),"Sustain/tonic refund")
			check(is_equal_approx(p.dodge,maxf(0.,dodge-.45) if rank_==3 else dodge),"Dodge refund")
			check(p.counter.state==C.USED,"Token consumed")
			hp=p.hp;sustain=p.heal;dodge=p.dodge
			p.basic=0.;sim.perform_reported(p,S.Target.encode(1,e.id))
			check(p.hp==hp and p.heal==sustain and p.dodge==dodge and is_equal_approx(e.hp,500.-base*(R.counter_factor(rank_)+1.)),"No second resonance")
			# Same gear, no negotiated new capability: +20% and nothing else.
			p.resonance_view=false;e=foe(1,Vector3.ZERO);sim.foes={1:e};open_counter(sim,p,e)
			hp=p.hp;sustain=p.heal;dodge=p.dodge
			sim.perform_reported(p,S.Target.encode(1,e.id))
			check(is_equal_approx(e.hp,500.-base*C.BONUS) and p.hp==hp and p.heal==sustain and p.dodge==dodge,"Legacy exact counter")
	p.resonance_view=true
	equip(p,4)
	equip(old,4);old.resonance_view=false
	var view:=R.read(R.packet(0,sim.players),1)
	check(view.get("roster",{})=={1:4,2:0},"Mixed negotiated roster")
	check(not sim.snapshot().players[1].has("resonance"),"No base wire change")
	for bad in [[R.FEATURE,0,1,1,5],[R.FEATURE,0,2,1,3,1,4],[R.FEATURE,5,1,1,1],[R.FEATURE,0,1,2,1],[R.FEATURE,0,9,1,1]]:
		check(R.read(PackedInt32Array(bad),1).is_empty(),"Reject malformed packet")
	p.gear_set=0;p.relics=0;p.relic=0;p.armor=[0,0];p.weapon_choice=[0,0];p.resonance=0
	check(Bag.resonance_need(p,4)==[9,5] and Bag.resonance_need(p,1)==[7,4],"Full cost includes relic and matched chest/weapon")
	check(Bag.resonance_status(p,4,[300,1,0,0]).contains("Train"),"Training blocker")
	check(Bag.resonance_status(p,4,[300,2,0,0]).contains("Forge"),"Relic blocker")
	for size in [Vector2(800,600),Vector2(960,540),Vector2(1280,720),Vector2(1920,1080)]:
		var z:=Bag.zoom(size)
		var rect:=Bag.RESONANCE_RELIC
		check(Rect2(Vector2.ZERO,size).encloses(Rect2((size-Bag.SIZE*z)*.5+rect.position*z,rect.size*z)),"Relic button bounds")
		check(not rect.intersects(Bag.TRACK) and not rect.intersects(Bag.PRIMARY),"Button nonoverlap")
	var font:=ThemeDB.fallback_font
	for rank_ in range(1,5):
		var line:String=R.NAMES[rank_]+" • "+R.EFFECTS[rank_]
		check(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x<586.,"Resonance line fits "+line)
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g);await process_frame
	for people in range(5):
		for style in range(4):
			var actor:Node3D=g.FactionArt.create(g,Vector3.ZERO,people,S.STYLES[style])
			var torso:Node=actor.get_node("Rig/Torso")
			for rank_ in [1,2,3,4,0]:
				L.equip(g,actor,rank_);R.equip(g,actor,rank_)
				var node:Node=torso.get_node_or_null("ResonantClasp")
				check((node!=null)==(rank_>0),"Actual clasp build/removal")
				if node: R.equip(g,actor,rank_);check(torso.get_node("ResonantClasp")==node,"No duplicate clasp")
			actor.free()
	g.queue_free();await process_frame
	print("Resonance QA: ",errors," errors; all four styles and techniques, real warnings/counters, exact HP/cooldowns, no duplicate refund, legacy +20%, strict packets, cost planner, layout and 20 race/class clasps.")
	quit(2 if errors else 0)
