extends RefCounted
## Disposable actual shared-realm first commission and route to Tidewatch.
## No position assignments, no live network; use acknowledged movement and E.
const Journey=preload("res://realm_journey.gd")
const World=preload("res://realm_world.gd")
const Store=preload("res://realm_store.gd")
const Reach=preload("res://reach_art.gd")
const Runtime=preload("res://trial_runtime.gd")
const Sim=World.Sim
const Way=Journey.Wayfinder
const BUILD=2147483647
const PATH="user://opening-route-v17.json"
var w:=World.new()
var store:=Store.new()
var key_:String
var seq:=0
var actions:=0
var checks:=0
var failures:Array=[]
var samples:Array=[]
var stages:Dictionary={}
var traveled:=0.
var steps:=0
var max_grade:=0.
func ck(ok:bool,why:String):
 checks+=1
 if not ok:failures.append(why)
func player()->Dictionary:return w.players[1]
func frame()->Dictionary:
 var f:=w.snapshot_for(1)
 f.story=player().story.duplicate()
 f.regional_quests=true
 return f
func tx(id:int,op:String)->Dictionary:return store.transact(key_,op) if id==1 else {}
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func route()->Dictionary:
 var f:=frame()
 return Way.collision_guide(Journey.first_route(f,player(),BUILD),f,player())
func record(stage:String,raw_pos:Vector3,aim:Vector3,initial:=false)->Dictionary:
 # Use exact shared-realm settled orbit, not offline campaign camera.
 var g:=Node3D.new()
 var rt:=Runtime.new(g)
 rt.realm_build=BUILD;rt.zone_outpost=true
 var p:=raw_pos;p.y=rt.realm_height(p)
 var d:=aim-raw_pos
 var yaw:=0. if initial or Vector2(d.x,d.z).length()<.001 else atan2(-d.x,-d.z)
 var target:=rt.orbit_limit(p+Vector3(1.,rt.pitch,rt.distance).rotated(Vector3.UP,yaw),Way.extent(Way.zone("outpost")))
 var arm:=Vector2(target.x-p.x,target.z-p.z).length()
 if arm<rt.distance:target.y=p.y+maxf(3.,rt.pitch*arm/rt.distance)
 var focus:=p+Vector3(0,1.5,-.5).rotated(Vector3.UP,yaw)
 var result:Dictionary={"stage":stage,"position":p,"eye":target,"focus":focus,"yaw":yaw,"step":steps}
 rt.free();g.free()
 return result
func tick(d:Vector2,do_act:bool):
 var before:Vector3=player().p
 seq+=1
 var ok:=w.movement(1,seq,d)
 if not ok:ck(false,"movement rejected")
 if do_act:
  actions+=1;ck(w.action(1,actions,5),"E accepted")
  ck(not w.action(1,actions,5),"duplicate E rejected")
 w.step();steps+=1
 var after:Vector3=player().p
 var ds:=after.distance_to(before)
 traveled+=ds
 ck(ds<.65,"no teleport")
 if ds>.001:max_grade=maxf(max_grade,absf(Reach.cover_height(after)-Reach.cover_height(before))/ds)
