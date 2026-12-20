extends SceneTree
const S=preload("res://trial_sim.gd")
const T=S.Target
const K=S.Kit
const R=S.Report
const HUD=preload("res://trial_hud.gd")
const F=preload("res://realm_frontier_sim.gd")
const W=preload("res://realm_reservoir_sim.gd")
var errors:=0
func _initialize(): run.call_deferred()
func check(ok:bool,message:String):
	if not ok: errors+=1;push_error(message)
func close(a:float,b:float)->bool: return absf(a-b)<.06
func foe(id:int,pos:Vector3,hp:=500.)->Dictionary:
	return {"id":id,"p":pos,"home":pos,"hp":hp,"max_hp":500.,"profile":S.Combat.profile(2,0),"yaw":0.,"wind":0.,"cast":{},"cd":90.,"sequence":0}
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args(): quit(3);return
	check(T.decode(T.encode(K.ALTERNATE,1))==Vector2i(K.ALTERNATE,1) and T.decode(T.encode(K.ALTERNATE,T.MAX_ID))==Vector2i(K.ALTERNATE,T.MAX_ID),"bounded alternate target")
	check(T.encode(K.ALTERNATE,T.MAX_ID+1)==0 and T.decode(T.ALT_BASE)==Vector2i.ZERO and T.decode(T.ALT_BASE-T.MAX_ID-1)==Vector2i.ZERO,"malformed alternate target")
	check(T.decode(T.encode(2,1))==Vector2i(2,1) and T.decode(T.encode(1,T.MAX_ID))==Vector2i(1,T.MAX_ID),"unchanged legacy codec")
	check(not S.Gear.is_action(K.ALTERNATE) and not S.Choices.is_action(K.ALTERNATE) and not S.Armor.is_action(K.ALTERNATE) and not S.Progress.is_action(K.ALTERNATE) and K.ALTERNATE not in [S.Recall.ACTION,S.Supplies.DRINK,S.Supplies.BREW,S.Dial.FORGE,11,12,13],"alternate never collides with existing action IDs")
	var sim:=S.new()
	sim.add_player(1,"Signature QA",0,0);sim.add_player(2,"Ally",1,1);sim.add_player(3,"Downed",2,2)
	sim.phase="wave";sim.wave=1
	var f:=F.new();var w:=W.new()
	for p in sim.players.values():
		f.receive_player(p.duplicate(true));w.receive_player(p.duplicate(true))
	f.frontier_state=S.Frontier.SURGE;w.reservoir_state=S.Reservoir.PUMPS
	for arena in [sim,f,w]:
		var p:Dictionary=arena.players[1];var ally:Dictionary=arena.players[2];var down:Dictionary=arena.players[3]
		for person in arena.players.values():
			person.p=Vector3.ZERO;person.travel_lock=0.
		down.hp=0.
		p.armor=[3,2];p.expeditions=1;p.relic=2;p.advancement=[130,1,1,0];p.commissions=2;p.clears=1
		var scale:=K.damage_multiplier(S.sigil_bonus(1)+S.Gear.damage(2)+8)
		for style in range(4):
			p.style=style
			for choice in range(3):
				p.weapon_choice=[3,choice]
				for hp in [500.,200.]:
					p.power=0.;p.invuln=0.;p.hp=20.;ally.hp=20.
					var one:=foe(1,Vector3(1.5,0,0),hp)
					var two:=foe(2,Vector3(2.5,0,0),hp)
					arena.foes={1:one,2:two}
					p.combat_receipts=[]
					var code:=K.ALTERNATE if style==3 else T.encode(K.ALTERNATE,2)
					arena.perform_reported(p,code)
					var receipt:=R.read(p.combat_receipts.back())
					var expected:float=K.alternate_damage(style,hp>300.)*S.Choices.SIGNATURE[choice]*scale
					check(close(hp-two.hp,expected) and one.hp==hp,"actual single-target delta %s/%s/%s/%s"%[arena.phase,style,choice,hp])
					check(receipt.skill==K.ALTERNATE and receipt.result==(R.CAST if style==3 else R.DAMAGE) and close(receipt.damage,expected),"private receipt identifies precise alternate")
					check(close(p.power,K.cd(style,2)*S.Progress.factor(p.advancement,1)) and p.action==2,"existing animation and shared signature CD")
					if style==0:
						check(close(p.invuln,K.BULWARK_GUARD),"warrior guard")
						var before:float=p.hp
						arena.hit_player(p,30.)
						check(p.hp==before,"guard absorbs real enemy hit")
					elif style==3:
						check(p.hp==minf(p.max_hp,82.) and ally.hp==minf(ally.max_hp,82.) and down.hp==0.,"pulse heals living allies only without damage or weapon scaling")
					var old_hp:float=two.hp
					var old_action:int=p.action_id
					arena.perform(p,2)
					arena.perform(p,K.ALTERNATE)
					check(two.hp==old_hp and p.action_id==old_action,"no double cast")
					p.power=0.
					arena.perform(p,2)
					old_action=p.action_id
					arena.perform(p,K.ALTERNATE)
					check(p.action_id==old_action,"normal signature blocks alternate")
		p.style=1;p.power=0.;p.hp=p.max_hp
		arena.foes={1:foe(1,Vector3(2,0,0)),2:foe(2,Vector3(14,0,0))}
		arena.perform(p,T.encode(K.ALTERNATE,2))
		check(p.power==0. and arena.foes[1].hp==500. and arena.foes[2].hp==500.,"out of range no fallback")
		arena.foes.erase(2);arena.perform(p,T.encode(K.ALTERNATE,2))
		check(p.power==0. and arena.foes[1].hp==500.,"stale no fallback")
		p.style=3;p.power=0.;ally.hp=ally.max_hp
		arena.perform(p,K.ALTERNATE)
		check(p.power==0.,"full health no wasted cooldown")
		ally.hp=10.;arena.perform(p,T.encode(K.ALTERNATE,1))
		check(p.power==0. and ally.hp==10.,"reject targeted pulse")
		p.style=1;p.power=0.;p.hp=0.
		arena.perform(p,K.ALTERNATE)
		check(p.power==0.,"downed cast rejected")
		p.hp=p.max_hp;p.travel_lock=1.
		arena.perform(p,K.ALTERNATE)
		check(p.power==0.,"travel lock rejected")
		p.travel_lock=0.
		if arena!=sim:
			p.p=S.Frontier.CAMP if arena==f else S.Reservoir.CAMP
			arena.foes={1:foe(1,p.p+Vector3(1,0,0))}
			arena.perform(p,T.encode(K.ALTERNATE,1))
			check(p.power==0. and arena.foes[1].hp==500.,"protected camp denies alternate")
	var p:Dictionary=sim.players[1]
	sim.managed=true;sim.phase="outpost";p.p=Vector3.ZERO;p.hp=p.max_hp;p.power=0.;p.travel_lock=0.
	p.combat_receipts=[]
	check(sim.action(1,1,K.ALTERNATE),"actual raw alternate queues in town")
	sim.perform_reported(p,p.queued.pop_front())
	check(R.read(p.combat_receipts.back()).result==R.SAFE and p.power==0.,"town receipt does not collide with relic purchase")
	sim.phase="wave";sim.managed=false;p.last_action=0
	p.p=Vector3(12,0,-11);p.style=1;p.power=0.;p.hp=p.max_hp;p.travel_lock=0.
	sim.foes={1:foe(1,Vector3(12,0,-5))}
	sim.perform(p,T.encode(K.ALTERNATE,1))
	check(p.power==0. and sim.foes[1].hp==500.,"pillar blocks lance")
	p.p=Vector3.ZERO
	sim.foes={1:foe(1,Vector3(0,0,12))}
	check(sim.foe_reachable(p.p,sim.foes[1],13.2),"fixture clear")
	sim.perform(p,T.encode(2,1));check(p.power==0.,"normal signature cannot reach 12m")
	sim.perform(p,T.encode(K.ALTERNATE,1));check(p.power>0. and sim.foes[1].hp<500.,"lance actually reaches 12m")
	p.power=0.
	check(sim.action(1,1,T.encode(K.ALTERNATE,1)) and not sim.action(1,1,T.encode(K.ALTERNATE,1)),"sequenced alternate replay guard")
	for width in [640.,960.,1280.,1920.]:
		for i in range(6):
			check(Rect2(Vector2.ZERO,Vector2(width,720)).encloses(HUD.action_rect(Vector2(width,720),i,6)),"six slot bounds")
	for style in range(4):
		check(HUD.ability_name(style,5)==K.ALTERNATE_NAMES[style] and HUD.alternate_help({"style":style,"expeditions":0,"relic":0},3052).contains("Shares 2"),"HUD explains shared CD")
	print("ALTERNATE SIGNATURE QA: %d failures; 72 actual casts across 3 arenas and all classes/choices, guard, ally heal, cooldown, target, range, cover, safe camps, receipts and HUD bounds."%errors)
	quit(2 if errors else 0)
