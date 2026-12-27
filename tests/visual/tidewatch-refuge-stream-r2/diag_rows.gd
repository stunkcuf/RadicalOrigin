extends SceneTree
const Reach=preload("res://reach_art.gd")
const Trial=preload("res://refuge_stream_trial.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	Reach.vegetation()
	var p:Array=JSON.parse_string(FileAccess.get_file_as_string("res://Tidewatch-Distant-Coastal-Trees-R1-Context-QA.json")).placement
	var a:Array=[]
	for g:Dictionary in p:
		for row:Dictionary in g.old_exact_rows:
			var mm:MultiMesh=Reach.cached_scatter[int(row.kind)]
			var want:=Trial.transform_row(row)
			var col:=Trial.c4(row.color)
			var near:=INF
			var idx:=-1
			for i in mm.instance_count:
				var n:=mm.get_instance_transform(i).origin.distance_to(want.origin)
				if n<near:near=n;idx=i
			var actual:=mm.get_instance_transform(idx)
			a.append({"id":g.old_rows[0],"kind":row.kind,"distance":near,"idx":idx,"want":str(want),"actual":str(actual),"basis_match":actual.basis.is_equal_approx(want.basis),"old_color":str(col),"actual_color":str(mm.get_instance_color(idx)),"color_match":Trial.color_close(mm.get_instance_color(idx),col)})
	var trial:=Trial.new()
	root.add_child(trial)
	print("kit keys ",trial.load_kit("res://Tidewatch-Distant-Coastal-Trees-R1.glb").keys())
	FileAccess.open(OS.get_cmdline_user_args()[-1],FileAccess.WRITE).store_string(JSON.stringify(a,"\t"))
	quit()
