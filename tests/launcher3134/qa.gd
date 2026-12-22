extends "res://boot.gd"
func _ready():
	Engine.set_meta("eldryth_invite","a".repeat(64))
	super()
func fetch(url:String,limit:int,_seconds:int)->PackedByteArray:
	var args:=OS.get_cmdline_user_args()
	if url==OWNER:return JSON.stringify({"id":REPO_ID}).to_utf8_buffer()
	if url==FEED+"game.pck":return FileAccess.get_file_as_bytes(args[0])
	if url==FEED+"channel.json":return FileAccess.get_file_as_bytes(args[1])
	return PackedByteArray()

