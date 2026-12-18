extends RefCounted
## Shared knowledge of Eldryth belongs to the server, never an individual
## player profile. There is no client discovery RPC and no XP for coverage.
const Land=preload("res://eldryth_land.gd")
const Store=preload("res://realm_store.gd")
const WIDTH=24
const HEIGHT=20
const LIMIT=1<<WIDTH
const VERSION=1
var path:=""
var rows:=blank()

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

func open(file:String)->bool:
	if FileAccess.file_exists(file):
		var old:Variant=Store.read_json(file)
		if not old is Dictionary or old.get("version")!=VERSION or not old.get("rows") is Array or old.rows.size()!=HEIGHT: return false
		for value in old.rows:
			if not Store.integer(value,0,LIMIT-1): return false
		rows=PackedInt32Array(old.rows)
	else: rows=blank()
	path=file
	return true

func observe(residents:Dictionary)->bool:
	if residents.is_empty(): return true
	var next:=rows.duplicate()
	for hero in residents.values():
		if hero.hp<=0: continue
		var c:=cell(hero.p)
		for j in range(maxi(0,c.y-1),mini(HEIGHT,c.y+2)):
			for i in range(maxi(0,c.x-1),mini(WIDTH,c.x+2)):
				if i==c.x or j==c.y: next[j]|=1<<i
	if next==rows: return true
	if not path.is_empty() and not Store.atomic_json(path,{"version":VERSION,"rows":Array(next)}): return false
	rows=next
	return true
