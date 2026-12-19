extends RefCounted
## Faceted folded surfaces, grouped by attachment so a plume, cloak or
## entire patch of beach plants needs just one draw per material.
var surface:=SurfaceTool.new()

func _init():
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func triangle(a:Vector3,b:Vector3,c:Vector3,dye:Color):
	var normal:Vector3=(c-a).cross(b-a).normalized()
	surface.set_normal(normal)
	surface.set_color(dye)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.set_color(dye.lightened(.14))
	surface.add_vertex(c)

func blade(a:Vector3,tip:Vector3,width:Vector3,bend:Vector3,dye:Color):
	var mid:=a.lerp(tip,.38)
	var spine:=mid+bend
	triangle(a,mid-width,spine,dye.darkened(.24))
	triangle(mid-width,tip,spine,dye)
	triangle(tip,mid+width,spine,dye.lightened(.10))
	triangle(mid+width,a,spine,dye.darkened(.15))

func finish(parent:Node3D,label:String,distance:=50.):
	var n:=MeshInstance3D.new()
	n.mesh=surface.commit()
	n.name=label
	var material:=StandardMaterial3D.new()
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo=true
	material.roughness=.87
	n.material_override=material
	n.visibility_range_end=distance
	parent.add_child(n)

func mantle(rig:Node3D,accent:Color):
	var dusk:=Color("#293046")
	var copper:=Color("#b1774b")
	for side in [-1.,1.]:
		for j in range(4):
			var x:float=side*(.07+.097*j)
			var top:=Vector3(x,1.57-.035*j,.215)
			var tip:=Vector3(x*1.54,.28+.14*j,.53-.043*j)
			blade(top,tip,Vector3(.146,0,0),Vector3(0,0,.079),dusk.lightened(.052*j))
			blade(tip.lerp(top,.32)+Vector3.BACK*.045,tip,Vector3(.047,0,0),Vector3(0,0,.012),copper if j%2==0 else accent)
		for j in range(4):
			var root:=Vector3(.07*side,1.58,.24)
			var end:=Vector3(side*(.27+.135*j),1.0+.205*j,.43-.056*j)
			blade(root,end,Vector3(.03*side,.113,0),Vector3(0,0,.092),Color("#803245").lightened(.066*j))
		for j in range(3):
			blade(Vector3(0,1.57,-.30),Vector3(side*(.24+j*.105),1.18+.15*j,-.26),Vector3(.03*side,.076,0),Vector3(0,0,-.09),Color("#803245").lightened(.08*j))
		blade(Vector3(.10*side,1.99,.03),Vector3(.39*side,2.16,.19),Vector3(.022,.084,0),Vector3(0,0,-.08),copper)
	blade(Vector3(0,1.56,.36),Vector3(0,.84,.57),Vector3(.15,0,0),Vector3(0,0,.08),copper)
	blade(Vector3(0,1.51,.415),Vector3(0,1.03,.572),Vector3(.086,0,0),Vector3(0,0,.065),accent)
	finish(rig,"VesperMantle",65.)

func fins(rig:Node3D,light:Color):
	for side in [-1.,1.]:
		for j in range(5):
			var tip:=Vector3(side*(.38+.16*j),2.39-.19*j,.42+.045*j)
			var base:=Vector3(side*.21,1.69-.10*j,.12)
			blade(base,tip,Vector3(.10*side,.14,0),Vector3(0,0,-.13),Color("#1b686e").lightened(.044*j))
			blade(tip.lerp(base,.47)-Vector3.BACK*.097,tip,Vector3(.037*side,.039,0),Vector3(0,0,-.025),light)
		blade(Vector3(side*.055,1.83,-.27),Vector3(side*.47,2.04,-.19),Vector3(0,.082,0),Vector3(0,0,-.06),Color("#c6b88b"))
		for j in range(3):
			blade(Vector3(side*.15,1.39-.22*j,-.21),Vector3(side*(.57-.08*j),1.13-.21*j,-.19),Vector3(.06*side,.105,0),Vector3(0,0,-.14),Color("#517c81"))
	finish(rig,"RiptideFan",70.)

func grove(parent:Node3D,seed_:int,dye:Color,radius:float):
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_
	for i in range(38):
		var angle:=rng.randf()*TAU
		var p:=Vector3(cos(angle),0,sin(angle))*rng.randf_range(radius,radius+1.9)
		var h:=rng.randf_range(.21,.67)
		var leaf:=Color("#355957").lerp(dye,.18+rng.randf()*.30)
		for j in range(7):
			var axis:=Vector3.RIGHT.rotated(Vector3.UP,j*2.4+angle)
			var tip:=p+axis*(h*.65)+Vector3.UP*h*rng.randf_range(.34,1.)
			blade(p-Vector3.UP*.06,tip,axis.cross(Vector3.UP)*.077,Vector3.UP*.12,leaf)
		if i%3==0:
			var bud:=p+Vector3.UP*h
			blade(p,bud,Vector3(.023,0,.017),Vector3(0,0,.02),leaf)
			for j in range(5):
				var axis:=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/5.)
				blade(bud,bud+axis*.145+Vector3.UP*.122,axis.cross(Vector3.UP)*.056,Vector3.UP*.06,dye)
	finish(parent,"Tideflowers",46.)
