extends RefCounted
## Private, bounded, transient hunt salvage. Only earned contents become
## durable via the existing realm supply transaction. Never a client item ID.
const FEATURE=370201 # retained for 3020/3021 clients
const TYPED=370222
const BUILD=3022
const Champions=preload("res://realm_champions.gd")
const S=preload("res://realm_supplies.gd")
const Land=preload("res://eldryth_land.gd")
const LIMIT=6
const REACH=3.0
const RANGE=48.0
const REST=1800 # 90 seconds at 20 ticks/s
const RESIN=1
const LEAF=0
const TONIC=2
const OPERATIONS=["gather_dawnleaf","gather_sunresin","recover_tonic"]
const DESCRIPTIONS=["Dawnleaf salvage","Sunresin salvage","Wayfarer tonic salvage"]

static func kind_for(foe:Dictionary)->int:
	# Wild forest creatures bear resin, dusk hunters carry preserved
	# medicinal leaves, and formidable stone guardians leave tonic supplies.
	if foe.has("chapter"): return -1
	if foe.has("champion"): return Champions.SALVAGE[foe.champion]
	match foe.profile.id:
		"forest": return RESIN
		"dusk": return LEAF
		"mitpal": return TONIC if float(foe.get("max_hp",0))>=320. else RESIN
	return -1

static func eligible(foe:Dictionary)->bool:
	return kind_for(foe)>=0

static func point(p:Vector3)->Vector3:
	return Vector3(roundf(p.x*10.)*.1,0,roundf(p.z*10.)*.1)

static func prune(cache:Dictionary,tick:int):
	for id in cache.keys():
		if tick>=int(cache[id].expires): cache.erase(id)

static func award(cache:Dictionary,foe:Dictionary,tick:int)->bool:
	prune(cache,tick)
	var id:int=foe.id
	if not eligible(foe) or cache.has(id) or cache.size()>=LIMIT: return false
	cache[id]={"p":point(foe.p),"expires":tick+REST,"kind":kind_for(foe)}
	return true

static func nearest(p:Vector3,cache:Dictionary)->int:
	var result:=0
	var best:=REACH*REACH
	for id in cache:
		var d:=p.distance_squared_to(cache[id].p)
		if d<=best and (d<best or result==0 or int(id)<result):
			result=id
			best=d
	return result

static func packet(p:Vector3,cache:Dictionary,tick:int,outdoors:bool)->PackedInt32Array:
	var raw:=PackedInt32Array([FEATURE])
	if not outdoors: return raw
	for id in cache:
		var drop:Dictionary=cache[id]
		if drop.get("kind",RESIN)!=RESIN or tick>=int(drop.expires) or p.distance_squared_to(drop.p)>RANGE*RANGE: continue
		raw.append_array(PackedInt32Array([id,roundi(drop.p.x*10.),roundi(drop.p.z*10.)]))
	return raw

static func typed_packet(p:Vector3,cache:Dictionary,tick:int,outdoors:bool)->PackedInt32Array:
	var raw:=PackedInt32Array([TYPED])
	if not outdoors: return raw
	for id in cache:
		var drop:Dictionary=cache[id]
		if tick>=int(drop.expires) or p.distance_squared_to(drop.p)>RANGE*RANGE: continue
		raw.append_array(PackedInt32Array([id,roundi(drop.p.x*10.),roundi(drop.p.z*10.),int(drop.kind)]))
	return raw

static func read(raw:PackedInt32Array)->Variant:
	# Null distinguishes unrelated or malformed packets from an empty view.
	if raw.is_empty() or raw[0] not in [FEATURE,TYPED]: return null
	var stride:=4 if raw[0]==TYPED else 3
	if (raw.size()-1)%stride!=0 or raw.size()>1+LIMIT*stride: return null
	var drops:Dictionary={}
	for i in range(1,raw.size(),stride):
		var id:=raw[i]
		var p:=Vector3(float(raw[i+1])*.1,0,float(raw[i+2])*.1)
		var kind:=raw[i+3] if stride==4 else RESIN
		if kind not in [LEAF,RESIN,TONIC] or id<=0 or drops.has(id) or p.x<Land.Wild.WEST or p.x>Land.Wild.EAST or p.z<Land.Wild.NORTH or p.z>Land.Wild.SOUTH: return null
		drops[id]={"p":p,"kind":kind}
	return drops

static func hint(p:Vector3,cache:Dictionary,stock:Array)->String:
	var id:=nearest(p,cache)
	if id==0 or not S.valid(stock): return ""
	var kind:int=cache[id].get("kind",RESIN)
	return S.NAMES[kind]+" pouch full" if stock[kind]>=S.LIMITS[kind] else "E   Recover "+S.NAMES[kind]+"  •  Personal salvage"

static func create(g,p:Vector3,height:Callable,kind:=RESIN,title:="")->Dictionary:
	var at:=p
	at.y=float(height.call(at))
	var root:Node3D=g.node(g.world,at)
	var body:Node3D=g.node(root,Vector3.ZERO)
	var tint:Color=S.COLORS[kind]
	# Different silhouettes, not just a change of color.
	match kind:
		LEAF:
			g.box(body,Vector3(0,.14,0),Vector3(.83,.26,.62),Color("#776744"))
			for i in range(5):
				var a:=i*TAU/5.
				var leaf:MeshInstance3D=g.ball(body,Vector3(cos(a)*.23,.29+float(i%2)*.11,sin(a)*.23),.24,tint)
				leaf.scale=Vector3(.48,.30,1.3)
				leaf.rotation.y=a
			g.box(body,Vector3(0,.29,0),Vector3(.09,.13,.71),Color("#e2c7a2"))
		RESIN:
			for i in range(4):
				var angle:=float(i)*TAU/4.
				var piece:MeshInstance3D=g.box(body,Vector3(cos(angle)*.38,.17,sin(angle)*.38),Vector3(.30,.27,.55),Color("#564333"))
				piece.rotation.y=-angle
			for i in range(3):
				var gem:MeshInstance3D=g.ball(body,Vector3((i-1)*.22,.28+float(i%2)*.18,.03),.20,tint,true)
				gem.scale=Vector3(.75,1.2,.75)
		TONIC:
			g.box(body,Vector3(0,.15,0),Vector3(.85,.28,.64),Color("#364c52"))
			g.box(body,Vector3(0,.31,0),Vector3(.90,.08,.69),Color("#b69c6c"))
			for side in [-1.,1.]:
				g.box(body,Vector3(side*.31,.28,0),Vector3(.08,.2,.72),Color("#b69c6c"))
			g.cylinder(body,Vector3(0,.52,0),.19,.23,.42,tint)
			g.cylinder(body,Vector3(0,.79,0),.10,.10,.16,Color("#b69c6c"))
			g.ball(body,Vector3(0,.57,.145),.12,tint,true)
	g.cylinder(root,Vector3(0,.055,0),.58,.58,.045,tint,true)
	var light:=OmniLight3D.new()
	root.add_child(light)
	light.position.y=.75
	light.light_color=tint
	light.light_energy=.8
	light.omni_range=2.6
	var label:Label3D=g.floating(root,Vector3(0,1.35,0),DESCRIPTIONS[kind] if title.is_empty() else title,tint)
	return {"root":root,"label":label}
