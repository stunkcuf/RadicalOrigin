extends RefCounted
## Client guidance only. Use the same frozen cast geometry as the authority.
## Never send movement, choose an attack or infer a hit from the HUD.
const Combat=preload("res://enemy_combat.gd")
const KEYS=["W","W + D","D","S + D","S","S + A","A","W + A"]
const STEP=3.8

static func danger(foes:Dictionary,me:Dictionary,yaw:float)->Dictionary:
	if me.hp<=0: return {}
	var active:Array=[]
	var threat:Dictionary={}
	for e in foes.values():
		if e.cast.is_empty() or e.wind<=0 or e.wind<me.invuln: continue
		active.append(e.cast)
		if Combat.contains(e.cast,me.p) and (threat.is_empty() or e.wind<threat.wind):
			threat=e
	if threat.is_empty(): return {}
	# Prefer the earliest exit. Reject any landing still inside another cast.
	# The arrow is a bearing, not a collision/pathfinding guarantee.
	var best:=-1
	var cost:=100
	for i in [2,6,4,0,3,5,1,7]:
		var direction:Vector3=Vector3.FORWARD.rotated(Vector3.UP,yaw-i*TAU/8.)
		for j in range(10,0,-1):
			var at:Vector3=me.p+direction*(STEP*j*.1)
			var unsafe:=false
			for cast in active:
				if Combat.contains(cast,at):
					unsafe=true
					break
			if unsafe:
				if j<10 and j<cost:
					cost=j
					best=i
				break
			if j==1 and cost>0:
				cost=0
				best=i
	var key:String="" if best<0 else KEYS[best]
	var advice:String="Move clear" if best<0 else key+"   Move" if me.dodge>0 else key+"   + Shift"
	return {"name":threat.cast.name,"seconds":threat.wind,"fraction":threat.wind/threat.cast.duration,
		"direction":best,"advice":advice}

# Two feather-shaped chevrons drawn as one original, reusable ground mesh.
static func vane()->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.name="EscapeVane"
	var mesh:=ImmediateMesh.new()
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	for z in [-1.34,-2.03]:
		for side in [-1.,1.]:
			var a:=Vector3(0,0,z-.64)
			var b:=Vector3(.64*side,0,z+.14)
			var c:=Vector3(0,0,z-.24)
			mesh.surface_set_color(Color("#fff9cd"))
			mesh.surface_add_vertex(a)
			mesh.surface_set_color(Color("#18dfbf"))
			mesh.surface_add_vertex(b)
			mesh.surface_add_vertex(c)
	mesh.surface_end()
	n.mesh=mesh
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
