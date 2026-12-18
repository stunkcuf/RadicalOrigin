extends RefCounted
const Story=preload("res://realm_story.gd")
const Vista=preload("res://realm_vista.gd")
var index:=-1
var root:Node3D
var plate:Label3D
var shards:Array[Node3D]=[]

func build(g:Node):
	var site:Vector3=Story.Land.SITES[index]
	root=g.node(g.world,site)
	var guide:Node3D=g.FactionArt.create(g,site+Story.GUIDE,g.FactionArt.REGION_PEOPLE[index],"Cleric",1,5)
	guide.reparent(root,false)
	guide.position=Story.GUIDE
	guide.rotation.y=PI
	var gold:=Color("#ffd892")
	g.ring(root,Story.GUIDE+Vector3.UP*.07,1.18,gold)
	plate=g.floating(guide,Vector3.UP*3.15,"",gold)
	Vista.readable_label(plate)
	plate.visibility_range_end=27.
	var tint:=Color("#75f8f6")
	for pos in Story.SHARDS:
		var shard:Node3D=g.node(root,pos)
		g.ring(shard,Vector3.UP*.08,.91,tint)
		g.RegionArt.gem(g,shard,Vector3.UP*1.4,.45,1.54,tint)
		for side in [-1,1]:
			g.RegionArt.gem(g,shard,Vector3(.64*side,1.15,0),.12,.52,gold)
		shards.append(shard)

func update(g:Node,frame:Dictionary,who:int):
	if not frame.players.has(who): return
	var i:=Story.Land.Sites.nearby(frame.players[who].p,115.)
	if index!=i:
		if is_instance_valid(root): root.queue_free()
		shards.clear()
		index=i
		if i>=0: build(g)
	if i<0: return
	var book:Array=frame.get("story",Story.EMPTY)
	var bits:int=book[i]
	var marker:="✓" if bits&Story.CLAIM else "?" if Story.ready(bits,i) else "!" if not (bits&Story.TALK) else "◆"
	if i==6 and Story.finished(book) and book[7]==0: marker="?"
	plate.text=marker+"  "+Story.Lore.REGIONS[i].npc
	for j in range(3):
		shards[j].visible=not (bits&(1<<j))
		shards[j].rotation.y=g.clock*1.45+j
