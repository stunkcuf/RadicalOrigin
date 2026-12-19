extends RefCounted
## Deterministic encounter profiles. No combat state is persisted in campaign saves.
## A cast captures its geometry once: its visual warning and hit test use the same data.
const ATTACKS={
	"vault_crush":{"name":"Custodian crush","shape":"circle","at_target":false,"range":3.5,"radius":4.2,"wind":1.35,"recover":1.70,"damage":1.35},
	"vault_lance":{"name":"Tidal lance","shape":"lane","range":10.5,"length":12.4,"width":2.8,"wind":1.40,"recover":1.80,"damage":1.50},
	"vault_pulse":{"name":"Echo pulse","shape":"circle","at_target":true,"range":10.0,"radius":3.0,"wind":1.55,"recover":1.90,"damage":1.35},
	"swipe":{"name":"Tidal rake","shape":"circle","at_target":false,"range":2.45,"radius":2.95,"wind":.82,"recover":1.45,"damage":1.0},
	"mire":{"name":"Drowned surge","shape":"circle","at_target":true,"range":8.0,"radius":2.15,"wind":1.30,"recover":1.85,"damage":1.05},
	"root":{"name":"Root crush","shape":"circle","at_target":false,"range":2.7,"radius":3.2,"wind":1.04,"recover":1.55,"damage":1.25},
	"spores":{"name":"Thorn bloom","shape":"circle","at_target":true,"range":8.5,"radius":2.35,"wind":1.35,"recover":1.85,"damage":1.0},
	"beam":{"name":"Relay discharge","shape":"lane","range":9.4,"length":11.0,"width":2.15,"wind":1.15,"recover":1.75,"damage":1.32},
	"shock":{"name":"Arc overload","shape":"circle","at_target":false,"range":2.65,"radius":3.25,"wind":.94,"recover":1.55,"damage":1.10},
	"charge":{"name":"Raking charge","shape":"lane","range":6.1,"length":7.4,"width":2.15,"wind":.87,"recover":1.65,"damage":1.30,"dash":true},
	"howl":{"name":"Grave howl","shape":"circle","at_target":true,"range":7.8,"radius":2.5,"wind":1.25,"recover":1.9,"damage":1.1},
	"pulse":{"name":"Astral collapse","shape":"circle","at_target":true,"range":9.1,"radius":2.5,"wind":1.26,"recover":1.7,"damage":1.14},
	"lance":{"name":"Prismatic lance","shape":"lane","range":9.5,"length":11.4,"width":2.45,"wind":1.20,"recover":1.64,"damage":1.25},
	"hammer":{"name":"Stonebreaker","shape":"circle","at_target":false,"range":3.3,"radius":3.95,"wind":1.24,"recover":1.55,"damage":1.60},
	"quake":{"name":"Runic fracture","shape":"lane","range":6.7,"length":8.4,"width":3.1,"wind":1.32,"recover":1.75,"damage":1.45},
	"warden_slam":{"name":"Warden's verdict","shape":"circle","at_target":false,"range":5.0,"radius":5.1,"wind":1.40,"recover":1.45,"damage":1.52},
	"warden_ray":{"name":"Eternal judgement","shape":"lane","range":13.0,"length":15.5,"width":3.3,"wind":1.50,"recover":1.6,"damage":1.60},
	"warden_nova":{"name":"Soul rupture","shape":"circle","at_target":true,"range":12.0,"radius":3.5,"wind":1.60,"recover":1.65,"damage":1.60}
}
const ROSTERS=[
	{"id":"shore","roles":["Raker","Drowned","Raker"],"patterns":["swipe","mire","swipe"],"speed":3.0,"plate":2.55,"ring":.86},
	{"id":"forest","roles":["Rootguard","Thornweaver","Rootguard"],"patterns":["root","spores","root"],"speed":2.6,"plate":3.05,"ring":1.03},
	{"id":"relay","roles":["Discharger","Discharger","Overloader"],"patterns":["beam","beam","shock"],"speed":2.65,"plate":2.45,"ring":1.02},
	{"id":"dusk","roles":["Ravager","Howler","Ravager"],"patterns":["charge","howl","charge"],"speed":3.55,"plate":2.30,"ring":1.04},
	{"id":"astral","roles":["Collapse","Lance","Collapse"],"patterns":["pulse","lance","pulse"],"speed":2.8,"plate":3.10,"ring":.92},
	{"id":"mitpal","roles":["Breaker","Runekeeper","Breaker"],"patterns":["hammer","quake","hammer"],"speed":2.35,"plate":3.45,"ring":1.15},
	{"id":"warden","roles":["Core"],"patterns":["warden_slam"],"speed":2.25,"plate":5.65,"ring":1.65}
]

