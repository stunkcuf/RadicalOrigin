extends RefCounted
## One operator-issued endpoint per client installation. Never discover a host
## from an unauthenticated broadcast or silently fall back to a private world.
const FILE="Eldryth.server"
const HOST_BINDING="user://eldryth_host.server"
const Store=preload("res://realm_store.gd")

static func parse(line:String)->Dictionary:
	var parts:=line.strip_edges().split(":")
	if parts.size()!=2 or not parts[1].is_valid_int(): return {}
	var host:=parts[0]
	var port:=int(parts[1])
	if port<1024 or port>65535 or str(port)!=parts[1]: return {}
	var octets:=host.split(".")
	if octets.size()!=4 or not host.is_valid_ip_address(): return {}
	for octet in octets:
		if not octet.is_valid_int() or str(int(octet))!=octet: return {}
	var a:=int(octets[0])
	var b:=int(octets[1])
	if not (host=="127.0.0.1" or a==10 or (a==192 and b==168) or (a==172 and b>=16 and b<=31)): return {}
	return {"host":host,"port":port,"endpoint":host+":"+str(port)}

static func read(path:String)->Dictionary:
	if not FileAccess.file_exists(path): return {}
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>64: return {}
	return parse(f.get_as_text())

static func select_host(addresses:PackedStringArray,port:int)->Dictionary:
	var choices:Dictionary={}
	for ip in addresses:
		var entry:=parse(ip+":"+str(port))
		if not entry.is_empty() and ip!="127.0.0.1": choices[ip]=entry
	if choices.size()!=1: return {}
	return choices.values()[0]

static func launch(server:Node)->String:
	var path:String=server.entry_path
	var installed:=FileAccess.file_exists(path)
	var returning:=FileAccess.file_exists(HOST_BINDING)
	var entry:=read(path) if installed else read(HOST_BINDING) if returning else select_host(IP.get_local_addresses(),server.DEFAULT_PORT)
	if returning and (entry.is_empty() or entry!=read(HOST_BINDING)):
		return "This account already hosts Eldryth. Restore the original address and server files."
	if entry.is_empty():
		return "Set Eldryth.server beside the executable to one trusted LAN address and port, for example 192.168.1.20:24680. No server was started."
	var ip:String=entry.host
	if ip!="127.0.0.1" and ip not in IP.get_local_addresses():
		return "This machine does not own the configured address. Start the original server or restore its network settings."
	var ledger:String=server.ledger_path(ip,entry.port)
	# Refuse to create an empty replacement if world data or a local key survives.
	var keys:=Store.read_keys()
	if not FileAccess.file_exists(ledger) and (returning or FileAccess.file_exists(ledger+".world") or not keys.ok or keys["keys"].has(entry.endpoint)):
		return "The original Eldryth ledger is missing. Restore the realm files before starting."
	var error:String=server.open_realm(entry.port,ip)
	if not error.is_empty(): return error
	var data:PackedByteArray=(entry.endpoint+"\n").to_utf8_buffer()
	if not returning and not Store.atomic_bytes(HOST_BINDING,data):
		server.leave()
		return "Cannot save the original realm address. Check the server data directory."
	if not installed and not Store.atomic_bytes(path,data):
		server.leave()
		return "Cannot write Eldryth.server. Extract the game into a writable folder."
	Engine.max_fps=40
	print("Eldryth ready at ",entry.endpoint,". Share only the Players folder with trusted players.")
	return ""
