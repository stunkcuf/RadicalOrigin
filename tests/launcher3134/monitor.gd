extends Node
func _ready():
	get_tree().root.size=Vector2i(1280,720)
	run.call_deferred()
func run():
	var tree:=get_tree()
	await tree.create_timer(5.).timeout
	var g=tree.current_scene
	var t=g.trial
	assert(load("res://release_info.gd").BUILD==3134)
	for l in g.overlay.find_children("*","Label",true,false):
		if "Build 3134" in l.text:print("TITLE ",l.text," ",l.get_global_rect())
	assert(g.press_menu_button("Settings"))
	await tree.process_frame
	for b in g.overlay.find_children("*","OptionButton",true,false):print("DEVICE ",b.text)
	assert(g.press_menu_button("Back"))
	await tree.process_frame
	var first:=OS.get_cmdline_user_args()[2]=="first"
	if first:
		g.legacy_saves=true
		g.main_menu()
		assert(g.press_menu_button("Play local realm"))
		t.name_entry.text="Antler QA"
		t.race_entry.select(4)
		t.style_entry.select(2)
		assert(g.press_menu_button("Enter Waystation"))
	else:assert(g.press_menu_button("Replay opening cinematic"))
	await tree.create_timer(2.5).timeout
	var intro=g.get_node("AwakeningIntro")
	assert(intro.caption_bg.visible and not intro.caption.text.is_empty())
	for b in intro.find_children("*","Button",true,false):assert(not b.is_visible_in_tree())
	await g.send_key_qa(KEY_SPACE)
	assert(not intro.player.paused)
	print("CAPTION ",intro.caption.text," active PCM ",intro.soundtrack.playing," replay ",intro.replay_only)
	await g.send_key_qa(KEY_ESCAPE)
	await tree.create_timer(.35).timeout
	if not first:
		assert(g.overlay.visible and not g.has_node("AwakeningIntro"))
		assert(g.press_menu_button("Replay opening cinematic"))
	else:assert(not t.joined and is_instance_valid(intro))
	await tree.create_timer(4.).timeout
	if "short" in OS.get_cmdline_user_args():tree.quit();return
	await tree.create_timer(65.).timeout
	if first:
		assert(t.joined and not is_instance_valid(t.intro_overlay))
		var me:Dictionary=t.frame.players[t.local_id()]
		print("SPAWN ",me.name," ",me.p," class ",me.style," race ",me.get("people",-1))
		for n in g.world.find_children("*","Node3D",true,false):
			if n.get_meta("authored_people",false) and n.get_meta("people",-1)==4:print("ACTORIAN ",n.get_path()," ",n.get_meta("art_role")," skeleton count ",n.find_children("*","Skeleton3D",true,false).size()," meshes ",n.find_children("*","MeshInstance3D",true,false).size())
		t.leave("QA done")
	else:assert(g.overlay.visible and not g.has_node("AwakeningIntro") and not t.joined)
	print("PASS mounted playback ",OS.get_cmdline_user_args()[2])
	tree.quit()
