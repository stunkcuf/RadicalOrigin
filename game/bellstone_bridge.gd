extends RefCounted
## Original open timber-and-stone crossing on the western trade trail.
## The base terrain remains traversable; the deck is a visible alternative.
const X=-96.
const Z=-533.2
const HALF=42.
const WIDTH=4.5

static func within(p:Vector3)->bool:
	return absf(p.x-X)<=WIDTH and absf(p.z-Z)<=HALF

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
