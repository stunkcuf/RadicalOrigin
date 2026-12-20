extends RefCounted
## Two independently crafted chest pieces. Prices, ownership and effects
## are authoritative; the client sends only a bounded selection.
const BUILD=3048
const Release=preload("res://release_info.gd")
const FEATURE=370251
const FIRST_ACTION=370252
const EMPTY=[0,0]
const ITEMS=[
	{},
	{"name":"Sunward Vest","cost":2,"resin":2,"effect":"15% less incoming damage","color":Color("#d8b481")},
	{"name":"Stormthread Mantle","cost":3,"resin":3,"effect":"+8% damage to enemies","color":Color("#82cbdc")}
]

static func enabled()->bool:
	return Release.BUILD>=BUILD

static func integer(n:Variant,limit:int)->bool:
	return (n is int or n is float) and is_finite(float(n)) and n==int(n) and n>=0 and n<=limit

static func valid(a:Variant)->bool:
	return a is Array and a.size()==2 and integer(a[0],3) and integer(a[1],2) and (a[1]==0 or owns(int(a[0]),int(a[1])))

static func owns(mask:int,item:int)->bool:
	return item in [1,2] and (mask&(1<<(item-1)))!=0

static func current(p:Dictionary)->int:
	var a:Variant=p.get("armor",EMPTY)
	return int(a[1]) if enabled() and valid(a) else 0

static func damage(p:Dictionary)->int:
	return 8 if current(p)==2 else 0

static func incoming(p:Dictionary)->float:
	return .85 if current(p)==1 else 1.

static func is_action(code:int)->bool:
	return code>=FIRST_ACTION and code<=FIRST_ACTION+2

static func affordable(p:Dictionary,stock:Array,item:int)->bool:
	return item in [1,2] and p.aether>=ITEMS[item].cost and stock.size()==3 and stock[1]>=ITEMS[item].resin

static func change(p:Dictionary,item:int)->bool:
	if not enabled() or item<0 or item>2 or not valid(p.get("armor")) or p.armor[1]==item: return false
	if item!=0 and not owns(p.armor[0],item):
		if not affordable(p,p.supplies,item): return false
		p.aether-=ITEMS[item].cost
		p.supplies[1]-=ITEMS[item].resin
		p.armor[0]|=1<<(item-1)
	p.armor[1]=item
	return true

# Only the recipient receives their own ownership mask. The public roster
# includes only the equipped appearance in the current zone.
static func packet(zone:int,roster:Dictionary,id:int)->PackedInt32Array:
	var a:Array=roster[id].armor
	var out:=PackedInt32Array([FEATURE,zone,a[0],roster.size()])
	for other in roster: out.append_array(PackedInt32Array([other,current(roster[other])]))
	return out

static func read(data:PackedInt32Array,id:int)->Dictionary:
	if data.size()<6 or data[0]!=FEATURE or data[1]<0 or data[1]>4 or data[2]<0 or data[2]>3 or data[3]<1 or data[3]>8 or data.size()!=4+2*data[3]: return {}
	var roster:Dictionary={}
	for i in range(4,data.size(),2):
		if data[i]<=0 or roster.has(data[i]) or data[i+1]<0 or data[i+1]>2: return {}
		roster[data[i]]=data[i+1]
	if not roster.has(id) or not valid([data[2],roster[id]]): return {}
	return {"zone":data[1],"mask":data[2],"roster":roster}

# Re-tint the actual articulated torso mesh, not a floating icon or another
# rigid attachment. Preserve the original race/class palette for stowing.
static func equip(actor:Node3D,item:int):
	var torso:=actor.get_node_or_null("Rig/Torso") as MeshInstance3D
	if torso==null or item<0 or item>2 or int(torso.get_meta("chest_item",-1))==item: return
	if not torso.has_meta("chest_original"):
		var original:Array=[]
		for i in range(torso.mesh.get_surface_count()): original.append(torso.get_surface_override_material(i))
		torso.set_meta("chest_original",original)
	var original:Array=torso.get_meta("chest_original")
	for i in range(original.size()): torso.set_surface_override_material(i,original[i])
	torso.set_meta("chest_item",item)
	if item==0: return
	var tint:Color=ITEMS[item].color
	preload("res://faction_art.gd").dye(torso,{"CultureCloth":tint.darkened(.48),"CulturePanel":tint.darkened(.13),"CultureTrim":tint.lightened(.18),"CultureLumen":tint.lightened(.3)})
