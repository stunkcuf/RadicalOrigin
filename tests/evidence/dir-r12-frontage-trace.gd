extends SceneTree
const Sim=preload("res://trial_sim.gd")
const Reach=preload("res://reach_art.gd")
func _initialize():call_deferred("run")
func v(p:Vector3)->Array:return [p.x,p.y,p.z]
func transform_row(t:Transform3D)->Array:return [v(t.basis.x),v(t.basis.y),v(t.basis.z),v(t.origin)]
func run():
 var p=OS.get_environment("QA_REACH_SOURCE")
 var source=FileAccess.get_file_as_string(p)
 var old="\t\t\tmm.set_instance_color(j,entry[2])"
 if source.count(old)!=1:quit(2);return
 source=source.replace("static var cached_scatter:Array[MultiMesh]=[]","static var cached_scatter:Array[MultiMesh]=[]\nstatic var qa_setters:Array=[[],[],[],[]]")
 source=source.replace(old,old+"\n\t\t\tqa_setters[k].append([Transform3D(b,entry[0]),entry[2]])")
 var script=GDScript.new();script.source_code=source
 if script.reload()!=OK:quit(3);return
 script.vegetation();Reach.vegetation()
 if Reach.cached_scatter.size()!=4:quit(4);return
 var rows=[]
 var counts=[]
 for k in range(4):
  var batch=script.qa_setters[k]
  var mm=Reach.cached_scatter[k]
  if mm.instance_count!=batch.size():quit(5);return
  counts.append({"k":k,"count":batch.size(),"triangles":mm.mesh.get_faces().size()/3,"surfaces":mm.mesh.get_surface_count(),"bounds":[v(mm.mesh.get_aabb().position),v(mm.mesh.get_aabb().end)]})
  var arr=[]
  for i in range(batch.size()):
   var t:Transform3D=batch[i][0]
   var c:Color=batch[i][1]
   arr.append({"id":i,"transform":transform_row(t),"rgba":[c.r,c.g,c.b,c.a]})
  rows.append(arr)
 var f=FileAccess.open(OS.get_environment("QA_SHOTS")+"/scatter.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"source_sha256":FileAccess.get_sha256(p),"counts":counts,"batches":rows}))
 f.close()
 print("STOCK QA SETTER TRACE ",JSON.stringify(counts))
 quit(0)
