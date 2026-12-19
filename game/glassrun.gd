extends RefCounted
## The Glassrun connects the northern rim of Sunvale to Valenwood.
## Use world metres for the riverbed, water, local names and current.
const START= -425.
const END=12600.
const FORD= -96.
const SPAN=872.

static func bed(x:float)->float:
	return -540.-.932*x+97.*sin(x*.0068)+26.*sin(x*.012)

static func width(x:float)->float:
	return 18.+3.*cos(x*.017)+2.*sin(x*.042)

static func reach(p:Vector3)->float:
	if p.x<START or p.x>END: return 0.
	var d:=absf(p.z-bed(p.x))
	return smoothstep(START,-170.,p.x)*(1.-smoothstep(END-520.,END,p.x))*(1.-smoothstep(186.,411.,d))

static func ford(x:float)->float:
	var off:=absf(wrapf(x-FORD,-SPAN*.5,SPAN*.5))
	return 1.-smoothstep(8.,23.,off)

static func carve(p:Vector3,h:float,rolls:float,detail:float)->float:
	var mix_:=reach(p)
	if mix_<=0.: return h
	var x:=p.x
	var d:=absf(p.z-bed(x))-width(x)
	var terrace:=smoothstep(10.,115.,d)
	var ridge:=smoothstep(74.,186.,d)
	var walls:=(18.+rolls*12.)*terrace+(32.+23.*sin(x*.016+p.z*.008)+rolls*17.)*ridge
	var bank:=smoothstep(-2.,10.,d)
	var depth:=lerpf(-.94,-.40,ford(x))
	var relief:=maxf(0.,1.65+detail*1.7+walls+rolls*2.)
	return lerpf(h,lerpf(depth,relief,bank),mix_)

static func name_at(p:Vector3)->String:
	if reach(p)<.82: return ""
	if absf(p.x-FORD)<29 and absf(p.z-bed(p.x))<57: return "Bellstone Ford"
	if absf(p.z-bed(p.x))<48 and ford(p.x)>.5: return "Reed Crossing"
	if absf(p.x)<56 and absf(p.z+540.)<82: return "The Sundial"
	return "Glassrun Vale" if p.x<6300 else "Glassrun Heights"

static func force(p:Vector3,modern:=true)->float:
	var crossing:=preload("res://bellstone_bridge.gd").crossing(p)
	if p.x< -170. or p.x>END-520. or (crossing>=0 and (modern or crossing==0)): return 0.
	return (1.-ford(p.x))*(1.-smoothstep(-6.,0.,absf(p.z-bed(p.x))-width(p.x)))

static func velocity(p:Vector3,intent:Vector3)->Vector3:
	var flow:=force(p)
	if flow<=0.: return intent
	var downstream:=Vector3(-2.,0.,bed(p.x-1.)-bed(p.x+1.)).normalized()
	return intent*(1.-.77*flow)+downstream*flow*3.25

static func hint(p:Vector3,modern:=true)->String:
	var bridge:=preload("res://bellstone_bridge.gd").name_at(p,modern)
	if not bridge.is_empty(): return bridge+" • Follow the trail"
	if reach(p)<.99 or absf(p.z-bed(p.x))>width(p.x)+18: return ""
	if ford(p.x)>.8: return "Shallow ford  •  The stones are safe"
	if force(p,modern)>.2: return "Strong current  •  Shift to dodge across"
	return "Fast water  •  Look for the pale stones"
