extends SceneTree
const S=preload("res://trial_sim.gd")
const A=S.Armguard
const B=preload("res://realm_inventory.gd")
const Store=preload("res://realm_store.gd")
var errors:=0
func _initialize(): run.call_deferred()
func check(ok:bool,message:String):
	if not ok: errors+=1;push_error(message)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("armguard-"): quit(3);return
	var store:=Store.new();check(store.open("user://armguard.json"),"ledger")
	var first:=store.create("Aster",4,1);var second:=store.create("Rook",2,0)
	var id:String=first.hash;var other:String=second.hash
	check(A.tier(store.profiles[id])==0,"initial travel wraps")
	check(store.record_heartwood([other]),"Heartwood alone")
	check(A.tier(store.profiles[other])==0,"requires Ashglass")
	check(store.record_expedition([id,other]),"actual expedition reward")
	check(A.tier(store.profiles[id])==1 and A.tier(store.profiles[other])==2,"independent earned tiers")
	var sim:=S.new();sim.realm=true;sim.managed=true;sim.phase="outpost"
	sim.add_player(1,"Aster",4,1);sim.phase="wave";sim.wave=1
	var p:Dictionary=sim.players[1]
	var distances:Array=[];var cooldowns:Array=[]
	for rank_ in range(3):
		sim.apply_profile(p,store.profiles[id] if rank_==1 else store.profiles[other])
		p.expeditions=int(rank_>0);p.heartwood=int(rank_==2);p.tidal=0;p.advancement=[0,0,0,0]
		p.p=Vector3.ZERO;p.move=Vector2(1,0);p.hp=100.;p.dodge=0.;p.travel_lock=0.
		sim.perform(p,4)
		check(is_equal_approx(p.invuln,A.GUARD[rank_]),"authoritative dodge protection")
		distances.append(p.p.length());cooldowns.append(p.dodge)
		sim.hit_player(p,20.)
		check(p.hp==100.,"guard prevents damage")
		p.invuln=maxf(0.,p.invuln-.90)
		sim.hit_player(p,20.)
		check(p.hp==(80. if rank_==0 else 100.),"extra guard after .90s")
		p.invuln=0.;sim.hit_player(p,20.)
		check(p.hp==(60. if rank_==0 else 80.),"damage resumes when guard expires")
	check(distances[0]==distances[1] and distances[1]==distances[2] and cooldowns[0]==cooldowns[1] and cooldowns[1]==cooldowns[2],"no range or cooldown exploit")
	check(store.record_tidal([id]),"actual tideglass reward")
	check(A.tier(store.profiles[id])==2,"alternate Concord route")
	var cold:=Store.new();check(cold.open("user://armguard.json"),"cold ledger")
	check(cold.resume(first.key).profile==store.profiles[id] and cold.resume(second.key).profile==store.profiles[other],"both identities cold")
	var g:Node3D=load("res://main.tscn").instantiate();root.add_child(g);await process_frame
	for people in range(5):
		for style in range(4):
			var actor:Node3D=g.FactionArt.create(g,Vector3.ZERO,people,S.STYLES[style])
			var arm:Node3D=actor.get_node(A.PATH)
			for tier_ in [0,1,2]:
				A.equip(g,actor,tier_)
				var cuff:=arm.get_node_or_null("EarnedArmguard")
				check((cuff!=null)==(tier_>0),"left arm cuff attached")
				if cuff!=null:
					check(cuff.get_child_count()==(5 if tier_==1 else 7),"real distinct original mesh count")
					A.equip(g,actor,tier_);check(arm.get_node("EarnedArmguard")==cuff,"idempotent mesh")
					for shape in cuff.get_children():
						check(shape is MeshInstance3D and shape.position.y<-.25 and shape.position.y>-.53,"forearm bounds")
			A.equip(g,actor,0);check(not arm.has_node("EarnedArmguard"),"no ghost cuff")
			actor.free()
	g.queue_free();await process_frame
	p.atlas=S.Atlas.COMPLETE
	var items:=B.equipment(p,3058)
	check(items.size()==11 and items.back().id=="armguard","independent equipment catalog")
	for i in range(items.size()): check(Rect2(Vector2.ZERO,B.SIZE).encloses(B.tile(i,3)),"catalog bounds")
	check(not B.equipment(p,3057).any(func(it):return it.id=="armguard"),"older realm hides slot")
	print("ARMGUARD QA: %d failures; real expedition rewards and cold profiles, all tiers, dodge and damage, twenty avatars, catalog compatibility."%errors)
	quit(2 if errors else 0)
