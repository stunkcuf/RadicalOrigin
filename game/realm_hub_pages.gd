extends RefCounted
## Bounded hub-frame assembler for unreliable, potentially out-of-order
## delivery. Never expose a partial roster or mix ticks/zone headers.
const Protocol=preload("res://trial_protocol.gd")
const Sim=preload("res://trial_sim.gd")
var pending_tick:=-1
var header:PackedInt32Array=[]
var rows:Dictionary={}
var completed:=0
var expanded_pending:=false
var pending_count:=0

func clear():
	pending_tick=-1
	header=PackedInt32Array()
	rows.clear()
	expanded_pending=false
	pending_count=0

func discard_through(tick:int):
	if pending_tick<=tick: clear()

func push(page:Array,latest_tick:int,alternate:=false)->Dictionary:
	if page.size()!=4 or not page[3] is Array or not page[0] is PackedInt32Array or not page[1] is Array or not page[2] is int: return {}
	var incoming:PackedInt32Array=page[0]
	if incoming.size()!=Protocol.HUB_HEADER or incoming[0]<=latest_tick or incoming[1]!=Protocol.PHASES.find("outpost") or incoming[9]!=1: return {}
	var count:int=incoming[18]
	var index:int=page[2]
	var expanded:=index>=Protocol.EXPANDED_PAGE_BASE
	var total:=2
	if expanded:
		total=floori((index-Protocol.EXPANDED_PAGE_BASE)/10.)
		index=(index-Protocol.EXPANDED_PAGE_BASE)%10
		if total<1 or total>4 or index>=total or count<1 or count>Sim.REALM_CAPACITY or total<ceili(count/2.): return {}
		if page[1].size()!=clampi(count-index*2,0,2) or page[3].size()>2: return {}
	else:
		if count<=Sim.MAX_PLAYERS or count>Sim.REALM_CAPACITY or index not in [0,1] or page[1].size()!=(Sim.MAX_PLAYERS if index==0 else count-Sim.MAX_PLAYERS): return {}
		if page[3].size()>(2 if index==0 else 1): return {}
	if incoming[0]<pending_tick: return {}
	if incoming[0]>pending_tick:
		clear()
		pending_tick=incoming[0]
		header=incoming.duplicate()
		expanded_pending=expanded
		pending_count=total
	elif incoming!=header or expanded_pending!=expanded or total!=pending_count:
		# Same tick but divergent header: never assemble it.
		clear()
		return {}
	if rows.has(index) and rows[index]!=[page[1],page[3]]:
		clear()
		return {}
	rows[index]=[page[1],page[3]]
	if rows.size()<total: return {}
	var players:Array=[]
	var foes:Array=[]
	for j in range(total):
		players.append_array(rows[j][0])
		foes.append_array(rows[j][1])
	if expanded and total!=maxi(ceili(players.size()/2.),ceili(foes.size()/2.)):
		clear()
		return {}
	var packet:Array=[header,players,foes]
	var decoded:=Protocol.decode(packet,expanded,alternate)
	clear()
	if not decoded.is_empty(): completed+=1
	return decoded
