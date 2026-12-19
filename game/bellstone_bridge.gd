extends RefCounted
## Original open timber-and-stone crossing on the western trade trail.
## The base terrain remains traversable; the deck is a visible alternative.
const X=-96.
const Z=-533.2
const HALF=42.
const WIDTH=4.5
# Named crossings on actual trade-trail centerlines. X/Z, direction along
# the road, half-length, level span and half-width. No player coordinates
# or terrain elevations are persisted. Bellstone retains its original deck.
const EXTRA=[
	[Vector2(400.,-899.),Vector2(0.,1.),52.,24.,4.5,"Reedlight Bridge"],
	[Vector2(4958.408,-5085.032),Vector2(.880225,.474556),46.,14.,4.5,"Highreach Bridge"]
]
const NAMES=["Bellstone Bridge","Reedlight Bridge","Highreach Bridge"]

static func centre(i:int)->Vector3:
	if i==0:return Vector3(X,0,Z)
	var c:Vector2=EXTRA[i-1][0]
	return Vector3(c.x,0,c.y)

static func axis(i:int)->Vector3:
	if i==0:return Vector3.BACK
	var d:Vector2=EXTRA[i-1][1]
	return Vector3(d.x,0,d.y).normalized()

static func half(i:int)->float:return HALF if i==0 else EXTRA[i-1][2]
static func flat(i:int)->float:return 24. if i==0 else EXTRA[i-1][3]
static func width(i:int)->float:return WIDTH if i==0 else EXTRA[i-1][4]

static func crossing(p:Vector3,margin:=0.)->int:
	var at:=Vector3(p.x,0,p.z)
	for i in range(NAMES.size()):
		var diff:=at-centre(i)
		# Cheap bounding square rejects distant terrain before projection.
		if absf(diff.x)>half(i)+width(i)+margin or absf(diff.z)>half(i)+width(i)+margin:continue
		var along:=diff.dot(axis(i))
		var across:Vector3=diff-axis(i)*along
		if absf(along)<=half(i)+margin+.002 and across.length()<=width(i)+margin+.002:return i
	return -1

static func name_at(p:Vector3,modern:=true)->String:
	var i:=crossing(p)
	return NAMES[i] if i>=0 and (modern or i==0) else ""

# Compute ramp and flat deck from the same height sampler as the visible
# terrain. Bank ends merge into the ground; the entire water span is dry.
static func profile(i:int,sample:Callable)->Vector3:
	var a:=float(sample.call(centre(i)-axis(i)*half(i)))
	var b:=float(sample.call(centre(i)+axis(i)*half(i)))
	return Vector3(a,maxf(2.,maxf(a,b)+.7),b)

static func height_for(i:int,along:float,levels:Vector3)->float:
	if absf(along)<=flat(i):return levels.y
	return lerpf(levels.y,levels.z if along>0. else levels.x,clampf((absf(along)-flat(i))/(half(i)-flat(i)),0.,1.))

static func deck_at(i:int,p:Vector3,sample:Callable)->float:
	var along:=(p-centre(i)).dot(axis(i))
	return height_for(i,along,profile(i,sample))

static func within(p:Vector3)->bool:
	return crossing(p)>=0

static func deck(z:float,sample:Callable)->float:
	var south:=float(sample.call(Vector3(X,0,Z+HALF)))
	var north:=float(sample.call(Vector3(X,0,Z-HALF)))
	var level:=maxf(2.0,maxf(south,north)+.7)
	var dz:=z-Z
	if absf(dz)<=24.: return level
	return lerpf(level,south if dz>0. else north,(absf(dz)-24.)/(HALF-24.))

static func art(g:Node,sample:Callable):
	var root:Node3D=g.node(g.world,Vector3(X,0,Z))
	root.name="BellstoneBridge"
	var wood:=Color("#92765a")
	var stone:=Color("#647577")
	var rail:=Color("#554f49")
	for i in range(42):
		var z:=-HALF+1.+float(i)*2.
		var a:=deck(Z+z-1.,sample)
		var b:=deck(Z+z+1.,sample)
		var plank:Node3D=g.box(root,Vector3(0,(a+b)*.5-.18,z),Vector3(WIDTH*2.,.36,2.04),wood.lightened(.045*(i%3)))
		plank.rotation.x=-atan2(b-a,2.)
		if i%3==0:
			for side in [-1.,1.]:
				g.box(root,Vector3(side*(WIDTH-.25),(a+b)*.5+.75,z),Vector3(.22,1.65,.22),rail)
		for side in [-1.,1.]:
			var beam:Node3D=g.box(root,Vector3(side*(WIDTH-.25),(a+b)*.5+1.12,z),Vector3(.19,.19,2.06),rail)
			beam.rotation.x=-atan2(b-a,2.)
	for z in [-21.,0.,21.]:
		var level:=deck(Z+z,sample)
		var bottom:=float(sample.call(Vector3(X,0,Z+z)))-1.
		for side in [-1.,1.]:
			var h:=maxf(.4,level-bottom)
			g.box(root,Vector3(side*2.7,bottom+h*.5,z),Vector3(1.8,h,2.0),stone)
	for z in [-41.,41.]:
		var y:=deck(Z+z,sample)
		for side in [-1.,1.]:
			g.cylinder(root,Vector3(side*5.,y+1.2,z),.24,.33,2.4,stone)
			g.RegionArt.gem(g,root,Vector3(side*5.,y+2.55,z),.22,.55,Color("#f3d58c"))
	var label:Label3D=g.floating(root,Vector3(0,deck(Z-41.,sample)+2.8,-41),"Bellstone Bridge",Color("#e5ce9b"))
	label.visibility_range_end=50.

	# Both extra crossings are permanent world landmarks. Their repeated
	# timber, masonry, and rails are instanced rather than hundreds of nodes.
	for i in range(1,NAMES.size()): extra_art(g,i,sample)

