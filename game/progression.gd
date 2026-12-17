extends RefCounted
## Progression rules kept separate from the scene and save UI.
const TALENTS = [
	{"id":"might","name":"Feral Might","description":"+12% damage per rank.","cap":3},
	{"id":"ward","name":"Soul Ward","description":"+10 maximum health and 5% damage reduction per rank.","cap":3},
	{"id":"flow","name":"Resonance Flow","description":"+3 resonance regeneration per second per rank.","cap":3},
	{"id":"stride","name":"Wayfarer's Stride","description":"+6% movement and 10% shorter dodge cooldown per rank.","cap":3},
	{"id":"mend","name":"Restoring Light","description":"+15% recovery healing per rank.","cap":3}
]
const SIGNATURES = {
	"Warrior":{"name":"Earthshatter","description":"Strike nearby enemies and interrupt their attacks.","cost":35,"cooldown":12.0},
	"Mage":{"name":"Astral Surge","description":"A burst at your target that damages enemies nearby.","cost":40,"cooldown":11.0},
	"Rogue":{"name":"Shadowstep","description":"Blink toward your target and deliver a heavy strike.","cost":30,"cooldown":9.0},
	"Cleric":{"name":"Sanctuary","description":"Restore health and gain a brief protective ward.","cost":35,"cooldown":15.0}
}
static func rank(state:Dictionary,id:String)->int:
	var talents:Variant=state.get("talents",{})
	if not talents is Dictionary: return 0
	return clampi(int(talents.get(id,0)),0,3)

static func points(state:Dictionary)->int:
	var spent:=0
	for t in TALENTS: spent+=rank(state,t.id)
	return maxi(0,int(state.get("level",1))-1-spent)

static func train(state:Dictionary,id:String)->bool:
	if points(state)<=0: return false
	for t in TALENTS:
		if t.id==id and rank(state,id)<int(t.cap):
			var existing:Variant=state.get("talents",{})
			var talents:Dictionary=existing if existing is Dictionary else {}
			talents[id]=rank(state,id)+1
			state.talents=talents
			return true
	return false

static func add_xp(state:Dictionary,amount:int)->int:
	state.xp=maxi(0,int(state.get("xp",0))+maxi(0,amount))
	var levels:=0
	while state.xp>=int(state.level)*100:
		state.xp-=int(state.level)*100
		state.level+=1
		levels+=1
	return levels

static func signature_class(build:String,stats:Array)->String:
	if SIGNATURES.has(build): return build
	var highest:float=maxf(maxf(stats[0],stats[1]),maxf(stats[3],stats[4]))
	return "Mage" if highest==stats[3] else "Cleric" if highest==stats[4] else "Rogue" if highest==stats[1] else "Warrior"
