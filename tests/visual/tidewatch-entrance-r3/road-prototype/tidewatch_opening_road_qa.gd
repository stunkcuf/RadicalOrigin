extends SceneTree
const Journey=preload("res://realm_journey.gd")
const World=preload("res://realm_world.gd")
const S=World.Sim
const Runtime=preload("res://trial_runtime.gd")
var checks:=0
var failures:=0
func _initialize():run.call_deferred()
func ck(ok:bool,msg:String):
 checks+=1
 if not ok:failures+=1;push_error(msg)
func run():
 if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("opening-road-qa-"):quit(3);return
 var w:=World.new()
 ck(w.add_player(1,"Road fixture",0,3),"isolated fresh actor")
 var p:Dictionary=w.players[1].duplicate(true)
 var f:=w.snapshot_for(1);f.story=p.story.duplicate();f.regional_quests=true
 # Controlled read-only snapshots: actual full walks verified separately.
 p.commissions=1;p.p=Vector3(-6,0,11)
 var goal:=Journey.first_goal(f,p,Journey.SCENIC_OPENING_BUILD)
 ck(goal.first_stage==0 and goal.p==S.Land.SITES[0]+S.Story.GUIDE,"known first guide")
 var prior_goal:=goal.duplicate(true);var prior_p:=p.duplicate(true);var prior_f:=f.duplicate(true)
 for b in [0,3190,3255,3256,Journey.SCENIC_OPENING_BUILD-1]:
  ck(Journey.opening_road(goal,f,p,b)==goal,"all assigned live/staged builds untouched")
 var scenic:=Journey.opening_road(goal,f,p,Journey.SCENIC_OPENING_BUILD)
 ck(scenic.p==Vector3(14,0,24) and scenic.destination==goal.p and scenic.trail,"known local east exit first")
 ck(goal==prior_goal and f==prior_f and p==prior_p,"read-only no grant/source mutation")
 for flag in ["apprentice","hostile","approximate"]:
  var alt:=goal.duplicate(true);alt[flag]=true
  ck(Journey.opening_road(alt,f,p,Journey.SCENIC_OPENING_BUILD)==alt,"respect "+flag)
 for property in ["hub_fault","award_state","phase","realm","story"]:
  var alt:=f.duplicate(true)
  match property:
   "hub_fault":alt[property]=true
   "award_state":alt[property]=2
   "phase":alt[property]="wilds"
   "realm":alt[property]=false
   "story":alt[property]=[S.Story.TALK,0,0,0,0,0,0,0]
  ck(Journey.opening_road(goal,alt,p,Journey.SCENIC_OPENING_BUILD)==goal,"guard "+property)
 for property in ["hp","commissions","travel_lock","p"]:
  var alt:=p.duplicate(true)
  match property:
   "hp","commissions":alt[property]=0
   "travel_lock":alt[property]=1.
   "p":alt[property]=Vector3.INF
  ck(Journey.opening_road(goal,f,alt,Journey.SCENIC_OPENING_BUILD)==goal,"guard "+property)
 for point in [Vector3(300,0,100),goal.p-Vector3(1,0,0),Vector3(-40,0,-50)]:
  var alt:=p.duplicate(true);alt.p=point
  ck(Journey.opening_road(goal,f,alt,Journey.SCENIC_OPENING_BUILD)==goal,"free wandering or already arrived")
 for i in range(Journey.OPENING_ROAD.size()-1):
  var alt:=p.duplicate(true);alt.p=Journey.OPENING_ROAD[i]
  var next:=Journey.opening_road(goal,f,alt,Journey.SCENIC_OPENING_BUILD)
  ck(next.p==Journey.OPENING_ROAD[i+1],"forward exact road turn "+str(i))
 var holder:=Node3D.new();var rt:=Runtime.new(holder)
 rt.realm_build=Journey.SCENIC_OPENING_BUILD;rt.frame=f.duplicate(true);rt.frame.players={0:p}
 ck(rt.current_route()==Journey.FIRST_MODE,"optional first journey remains default")
 rt.route_mode="free";ck(rt.current_route()=="free" and rt.raw_route().get("p")==null,"explicit free cancels advice")
 rt.route_mode="story";ck(rt.current_route()=="story" and not rt.raw_route().get("detail","").begins_with("Trade road to Tidewatch"),"explicit story retains own route")
 rt.free();holder.free();w.close()
 print("Opening road focused checks ",checks-failures,"/",checks,"; prototype sentinel only")
 quit(0 if failures==0 else 1)