static func profile(region:int,slot:int)->Dictionary:
	var data:Dictionary=ROSTERS[region]
	var role:=posmod(slot,data.roles.size())
	return {"id":data.id,"role":data.roles[role],"attack":data.patterns[role],"speed":data.speed,
		"plate":data.plate,"ring":data.ring,"variant":role}
static func attack_for(e:Dictionary,distance:float)->String:
	if e.profile.id=="heartwood":
		var choices_:Array=["root","spores","quake"]
		var choice_:String=choices_[posmod(int(e.sequence),3)]
		return "spores" if choice_=="root" and distance>2.7 else choice_
	if e.profile.id in ["vault","tideglass"]:
		var vault_choices:Array=["vault_crush","vault_lance","vault_pulse"]
		var vault_choice:String=vault_choices[posmod(int(e.sequence),3)]
		return "vault_lance" if vault_choice=="vault_crush" and distance>3.5 else vault_choice
	if e.profile.id!="warden": return e.profile.attack
	var choices:Array=["warden_slam","warden_ray","warden_nova"]
	var choice:String=choices[posmod(int(e.sequence),choices.size())]
	# A close-range slam may be unavailable; take the next ranged pattern without stalling.
	if choice=="warden_slam" and distance>float(ATTACKS[choice].range): choice="warden_ray"
	return choice

static func cast(kind:String,origin:Vector3,target:Vector3,enraged:bool=false)->Dictionary:
	var attack:Dictionary=ATTACKS[kind]
	var forward:=Vector3(target.x-origin.x,0,target.z-origin.z)
	if forward.length_squared()<.001: forward=Vector3.FORWARD
	else: forward=forward.normalized()
	var data:=attack.duplicate()
	data["kind"]=kind
	data["origin"]=Vector3(origin.x,0,origin.z)
	data["target"]=Vector3(target.x,0,target.z)
	data["dir"]=forward
	data["duration"]=float(attack.wind)*(.82 if enraged else 1.0)
	data["damage"]=float(attack.damage)*(1.16 if enraged else 1.0)
	if attack.shape=="circle":
		data["center"]=data.target if attack.at_target else data.origin
	else:
		data["center"]=data.origin+forward*float(data.length)*.5
	return data

static func contains(data:Dictionary,p:Vector3)->bool:
	var flat:=Vector3(p.x,0,p.z)
	if data.shape=="circle":
		return flat.distance_squared_to(data.center)<=float(data.radius)*float(data.radius)
	var offset:Vector3=flat-data.origin
	var forward:Vector3=data.dir
	var along:=offset.dot(forward)
	var lateral:=offset.dot(Vector3(-forward.z,0,forward.x))
	return along>=0 and along<=float(data.length) and absf(lateral)<=float(data.width)*.5

static func warning(g:Node3D,data:Dictionary,sample:=Callable())->MeshInstance3D:
	var plane:=PlaneMesh.new()
	var lane:bool=data.shape=="lane"
	plane.size=Vector2(float(data.width),float(data.length)) if lane else Vector2.ONE*float(data.radius)*2
	var n:=MeshInstance3D.new()
	g.world.add_child(n)
	n.position=data.center+Vector3(0,.125,0)
	if lane: n.rotation.y=atan2(-data.dir.x,-data.dir.z)
	if sample.is_valid():
		# Drape a tessellated plane over the rendered terrain. Preserve its
		# horizontal footprint and UVs, which exactly match the server cast.
		plane.subdivide_width=ceili(plane.size.x*2.)
		plane.subdivide_depth=ceili(plane.size.y*2.)
		var arrays:=plane.get_mesh_arrays()
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		for i in range(vertices.size()):
			var at:=n.position+vertices[i].rotated(Vector3.UP,n.rotation.y)
			vertices[i].y=float(sample.call(at))
		arrays[Mesh.ARRAY_VERTEX]=vertices
		var draped:=ArrayMesh.new()
		draped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		n.mesh=draped
	else: n.mesh=plane
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://cast_warning.gdshader")
	mat.set_shader_parameter("lane",lane)
	mat.set_shader_parameter("progress",0.0)
	n.material_override=mat
	n.set_meta("encounter_warning",true)
	return n

static func warning_progress(n:MeshInstance3D,value:float):
	if is_instance_valid(n):
		(n.material_override as ShaderMaterial).set_shader_parameter("progress",clampf(value,0,1))
