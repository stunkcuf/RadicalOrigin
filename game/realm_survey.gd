extends RefCounted
## Server-owned geography. Each hero sees only their own survey. There is no client discovery RPC and no XP for coverage.
const Land=preload("res://eldryth_land.gd")
const Store=preload("res://realm_store.gd")
const WIDTH=24
const HEIGHT=20
const LIMIT=1<<WIDTH
const VERSION=1
# Optional private wilderness checkpoint. Never sent in the map packet.
var trail:Array=[]
var path:=""
var rows:=blank()
var provinces:=0
var towns:=0
var broad:=blank()

static func blank()->PackedInt32Array:
	var result:=PackedInt32Array()
	result.resize(HEIGHT)
	return result

static func cell(p:Vector3)->Vector2i:
	var delta:=p-Land.CENTER
	var uv:=Vector2(delta.x,delta.z)/(2*Land.EXTENT)+Vector2(.5,.5)
	return Vector2i(clampi(floori(uv.x*WIDTH),0,WIDTH-1),clampi(floori(uv.y*HEIGHT),0,HEIGHT-1))

static func known(data:PackedInt32Array,p:Vector3)->bool:
	var id:=cell(p)
	return data.size()==HEIGHT and (data[id.y]&(1<<id.x))!=0

func restore(old:Variant)->bool:
	if not old is Dictionary or old.get("version")!=VERSION or not old.get("rows") is Array or old.rows.size()!=HEIGHT: return false
	var outer:Variant=old.get("broad",Array(blank()))
	if not outer is Array or outer.size()!=HEIGHT: return false
	for value in old.rows+outer:
		if not Store.integer(value,0,LIMIT-1): return false
	if not Store.integer(old.get("provinces",0),0,2047): return false
	if not Store.integer(old.get("towns",0),0,127): return false
	var camp:Variant=old.get("trail",[])
	if not camp is Array: return false
	if not camp.is_empty():
		if camp.size()!=3 or not Store.integer(camp[0],-1439950,3359950) or not Store.integer(camp[1],-2339950,1259950) or not Store.integer(camp[2],1,10000): return false
		var pos:=Vector3(camp[0]*.01,0,camp[1]*.01)
		if (Land.Wild.edge(pos)<=0 and (pos!=Land.SITES[0]+Land.Sites.REST or not (int(old.get("towns",0))&1))) or not seen(PackedInt32Array(outer),outer_cell(pos)): return false
	trail=camp.duplicate()
	towns=int(old.get("towns",0))
	provinces=int(old.get("provinces",0))
	rows=PackedInt32Array(old.rows)
	broad=PackedInt32Array(outer)
	return true

func open(file:String)->bool:
	if FileAccess.file_exists(file):
		if not restore(Store.read_json(file)): return false
	else:
		trail=[]
		rows=blank()
		broad=blank()
		towns=0
		provinces=0
	path=file
	return true

func record()->Dictionary:
	return {"version":VERSION,"rows":Array(rows),"broad":Array(broad),"provinces":provinces,"towns":towns}

static func outer_cell(p:Vector3)->Vector2i:
	var uv:=Land.Wild.uv(p)
	return Vector2i(clampi(floori(uv.x*WIDTH),0,WIDTH-1),clampi(floori(uv.y*HEIGHT),0,HEIGHT-1))

static func seen(data:PackedInt32Array,c:Vector2i)->bool:
	return data.size()==HEIGHT and (data[c.y]&(1<<c.x))!=0

static func reveal(data:PackedInt32Array,c:Vector2i,radius:int):
	for j in range(maxi(0,c.y-radius),mini(HEIGHT,c.y+radius+1)):
		for i in range(maxi(0,c.x-radius),mini(WIDTH,c.x+radius+1)):
			if (i-c.x)*(i-c.x)+(j-c.y)*(j-c.y)<=radius*radius:
				data[j]|=1<<i

func resume(hero:Dictionary):
	if trail.is_empty(): return
	hero.p=Vector3(trail[0]*.01,0,trail[1]*.01)
	hero.hp=mini(int(trail[2]),int(hero.max_hp))

func checkpoint(hero:Dictionary,flush:bool)->Array:
	var p:Vector3=hero.p
	if hero.hp<=0: return []
	# Resume inside Tidewatch at its safe hearth, away from roaming shades.
	if Land.Sites.nearby(p)==0:
		var hearth:Vector3=Land.SITES[0]+Land.Sites.REST
		return [roundi(hearth.x*100.),roundi(hearth.z*100.),maxi(1,ceili(hero.hp))]
	if Land.Wild.edge(p)<=.02: return []
	var next:=[roundi(p.x*100.),roundi(p.z*100.),maxi(1,ceili(hero.hp))]
	if not flush and not trail.is_empty() and trail[2]==next[2]:
		var previous:=Vector3(trail[0]*.01,0,trail[1]*.01)
		if previous.distance_squared_to(p)<48.*48.: return trail
	return next

func observe(residents:Dictionary,owner:=0,flush:=false)->bool:
	if residents.is_empty(): return true
	var next:=rows.duplicate()
	var outside:=broad.duplicate()
	var found:=provinces
	var visited:=towns
	for hero in residents.values():
		if hero.hp<=0: continue
		var p:Vector3=hero.p
		var rank:int=int(hero.get("insight",0))
		if hero.get("commissions",0)>0 or hero.get("atlas",0)>0: rank+=1
		if hero.get("clears",0)+hero.get("expeditions",0)+hero.get("heartwood",0)+hero.get("tidal",0)>0: rank+=1
		# The continent is coarse. Only shade traversed cells there. Local
		# sight increases with progress but never requires it to explore.
		reveal(outside,outer_cell(p),0)
		found|=1<<Land.Wild.province(p)
		var site:=Land.Sites.nearby(p)
		if site>=0: visited|=1<<site
		if Land.Wild.edge(p)<=0: reveal(next,cell(p),1+clampi(rank,0,2))
	var camp:=checkpoint(residents[owner],flush) if owner!=0 else []
	if visited==towns and next==rows and found==provinces and outside==broad and camp==trail: return true
	if not path.is_empty():
		var data:={"version":VERSION,"rows":Array(next),"broad":Array(outside),"provinces":found,"towns":visited}
		if not camp.is_empty():
			# Rounding to centimetres can move a position over a cell edge.
			var exact:=Vector3(camp[0]*.01,0,camp[1]*.01)
			reveal(outside,outer_cell(exact),0)
			data.broad=Array(outside)
			data.trail=camp
		if not Store.atomic_json(path,data): return false
	trail=camp
	provinces=found
	towns=visited
	rows=next
	broad=outside
	return true
