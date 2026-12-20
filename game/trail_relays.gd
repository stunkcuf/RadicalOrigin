extends RefCounted
## Three original, optional roadside signal shelters. Shared transient puzzle
## state; each authenticated signal contributor can claim once. The only
## durable transaction is the normal material/tonic award.
const S=preload("res://realm_supplies.gd")
const BUILD=3057
const FEATURE=370281
const CAPABILITY=370283
const POINTS=[Vector3(87,0,34),Vector3(204,0,-399),Vector3(-408,0,-1522)]
const NAMES=["Bellstone Signal Shelter","Eastbank Signal Shelter","Northroad Signal Shelter"]
const KINDS=[2,0,1]
const TINTS=[Color("#82e7d7"),Color("#a8dc8b"),Color("#efba7d")]
const WEST=0
const EAST=1
const CACHE=2
const READY=3
const RESTING=4
const REACH=2.8
const RANGE=60.
const WINDOW=480 # 24s for the second post.
const OPEN=480 # 24s to recover the unlocked cache.
const REST=3600 # 180s shared rest, same as existing landmarks.
const CLEARANCE=38. # includes the 24m ecology leash and puzzle footprint.
const TICKS_PER_SECOND=20

static func point(site:int,part:int)->Vector3:
	return POINTS[site]+Vector3(-6. if part==WEST else 6. if part==EAST else 0.,0,0.)

static func clear(p:Vector3,radius:=CLEARANCE)->bool:
	for at in POINTS:
		if p.distance_squared_to(at)<radius*radius: return true
	return false

static func interaction(p:Vector3)->Vector2i:
	for i in range(POINTS.size()):
		for part in [WEST,EAST,CACHE]:
			if p.distance_squared_to(point(i,part))<=REACH*REACH: return Vector2i(i,part)
	return Vector2i(-1,-1)

static func current(states:Dictionary,site:int,tick:int)->Dictionary:
	var old:Dictionary=states.get(site,{})
	if int(old.get("until",0))>tick:return old
	# Once any reward is committed, expiry of the remaining claims cannot
	# reopen the puzzle before the first winner's normal rest interval.
	if int(old.get("rest_until",0))>tick:return {"mask":RESTING,"until":old.rest_until}
	return {"mask":0,"until":0}

static func light(states:Dictionary,site:int,part:int,tick:int,owner:Variant)->bool:
	var state:=current(states,site,tick)
	var mask:int=state.mask
	if part not in [WEST,EAST] or mask>=READY or mask&(1<<part): return false
	var next:=mask|(1<<part)
	var eligible:Dictionary=state.get("eligible",{}).duplicate()
	eligible[owner]=true
	# Two switches bound eligibility to at most two actual actors. A solo
	# player activating both switches receives only one personal claim.
	states[site]={"mask":next,"until":tick+OPEN if next==READY else int(state.until) if mask else tick+WINDOW,"eligible":eligible,"claimed":{}}
	return true

static func can_recover(state:Dictionary,owner:Variant)->bool:
	return state.mask==READY and state.get("eligible",{}).has(owner) and not state.get("claimed",{}).has(owner)

static func recovered(states:Dictionary,site:int,tick:int,owner:Variant):
	var state:=current(states,site,tick)
	if not can_recover(state,owner):return
	state.claimed[owner]=true
	if not state.has("rest_until"):state.rest_until=tick+REST
	if state.claimed.size()==state.eligible.size():
		states[site]={"mask":RESTING,"until":state.rest_until}

static func revoke(states:Dictionary,owner:Variant,tick:int):
	# Character deletion revokes the old hero's pending claim even if the
	# invitation is reused. Keep any already-committed rest interval.
	for site in states.keys():
		var state:=current(states,site,tick)
		if state.mask in [1,2,READY] and state.get("eligible",{}).has(owner):
			if state.get("claimed",{}).has(owner):continue
			state.eligible.erase(owner)
			if state.mask==READY and state.claimed.size()==state.eligible.size():
				states[site]={"mask":RESTING,"until":state.get("rest_until",state.until)}

static func packet(p:Vector3,states:Dictionary,tick:int,outdoors:bool,owner:Variant=null)->PackedInt32Array:
	var result:=PackedInt32Array([FEATURE])
	if not outdoors: return result
	for i in range(POINTS.size()):
		if p.distance_squared_to(POINTS[i])>RANGE*RANGE: continue
		var state:=current(states,i,tick)
		var mask:int=state.mask
		var until:int=state.until
		# Preserve the existing wire shape and state codes, including 3057+
		# clients. A closed/resting cache for spectators or prior claimants
		# is personal presentation, not depletion of the other hero's cache.
		if owner!=null and mask==READY and not can_recover(state,owner):
			mask=RESTING
			until=int(state.get("rest_until",state.until))
		var seconds:=ceili(float(maxi(0,until-tick))/TICKS_PER_SECOND)
		result.append_array(PackedInt32Array([i,mask,seconds]))
	return result

static func read(p:PackedInt32Array)->Variant:
	if p.is_empty() or p[0]!=FEATURE or (p.size()-1)%3!=0 or p.size()>1+3*POINTS.size(): return null
	var view:Dictionary={}
	for i in range(1,p.size(),3):
		var site:=p[i]
		var mask:=p[i+1]
		var seconds:=p[i+2]
		if site<0 or site>=POINTS.size() or view.has(site) or mask<0 or mask>RESTING or seconds<0 or (mask==0)!=(seconds==0): return null
		var max_seconds:=REST/TICKS_PER_SECOND if mask==RESTING else OPEN/TICKS_PER_SECOND
		if seconds>max_seconds: return null
		view[site]={"mask":mask,"seconds":seconds}
	return view

