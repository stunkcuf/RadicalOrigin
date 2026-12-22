extends SceneTree
const S=preload("res://trial_sim.gd")
const C=S.Charms
const DB=preload("res://realm_store.gd")
const Bag=preload("res://realm_inventory.gd")
var checks:=0
var errors:=0
func _initialize():run.call_deferred()
func check(ok:bool,why:String):
	checks+=1
	if not ok:errors+=1;push_error(why)
func near(a:float,b:float)->bool:return absf(a-b)<.006
func foe()->Dictionary:return {"id":1,"p":Vector3(0,0,1),"home":Vector3(0,0,1),"hp":10000.,"max_hp":10000.,"profile":S.Combat.profile(2,0),"yaw":0.,"cast":{},"wind":0.,"cd":90.,"sequence":0}
func claim(db,hash_:String,region:int):
	for bit in range(3+S.Story.Lore.REGIONS[region].count):
		check(not db.transact(hash_,"story_%d_%d"%[region,1<<bit]).is_empty(),"Earn distinct personal evidence/guardian")
	check(not db.transact(hash_,"story_%d_%d"%[region,S.Story.TALK]).is_empty(),"Talk at chapter")
	var op:="story_choice_%d_2"%region if region<6 else "story_%d_%d"%[region,S.Story.CLAIM]
	check(not db.transact(hash_,op).is_empty(),"Claim personal chapter")
	check(db.transact(hash_,op).is_empty(),"No duplicate reward")
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("charm-attunement-"):quit(3);return
	for item in range(1,5):
		for mask in range(128):
			var book:=S.Story.EMPTY.duplicate()
			for i in range(7):
				if mask&(1<<i):book[i]=S.Story.TALK|S.Story.CLAIM|S.Story.complete(i)
			var p:Dictionary={"charm":item,C.FIELDS[item]:1,"story":book}
			var desired:=1+int(bool(mask&(1<<C.SEALS[item][0])))+int(bool(mask&(1<<C.SEALS[item][1])))
			check(C.rank(p,item)==desired,"All valid personal chapter permutations")
			check(C.rank(p,item,book,3147)==1,"Legacy authority base only")
			check(C.rank({},item,book,3148)==0,"Rank cannot grant ownership")
			check(C.rank(p,item,[4095],3148)==1,"Malformed book cannot grant rank")
			check(C.next_region(p,item,book,3148)==(-1 if desired==3 else C.SEALS[item][1] if mask&(1<<C.SEALS[item][0]) else C.SEALS[item][0]),"Track missing exact chapter")
			check(C.next_region(p,item,book,3147)==-1,"Old authority cannot advertise new rank")
			check(not C.goal(p,item,book,3148).is_empty() and not C.effect(p,item,book,3148).is_empty(),"Readable progression")
			p.erase("charm")
			check(C.tonic(p)==0 and C.damage(p)==1. and C.incoming(p)==1. and C.basic(p)==1.,"Stowed charm provides no effect")
		var db:=DB.new()
		check(db.open("user://attunement-%d.json"%item),"Isolated ledger")
		var a:=db.create("Aster",4,2)
		var b:=db.create("Briar",0,3)
		for op in ["accept","harvest","harvest","harvest","craft","deliver"]:check(not db.transact(a.hash,op).is_empty(),"Commission")
		check(db.record_clear([a.hash]) and db.record_heartwood([a.hash]) and db.record_tidal([a.hash]),"Earned slots")
		check(not db.transact(a.hash,"charm_%d"%item).is_empty(),"Owned gear fitted")
		var sim:=S.new();sim.add_player(1,"Aster",4,2);sim.add_player(2,"Briar",0,3)
		sim.managed=true;sim.realm=true;sim.phase="outpost";sim.realm_transact=func(id:int,op:String):return db.transact(a.hash if id==1 else b.hash,op)
		var p:Dictionary=sim.players[1]
		var baseline_damage:=0.
		for tier in range(1,4):
			if tier>1:claim(db,a.hash,C.SEALS[item][tier-2])
			check(C.rank(db.profiles[a.hash],item)==tier,"Durable earned rank")
			check(C.rank(db.profiles[b.hash],item)==0,"No copied rank")
			sim.phase="outpost";sim.apply_profile(p,db.profiles[a.hash]);p.p=Vector3.ZERO
			check(C.rank(p,item)==tier,"Authoritative combat profile rank")
			check(C.rank(p,item,p.story,3147)==1,"Base compatibility estimate")
			check(not p.get("story",[]).is_empty(),"Current story book")
			match item:
				1:
					check(not db.transact(a.hash,"recover_tonic").is_empty(),"Tonic stock")
					sim.apply_profile(p,db.profiles[a.hash]);p.hp=10.;p.heal=0.;var n:int=p.supplies[2];sim.drink(p)
					check(near(p.hp,10.+S.Earned.tonic(p,p.story)+C.TONIC[tier]) and p.supplies[2]==n-1,"Actual tonic rank effect and cost")
				2:
					sim.phase="wave";sim.wave=1;p.basic=0.;sim.foes={1:foe()}
					if tier==1:
						p.charm=0;sim.perform(p,S.Target.encode(1,1));baseline_damage=10000.-sim.foes[1].hp;p.charm=2;p.basic=0.;sim.foes={1:foe()}
					sim.perform(p,S.Target.encode(1,1))
					check(baseline_damage>0. and near(10000.-sim.foes[1].hp,baseline_damage*C.DAMAGE[tier]),"Actual damage rank effect")
				3:
					sim.phase="wave";p.hp=100.;p.invuln=0.;sim.hit_player(p,50.)
					check(near(p.hp,100.-50.*C.INCOMING[tier]),"Actual defense rank effect")
				4:
					sim.phase="wave";sim.wave=1;p.basic=0.;sim.foes={1:foe()};sim.perform(p,S.Target.encode(1,1))
					check(near(p.basic,S.Kit.cd(p.style,1)*S.Earned.basic(p,p.story)*C.BASIC[tier]),"Actual tempo rank effect")
			var reload:=DB.new();check(reload.open("user://attunement-%d.json"%item),"Cold reload")
			var r:Dictionary=reload.resume(a.key).profile
			check(C.current(r)==item and C.rank(r,item)==tier and r.story==db.profiles[a.hash].story,"Cold rank from same v17 record")
		var old:Dictionary=db.profiles[a.hash].duplicate(true)
		check(not db.transact(a.hash,"charm_0").is_empty(),"Free stow")
		check(C.current(db.profiles[a.hash])==0 and C.rank(db.profiles[a.hash],item)==3,"Mastery preserved after stow")
		check(not db.transact(a.hash,"charm_%d"%item).is_empty(),"Free re-equip")
		check(db.profiles[a.hash]==old,"No extra currency, XP or changed story upon refit")
	print("Regional charm attunement checks: ",checks," failures: ",errors)
	quit(0 if errors==0 else 1)
