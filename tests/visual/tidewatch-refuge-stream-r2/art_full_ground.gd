extends SceneTree
# Isolated exact retained native terrain. No geometry change, no game release.
const Reach=preload("res://reach_art.gd")
func _initialize()->void:
	if "--isolated-refuge-ground" not in OS.get_cmdline_user_args():quit(2);return
	call_deferred("run")
func run()->void:
	var m=Reach.ground_mesh(true)
	var a=m.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var c:PackedColorArray=a[Mesh.ARRAY_COLOR]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var verts=[]
	for i in range(v.size()):
		verts.append({"p":[v[i].x,v[i].y,v[i].z],"normal":[n[i].x,n[i].y,n[i].z],"color":[c[i].r,c[i].g,c[i].b,c[i].a],"road":uv[i].x})
	var tris=[]
	for i in range(0,ix.size(),3):tris.append([ix[i],ix[i+1],ix[i+2]])
	var f=FileAccess.open(OS.get_cmdline_user_args()[-1],FileAccess.WRITE)
	f.store_string(JSON.stringify({"ground":verts,"triangles":tris}));f.close()
	print("Exact native full BasinGround: ",v.size()," verts ",tris.size()," triangles.")
	quit()
