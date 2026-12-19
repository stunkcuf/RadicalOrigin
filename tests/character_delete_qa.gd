extends SceneTree
## Deletion is explicit, name-confirmed and server-owned. This disposable test
## never touches a real realm or a player's normal Godot data directory.

const Store=preload("res://realm_store.gd")
var failed:=false

func check(ok:bool,reason:String):
	if ok or failed:return
	failed=true
	push_error(reason)

func find_line_edit(root:Node)->LineEdit:
	for child in root.find_children("*","LineEdit",true,false): return child
	return null

func find_button(root:Node,title:String)->Button:
	for child in root.find_children("*","Button",true,false):
		if child.text==title:return child
	return null

func _initialize():
	call_deferred("run")

func run():
	check("--isolated-local-qa" in OS.get_cmdline_user_args(),"Isolated QA flag required")
	var key:="11".repeat(32)
	var file:="user://delete-qa-ledger.json"
	var store:=Store.new()
	check(store.open(file),"Open disposable ledger")
	var created:Dictionary=store.create("Bambam",3,2,key)
	check(not created.is_empty(),"Create disposable hero")
	check(not store.transact(created.hash,"gather_dawnleaf").is_empty(),"Seed disposable progress")
	var removed:Dictionary=store.erase_profile(key)
	check(removed.get("profile",{}).get("name","")=="Bambam","Delete exact authenticated hero")
	check(store.resume(key).is_empty(),"Deleted hero cannot resume")
	var reopened:=Store.new()
	check(reopened.open(file) and reopened.resume(key).is_empty(),"Deletion persists after restart")
	var fresh:Dictionary=reopened.create("BamBam Reborn",1,0,key)
	check(not fresh.is_empty() and fresh.profile.aether==0 and fresh.profile.supplies==Store.Supplies.EMPTY,"Same login creates a fresh zero-progress hero")

	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var trial=game.trial
	trial.signed_origin=trial.Secure.LAUNCH_ORIGIN+":443"
	trial.show_character([trial.HERO_CARD,"Bambam",3,2,4,12,5])
	var choice:=find_button(game,"Delete character")
	check(choice!=null,"Character screen exposes deletion")
	if choice!=null: choice.pressed.emit()
	await process_frame
	var confirm:=find_button(game,"Delete permanently")
	var field:=find_line_edit(game)
	check(confirm!=null and field!=null and confirm.disabled,"Deletion starts disabled")
	if field!=null:
		field.text="bambam"
		field.text_changed.emit(field.text)
		check(confirm.disabled,"Wrong case cannot delete")
		field.text="Bambam"
		field.text_changed.emit(field.text)
		check(not confirm.disabled,"Exact character name enables deletion")
	game.queue_free()
	await process_frame
	if failed:quit(2);return
	print("PASS: authenticated character deletion persists, permits a fresh hero and requires exact typed confirmation")
	quit()
