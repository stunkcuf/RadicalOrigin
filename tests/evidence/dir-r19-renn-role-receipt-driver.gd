extends RefCounted
# Default-off quarantined presentation *eligibility* only. No actor writes,
# animations, authority calls, state mutations, persistence, UI or network.
const Journey=preload("res://realm_journey.gd")
const Sim=preload("res://trial_sim.gd")
const MAX_AGE=.15
const ACK_WINDOW=4.8
var enabled:=false
var phase:="watch"
var serial:=-1
var owner:=-1
var accepted_tick:=-1
var actor_id:=0
var elapsed:=0.
var starts:=0
var completions:=0
var cancellations:=0
var reason:=""
func retire(why:String):
	if phase!="watch":
		cancellations+=1
		reason=why
	phase="watch"
	actor_id=0
	elapsed=0.
func new_session():
	retire("session")
	serial=-1
	owner=-1
	accepted_tick=-1
func actor(t)->Node3D:
	if not t.zone_outpost:return null
	var n=t.outpost_art.get("artisan")
	if not is_instance_valid(n) or not n is Node3D or not n.is_inside_tree() or n.is_queued_for_deletion():return null
	if n.get_meta("people",-1)!=1 or n.get_meta("art_role",0)!=-1 or not n.get_meta("authored_people",false):return null
	for path in ["Rig/Torso","Rig/Head","Rig/ArmL/AuthoredMesh","Rig/ArmR/AuthoredMesh","Rig/LegL/AuthoredMesh","Rig/LegR/AuthoredMesh","Rig/ArmR/ClassWeapon"]:
		if not n.has_node(path):return null
	var exact_label:=false
	for c in n.get_children():
		if c is Label3D and c.text=="Artificer Renn":exact_label=true
	return n if exact_label else null
func valid_client(t)->bool:
	return enabled and t.wants_realm and not t.hosting and not t.dedicated and t.running and t.joined and not t.starting and not t.departing and not t.link_stalled and t.last_snapshot_age<=MAX_AGE
func safe_frame(f:Dictionary,id:int)->bool:
	var p:Dictionary=f.get("players",{}).get(id,{})
	return f.get("phase","")=="outpost" and f.get("realm",false) and not f.get("hub_fault",false) and f.get("award_state",0)!=2 and p.get("hp",0.)>0 and p.get("travel_lock",1.)<=.05
func observe(t,old:Dictionary,now:Dictionary):
	if not enabled:return
	var id:int=t.local_id()
	var tick:int=now.get("tick",-1)
	if phase!="watch" and (not valid_client(t) or not safe_frame(now,id) or id!=owner or tick!=int(old.get("tick",-1))+1):
		retire("snapshot continuity")
	if not valid_client(t) or phase!="watch" or tick!=int(old.get("tick",-1))+1 or not safe_frame(old,id) or not safe_frame(now,id):return
	if t.current_route() not in [Journey.FIRST_MODE,"commission"]:return
	var a:Dictionary=old.players[id]
	var b:Dictionary=now.players[id]
	if not Journey.apprentice_first(old,a,t.realm_build) or not Journey.apprentice_first(now,b,t.realm_build):return
	var action:int=b.get("action_id",-1)
	if action<=serial or action!=int(a.get("action_id",-2))+1 or b.get("action",0)!=5:return
	if not a.get("commission_active",false) or not b.get("commission_active",false) or a.get("ore",-1)!=3 or b.get("ore",-1)!=0 or a.get("seal",-1)!=0 or b.get("seal",-1)!=1:return
	if b.get("fx",Vector3.INF)!=Sim.WORKSHOP or Sim.hub_context(a.p).get("kind","")!="workshop" or Sim.hub_context(b.p).get("kind","")!="workshop":return
	var n:=actor(t)
	if n==null:return
	owner=id
	serial=action
	accepted_tick=tick
	actor_id=n.get_instance_id()
	phase="pending"
	reason=""
	elapsed=0.
func advance(t,dt:float):
	if phase=="watch":return
	var n:=actor(t)
	if not valid_client(t) or t.local_id()!=owner or n==null or n.get_instance_id()!=actor_id or not safe_frame(t.frame,owner) or int(t.frame.get("tick",-1))<accepted_tick:
		retire("actor/client lifecycle")
		return
	if phase=="pending":
		if int(t.frame.tick)!=accepted_tick:
			retire("missed fresh render")
			return
		phase="ack"
		starts+=1
	elapsed+=clampf(dt,0.,MAX_AGE)
	if elapsed>=ACK_WINDOW:
		completions+=1
		phase="watch"
		actor_id=0
		elapsed=0.
		reason="complete"
