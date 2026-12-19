extends SceneTree
const S=preload("res://trial_sim.gd")
const R=preload("res://reach_art.gd")
const World=preload("res://realm_world.gd")
const Wire=preload("res://trial_protocol.gd")
const Pages=preload("res://realm_hub_pages.gd")
const Store=preload("res://realm_store.gd")
var db:=Store.new()
var realm:RefCounted
var keys:Dictionary={}
func _initialize():call_deferred("run")
func fail(why:String):
	push_error(why)
	if realm:realm.close()
	quit(2)
func transact(id:int,op:String)->Dictionary:return db.transact(keys[id].sha256_text(),op)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or FileAccess.file_exists("user://density.json"):fail("Fresh isolated store");return
	if not db.open("user://density.json"):fail("Ledger");return
	var named:Array=S.HUNTS+S.WildEncounters.HOMES+S.WildEncounters.PATROL_HOMES
	var seen:Dictionary={}
	for p in S.Ecology.STARTER:
		if not S.Ecology.allowed(p,named) or S.Ecology.home(S.Ecology.cell(p))!=p or seen.has(S.Ecology.cell(p)):fail("Basin home "+str(p));return
		seen[S.Ecology.cell(p)]=true
		var h:=R.height_at(p)
		if h<.7:fail("Dry starter habitat");return
		for off in [Vector3(5,0,0),Vector3(-5,0,0),Vector3(0,0,4),Vector3(0,0,-4)]:
			if R.height_at(p+off)<.35 or absf(R.height_at(p+off)-h)>4.8:fail("Starter orbit "+str(p));return
	for c in S.Herbs.BASIN_GROVES:
		var p:Vector3=S.Herbs.point(c)
		var h:=R.height_at(p)
		if not S.Herbs.valid(c) or S.Herbs.STARTERS.has(c) or h<.8 or S.Herbs.cell(p)!=c:fail("Basin grove");return
		for off in [Vector3(2,0,0),Vector3(-2,0,0),Vector3(0,0,2),Vector3(0,0,-2)]:
			if absf(R.height_at(p+off)-h)>1.2:fail("Resource slope");return
	var sites:Dictionary={}
	var origin:=Vector3(-1042.83,0,-1665.92)
	var dest:Vector3=S.Land.SITES[1]+S.Land.Sites.REST
	var gaps:=0
	var longest:=0
	for j in range(51):
		var hits:Dictionary=S.Ecology.candidates(origin.lerp(dest,j/50.),named)
		if hits.is_empty():gaps+=1;longest=maxi(longest,gaps)
		else:gaps=0
		sites.merge(hits)
	if sites.size()<14 or longest>12:fail("Density "+str(sites.size())+" gap "+str(longest));return
	print("PASS: ",seen.size()," real dry basin habitats; ",S.Herbs.BASIN_GROVES.size()," real terrain-checked wild resources; ",sites.size()," distinct habitats along formerly sparse 954m leg; longest empty sample run ",longest)
	realm=World.new()
	realm.realm_transact=transact
	var sim:RefCounted=realm.zones[0]
	for id in range(2,10):
		var entry:=db.create("Traveler"+str(id),id%5,0)
		if entry.is_empty() or not realm.add_player(id,entry.profile.name,id%5,0):fail("Eight admitted");return
		keys[id]=entry.key
		sim.apply_profile(realm.players[id],entry.profile)
		realm.players[id].p=origin
	# Explicit visibility fixture: six nearby foes including same species,
	# and one distant one. This is not a production or player-moved encounter.
	var foes:Dictionary={}
	for i in range(7):
		var p:=origin+Vector3(5.+float(i)*4.,0,2.) if i<6 else origin+Vector3(180,0,0)
		foes[500+i]={"id":500+i,"profile":S.Combat.profile([1,1,3,3,5,5,1][i],0 if i in [0,1,6] else 1),"p":p,"home":p,"hp":150.,"max_hp":150.,"yaw":0.,"sequence":0,"wind":0.,"cast":{}}
	var legacy:=S.Story.visible(foes,origin)
	var extended:=S.Story.visible(foes,origin,true)
	if legacy.size()!=3 or extended.size()!=6 or extended.has(506):fail("View limits");return
	var frame:Dictionary=realm.snapshot_for(2)
	frame.foes=legacy
	var old:=Wire.encode(frame)
	if Wire.decode(old).is_empty() or Wire.hub_pages(old).size()!=2:fail("Legacy wire");return
	var legacy_assembler:=Pages.new()
	var legacy_pages:=Wire.hub_pages(old)
	if not legacy_assembler.push(legacy_pages[1],-1).is_empty() or legacy_assembler.push(legacy_pages[0],-1).foes.size()!=3:fail("Legacy reorder");return
	frame.foes=extended
	var packet:=Wire.encode(frame)
	if not Wire.decode(packet).is_empty() or Wire.decode(packet,true).foes.size()!=6:fail("Explicit expanded validation");return
	var pages:=Wire.hub_pages(packet,true)
	if pages.size()!=4:fail("Eight-player paging");return
	var assembler:=Pages.new()
	var largest:=0
	for i in [3,1,0,2]:
		largest=maxi(largest,var_to_bytes(pages[i]).size())
		var result:=assembler.push(pages[i],-1)
		if i!=2 and not result.is_empty():fail("Partial published");return
		if i==2 and (result.is_empty() or result.foes.size()!=6 or result.players.size()!=8):fail("Complete frame");return
	if largest>1000:fail("Datagram payload "+str(largest));return
	var forged:Array=pages[0].duplicate(true)
	forged[2]=149
	if not assembler.push(forged,-1).is_empty():fail("Malformed page");return
	var bad:=Wire.hub_pages(packet,true)
	bad[1][3][0]=bad[0][3][0]
	for i in range(bad.size()):
		if not assembler.push(bad[i],-1).is_empty():fail("Duplicate foe ID");return
	print("PASS: legacy 3 unique species vs negotiated 6 including duplicates, 8 player assembler, out-of-order/partial/malformed/duplicate rejection, max serialized page ",largest," bytes")
	# Real authority spawn/harvest + same old wire semantics, no commission.
	var cell:Vector2i=S.Herbs.BASIN_GROVES[0]
	var p:Dictionary=realm.players[2]
	p.p=S.Herbs.point(cell)
	p.expanded_view=true
	sim.tick=20
	sim.update_hunts()
	var mobs:Array=sim.foes.values().filter(func(e):return e.has("wildlife"))
	if mobs.is_empty() or mobs.size()>S.Ecology.CAP:fail("Basin habitat spawn");return
	if not S.Herbs.read(S.Herbs.packet(p,{},sim.tick,true)).nodes.has(cell):fail("Resource view");return
	if not sim.herb_use(p) or p.supplies[S.Herbs.kind(cell)]!=1 or p.commission_active:fail("Independent harvest");return
	if not sim.herb_use(p) or p.supplies[S.Herbs.kind(cell)]!=1:fail("Double gather");return
	var reopened:=Store.new()
	if not reopened.open("user://density.json") or reopened.resume(keys[2]).profile.supplies[S.Herbs.kind(cell)]!=1:fail("Retained resource");return
	realm.close()
	print("PASS: locally activated habitat; actual nonquest resource replicated, atomic shared harvest and durable v11 stock")
	quit()
