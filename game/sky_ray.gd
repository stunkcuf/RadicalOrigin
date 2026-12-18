extends RefCounted
## The Cutwater flock follows the Glassrun. One rescue at a time per realm.
## Masks and timers belong to the river. Contributions belong to live peers.
const River=preload("res://glassrun.gd")
const BENDS=[102.,-102.,274.]
const WINDOW=1800 # 90 seconds at 20 Hz
const FLIGHT=600
const REACH=3.6
const BANK_RADIUS=90.
const REWARD=2
var bend:=0
var mask:=0
var ticks:=0
var helpers:Dictionary={}
var award:Callable

static func center(b:int)->Vector3:
	var x:float=BENDS[b]
	return Vector3(x,0,River.bed(x))

static func stake(b:int,i:int)->Vector3:
	var x:float=BENDS[b]+[-24.,24.,0.][i]
	return Vector3(x,0,River.bed(x)+(River.width(x)+13.)*(-1 if i==2 else 1))

static func closest(b:int,bits:int,pos:Vector3)->int:
	var best:=-1
	var d:=INF
	for i in range(3):
		if bits&(1<<i): continue
		var gap:=pos.distance_squared_to(stake(b,i))
		if gap<d:
			d=gap
			best=i
	return best

func step():
	if ticks<=0: return
	ticks-=1
	if ticks==0:
		if mask==7: bend=(bend+1)%BENDS.size()
		helpers.clear()
		mask=0

func cut(p:Dictionary,players:Dictionary)->bool:
	if mask==7 or p.hp<=0 or p.p.distance_squared_to(center(bend))>BANK_RADIUS*BANK_RADIUS: return false
	var i:=closest(bend,mask,p.p)
	if p.p.distance_to(stake(bend,i))>REACH: return false
	var next:=mask|(1<<i)
	if next==7:
		var ids:Array=[p.id]
		for id in helpers:
			if id==p.id or not players.has(id): continue
			var other:Dictionary=players[id]
			if other.hp>0 and other.p.distance_to(center(bend))<=BANK_RADIUS: ids.append(id)
		# Commit a single ledger change before releasing the last tether.
		if not award.is_valid() or not award.call(ids): return true
		ticks=FLIGHT
		helpers.clear()
	else:
		helpers[p.id]=true
		if mask==0: ticks=WINDOW
	mask=next
	return true

func packed()->int:
	return (ticks<<5)|(bend<<3)|mask

static func valid(word:int)->bool:
	var b:=(word>>3)&3
	var m:=word&7
	var left:=word>>5
	if word<0 or b>=BENDS.size(): return false
	if m==0: return left==0
	return left>0 and left<=(FLIGHT if m==7 else WINDOW)

static func hint(word:int,pos:Vector3)->String:
	var b:=(word>>3)&3
	var m:=word&7
	var left:=word>>5
	if pos.distance_squared_to(center(b))>BANK_RADIUS*BANK_RADIUS: return ""
	if m==7:
		if left>FLIGHT-220: return "Cutwater   •   The sky ray flies free"
		return ""
	var target:=stake(b,closest(b,m,pos))
	var count:=0 if m==0 else 1 if m in [1,2,4] else 2
	var near:=pos.distance_to(target)<=REACH
	var bearing:=preload("res://eldryth_land.gd").bearing(pos,target)
	if m==0:
		if near: return "E   Cut first tether   •   90s to free the ray"
		var river:=River.hint(pos)
		if not river.is_empty(): return river
		return "Free the sky ray   •   Tether   "+bearing
	var action:="E   Cut tether" if near else "Tether   "+bearing
	return "%s   •   %d / 3 cut   •   %ds"%[action,count,ceili(left/20.)]
