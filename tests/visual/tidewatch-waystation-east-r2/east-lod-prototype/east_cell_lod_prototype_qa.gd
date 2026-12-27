extends SceneTree
## Isolated engineering profiling, not release content. Exercise actual streamed
## MultiMesh swaps and all cardinal edge hysteresis of the narrower east tier.
const Cover=preload("res://ground_cover.gd")
const Reach=preload("res://reach_art.gd")
var checks:=0
var fails:=0
func ck(ok:bool,why:String):
 checks+=1
 if not ok:
  fails+=1
  push_error(why)
func _initialize():run.call_deferred()
func transforms(p:Node3D)->Array:
 var out:=[]
 for child:MultiMeshInstance3D in p.get_children():
  var m:=child.multimesh
  for i in m.instance_count:
   out.append([m.get_instance_transform(i),m.get_instance_color(i)])
 return out
func view_at(k:Vector2i,dir:Vector2,d:float)->Vector3:
 var edge:=Vector2((k.x+.5)*Cover.CELL,(k.y+.5)*Cover.CELL)+dir*Cover.CELL*.5
 var p:=edge+dir*d
 return Vector3(p.x,0,p.y)
func run():
 if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("east-connector-qa"):
  quit(3);return
 var directions:=[Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]
 var east_only:=0
 var original_coast:=0
 for x in range(-3,14):
  for z in range(-4,7):
   var k:=Vector2i(x,z)
   if Cover.east_patch(k) and not Cover.coastal_patch(k):
    east_only+=1
    for dir:Vector2 in directions:
     for d:float in [0.,1.,5.99,6.,6.01,7.5,8.99,9.,9.01,15.,25.]:
      var p:=view_at(k,dir,d)
      var measured:=Cover.cell_range(k,p)
      ck(absf(measured-d)<.001,"cell edge distance")
      ck(Cover.choose_far(k,p,true)==(measured>6.),"east return hysteresis")
      ck(Cover.choose_far(k,p,false)==(measured>=9.),"east departure hysteresis")
   elif Cover.coastal_patch(k):
    original_coast+=1
    for dir:Vector2 in directions:
     for d:float in [0.,6.,9.,14.,16.,19.,25.]:
      var p:=view_at(k,dir,d)
      var measured:=Cover.cell_range(k,p)
      ck(Cover.choose_far(k,p,true)==(measured>14.),"original coast return")
      ck(Cover.choose_far(k,p,false)==(measured>=19.),"original coast departure")
 ck(east_only>0 and original_coast>0,"test both tier families")
 var cover:=Cover.new()
 root.add_child(cover)
 var height:=func(p:Vector3):return Reach.cover_height(p,true)
 cover.set_crossings(true,height)
 var k:=Vector2i(2,0)
 var cell:=cover.make_patch(k,false)
 cover.patches[k]=cell
 var records:=transforms(cell)
 var groups:=cell.get_child_count()
 ck(groups>0 and groups<=3 and records.size()>0,"actual cell contains roots")
 for dir:Vector2 in directions:
  for d:float in [0.,6.,7.5,8.99,9.01,7.5,6.1,5.99,0.]:
   var p:=view_at(k,dir,d)
   cover.update_coastal_lod(p)
   ck(transforms(cell)==records,"transition retains actual transforms/tints")
   ck(cell.get_child_count()==groups,"transition retains native groups")
   ck(cover.update_coastal_lod(p)==0,"stationary no repeated mesh swaps")
   if Cover.cell_range(k,p)<=6.:
    ck(not cell.get_meta("coastal_far"),"close cell retains near mesh")
   elif Cover.cell_range(k,p)>=9.:
    ck(cell.get_meta("coastal_far"),"distant cell uses far mesh")
 cover.free()
 print("EAST CELL LOD PROTOTYPE ",checks," checks, ",fails," failures; ",east_only," east-only cells, ",original_coast," original coastal cells, ",records.size()," actual retained roots")
 quit(0 if fails==0 else 1)
