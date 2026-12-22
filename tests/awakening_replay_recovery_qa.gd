extends SceneTree
## Local presentation check for recovered Windows-format PCK.
## No physical audio output, screenshot or live realm evidence.
var g:Node
var n:Node
var checks:=0
var failures:=0
func ck(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func _initialize():run.call_deferred()
func get_intro()->Node:
	return g.get_node_or_null("AwakeningIntro")
func wait_for(f:Callable,secs:float)->bool:
	var end:=Time.get_ticks_msec()+roundi(secs*1000)
	while Time.get_ticks_msec()<end:
		if f.call():return true
		await process_frame
	return false
func title_ok()->bool:
	for label in g.overlay.find_children("*","Label",true,false):
		if label.text.contains("Build 3142") and label.text.contains("0.31.42"):return true
	return false
func start_replay()->bool:
	if not g.press_menu_button("Replay opening cinematic"):return false
	return await wait_for(func():return is_instance_valid(get_intro()) and get_intro().player.stream_position>.3,8.)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("awakening-replay-"):quit(3);return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	ck(title_ok(),"Running build title")
	if not await start_replay():push_error("Replay did not start");quit(2);return
	n=get_intro()
	ck(n.replay_only and n.soundtrack.stream is AudioStreamWAV,"Replay PCM")
	ck(n.soundtrack.stream.format==AudioStreamWAV.FORMAT_16_BITS and n.soundtrack.stream.stereo,"Uncompressed stereo PCM16")
	ck(absf(n.soundtrack.stream.get_length()-n.CUES.DURATION)<.3,"PCM and video duration")
	ck(n.soundtrack.bus=="Master" and not AudioServer.is_bus_mute(0),"Master unmuted")
	for key in [KEY_SPACE,KEY_C,KEY_M]:
		await g.send_key_qa(key)
	ck(not n.player.paused and not n.soundtrack.stream_paused and n.soundtrack.playing,"Legacy shortcuts do not pause/mute playback")
	await create_timer(2.).timeout
	ck(n.caption_bg.visible,"Caption visible")
	ck(n.find_children("*","Button",true,false).filter(func(b):return b.is_visible_in_tree()).is_empty(),"No visible normal cinematic buttons")
	await g.send_key_qa(KEY_ESCAPE)
	ck(await wait_for(func():return not is_instance_valid(get_intro()) and g.overlay.visible,4.),"Escape returns to title")
	ck(title_ok(),"Build title restored")
	ck(not FileAccess.file_exists("user://radical_origin_realm_keys.json"),"No character identity from replay")
	if not await start_replay():push_error("Second replay did not start");quit(2);return
	var started:=Time.get_ticks_msec()
	ck(await wait_for(func():return not is_instance_valid(get_intro()) and g.overlay.visible,85.),"Full natural replay")
	ck(Time.get_ticks_msec()-started>64000 and title_ok(),"Normal interval and title restoration")
	ck(not FileAccess.file_exists("user://radical_origin_realm_keys.json"),"Full replay did not create identity")
	print("REPLAY_RECOVERY ",checks-failures,"/",checks," driver ",AudioServer.get_driver_name()," (not device output proof)")
	g.queue_free()
	await process_frame
	quit(0 if failures==0 else 2)
