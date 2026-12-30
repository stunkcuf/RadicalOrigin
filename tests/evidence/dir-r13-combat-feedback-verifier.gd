extends SceneTree
func _initialize():call_deferred("run")
func run():
	var base=OS.get_environment("RO_RECOVERY")
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or args[0]!="--isolated-local-qa":quit(1);return
	var paths=[
		["packs/game-b26e3969487d296906089040d2222b1ec270b9b56fb34d2f5e5e3c48c9219cc3.pck","b26e3969487d296906089040d2222b1ec270b9b56fb34d2f5e5e3c48c9219cc3",143991700],
		["packs/patch-3327b095afc934ee88816a8f7b9a508bd91d4c31af633676f66a964f43b5ea70.pck","3327b095afc934ee88816a8f7b9a508bd91d4c31af633676f66a964f43b5ea70",97020536],
		["packs/trail-c52d010a65d319ed3042c89a339fe423eb05e2269a400243ae1e510ba827baf8.pck","c52d010a65d319ed3042c89a339fe423eb05e2269a400243ae1e510ba827baf8",52369928],
		["packs/field-cdb188e869effd19641b96eef7002d660ee2c288b23dbc5abc7f7fbb00936bf4.pck","cdb188e869effd19641b96eef7002d660ee2c288b23dbc5abc7f7fbb00936bf4",82105100],
		["packs/encounter-0a9b40d61b0e8715c5a751e3cc6607c33ea3d7ed7ed649a136009bc30ad53f64.pck","0a9b40d61b0e8715c5a751e3cc6607c33ea3d7ed7ed649a136009bc30ad53f64",144970692],
		["packs/settlements-4f71fd42de4c1b69ec4c592f9a0da1083159e808fa0cdd18a1e0bb11d5f45e98.pck","4f71fd42de4c1b69ec4c592f9a0da1083159e808fa0cdd18a1e0bb11d5f45e98",24722152]
	]
	var bridge=base+"/../recovery43/deliver/game.pck"
	if FileAccess.get_sha256(bridge)!="f5cfcbc8281faaa75393b16c4e04dfc13cb2ae454d0e917e63e8512c8046c795" or not ProjectSettings.load_resource_pack(bridge,true):quit(2);return
	var cls=load("res://release_bridge.gd")
	var installer=cls.new()
	DirAccess.make_dir_recursive_absolute(installer.CACHE)
	var flow=installer.install_flow()
	if flow.is_empty() or installer.install_flow()!=flow:quit(11);return
	var bad=FileAccess.open(flow,FileAccess.WRITE)
	bad.store_string("isolated corrupt cache fixture")
	bad.close()
	if installer.check(flow,installer.FLOW_HASH,installer.FLOW_BYTES) or installer.install_flow()!=flow:quit(12);return
	print("EMBEDDED FLOW cold/warm/corrupt-repair verified ",FileAccess.get_sha256(flow))
	if flow.is_empty() or not installer.check(flow,installer.FLOW_HASH,installer.FLOW_BYTES):quit(3);return
	for p in paths:
		var path=base+"/../recovery39/readback/"+p[0].get_file()
		if not installer.check(path,p[1],p[2]) or not ProjectSettings.load_resource_pack(path,true):printerr("pack fail ",p[0]);quit(4);return
		print("EXACT MOUNT ",p[0],":",p[2])
	installer.free()
	if not ProjectSettings.load_resource_pack(flow,true):quit(5);return
	if load("res://release_info.gd").BUILD!=3257:quit(13);return
	var main=ResourceLoader.load("res://main.tscn","PackedScene",ResourceLoader.CACHE_MODE_IGNORE_DEEP)
	if main==null:quit(6);return
	print("MAIN PACKED SCENE LOADED; changed compiled flow ",FileAccess.get_sha256(flow))
	# Source override only in isolated QA, prior immutable packed scripts remain intact.
	var sr=GDScript.new()
	sr.source_code=FileAccess.get_file_as_string(base+"/source-wip/shorebound_rake_presentation.gd")
	if sr.reload()!=OK:printerr("R1 script compile");quit(18);return
	sr.take_over_path("res://shorebound_rake_presentation.gd")
	var binder=GDScript.new()
	binder.source_code=FileAccess.get_file_as_string(base+"/roster_skin_binding.gd")
	if binder.reload()!=OK:quit(19);return
	binder.take_over_path("res://roster_skin_binding.gd")
	# Prospective source-only receipt helper, no new numbered content or art.
	var locomotion=GDScript.new()
	locomotion.source_code=FileAccess.get_file_as_string(base+"/source-wip/realm_locomotion_receipt.gd")
	if locomotion.reload()!=OK:printerr("motion receipt compile");quit(22);return
	locomotion.take_over_path("res://realm_locomotion_receipt.gd")
	var avatar=GDScript.new()
	avatar.source_code=FileAccess.get_file_as_string(base+"/source-wip/realm_avatar.gd")
	if avatar.reload()!=OK:quit(20);return
	avatar.take_over_path("res://realm_avatar.gd")
	var dp=GDScript.new()
	dp.source_code=FileAccess.get_file_as_string(base+"/source-wip/realm_dodge_presentation.gd")
	if dp.reload()!=OK:printerr("display driver compile");quit(16);return
	dp.take_over_path("res://realm_dodge_presentation.gd")
	var art=base+"/host-journey/assets/animations/shorebound_shade_rake_r1.res"
	if FileAccess.get_sha256(art)!="d35492278b7537f56f87fc82acfbe16fd78a63343030a923846a2088a9d42d9c":quit(21);return
	# Unique source-only QA paths avoid old cached compiled dependencies.
	# The files are exact patched sources; only Runtime's preload paths are
	# redirected in the harness, not in the project or frozen build.
	var inventory_source=FileAccess.get_file_as_string(base+"/source-wip/realm_inventory.gd")
	var original_inventory=GDScript.new()
	original_inventory.source_code=inventory_source
	if original_inventory.reload()!=OK:printerr("Exact inventory source compile failed");quit(25);return
	var expected_inventory=inventory_source.replace("var first_commission_icons:Dictionary={}\n","var first_commission_icons:Dictionary={}\nvar qa_icon_draws:Array=[]\nvar qa_stock_draws:Array=[]\n").replace("\tvar texture:=first_commission_texture(it,scope)\n","\tvar texture:=first_commission_texture(it,scope)\n\tqa_icon_draws.append({\"id\":it.get(\"id\",\"\"),\"scope\":scope,\"status\":it.get(\"status\",\"\"),\"n\":it.get(\"n\",-1),\"center\":[p.x,p.y],\"replacement\":texture!=null,\"path\":texture.resource_path if texture!=null else \"\"})\n").replace("func icon(h,p:Vector2,it:Dictionary):\n","func icon(h,p:Vector2,it:Dictionary):\n\tqa_stock_draws.append({\"id\":it.get(\"id\",\"\"),\"center\":[p.x,p.y]})\n")
	if expected_inventory!=FileAccess.get_file_as_string("res://qa_realm_inventory.gd"):quit(26);return
	if load("res://qa_realm_inventory.gd")==null:quit(27);return
	for name in ["battle_sense","trial_hud"]:
		var original=FileAccess.get_file_as_string(base+"/source-wip/"+name+".gd")
		var expected=original.replace("res://realm_inventory.gd","res://qa_realm_inventory.gd") if name=="trial_hud" else original
		if name=="trial_hud":
			var exact_hud=GDScript.new()
			exact_hud.source_code=original
			if exact_hud.reload()!=OK:printerr("exact HUD compile");quit(28);return
			print("Exact recovery HUD source ",FileAccess.get_sha256(base+"/source-wip/trial_hud.gd"))
			expected=expected.replace("var recovery_readout_enabled:=false\n","var recovery_readout_enabled:=false\nvar qa_hover_pos:=Vector2(-1000.,-1000.)\nvar qa_recovery_draws:Array=[]\nvar qa_prompt_draws:Array=[]\nvar qa_objective_next:String=\"\"\n")
			expected=expected.replace("return hot_slot(get_local_mouse_position())\n","return hot_slot(qa_hover_pos)\n")
			expected=expected.replace("if not status.is_empty():\n\t\t\tdraw_rect(Rect2(r.position+Vector2(2,36),Vector2(78,12))","if i in [2,4]:qa_recovery_draws.append({\"index\":i,\"label\":status,\"caption\":ability_name(me.style,i),\"timer\":timer,\"usable\":usable,\"original_cd\":cooldown,\"rect\":[r.position.x,r.position.y,r.size.x,r.size.y],\"state\":recovery.duplicate(),\"width\":font.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x})\n\t\tif not status.is_empty():\n\t\t\tdraw_rect(Rect2(r.position+Vector2(2,36),Vector2(78,12))")
			expected=expected.replace("func action_prompt(note:String):\n\tif note.is_empty(): return","func action_prompt(note:String):\n\tqa_prompt_draws.append({\"note\":note,\"width\":font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x,\"viewport\":size.x})\n\tif note.is_empty(): return")
			expected=expected.replace("func _draw():\n\tworld_click_regions.clear()","func _draw():\n\tqa_recovery_draws.clear();qa_prompt_draws.clear();qa_objective_next=\"\"\n\tworld_click_regions.clear()")
			expected=expected.replace("target_text(Vector2(x,131),next_action,380,13,GOLD)","qa_objective_next=next_action\n\t\ttarget_text(Vector2(x,131),next_action,380,13,GOLD)")
			expected=expected.replace("var qa_objective_next:String=\"\"\n","var qa_objective_next:String=\"\"\nvar qa_navigation_draws:Array=[]\n")
			expected=expected.replace("func text(at:Vector2,s:String,px:=14,c:=Color.WHITE):\n\tdraw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)","func text(at:Vector2,s:String,px:=14,c:=Color.WHITE):\n\tif is_instance_valid(trial) and (trial.map_open or trial.journal_open):\n\t\tqa_navigation_draws.append({\"kind\":\"text\",\"view\":\"map\" if trial.map_open else \"journal\",\"text\":s,\"at\":[at.x,at.y],\"px\":px,\"w\":font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x,\"height\":font.get_height(px),\"rect\":[size.x,size.y]})\n\tdraw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)")
			expected=expected.replace("qa_recovery_draws.clear();qa_prompt_draws.clear();qa_objective_next=\"\"\n","qa_navigation_draws.clear();qa_recovery_draws.clear();qa_prompt_draws.clear();qa_objective_next=\"\"\n")
			expected=expected.replace("\tdraw_string(font,at,line,HORIZONTAL_ALIGNMENT_LEFT,width,actual,color)\n","\tif is_instance_valid(trial) and trial.journal_open and trial.adventure_log_page:\n\t\tqa_navigation_draws.append({\"kind\":\"log\",\"view\":\"journal\",\"text\":line,\"source\":value,\"at\":[at.x,at.y],\"px\":actual,\"w\":font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x,\"height\":font.get_height(actual),\"max\":width,\"rect\":[size.x,size.y]})\n\tdraw_string(font,at,line,HORIZONTAL_ALIGNMENT_LEFT,width,actual,color)\n")
		if name=="trial_hud":
			expected=expected.replace("var qa_hover_pos:=","var qa_combat_draws:Array=[]\nvar qa_hover_pos:=")
			expected=expected.replace("func combat_receipt():\n\tcounter_receipt()","func combat_receipt():\n\tqa_combat_draws.clear()\n\tcounter_receipt()")
			expected=expected.replace("\tpanel(r)\n\ttarget_text(r.get_center()+Vector2(0,5),line,r.size.x-12,13,GOLD)\n\n# Keep the selected-foe panel","\tpanel(r)\n\tqa_combat_draws.append({\"line\":line,\"rect\":[r.position.x,r.position.y,r.size.x,r.size.y],\"font_width_13\":font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x,\"owned\":world_click_regions.has(r)})\n\ttarget_text(r.get_center()+Vector2(0,5),line,r.size.x-12,13,GOLD)\n\n# Keep the selected-foe panel")
		if FileAccess.get_file_as_string("res://qa_"+name+".gd")!=expected:quit(24);return
		if load("res://qa_"+name+".gd")==null:quit(24);return
	print("Exact inventory source compiled; QA-only traced draw and HUD preload redirect verified ",FileAccess.get_sha256(base+"/source-wip/realm_inventory.gd"))
	var tr=GDScript.new()
	tr.source_code=FileAccess.get_file_as_string(base+"/source-wip/trial_runtime.gd").replace("res://trial_hud.gd","res://qa_trial_hud.gd").replace("res://battle_sense.gd","res://qa_battle_sense.gd")
	if tr.reload()!=OK:printerr("runtime override compile");quit(17);return
	tr.take_over_path("res://trial_runtime.gd")
	print("R06 runtime source override ",FileAccess.get_sha256(base+"/source-wip/trial_runtime.gd"))
	var source=FileAccess.get_file_as_string(OS.get_environment("RO_QA_SCRIPT"))
	source=source.replace("extends SceneTree","extends Node\nfunc quit(status:int=0):get_tree().quit(status)")
	source=source.replace("func _initialize():","func _ready():")
	source=source.replace("root.add_child(","get_tree().root.add_child(").replace("await process_frame","await get_tree().process_frame")
	var script=GDScript.new()
	script.source_code=source
	if script.reload()!=OK:quit(7);return
	var fixture=script.new()
	fixture.process_mode=Node.PROCESS_MODE_ALWAYS
	root.add_child(fixture)
