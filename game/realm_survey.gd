extends RefCounted
## Server-owned geography. Each hero sees only their own survey. There is no client discovery RPC and no XP for coverage.
const Land=preload("res://eldryth_land.gd")
const Store=preload("res://realm_store.gd")
const WIDTH=24
const HEIGHT=20
const LIMIT=1<<WIDTH
const VERSION=1
var path:=""
var rows:=blank()
var provinces:=0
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
	provinces=int(old.get("provinces",0))
	rows=PackedInt32Array(old.rows)
	broad=PackedInt32Array(outer)
	return true

func open(file:String)->bool:
	if FileAccess.file_exists(file):
		if not restore(Store.read_json(file)): return false
	else:
		rows=blank()
		broad=blank()
		provinces=0
	path=file
	return true

func record()->Dictionary:
	return {"version":VERSION,"rows":Array(rows),"broad":Array(broad),"provinces":provinces}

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

func observe(residents:Dictionary)->bool:
	if residents.is_empty(): return true
	var next:=rows.duplicate()
	var outside:=broad.duplicate()
	var found:=provinces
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
		if Land.Wild.edge(p)<=0: reveal(next,cell(p),1+clampi(rank,0,2))
	if next==rows and found==provinces and outside==broad: return true
	if not path.is_empty() and not Store.atomic_json(path,{"version":VERSION,"rows":Array(next),"broad":Array(outside),"provinces":found}): return false
	provinces=found
	rows=next
	broad=outside
	return true