static func hint(p:Vector3,view:Dictionary,stock:Array)->String:
	var hit:=interaction(p)
	var site:=hit.x
	if site<0:
		for k in view:
			if p.distance_squared_to(POINTS[k])<16.*16.: site=k;break
	if not view.has(site): return ""
	var state:Dictionary=view[site]
	var mask:int=state.mask
	var secs:int=state.seconds
	if mask==RESTING: return "Signal shelter • no cache available • check in %ds"%secs
	if mask==READY:
		if hit.y==CACHE:
			if not S.valid(stock): return ""
			return S.NAMES[KINDS[site]]+" pouch full" if stock[KINDS[site]]>=S.LIMITS[KINDS[site]] else "E   Recover your "+S.NAMES[KINDS[site]]+" • %ds"%secs
		return "Your cache unlocked • recover supplies in %ds"%secs
	if hit.y in [WEST,EAST] and not mask&(1<<hit.y):
		return "E   Light "+("west" if hit.y==WEST else "east")+" signal"+(" • %ds"%secs if mask else "")
	if mask==0: return "Signal shelter • light both signal posts"
	return ("West" if mask==1 else "East")+" lit • light the other post • %ds"%secs

static func art(g:Node,sample:Callable)->Array:
	var result:Array=[]
	for i in range(POINTS.size()):
		var origin:Vector3=POINTS[i]
		var root:Node3D=g.node(g.world,origin)
		root.name="SignalShelter"+str(i)
		root.hide()
		var color:Color=TINTS[i]
		var stone:=Color("#4b5961")
		var metal:=Color("#a59476")
		var lights:Array=[]
		for part in [WEST,EAST]:
			var at:=point(i,part)
			var post:Node3D=g.node(root,at-origin+Vector3.UP*float(sample.call(at)))
			g.cylinder(post,Vector3.UP*.23,.67,.84,.46,stone)
			g.box(post,Vector3.UP*1.42,Vector3(.62,2.35,.62),stone)
			g.ring(post,Vector3.UP*2.34,.51,metal)
			g.ring(post,Vector3.UP*.08,REACH,metal.darkened(.18))
			g.RegionArt.gem(g,post,Vector3.UP*2.74,.33,.76,metal,false)
			var light:Node3D=g.node(post,Vector3.ZERO)
			g.RegionArt.gem(g,light,Vector3.UP*2.74,.41,.88,color,true)
			g.ring(light,Vector3.UP*.10,REACH,color)
			light.hide()
			lights.append(light)
			var tag:Label3D=g.floating(post,Vector3.UP*3.52,"West signal" if part==WEST else "East signal",color)
			tag.visibility_range_end=18.
		var central:Node3D=g.node(root,Vector3.UP*float(sample.call(origin)))
		g.box(central,Vector3.UP*.23,Vector3(2.20,.46,1.55),stone)
		g.box(central,Vector3.UP*.68,Vector3(1.56,.53,1.12),metal)
		var closed:Node3D=g.node(central,Vector3.ZERO)
		g.box(closed,Vector3.UP*1.0,Vector3(1.68,.20,1.22),stone)
		var unlocked:Node3D=g.node(central,Vector3.ZERO)
		var cover:Node3D=g.box(unlocked,Vector3(0,1.22,-.48),Vector3(1.68,.20,1.22),stone)
		cover.rotation.x=-.75
		g.RegionArt.gem(g,unlocked,Vector3.UP*1.15,.28,.58,S.COLORS[KINDS[i]])
		g.ring(unlocked,Vector3.UP*.12,REACH,color)
		unlocked.hide()
		# Non-solid roof remnants, distinctive by region, with an unobstructed
		# straight route from each pylon to the cache.
		for side in [-1.,1.]:
			var offset:=Vector3(side*2.4,0,2.5)
			var at:=origin+offset
			var pillar:Node3D=g.node(root,offset+Vector3.UP*float(sample.call(at)))
			g.cylinder(pillar,Vector3.UP*.18,.60,.84,.36,stone)
			var h:=2.6+float(i)*.32
			g.box(pillar,Vector3.UP*h*.5,Vector3(.53,h,.62),stone)
			g.box(pillar,Vector3.UP*h,Vector3(.9,.28,.92),metal)
			g.RegionArt.gem(g,pillar,Vector3.UP*(h+.5),.24,.68,color)
		var label:Label3D=g.floating(central,Vector3.UP*2.24,NAMES[i],color)
		label.visibility_range_end=42.
		for child in root.find_children("*","GeometryInstance3D",true,false):
			if child is not Label3D:child.visibility_range_end=100.
		result.append({"root":root,"lights":lights,"closed":closed,"unlocked":unlocked,"label":label})
	return result

static func update(nodes:Array,view:Dictionary):
	for i in range(nodes.size()):
		var item:Dictionary=nodes[i]
		item.root.visible=view.has(i)
		if not view.has(i):continue
		var mask:int=int(view[i].mask)
		for j in range(2):item.lights[j].visible=mask<RESTING and bool(mask&(1<<j))
		item.closed.visible=mask!=READY
		item.unlocked.visible=mask==READY
		item.label.text=NAMES[i]+(" • Open" if mask==READY else " • Resting" if mask==RESTING else "")
