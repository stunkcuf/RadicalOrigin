extends SceneTree
## Ledger and UI projection regression. Do not read any real player keys.
const FILE="user://inventory-fixture.json"

func verify()->int:
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists(FILE): return 1
	var api=load("res://trial_runtime.gd")
	var bag=load("res://realm_inventory.gd")
	var db=api.Store.new()
	if not db.open(FILE): return 2
	var a:Dictionary=db.create("Finch",4,2)
	var other:Dictionary=db.create("Witness",0,1)
	if a.is_empty() or other.is_empty() or not bag.stacks(a.profile,[]).is_empty(): return 3
	if not db.record_expedition([a.hash]): return 4
	var p:Dictionary=db.transact(a.hash,"accept")
	for i in range(1,4):
		p=db.transact(a.hash,"harvest")
		var row:Dictionary=bag.stacks(p,p.story)[0]
		if row.id!="ore" or row.n!=i or row.route!="commission": return 5
	if not db.transact(a.hash,"harvest").is_empty(): return 6
	p=db.transact(a.hash,"craft")
	if p.ore or bag.stacks(p,p.story)[0].id!="seal": return 7
	p=db.transact(a.hash,"deliver")
	if p.seal or p.aether!=3 or bag.stacks(p,p.story).size()!=1: return 8
	if not db.transact(a.hash,"relic_2").is_empty() or db.resume(a.key).profile!=p: return 9
	for field in ["clears","heartwood","tidal","atlas"]:
		var advanced:Dictionary=p.duplicate(true)
		advanced[field]=10 if field=="atlas" else 1
		if not api.Gear.change(advanced,2) or advanced.aether!=0 or advanced.relic!=2: return 10
	var prior:Dictionary=p.duplicate(true)
	prior.relics=2
	if not api.Gear.change(prior,2) or prior.aether!=3: return 11
	print("PASS: three ores become one seal, delivery consumes it. Ashglass + delivery blocked. Existing ownership and four alternative feats work")
	var story=api.Sim.Story
	var guide=api.Wayfinder
	for i in range(7):
		var town:Vector3=api.Sim.Land.SITES[i]
		var frame:Dictionary={"phase":"outpost","story":p.story,"towns":127}
		if guide.story_route(frame,town).p!=town+story.GUIDE: return 12
		p=db.transact(a.hash,"story_%d_1024"%i)
		for j in range(3+int(story.Lore.REGIONS[i].count)):
			frame.story=p.story
			var goal:Dictionary=guide.story_route(frame,town)
			if j<3 and goal.p-town not in story.SHARDS: return 13
			if j>=3 and not goal.get("hostile",false): return 14
			p=db.transact(a.hash,"story_%d_%d"%[i,1<<j])
			if p.is_empty(): return 15
		frame.story=p.story
		if guide.story_route(frame,town).p!=town+story.GUIDE or bag.stacks(p,p.story)[0].n!=3: return 16
		p=db.transact(a.hash,"story_%d_2048"%i)
		if bag.stacks(p,p.story)[0].id=="memory": return 17
		if i==0:
			p=db.transact(a.hash,"relic_2")
			if p.is_empty() or p.aether!=2 or p.relic!=2: return 18
			if db.transact(a.hash,"relic_0").is_empty(): return 19
			p=db.transact(a.hash,"relic_2")
			if p.aether!=2: return 20
	print("PASS: all seven chapter routes, claimed memory removed, first claim unlocks Prism without double spend")
	for op in ["bloom_0","bloom_1","remember"]:
		p=db.transact(a.hash,op)
	if bag.stacks(p,p.story)[0].n!=2: return 21
	p=db.transact(a.hash,"riverstride")
	if bag.stacks(p,p.story).map(func(it):return it.id)!=["aether","boots","relic2"]: return 22
	var reopened=api.Store.new()
	if not reopened.open(FILE) or reopened.resume(a.key).profile!=p or reopened.resume(other.key).profile!=other.profile: return 23
	print("PASS: Sunweave consumed for boots, reloaded personal inventory, second hero unchanged")
	return 0

func _initialize():
	var code:=verify()
	if code: push_error("Inventory test "+str(code))
	quit(code)
