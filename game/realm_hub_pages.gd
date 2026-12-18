extends RefCounted
## Bounded hub-frame assembler for unreliable, potentially out-of-order
## delivery. Never expose a partial roster or mix ticks/zone headers.
const Protocol=preload("res://trial_protocol.gd")
const Sim=preload("res://trial_sim.gd")
var pending_tick:=-1
var header:PackedInt32Array=[]
var rows:Dictionary={}
var completed:=0

func clear():
	pending_tick=-1
	header=PackedInt32Array()
	rows.clear()

func discard_through(tick:int):
	if pending_tick<=tick: clear()

func push(page:Array,latest_tick:int)->Dictionary:
	if page.size()!=4 or not page[3] is Array or not page[0] is PackedInt32Array or not page[1] is Array or not page[2] is int: return {}
	var incoming:PackedInt32Array=page[0]
	if incoming.size()!=Protocol.HUB_HEADER or incoming[0]<=latest_tick or incoming[1]!=Protocol.PHASES.find("outpost") or incoming[9]!=1: return {}
	var count:int=incoming[18]
	var index:int=page[2]
	if count<=Sim.MAX_PLAYERS or count>Sim.REALM_CAPACITY or index not in [0,1] or page[1].size()!=(Sim.MAX_PLAYERS if index==0 else count-Sim.MAX_PLAYERS): return {}
	if page[3].size()>(2 if index==0 else 1): return {}
	if incoming[0]<pending_tick: return {}
	if incoming[0]>pending_tick:
		clear()
		pending_tick=incoming[0]
		header=incoming.duplicate()
	elif incoming!=header:
		# Same tick but divergent header: never assemble it.
		clear()
		return {}
	if rows.has(index) and rows[index]!=[page[1],page[3]]:
		clear()
		return {}
	rows[index]=[page[1],page[3]]
	if rows.size()<2: return {}
	var packet:Array=[header,rows[0][0]+rows[1][0],rows[0][1]+rows[1][1]]
	var decoded:=Protocol.decode(packet)
	clear()
	if not decoded.is_empty(): completed+=1
	return decoded
