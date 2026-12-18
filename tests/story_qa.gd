extends SceneTree
## Stage encounters, then use authoritative actions and ordinary cooldowns.
## Exit codes are intentional. Release exports can omit GDScript asserts.
const FILE="user://story-fixture.json"
var api
var w
var db
var seq:=0
var keys:Dictionary={}

func act(id:int,code:int)->bool:
	seq+=1
	return w.action(id,seq,code)

func verify()->int:
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE): return 1
	api=load("res://trial_runtime.gd")
	var story=api.Sim.Story
	db=api.Store.new()
	if not db.open(FILE): return 2
	var a:Dictionary=db.create("Aelia",4,2)
	var b:Dictionary=db.create("Flint",2,0)
	keys={2:a.hash,3:b.hash}
	var old:Dictionary=api.Store.read_json(FILE)
	old.version=9
	for profile in old.profiles.values(): profile.erase("story")
	old.profiles[a.hash].aether=7
	var raw:=JSON.stringify(old)
	if not api.Store.atomic_bytes(FILE,raw.to_utf8_buffer()) or not db.open(FILE): return 3
	w=api.World.new()
	w.realm_transact=func(id,op):return db.transact(keys[id],op)
	if not w.add_player(2,"Aelia",4,2) or not w.add_player(3,"Flint",2,0): return 4
	var p:Dictionary=w.players[2]
	var ally:Dictionary=w.players[3]
	w.apply_profile(p,db.resume(a.key).profile)
	if act(2,11) or not db.transact(a.hash,"story_0_2048").is_empty(): return 5
	if not act(2,5): return 6
	w.step()
	if p.story!=story.EMPTY: return 7
	var total:=0
	for i in [1,0,5,2,4,3,6]:
		var town:Vector3=story.Land.SITES[i]
		p.p=town+story.GUIDE
		if not act(2,5): return 8
		w.step()
		if p.story[i]!=story.TALK: return 9
		for s in story.SHARDS:
			p.p=town+s
			if not act(2,5): return 10
			w.step()
		if p.story[i]!=1024+7: return 11
		for j in range(story.Lore.REGIONS[i].count):
			p.p=story.home(i,j)+Vector3.RIGHT*2
			p.hp=p.max_hp
			if total==0: ally.p=p.p
			w.step()
			if total==0 and not act(3,1): return 12
			for tick in range(600):
				if p.hp<=0: return 13
				if tick%4==0:
					if p.hp<p.max_hp*.67 and p.heal<=0: act(2,3)
					elif p.power<=0: act(2,2)
					elif p.basic<=0: act(2,1)
				w.step()
				if tick%10==0:
					var decoded:Dictionary=api.Protocol.decode(api.Protocol.encode(w.snapshot_for(2)))
					if decoded.is_empty() or decoded.players[2].has("story"): return 14
				if p.story[i]&(8<<j):
					if tick==0: return 15
					break
			if not p.story[i]&(8<<j): return 16
			if total==0:
				if ally.story[i]!=8: return 17
				ally.p=Vector3.ZERO
			total+=1
		if not story.ready(p.story[i],i): return 18
		p.p=town+story.GUIDE
		var before:int=p.aether
		for k in range(2):
			if not act(2,5): return 19
			w.step()
		if p.aether!=before+2 or not p.story[i]&story.CLAIM: return 20
	if not act(2,13): return 21
	w.step()
	if act(2,11) or p.story[7]!=3 or p.aether!=21 or ally.aether!=0: return 22
	if not db.open(FILE) or db.resume(a.key).profile.story!=p.story or db.resume(b.key).profile.story!=ally.story: return 23
	if FileAccess.get_file_as_string(FILE+".v9-"+raw.sha256_text().left(12)+".bak")!=raw: return 24
	var packet:PackedInt32Array=api.Protocol.encode_map(w.personal[2],p.story)
	if api.Protocol.decode_map(packet).story!=p.story: return 25
	packet[-1]=4
	if not api.Protocol.decode_map(packet).is_empty(): return 26
	print("PASS: ",total," guardians, shared credit, 21 fragments, 7 rewards, ending locked, private progress, byte-exact v9 backup and reload")
	return 0

func _initialize():
	var result:=verify()
	if w!=null: w.close()
	if result!=0: push_error("story QA stage "+str(result))
	quit(result)
