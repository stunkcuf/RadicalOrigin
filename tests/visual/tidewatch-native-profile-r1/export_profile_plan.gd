extends SceneTree
const Base=preload("res://reach_art.gd")
const Candidate=preload("res://profile_reach.gd")
const Delta=preload("res://profile_delta.gd")
func _initialize()->void:
	if "--isolated-profile-qa" not in OS.get_cmdline_user_args():quit(2);return
	call_deferred("run")
func v3(v:Vector3)->Array:return [v.x,v.y,v.z]
func c4(c:Color)->Array:return [c.r,c.g,c.b,c.a]
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var base:=Base.generate().surface_get_arrays(0)
	var plan:Array=[]
	for recipe in [[69.,36.,6.,4.,1.2,"P1_quarter_trial"],[104.,40.,3.,6.,.95,"P2_crest_diagnostic"],[48.,48.,3.5,8.,1.1,"P3_exit_diagnostic"]]:
		Delta.configure(Vector2(recipe[0],recipe[1]),Vector2(recipe[2],recipe[3]),recipe[4])
		var candidate:=Candidate.generate().surface_get_arrays(0)
		var old:PackedVector3Array=base[Mesh.ARRAY_VERTEX]
		var next:PackedVector3Array=candidate[Mesh.ARRAY_VERTEX]
		var bn:PackedVector3Array=base[Mesh.ARRAY_NORMAL]
		var cn:PackedVector3Array=candidate[Mesh.ARRAY_NORMAL]
		var bc:PackedColorArray=base[Mesh.ARRAY_COLOR]
		var cc:PackedColorArray=candidate[Mesh.ARRAY_COLOR]
		var uv:PackedVector2Array=base[Mesh.ARRAY_TEX_UV2]
		var nodes:Array=[]
		for j in old.size():
			if old[j].distance_squared_to(next[j])<1e-12 and bn[j].distance_squared_to(cn[j])<1e-12 and bc[j]==cc[j]:continue
			nodes.append({"xz":[old[j].x,old[j].z],"before_y":old[j].y,"after_y":next[j].y,"delta":next[j].y-old[j].y,"before_normal":v3(bn[j]),"after_normal":v3(cn[j]),"before_color":c4(bc[j]),"after_color":c4(cc[j]),"road_weight":uv[j].x})
		plan.append({"id":recipe[5],"center_xz":recipe.slice(0,2),"radius_xz":recipe.slice(2,4),"amplitude_m":recipe[4],"nodes":nodes})
	var f:=FileAccess.open(args[-1],FileAccess.WRITE)
	f.store_string(JSON.stringify({"status":"Source-only native trial nodes. P1 quarter, P2 crest, P3 exit; separate trials only, no production mount.","grid_step_m":2.,"plans":plan},"  "))
	f.close()
	quit()