func run()->Dictionary:
 ck(Store.atomic_json(PATH,{"version":17,"profiles":{}}) and store.open(PATH),"isolated ledger")
 w.realm_transact=tx
 var e:=store.create("Opening fixture",0,3,"1".repeat(64))
 key_=e.hash
 ck(w.add_player(1,"Opening fixture",0,3),"fresh slot")
 ck(w.personal[1].open("user://opening-route-survey.json"),"isolated survey")
 w.apply_profile(player(),e.profile);player().regional_quests=true
 w.step()
 ck(player().p==Sim.arrival_position(0) and player().commissions==0,"actual fresh spawn")
 var spawn:Vector3=player().p
 stages.shared_spawn=record("shared_spawn",spawn,spawn,true)
 var local_done:=false
 var local_length:=0.
 var local_steps:=0
 var guide_point:Vector3=Sim.Land.SITES[0]+Sim.Story.GUIDE
 var trail_ticks:=0
 var direct_ticks:=0
 for i in range(7000):
  if player().hp<=0 or w.hub_fault:break
  var p:Vector3=player().p
  if not local_done and player().commissions==1:
   local_done=true;local_length=traveled;local_steps=steps
   ck(player().aether==1 and player().supplies[2]==1 and player().advancement[0]==65,"earned exact first commission")
   ck(not Journey.first_goal(frame(),player(),BUILD).get("apprentice",false),"natural Tidewatch handoff")
   stages.shared_departure=record("shared_departure",p,Vector3(14,0,24))
  if player().story[0]&Sim.Story.TALK:break
  var g:=route()
  var at:Variant=g.get("p")
  if not at is Vector3:
   tick(Vector2.ZERO,false);continue
  var d:Vector3=at-p
  var need:float=1.0 if g.get("detour",false) else 2.1 if not local_done else 2.0
  if local_done:
   if g.get("trail",false):trail_ticks+=1
   else:direct_ticks+=1
   samples.append({"p":p,"aim":at,"step":steps,"distance":traveled-local_length,"trail":g.get("trail",false)})
  if d.length()>need:
   tick(Vector2(d.x,d.z).normalized(),false);continue
  var interact:bool=not g.get("detour",false) and not g.get("trail",false) and player().hub_cd<=0.
  if interact:
   var label_:String=""
   if not local_done:
    if not player().commission_active:label_="shared_steward"
    elif player().seal==1:label_="shared_return"
    elif player().ore==3:label_="shared_forge"
    elif player().ore==0:label_="shared_gather"
   else:label_="shared_guide"
   if not label_.is_empty() and not stages.has(label_):stages[label_]=record(label_,p,at)
  tick(Vector2.ZERO,interact)
 ck(local_done and player().commissions==1,"real commission completed")
 ck(bool(player().story[0]&Sim.Story.TALK) and player().p.distance_to(guide_point)<=Sim.Story.REACH,"actual first guide reached and quest accepted")
 ck(player().hp>0 and not w.hub_fault,"hero alive and no authority fault")
 var cold:=Store.new()
 ck(cold.open(PATH) and cold.profiles==store.profiles,"cold v17 ledger exact")
 # Actual guide drops the trade graph for direct guidance at <180m.
 # Measure the difference; do not pretend the player walked graph anchors.
 var references:Array=[]
 for spec in [["east_plaza",Vector3(14,0,24)],["authored_crest",Vector3(82,0,17)],["authored_turn",Vector3(134,0,24)],["authored_crossroads",Vector3(188,0,24)],["authored_entry",Vector3(188,0,46)]]:
  var dist:=INF
  for sample in samples:dist=minf(dist,sample.p.distance_to(spec[1]))
  references.append({"reference":spec[0],"point":xyz(spec[1]),"nearest_walk_m":dist})
 ck(samples.size()>100,"actual post-commission route samples")
 var local_route_m:=traveled-local_length
 for spec in [["shared_east_exit",.12],["shared_route_quarter",.25],["shared_route_mid",.50],["shared_route_three_quarter",.75],["shared_route_approach",.92]]:
  var best:Dictionary={}
  var dist:=INF
  for sample in samples:
   var gap:float=absf(sample.distance-local_route_m*spec[1])
   if gap<dist:best=sample;dist=gap
  ck(not best.is_empty() and dist<.65,"actual walked distance sample "+spec[0])
  if not best.is_empty():
   var saved_steps:=steps;steps=best.step
   stages[spec[0]]=record(spec[0],best.p,best.aim)
   steps=saved_steps
 var road_samples:Array=[]
 var next_distance:=0.
 var zero_road:=0
 var longest_zero:=0.
 var run_zero:=0.
 for sample in samples:
  if sample.distance<next_distance:continue
  var p:Vector3=sample.p
  var edge:=Sim.Land.apron(p)
  var path:=minf(absf(p.x-4*sin(p.z*.12)),absf(p.z-4-4*cos(p.x*.11)))
  if p.x<Sim.COAST_X:path=absf(p.z-8-2*sin(p.x*.14))
  var weight:float=(1-smoothstep(0,18,edge))*(1-smoothstep(.65,2.8,path))
  var painted_distance:float=Sim.Land.Wild.Trails.nearest(p,12.,true)
  if Reach.height_at(p)>-.19:weight=maxf(weight,1.-smoothstep(3.,8.,painted_distance))
  var in_plaza:=absf(p.x)<=17. and absf(p.z)<=20.
  if weight<.00001 and not in_plaza:
   zero_road+=1;run_zero+=1.;longest_zero=maxf(longest_zero,run_zero)
  else:run_zero=0.
  road_samples.append({"distance_m":sample.distance,"position":xyz(p),"road_weight_source_sample":weight,"in_plaza":in_plaza,"trail_guidance":sample.trail})
  next_distance+=1.
 for name_ in ["shared_spawn","shared_steward","shared_gather","shared_forge","shared_return","shared_departure","shared_east_exit","shared_route_quarter","shared_route_mid","shared_route_three_quarter","shared_route_approach","shared_guide"]:
  ck(stages.has(name_),"actual stage recorded "+name_)
 var rows:Array=[]
 for name_ in stages:
  var row:Dictionary=stages[name_].duplicate()
  for k in ["position","eye","focus"]:row[k]=xyz(row[k])
  rows.append(row)
 var report:Dictionary={"build_reference":BUILD,"prototype_only":true,"checks":checks,"failures":failures,"ticks":steps,"commission_ticks":local_steps,"commission_distance_m":local_length,"walk_to_tidewatch_distance_m":traveled-local_length,"max_sample_grade":max_grade,"trail_ticks":trail_ticks,"direct_ticks":direct_ticks,"graph_reference_distances":references,"road_samples":road_samples,"zero_road_outside_plaza_samples":zero_road,"longest_zero_road_approx_m":longest_zero,"camera_samples":rows,"quest_started":bool(player().story[0]&Sim.Story.TALK),"state":"HEADLESS_AUTHORITY_TRACE_ONLY"}
 w.close()
 return report
