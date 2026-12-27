extends SceneTree
const Old=preload("res://tests/macro_tree_baseline_probe.gd")
const Missing=preload("res://tests/macro_tree_missing_probe.gd")
func _initialize():run.call_deferred()
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_user_data_dir().contains("macro-tree-qa"):
		quit(3);return
	Old.vegetation()
	Missing.vegetation()
	var count:=0
	var okay:bool=Missing.cached_tree_plan.roots.is_empty() and Missing.cached_tree_plan.kit.is_empty()
	for k in range(4):
		okay=okay and Old.exact_rows[k].size()==Missing.exact_rows[k].size()
		for i in range(Old.exact_rows[k].size()):
			count+=1
			okay=okay and Old.exact_rows[k][i]==Missing.exact_rows[k][i]
	print("MISSING-KIT guard exact baseline rows ",count," result ",okay)
	quit(0 if okay else 1)
