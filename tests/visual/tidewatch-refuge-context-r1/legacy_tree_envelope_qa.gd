extends SceneTree
# Exact root identities selected by offline depth/ID trace. Source-only.
const Reach=preload("res://reach_art.gd")
const Sim=preload("res://trial_sim.gd")
const Macro=preload("res://tidewatch_macro_tree_art.gd")
const Waymarks=preload("res://trail_waymarks.gd")
const Land=Sim.Land
func vec(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
func _initialize()->void:
	if "--isolated-legacy-tree-envelope" not in OS.get_cmdline_user_args():quit(2);return
	call_deferred("run")
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var input:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[-2]))
	var macro:=Macro.load_kit()
	if macro.size()!=2:push_error("Exact existing Macro R2 kit missing");quit(1);return
	var radii:Dictionary={}
	var triangles:Dictionary={}
	for variant in macro:
		var rad:=0.
		var counts:Array=[]
		for mesh:ArrayMesh in macro[variant]:
			var n:=0
			for i in mesh.get_surface_count():
				var arr:=mesh.surface_get_arrays(i)
				n+=arr[Mesh.ARRAY_INDEX].size()/3
				for v:Vector3 in arr[Mesh.ARRAY_VERTEX]:rad=maxf(rad,Vector2(v.x,v.z).length())
			counts.append(n)
		radii[variant]=rad
		triangles[variant]=counts
	var records:Array=[]
	var intact:=0
	var geometry_only_fit:=0
	var match_pixel_fit:=0
	var count:=0
	var failures:Array=[]
	for row in input.top_existing_tree_groups:
		var p:=vec(row.root)
		var size:float=row.size
		var contact_error:=absf(Reach.cover_height(p)-p.y)
		var native_height_error:=absf(Reach.height_at(p)-p.y)
		var route:=Macro.route_distance(p)
		var trail:=minf(Land.Wild.Trails.nearest(p,100.,true),Land.Wild.Trails.nearest(p,100.,false))
		var road_cap:=minf(route,trail)-Macro.ROAD_CANOPY_CLEARANCE
		var code:=absi(roundi(p.x*891.)+roundi(p.z*421.))
		var variant:="A" if code%3!=0 else "B"
		var base_scale:=size*(1.0 if row.outer else .94)*(1.0 if variant=="A" else .89)
		var selected_scale:=minf(base_scale,road_cap/(float(radii[variant])+.16))
		var intact_tree:bool=row.crown_rows.size()==3
		if intact_tree:intact+=1
		var guarded:bool=Sim.Camps.nearby(p,22.)>=0 or Sim.FieldJobs.clear(p,6.) or Waymarks.clear(p)
		var fit:bool=intact_tree and not guarded and contact_error<=.32 and route>=Macro.MIN_DISTANCE and selected_scale>=size*.70
		# The current R2 pack additionally limits region and distance.
		# Fit alone does not authorize widening the current 32-root selection.
		var eligible_current:=fit and p.x>=-8. and p.x<=225. and route<=Macro.MAX_DISTANCE
		if fit:geometry_only_fit+=1;match_pixel_fit+=int(row.matched_visible_pixels)
		if native_height_error>.001:failures.append({"root":row.root,"error":native_height_error})
		count+=1
		records.append({"trunk_row":row.trunk_row,"root":row.root,"intact_crown_rows":row.crown_rows.size(),"source_size":size,"matched_visible_pixels":row.matched_visible_pixels,"region":Land.nearest(p),"native_contact_error_m":contact_error,"original_generator_height_error_m":native_height_error,"authored_connector_distance_m":route,"all_routes_distance_m_capped_100":trail,"max_radius_including_wind_m":road_cap,"existing_R2_variant":variant,"test_only_scale":selected_scale,"guarded":guarded,"geometry_only_fit":fit,"current_R2_scope_fit":eligible_current})
	var result={"status":"SOURCE-ONLY ROOT BUDGET; NOT R2 EXPANSION OR RENDERED CANDIDATE","radii_m":radii,"exact_existing_R2_surface_triangles_near_mid_far":triangles,"group_count":count,"intact_group_count":intact,"geometry_only_fit_count":geometry_only_fit,"geometry_only_fit_matched_offline_pixels":match_pixel_fit,"height_check_failures":failures,"records":records}
	var file:=FileAccess.open(args[-1],FileAccess.WRITE);file.store_string(JSON.stringify(result,"\t"));file.close()
	print("Legacy roots ",count," intact ",intact," provisional geometry fit ",geometry_only_fit," source height errors ",failures.size())
	quit(0 if failures.is_empty() else 1)
