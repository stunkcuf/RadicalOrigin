extends SceneTree
func _initialize():
 var checked:=0
 for s in ["Trail","Meadow"]:
  for c in ["Albedo","Normal","Roughness"]:
   var path="res://tidewatch_surface_r2/Tidewatch-Surface-R2-%s-%s.png"%[s,c]
   var conf:=ConfigFile.new()
   if conf.load(path+".import")!=OK or conf.get_value("params","mipmaps/generate",false)!=true:
    push_error("Mips missing "+path);quit(2);return
   var tex=load(path) as Texture2D
   var image=tex.get_image()
   if image==null or not image.has_mipmaps() or image.get_mipmap_count()!=10:
    push_error("Actual texture missing full mip chain "+path);quit(3);return
   print(s," ",c," ",image.get_width(),"x",image.get_height()," levels ",image.get_mipmap_count()+1," bytes ",image.get_data_size())
   checked+=1
 print("Texture mip QA ",checked,"/6 imported images with complete 11-level chains")
 quit()
