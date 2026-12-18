extends RefCounted
## Optional private supervisor channel. Each server gets a new disposable
## user directory. Its sole writer waits for a matching durable commit.
const MARKER="user://eldryth.live"
const REQUEST="user://commit.pending"
const REPLY="user://commit.done"
const LIMIT_MS=1500
static var active:=false
static var failed:=false
static var sequence:=0

static func attach()->bool:
	var required:bool="--live-checkpoints" in OS.get_cmdline_user_args()
	if required!=FileAccess.file_exists(MARKER): return false
	if not required: return true
	if FileAccess.file_exists(REQUEST) or FileAccess.file_exists(REPLY): return false
	active=true
	return commit("",PackedByteArray())

static func commit(file:String,bytes:PackedByteArray)->bool:
	if not active: return true
	if failed: return false
	sequence+=1
	var request:=FileAccess.open(REQUEST+".tmp",FileAccess.WRITE)
	if request==null: return fault()
	request.store_string(JSON.stringify({"seq":sequence,"file":file.get_file(),"size":bytes.size()}))
	request.flush()
	var ok:=request.get_error()==OK
	request.close()
	if not ok or DirAccess.rename_absolute(REQUEST+".tmp",REQUEST)!=OK: return fault()
	var stop:=Time.get_ticks_msec()+LIMIT_MS
	while Time.get_ticks_msec()<stop:
		if FileAccess.file_exists(REPLY):
			var ack:=FileAccess.get_file_as_string(REPLY)
			if DirAccess.remove_absolute(REPLY)!=OK or ack!=str(sequence): return fault()
			return true
		OS.delay_msec(1)
	return fault()

static func fault()->bool:
	failed=true
	push_error("Eldryth checkpoint unavailable. Writes stopped pending supervised recovery.")
	return false
