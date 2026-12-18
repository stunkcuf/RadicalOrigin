extends RefCounted
## Private playtest. TLS and a random player pass are independent checks.
## The server stores a pass fingerprint. The game never saves the pass to disk.
const Store=preload("res://realm_store.gd")
const Entry=preload("res://eldryth_entry.gd")
const ACCESS="user://eldryth_access.json"
const CERT="user://eldryth.crt"
const PRIVATE_KEY="user://eldryth.key"
# Only the invite launcher selects this endpoint. Older installations retain their binding.
# No executable-adjacent file can redirect a configured shared client.
const LAUNCH_ORIGIN="wss://radical-origins-eldryth.mychal-bert.workers.dev"
const INSTALL_FILE="user://eldryth_install_v1.key"
const LISTENER=24781
const LOOPBACK="127.0.0.1"

static func parse(value:String)->Dictionary:
	if not value.begins_with("wss://") or value.length()>64: return {}
	var pair:=value.substr(6).split(":")
	if pair.size()>2: return {}
	var host:=pair[0].to_lower()
	var port:=443
	if pair.size()==2:
		port=int(pair[1])
		if str(port)!=pair[1] or port<1 or port>65535: return {}
	if host!="localhost":
		var labels:=host.split(".")
		if labels.size()<2 or labels[-1].is_valid_int(): return {}
		for part in labels:
			if part.is_empty() or part.begins_with("-") or part.ends_with("-"): return {}
			for c in part:
				if c not in "abcdefghijklmnopqrstuvwxyz0123456789-": return {}
	return {"host":host,"port":port,"endpoint":"wss://"+host+":"+str(port),"secure":true}

static func pass_key(raw:String)->String:
	var code:=raw.strip_edges().replace("-","").to_lower()
	if code.length()!=32: return ""
	for c in code:
		if c not in "0123456789abcdef": return ""
	return ("Eldryth/1/"+code).sha256_text()

static func credentials()->Dictionary:
	var entries:Variant=Store.read_json(ACCESS)
	if not entries is Array or entries.is_empty() or entries.size()>Store.MAX_PROFILES: return {}
	var result:Dictionary={}
	for fingerprint in entries:
		if not Store.is_key(fingerprint) or result.has(fingerprint): return {}
		result[fingerprint]=true
	return result

static func client_tls(host:String)->TLSOptions:
	# Local QA can trust its own CA for localhost only. Real hostnames always
	# use the engine's standard CA bundle and certificate name checks.
	if host=="localhost":
		var cert:=X509Certificate.new()
		if cert.load("user://eldryth_test_ca.crt")!=OK: return null
		return TLSOptions.client(cert)
	return TLSOptions.client()

static func launch(server:Node)->String:
	var access:=credentials()
	if access.is_empty(): return "Missing or invalid player pass list."
	var key:=CryptoKey.new()
	var cert:=X509Certificate.new()
	if key.load(PRIVATE_KEY)!=OK or cert.load(CERT)!=OK: return "Server TLS credentials required."
	# Reuse the established world. Reserve its UDP endpoint for the lifetime
	# of this process to prevent concurrent LAN and secure ledger writers.
	var existing:=FileAccess.file_exists(Entry.HOST_BINDING)
	var entry:=Entry.read(Entry.HOST_BINDING) if existing else Entry.parse(LOOPBACK+":"+str(LISTENER))
	if entry.is_empty(): return "Restore the original world binding."
	var ledger:String=server.ledger_path(entry.host,entry.port)
	var keys:=Store.read_keys()
	if not FileAccess.file_exists(ledger) and (existing or FileAccess.file_exists(ledger+".world") or not keys.ok or keys["keys"].has(entry.endpoint)):
		return "Restore the original world ledger."
	var guard:=PacketPeerUDP.new()
	if guard.bind(entry.port,entry.host)!=OK: return "Stop the other realm server before switching transports."
	if not Store.Checkpoint.attach():
		guard.close()
		return "Start this realm with its original checkpoint supervisor."
	server.world_guard=guard
	var error:String=server.open_realm(entry.port,entry.host,TLSOptions.server(key,cert))
	if not error.is_empty():
		guard.close()
		return error
	if not existing and not Store.atomic_bytes(Entry.HOST_BINDING,(entry.endpoint+"\n").to_utf8_buffer()):
		server.leave()
		return "Unable to record the world binding."
	server.pass_list=access
	Engine.max_fps=40
	print("Eldryth TLS ready on loopback")
	return ""

# A random, per-profile login generated locally. Never package this file, use
# machine identifiers, or replace a damaged credential with a new identity.
static func installation()->String:
	if not FileAccess.file_exists(INSTALL_FILE):
		var bytes:=Crypto.new().generate_random_bytes(32)
		if bytes.size()!=32 or not Store.atomic_bytes(INSTALL_FILE,bytes.hex_encode().to_ascii_buffer()): return ""
	var file:=FileAccess.open(INSTALL_FILE,FileAccess.READ)
	if file==null or file.get_length()!=64: return ""
	var key:=file.get_as_text()
	return key if Store.is_key(key) else ""

static func invitation()->String:
	var invite:Variant=Engine.get_meta("eldryth_invite","")
	return invite if Store.is_key(invite) else ""