static func instanced_boxes(root:Node3D,entries:Array,material:Material):
	if entries.is_empty():return
	var mesh:=BoxMesh.new()
	mesh.size=Vector3.ONE
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=mesh
	mm.instance_count=entries.size()
	for j in entries.size():
		var entry:Array=entries[j]
		var basis:=Basis(Vector3.RIGHT,float(entry[2])).scaled_local(entry[1])
		mm.set_instance_transform(j,Transform3D(basis,entry[0]))
		mm.set_instance_color(j,entry[3])
	var batch:=MultiMeshInstance3D.new()
	batch.multimesh=mm
	batch.material_override=material
	batch.visibility_range_end=500.
	batch.visibility_range_end_margin=60.
	root.add_child(batch)

static func extra_art(g:Node,i:int,sample:Callable):
	var root:Node3D=g.node(g.world,centre(i))
	root.name=NAMES[i].replace(" ","")
	root.rotation.y=atan2(axis(i).x,axis(i).z)
	var levels:=profile(i,sample)
	var plank:=Color("#a18460") if i==1 else Color("#84979f")
	var rail:=Color("#65544a") if i==1 else Color("#4c596a")
	var stone:=Color("#65726b") if i==1 else Color("#48586e")
	var accent:=Color("#f0c17d") if i==1 else Color("#8de9de")
	var pieces:Array=[]
	var lights:Array=[]
	var h:=half(i)
	var w:=width(i)
	for j in range(roundi(h)):
		var z:=-h+1.+j*2.
		var a:=height_for(i,z-1.,levels)
		var b:=height_for(i,z+1.,levels)
		var level:=(a+b)*.5
		var angle:=-atan2(b-a,2.)
		pieces.append([Vector3(0,level-.18,z),Vector3(w*2.,.36,2.04),angle,plank.lightened(.035*(j%3))])
		for side in [-1.,1.]:
			pieces.append([Vector3(side*(w-.25),level+1.12,z),Vector3(.19,.20,2.06),angle,rail])
			pieces.append([Vector3(side*(w-.53),level-.62,z),Vector3(.45,.86,2.06),angle,rail])
			if j%3==0:
				pieces.append([Vector3(side*(w-.25),level+.68,z),Vector3(.24,1.60,.24),0.,rail])
			if j%6==0:
				var foot:Vector3=centre(i)+axis(i)*z+Vector3(axis(i).z,0,-axis(i).x)*side*(w-1.35)
				var ground:=float(sample.call(foot))-.8
				var support:=maxf(.5,level-ground)
				pieces.append([Vector3(side*(w-1.35),level-support*.5,z),Vector3(1.45,support,1.8),0.,stone])
				pieces.append([Vector3(side*(w-.25),level+1.45,z),Vector3(.40,.42,.40),0.,stone])
				lights.append([Vector3(side*(w-.25),level+1.77,z),Vector3(.27,.34,.27),0.,accent])
	# Monumental gate-pillars at both entrances distinguish each bridge
	# from the footpaths while leaving the nine metre route open.
	for side in [-1.,1.]:
		for end in [-1.,1.]:
			var z:float=end*(h-2.)
			var y:=height_for(i,z,levels)
			pieces.append([Vector3(side*(w-.12),y+1.5,z),Vector3(.72,3.,.72),0.,stone])
			lights.append([Vector3(side*(w-.12),y+3.03,z),Vector3(.53,.6,.53),0.,accent])
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.91
	var glow:=StandardMaterial3D.new()
	glow.vertex_color_use_as_albedo=true
	glow.emission_enabled=true
	glow.emission=accent
	glow.emission_energy_multiplier=.6
	instanced_boxes(root,pieces,mat)
	instanced_boxes(root,lights,glow)
	for end in [-1.,1.]:
		var z:float=end*(h-4.)
		var label:Label3D=g.floating(root,Vector3(0,height_for(i,z,levels)+3.6,z),NAMES[i],accent)
		label.visibility_range_end=60.
