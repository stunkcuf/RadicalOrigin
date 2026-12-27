extends SceneTree
func _initialize():call_deferred("run")
func run():
 print("display=",DisplayServer.get_name()," adapter=",RenderingServer.get_video_adapter_name()," adapter_vendor=",RenderingServer.get_video_adapter_vendor())
 var rd:=RenderingServer.create_local_rendering_device()
 print("local rendering device=",rd!=null)
 if rd!=null:rd.free()
 var vp:=SubViewport.new()
 vp.size=Vector2i(64,64);root.add_child(vp)
 var camera:=Camera3D.new();vp.add_child(camera);camera.position=Vector3(0,0,3);camera.current=true
 var n:=MeshInstance3D.new();n.mesh=BoxMesh.new();vp.add_child(n)
 await process_frame;await process_frame
 var tex:=vp.get_texture()
 var img:=tex.get_image() if tex!=null else null
 print("viewport readback=",img!=null and not img.is_empty())
 quit()
