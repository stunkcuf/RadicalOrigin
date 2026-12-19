extends RefCounted
## Physical roadside orientation, not a quest or automatic waypoint.
## Each junction points down its first real trail segment. The local sign is
## intentionally discoverable by walking near it, never a distant HUD pin.
const Trails=preload("res://wilderness_paths.gd")
# [junction (XZ), [[next road vertex, destination, approximate trail metres]]]
const SIGNS=[
	[Vector2(26,24),[[Vector2(14,24),"Waystation",26],[Vector2(82,17),"Tidewatch",162],[Vector2(31,-31),"Lenswatch Camp",245]]],
	[Vector2(65,-160),[[Vector2(55,-212),"Lenswatch Camp",53],[Vector2(55,-92),"Waystation",192],[Vector2(188,-15),"Tidewatch",230]]],
	[Vector2(55,-212),[[Vector2(69,-224),"Skybreak Lens",40],[Vector2(-46,-390),"Bellstone Bridge",314],[Vector2(65,-160),"Waystation",245]]],
	[Vector2(-46,-390),[[Vector2(-147,-410),"Windharp Stones",246],[Vector2(-96,-491),"Bellstone Bridge",155],[Vector2(55,-212),"Lenswatch Camp",205]]],
	[Vector2(-96,-491),[[Vector2(-96,-575),"Bellstone Bridge",84],[Vector2(-46,-390),"Lenswatch Camp",318]]],
	[Vector2(-96,-575),[[Vector2(-190,-586),"Windward Camp",95],[Vector2(-96,-491),"Bellstone Bridge",84]]],
	[Vector2(-190,-586),[[Vector2(-85,-780),"Pilgrim’s Rest",493],[Vector2(-96,-575),"Bellstone Bridge",95]]],
	[Vector2(84,-1014),[[Vector2(111,-1039),"Pilgrim’s Arch",75],[Vector2(30,-1260),"Mystic Forest",532],[Vector2(-85,-780),"Windward Camp",493]]],
	[Vector2(-96,-1510),[[Vector2(-425,-1510),"Westwind Camp",1730],[Vector2(315,-1820),"Northroad Camp",1230],[Vector2(30,-1260),"Pilgrim’s Rest",532]]],
	[Vector2(-1580,-2320),[[Vector2(-2180,-2690),"Embertrail Camp",1265],[Vector2(-1380,-2135),"Mystic Forest",1730]]],
	[Vector2(500,-2480),[[Vector2(770,-3040),"Longwatch Camp",1450],[Vector2(315,-1820),"Mystic Forest",1230]]],
	[Vector2(84,-238),[[Vector2(190,-350),"Reedlight Bridge",756],[Vector2(69,-224),"Lenswatch Camp",40]]],
	[Vector2(400,-740),[[Vector2(400,-847),"Reedlight Bridge",160],[Vector2(305,-545),"Skybreak Lens",595]]],
	[Vector2(400,-951),[[Vector2(300,-1000),"Pilgrim’s Arch",294],[Vector2(400,-847),"Reedlight Bridge",104]]],
	[Vector2(132,-1072),[[Vector2(300,-1000),"Reedlight Bridge",345],[Vector2(111,-1039),"Pilgrim’s Rest",75]]]
]
const TINT=Color("#edc785")
const RANGE=45.
const WOOD=Color("#6d5745")
const STONE=Color("#435461")
const BRASS=Color("#bb9863")

static func to_world(v:Vector2)->Vector3:
	return Vector3(v.x,0,v.y)

static func direction(a:Vector2,b:Vector2)->Vector2:
	return (b-a).normalized()

static func heading(dir:Vector2)->String:
	return ["N","NE","E","SE","S","SW","W","NW"][posmod(roundi(atan2(dir.x,-dir.y)/(PI*.25)),8)]

static func distance_text(m:int)->String:
	return ("~%d m"%(roundi(m/10.)*10) if m<1000 else "~%.1f km"%(m/1000.))

static func lines(sign:Array)->String:
	var rows:=PackedStringArray()
	for option in sign[1]:
		rows.append("%s  %s  %s"%[heading(direction(sign[0],option[0])),option[1],distance_text(option[2])])
	return "\n".join(rows)

# Keep the road junction and the waymark (up to 7.4 m from it)
# free of trees and giant rocks, not just the centerline.
static func clear(p:Vector3,radius:=16.,modern:=true)->bool:
	var at:=Vector2(p.x,p.z)
	for i in range(SIGNS.size() if modern else 11):
		if at.distance_squared_to(SIGNS[i][0])<radius*radius: return true
	return false

static func position_for(sign:Array,sample:Callable)->Variant:
	# Put the post beside an actual road, never on the crossing deck or in
	# the water. Choose the flattest side near the junction deterministically.
	var origin:Vector2=sign[0]
	var best:=INF
	var chosen:Variant=null
	for j in range(16):
		var d:=Vector2.RIGHT.rotated(TAU*j/16.)
		var p:=to_world(origin+d*7.4)
		if Trails.nearest(p,15.)<5.6: continue
		var h:=float(sample.call(p))
		if h<-.05: continue
		var slope:=0.
		for shift in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
			slope=maxf(slope,absf(float(sample.call(p+shift))-h))
		if slope>1.6: continue
		if slope<best:
			best=slope
			chosen=p+Vector3.UP*h
	return chosen

static func art(g:Node,sample:Callable)->Array[Node3D]:
	var result:Array[Node3D]=[]
	for i in range(SIGNS.size()):
		var entry:Array=SIGNS[i]
		var at:Variant=position_for(entry,sample)
		if not at is Vector3: continue
		var post:Node3D=g.node(g.world,at)
		post.name="TrailWaymark"+str(i)
		post.set_meta("waymark",i)
		g.cylinder(post,Vector3.UP*.22,.53,.74,.44,STONE)
		g.cylinder(post,Vector3.UP*1.67,.14,.21,3.1,WOOD)
		g.box(post,Vector3.UP*3.12,Vector3(.60,.20,.60),BRASS)
		g.RegionArt.gem(g,post,Vector3.UP*3.48,.18,.53,TINT)
		for k in range(entry[1].size()):
			var option:Array=entry[1][k]
			var dir:=direction(entry[0],option[0])
			var blade:Node3D=g.node(post,Vector3.UP*(1.85+k*.49))
			blade.rotation.y=atan2(-dir.y,dir.x)
			g.box(blade,Vector3(.72,0,0),Vector3(1.52,.34,.26),WOOD.lightened(.16))
			g.box(blade,Vector3(.71,.12,0),Vector3(1.48,.055,.28),BRASS)
			# A physical arrowhead faces the outgoing path.
			var tip:Node3D=g.box(blade,Vector3(1.48,0,0),Vector3(.26,.26,.29),BRASS)
			tip.rotation.z=PI*.25
		var label:Label3D=g.floating(post,Vector3.UP*4.2,lines(entry),TINT)
		label.name="Directions"
		label.font_size=42
		label.pixel_size=.0053
		label.outline_size=8
		label.visibility_range_end=26.
		for child in post.find_children("*","GeometryInstance3D",true,false):
			if child is not Label3D: child.visibility_range_end=120.
		result.append(post)
	return result
