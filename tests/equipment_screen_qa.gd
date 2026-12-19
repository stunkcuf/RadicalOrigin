extends SceneTree
const Bag=preload("res://realm_inventory.gd")
const Way=preload("res://realm_wayfinder.gd")
const Sim=preload("res://trial_sim.gd")
func verify()->int:
 if not "--isolated-local-qa" in OS.get_cmdline_user_args(): return 1
 var me:Dictionary={"ore":2,"seal":0,"glass":0,"atlas":0,"aether":3,"relics":0,"relic":0,"max_hp":110.,"expeditions":0,"heartwood":0,"clears":0,"tidal":0,"style":3}
 var book:Array=Sim.Story.EMPTY.duplicate()
 var stock:=[2,1,0]
 if Bag.listed(me,book,true,stock,0).map(func(it):return it.id)!=["ore","dawnleaf","sunresin"]: return 2
 if Bag.listed(me,book,true,stock,1).map(func(it):return it.id)!=["dawnleaf","sunresin"]: return 3
 if Bag.listed(me,book,true,stock,2).map(func(it):return it.id)!=["ore"]: return 4
 if Bag.equipment(me).size()!=4 or Bag.equipment(me)[0].status!="Unowned": return 5
 if Bag.stats(me,1)!=[134,0,40] or Bag.stats(me,2)!=[110,12,40] or Bag.stats(me,3)!=[110,0,52]: return 6
 if Bag.relic_offer(me,book,2,true).enabled or Bag.relic_offer(me,book,1,false).enabled or not Bag.relic_offer(me,book,1,true).enabled: return 7
 me.relic=1
 me.relics=1
 me.max_hp=134.
 me.aether=0
 if Bag.stats(me,3)!=[110,0,52] or Bag.equipment(me)[0].status!="Equipped" or Bag.listed(me,book,true,stock,0).any(func(it):return it.id=="relic1"): return 8
 me.relic=0
 me.max_hp=110.
 if not Bag.relic_offer(me,book,1,true).enabled or Bag.relic_offer(me,book,3,true).enabled: return 9
 if not Bag.relic_offer(me,book,1,false,true).enabled or Bag.relic_offer(me,book,1,false,false).enabled or Bag.relic_offer(me,book,3,false,true).enabled: return 16
 for size in [Vector2(800,450),Vector2(1024,576),Vector2(1280,720),Vector2(1920,1080)]:
  var z:=Bag.zoom(size)
  if z<=0 or Bag.SIZE.x*z>size.x or Bag.SIZE.y*z>size.y: return 10
  for i in range(18):
   if not Rect2(Vector2.ZERO,Bag.SIZE).encloses(Bag.tile(i)): return 11
  for i in range(4):
   if Bag.filter_rect(i).intersects(Bag.tile(0)): return 12
 var camp:Vector3=Sim.Camps.POINTS[0]
 var near:Vector3=camp+Vector3(5,0,0)
 var far:Vector3=Sim.Camps.POINTS[3]+Vector3(80,0,0)
 if Way.forge_route({"camp_services":false},near).p!=Sim.WORKSHOP: return 13
 if Way.forge_route({"camp_services":true},near).p!=camp+Sim.Camps.FORGE_OFFSET: return 14
 if Way.forge_route({"camp_services":true},far).p!=Sim.WORKSHOP: return 15
 print("PASS: separate wallet, material/quest filters, true ownership, HP/damage/class-sustain comparisons, locked and remote offers, free re-equip, 4 window sizes, known/local forge route and fog guard")
 return 0
func _initialize():
 var code:=verify()
 if code: push_error("Equipment screen test "+str(code))
 quit(code)
