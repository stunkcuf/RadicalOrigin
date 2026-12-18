extends RefCounted
## Generated once per nearby terrain tile, in tile-local coordinates.
const River=preload("res://glassrun.gd")
const COPPER=Color("#d69747")
const BASALT=Color("#293e50")
const PALE=Color("#f5da9f")
const MINT=Color("#73fff4")
const WOOD=Color("#553728")

static func stone(batch:Array,at:Vector3,size:Vector3,tint:Color,angle:=0.):
	batch[4].append([at,size,tint,angle])

static func limb(batch:Array,a:Vector3,b:Vector3,w:float,col:Color):
	var d:=b-a
	var y:=d.normalized()
	var x:=y.cross(Vector3.FORWARD).normalized()
	batch[0].append([(a+b)*.5,Vector3(w,d.length(),w),col,Basis(x,y,x.cross(y))])

static func tree(batch:Array,at:Vector3,rng:RandomNumberGenerator,up:float):
	var tall:=rng.randf_range(4.,8.)*(1.+up*.85)
	var bend:=Vector3(rng.randf_range(-.19,.19),.68,rng.randf_range(-.18,.18))*tall
	var fork:=at+bend
	limb(batch,at-Vector3.UP*1.6,fork,.072*tall,WOOD)
	var t:=rng.randf()
	var shade:=Color("#b0c842").lerp(Color("#218a65"),t).lerp(Color("#146460"),up*.65)
	if t<.14: shade=Color("#f1983c")
	for i in range(4):
		var a:=i*2.4+at.x
		var spread:=Vector3(cos(a),0,sin(a))*.34 if i<3 else Vector3.ZERO
		var end:=fork+(spread+Vector3.UP*(.15+i*.047))*tall
		limb(batch,fork-bend*.23,end,.032*tall,WOOD)
		var s:=rng.randf_range(.28,.42)*tall
		stone(batch,end,Vector3(s,s*.73,s*.94),shade.darkened(.12*(4-i)),a*.08)
		if i==3: stone(batch,end+Vector3.UP*s*.36,Vector3(.82,.65,.8)*s,shade.lightened(.04*i),-.25)

static func sundial(batch:Array,base:Vector3):
	# The star-reader was broken when the river changed course.
	for side in [-1.,1.]:
		for i in range(3):
			var p:=base+Vector3(side*(12.+i*4.),0,-i*1.5)
			var h:=17.-i*4.
			batch[3].append([p+Vector3.UP*(h*.5-1.),Vector3(2.65,h,2.65),BASALT,0.])
			batch[3].append([p+Vector3.UP*(h-1.1),Vector3(2.48,.9,2.48),COPPER,0.])
			batch[5].append([p+Vector3.UP*(h+1.2),Vector3(1.6,4.6,1.6),MINT,0.])
	var heart:=base+Vector3.UP*17.
	for i in range(48):
		var a:=i*TAU/48.
		var radial:=Vector3(cos(a),sin(a),0)
		if i not in [6,7,9,26,27,28,29]:
			batch[3].append([heart+radial*11.,Vector3(.97,1.64,.87),COPPER if i%4==0 else BASALT,-a])
			batch[5].append([heart+radial*10.1,Vector3(.18,1.42,.21),MINT,-a])
		if i%4==0:
			batch[2].append([heart+radial*8.35,Vector3(.52,2.6,.52),PALE,PI*.5-a])
	for s in [-1.,1.]:
		batch[5].append([heart+Vector3.UP*s*2.2,Vector3(2.2,4.4,2.2),MINT,PI if s<0 else 0.])

static func details(batch:Array,origin:Vector3,sample:Callable):
	var dial:=Vector3(0,0,River.bed(0)-29)
	if absf(dial.x-origin.x)<60 and absf(dial.z-origin.z)<64:
		dial.y=sample.call(dial)
		sundial(batch,dial-origin)
	var n:=roundi((origin.x-River.FORD)/River.SPAN)
	var x:=River.FORD+n*River.SPAN
	var z:=River.bed(x)
	if x< -170 or x>River.END-520 or absf(x-origin.x)>76 or absf(z-origin.z)>112: return
	for i in range(-9,10):
		var p:=Vector3(x+sin(i*.56)*1.4,0,z+i*3.4)
		if absf(p.x-origin.x)>=60 or absf(p.z-origin.z)>=64: continue
		var local:=p-origin
		local.y=sample.call(p)
		stone(batch,local-Vector3.UP*.23,Vector3(2.47,.55,1.81),PALE,sin(i)*.05)
		if absi(i)==8:
			for side in [-1.,1.]:
				var a:=local+Vector3(5*side,0,0)
				a.y=sample.call(origin+a)
				batch[3].append([a+Vector3.UP*1.65,Vector3(1.18,5.,1.18),BASALT,0.])
				batch[3].append([a+Vector3.UP*4.,Vector3(1.24,.5,1.24),COPPER,0.])
				batch[5].append([a+Vector3.UP*5.3,Vector3(.81,2.4,.81),MINT,0.])
