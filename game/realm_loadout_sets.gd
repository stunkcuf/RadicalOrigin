extends RefCounted
## Matched, independent crafted chest and main-hand pieces. This is a
## projection of v14 ownership/selection, never another saved gear mask.
const BUILD=3060
const FEATURE=370289
const CAPABILITY=370291
const Armor=preload("res://realm_armor.gd")
const Choices=preload("res://realm_weapon_choice.gd")
const Weapon=preload("res://realm_weapon.gd")
const NAMES=["No matched set","Sunward Vanguard","Sunward Renewal","Stormthread Pursuit","Stormthread Conduit"]
const EFFECTS=["Pair a crafted chest and weapon variant","6% less incoming damage after armor","12% shorter class sustain cooldown","10% shorter dodge cooldown","10% shorter shared signature cooldown"]
const COLORS=[Color("#8196a0"),Color("#edbd75"),Color("#9ee2b4"),Color("#82cfe7"),Color("#c9afff")]
const VANGUARD=1
const RENEWAL=2
const PURSUIT=3
const CONDUIT=4

static func chest(rank_:int)->int:
	return 1 if rank_ in [VANGUARD,RENEWAL] else 2 if rank_ in [PURSUIT,CONDUIT] else 0

static func weapon(rank_:int)->int:
	return 1 if rank_ in [VANGUARD,PURSUIT] else 2 if rank_ in [RENEWAL,CONDUIT] else 0

static func pair(armor:int,choice:int)->int:
	return (armor-1)*2+choice if armor in [1,2] and choice in [1,2] else 0

static func matching(p:Dictionary)->int:
	if Weapon.tier(p)<1 or not Armor.valid(p.get("armor")) or not Choices.valid(p.get("weapon_choice")): return 0
	return pair(Armor.current(p),Choices.current(p))

static func active(p:Dictionary)->int:
	return matching(p) if p.get("loadout_view",false) else 0

static func incoming_factor(rank_:int)->float: return .94 if rank_==VANGUARD else 1.
static func sustain_factor(rank_:int)->float: return .88 if rank_==RENEWAL else 1.
static func dodge_factor(rank_:int)->float: return .90 if rank_==PURSUIT else 1.
static func signature_factor(rank_:int)->float: return .90 if rank_==CONDUIT else 1.

static func packet(zone:int,roster:Dictionary)->PackedInt32Array:
	var data:=PackedInt32Array([FEATURE,zone,roster.size()])
	for id in roster: data.append_array(PackedInt32Array([id,active(roster[id])]))
	return data

static func read(data:PackedInt32Array,id:int)->Dictionary:
	if data.size()<5 or data[0]!=FEATURE or data[1]<0 or data[1]>4 or data[2]<1 or data[2]>8 or data.size()!=3+2*data[2]:return {}
	var roster:Dictionary={}
	for i in range(3,data.size(),2):
		if data[i]<=0 or roster.has(data[i]) or data[i+1]<0 or data[i+1]>4:return {}
		roster[data[i]]=data[i+1]
	if not roster.has(id): return {}
	return {"zone":data[1],"roster":roster}

# A small original chest-mounted emblem, not a floating HUD badge. Rebuilt
# only on acknowledged set changes, independent of cosmetic earned badges.
static func equip(g:Node3D,actor:Node3D,rank_:int):
	var torso:=actor.get_node_or_null("Rig/Torso") as MeshInstance3D
	if torso==null or torso.mesh==null or rank_<0 or rank_>4 or int(torso.get_meta("matched_set",-1))==rank_:return
	torso.set_meta("matched_set",rank_)
	var old:=torso.get_node_or_null("MatchedSet")
	if old!=null:old.free()
	if rank_==0:return
	var aabb:=torso.mesh.get_aabb()
	var emblem:Node3D=g.node(torso,Vector3(aabb.get_center().x,aabb.position.y+aabb.size.y*.41,aabb.position.z-.01))
	emblem.name="MatchedSet"
	var c:Color=COLORS[rank_]
	var scale_:float=clampf(aabb.size.x/.65,.72,1.15)
	emblem.scale=Vector3(scale_,scale_,1.)
	g.box(emblem,Vector3(0,0,0),Vector3(.136,.121,.04),Color("#203341"))
	match rank_:
		VANGUARD:
			g.box(emblem,Vector3(0,.011,-.026),Vector3(.076,.060,.023),c)
			var tip:MeshInstance3D=g.box(emblem,Vector3(0,-.024,-.027),Vector3(.045,.045,.024),c)
			tip.rotation.z=PI*.25
		RENEWAL:
			for x in [-.028,.028]:g.box(emblem,Vector3(x,0,-.027),Vector3(.031,.078,.025),c)
		PURSUIT:
			for y in [-.02,.02]:
				var line:MeshInstance3D=g.box(emblem,Vector3(0,y,-.028),Vector3(.088,.022,.025),c)
				line.rotation.z=.42
		CONDUIT:
			var crystal:MeshInstance3D=g.box(emblem,Vector3(0,0,-.032),Vector3(.064,.064,.027),c,true)
			crystal.rotation.z=PI*.25
