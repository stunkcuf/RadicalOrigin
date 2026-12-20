extends RefCounted
## Advanced counter techniques derived from already-owned gear and mastery.
## No migration or new saved slot. One technique matches the equipped set.
## Legacy peers retain their existing +20% counter without the new technique.
const BUILD=3064
const FEATURE=370301
const CAPABILITY=370303
const Sets=preload("res://realm_loadout_sets.gd")
const Gear=preload("res://realm_gear.gd")
const Progress=preload("res://realm_progression.gd")
const Counter=preload("res://realm_counter.gd")
const NAMES=["None","Amberwake Ward","Dawnroot Renewal","Veilthorn Pursuit","Stormglass Verdict"]
const EFFECTS=["","Counter restores up to 12 HP","Counter refunds up to 1.25s shared sustain/tonic","Counter refunds up to 0.45s of dodge cooldown","Counter basic damage +30% (normally +20%)"]
const RELICS=[0,Gear.BULWARK,Gear.HEARTROOT,Gear.PRISM,Gear.PRISM]
const RANK_INDEX=[0,3,2,3,1] # advancement indices, not skill keys
const RANK_REQUIRED=2
const COLORS=[Color("#8196a0"),Color("#ffc26f"),Color("#9feaba"),Color("#d3a2f1"),Color("#94d8ff")]

static func trained(p:Dictionary,rank_:int)->bool:
	var a:Variant=p.get("advancement")
	return rank_ in [1,2,3,4] and Progress.valid(a) and a[RANK_INDEX[rank_]]>=RANK_REQUIRED

static func active(p:Dictionary)->int:
	if not p.get("resonance_view",false) or not p.get("counter_view",false): return 0
	var rank_:=Sets.active(p)
	if rank_==0 or not trained(p,rank_) or int(p.get("relic",0))!=RELICS[rank_] or not Gear.owns(int(p.get("relics",0)),RELICS[rank_]): return 0
	return rank_

static func counter_factor(rank_:int)->float:
	return 1.30 if rank_==Sets.CONDUIT else Counter.BONUS

# Called only after an accepted counter actually reduced target HP.
# No contribution, action, refund, overheal or second damage event is created.
static func on_hit(p:Dictionary,rank_:int):
	if p.hp<=0.: return
	match rank_:
		Sets.VANGUARD: p.hp=minf(p.max_hp,p.hp+12.)
		Sets.RENEWAL: p.heal=maxf(0.,p.heal-1.25)
		Sets.PURSUIT: p.dodge=maxf(0.,p.dodge-.45)

static func packet(zone:int,roster:Dictionary)->PackedInt32Array:
	var data:=PackedInt32Array([FEATURE,zone,roster.size()])
	for id in roster: data.append_array(PackedInt32Array([id,active(roster[id])]))
	return data

static func read(data:PackedInt32Array,id:int)->Dictionary:
	if data.size()<5 or data[0]!=FEATURE or data[1]<0 or data[1]>4 or data[2]<1 or data[2]>8 or data.size()!=3+2*data[2]: return {}
	var roster:Dictionary={}
	for i in range(3,data.size(),2):
		if data[i]<=0 or roster.has(data[i]) or data[i+1]<0 or data[i+1]>4: return {}
		roster[data[i]]=data[i+1]
	if not roster.has(id): return {}
	return {"zone":data[1],"roster":roster}

# A second small inset around the matching chest emblem, fitted only to the
# acknowledged active resonance. Avoid emissive full-body armor or effects
# that obscure foe telegraphs. No change to avatar collision or animation.
static func equip(g:Node3D,actor:Node3D,rank_:int):
	var torso:=actor.get_node_or_null("Rig/Torso") as MeshInstance3D
	if torso==null or torso.mesh==null or rank_<0 or rank_>4: return
	if int(torso.get_meta("resonance",-1))==rank_ and (rank_==0 or torso.has_node("ResonantClasp")): return
	torso.set_meta("resonance",rank_)
	var old:=torso.get_node_or_null("ResonantClasp")
	if old!=null: old.free()
	if rank_==0: return
	var aabb:=torso.mesh.get_aabb()
	var pos:=Vector3(aabb.get_center().x,aabb.position.y+aabb.size.y*.41,aabb.position.z-.058)
	var clasp:Node3D=g.node(torso,pos)
	clasp.name="ResonantClasp"
	var scale_:float=clampf(aabb.size.x/.65,.72,1.15)
	clasp.scale=Vector3(scale_,scale_,1.)
	var tint:Color=COLORS[rank_]
	for side in [-1.,1.]:
		var wing:MeshInstance3D=g.box(clasp,Vector3(side*.095,0,0),Vector3(.037,.10,.027),tint,true)
		wing.rotation.z=side*.36
	g.box(clasp,Vector3(0,.083,-.003),Vector3(.086,.024,.030),tint,true)
