extends Node
## ENet peer 1 owns all simulation. Private listen-host and dedicated realm modes. Story records are private to their owner.
const Feedback=preload("res://hero_feedback.gd")
const CreatureFeedback=preload("res://creature_feedback.gd")
const Sim=preload("res://trial_sim.gd")
const Vista=preload("res://realm_vista.gd")
const HUD=preload("res://trial_hud.gd")
const Combat=preload("res://enemy_combat.gd")
const Protocol=preload("res://trial_protocol.gd")
const Store=preload("res://realm_store.gd")
const Outpost=preload("res://realm_outpost.gd")
const Wilds=preload("res://realm_wilds.gd")
const World=preload("res://realm_world.gd")
const VERSION=25
const Wayfinder=preload("res://realm_wayfinder.gd")
const HubPages=preload("res://realm_hub_pages.gd")
const Social=preload("res://realm_social.gd")
const SocialPanel=preload("res://realm_social_panel.gd")
const Gear=Sim.Gear
const Report=Sim.Report
const GearArt=preload("res://realm_gear_art.gd")
const Reservoir=Sim.Reservoir
const ReservoirArt=preload("res://realm_reservoir_art.gd")
const Frontier=Sim.Frontier
const FrontierArt=preload("res://realm_frontier_art.gd")
const Atlas=Sim.Atlas
const AtlasArt=preload("res://realm_atlas_art.gd")
const DEFAULT_PORT=24680
var g:Node3D
var sim:RefCounted
var frame:Dictionary={}
var hub_pages=HubPages.new()
var running:=false
var hosting:=false
var dedicated:=false
var local_root:Node
var local_server:Node
var local_owner:=0
var wants_realm:=false
var realm_endpoint:=""
var realm_key:=""
var realm_store:RefCounted
var realm_members:Dictionary={}
# A healthy client sends fresh movement intents even when standing still,
# reading menus or chatting. Expire only a silent admitted TLS connection
# (not an idle player or realm), using wall time, independent of zone ticks.
const TLS_INPUT_LEASE_MS=20000
var realm_input_seen:Dictionary={}
var realm_lease_check_at:=0
var realm_awarded_runs:Dictionary={}
var realm_fault:=false
var realm_qa_expected:=0
var realm_qa_previous:=0
var realm_qa_won:=false
var realm_qa_wild_won:=false
var realm_qa_split:=false
var realm_qa_atlas:=false
var realm_qa_capacity:=false
var capacity_full_seen:=false
var capacity_split_seen:=false
var capacity_return_seen:=false
var capacity_join_denied:=false
var realm_qa_social:=false
var realm_qa_reservoir:=false
var realm_qa_reservoir_won:=false
var realm_qa_reservoir_boss:=false
var realm_qa_frontier:=false
var realm_qa_frontier_won:=false
var realm_qa_frontier_reset:=false
var realm_qa_frontier_boss:=false
var realm_qa_split_seen:=false
var realm_qa_split_checked:=false
var realm_qa_age:=0.0
var realm_qa_depart_age:=0.0
var test_realm_previous:=-1
var test_realm_style:=-1
var test_probe:=""
var joined:=false
const Secure=preload("res://eldryth_secure.gd")
const Release=preload("res://release_info.gd")
var peer:MultiplayerPeer
var pass_list:Dictionary={}
var world_guard:PacketPeerUDP
var pass_field:LineEdit
var signed_in:="" # memory only
var signed_origin:=""
var secure_lookup:=false
var launch_invite:=Secure.invitation()
var hosted_origin:=Secure.LAUNCH_ORIGIN if not launch_invite.is_empty() else ""
var login_request:HTTPRequest
var selected_hero:Dictionary={}
const PREVIEW_REQUEST= -1
const DELETE_REQUEST= -2
const HERO_CARD="eldryth-hero/2"
const LEGACY_HERO_CARD="eldryth-hero/1"
const HERO_CARD_CAPABILITY=3039
var delete_requested:=false
var delete_expected:Dictionary={}
var pending:Dictionary={}
var player_art:Dictionary={}
var foe_art:Dictionary={}
var target_id:=0
var warnings:Dictionary={}
var relay_art:Array=[]
var outpost_art:Dictionary={}
var coast_root:Node3D
var verge_root:Node3D
var zone_outpost:=false
var zone_wilds:=false
var zone_reservoir:=false
var reservoir_art:Dictionary={}
var zone_frontier:=false
var frontier_art:Dictionary={}
var wild_art:Dictionary={}
var test_wild_won:=false
var test_wild_returned:=false
var test_wild_available:=0
var test_split:=false
var test_atlas:=false
var test_capacity_index:=-1
var test_capacity_stage:=0
var test_capacity_page_before:=0
var test_social:=false
var test_social_stage:=0
var test_social_age:=0.0
var test_social_done:=false
var test_social_party_sent:=false
var test_social_party_seen:=false
var test_reservoir:=false
var test_reservoir_won:=false
var test_reservoir_pumps:=false
var test_reservoir_valve:=false
var test_reservoir_boss:=false
var test_frontier:=false
var test_frontier_won:=false
var test_frontier_reset:=false
var test_frontier_boss:=false
var test_frontier_surge:=false
var test_armory_checked:=false
var test_armory_returned:=false
var test_armory_step:=0
var test_armory_age:=0.0
var test_atlas_seen:=0
var test_atlas_done:=false
var atlas_stage_seen:=-1
var atlas_notice:=""
var atlas_notice_age:=0.0
var social=Social.new()
var chat_open:=false
var chat_channel:=Social.ZONE
var chat_panel:Control
var chat_records:Array=[]
var social_notice:=""
var social_notice_until:=0
var social_notice_sent:Dictionary={}
const Sense=preload("res://battle_sense.gd")
var danger:Dictionary={}
var vane:MeshInstance3D
var meeting:=preload("res://meeting_trail.gd").new()
var retry_point:Dictionary={}
var partner:=preload("res://travel_partner.gd").new()
var rally_markers:Dictionary={}
var rally_art:Dictionary={}
var map_open:=false
var continent_map:=false
var regional_map:=false
var regional_center:=Vector3.ZERO
const Regional=preload("res://regional_chart.gd")
const Landmarks=preload("res://wilderness_landmarks.gd")
var sent_progress:Dictionary={}
var sent_relic_safety:Dictionary={}
var sent_weapon:Dictionary={}
var weapon_view:Dictionary={}
var sent_armor:Dictionary={}
var armor_view:Dictionary={}
var loadout_view:Dictionary={}
var sent_loadouts:Dictionary={}
var resonance_view:Dictionary={}
var sent_resonance:Dictionary={}
var sent_champion_link:Dictionary={}
var champion_link_view:Dictionary={}
var relic_safe:=false
var advancement:Array=[]
var skill_view:=false
var progress_notice:=""
var progress_notice_age:=0.0
var sent_maps:Dictionary={}
var realm_build:=-1
var join_wait_until:=0
var join_dispatched:=false
var join_version_sent:=0
var join_legacy_retry:=false
var join_announced_current:=false
var join_probe_early:=false
const LEGACY_VERSION_DENIAL="Realm mode, version, capacity, or encounter state prevents joining."
const CURRENT_VERSION_DENIAL="Eldryth needs the latest game update. Close the game and reopen your launcher to patch."
var recall_confirm_until:=0
var recall_wait_until:=0
var camp_services:=false
var field_mask:=-1
var sent_field:Dictionary={}
var sent_veins:Dictionary={}
var near_veins:Dictionary={}
var supplies:Array=[]
var near_herbs:Dictionary={}
var sent_herbs:Dictionary={}
var near_loot:Dictionary={}
var sent_loot:Dictionary={}
var sent_landmarks:Dictionary={}
var near_landmarks:Dictionary={}
var near_relays:Dictionary={}
var dispatch_view:Dictionary={}
var sent_dispatch:Dictionary={}
var sent_relays:Dictionary={}
var sent_counter:Dictionary={}
var counter_view:Dictionary={}
var counter_received_at:=0
var loot_pick_at:=Vector3.INF
var loot_pick_until:=0
var my_map:Dictionary={}
var route_mode:="auto"
var story_chapter:=-1
var story_clue:Variant=null
var route_art:Node3D
var route_target:=Vector3.INF
var journal_open:=false
var story_page:=false
var story_choice:=-1
var memory_page:=false
var journey_page:=false
const Journey=preload("res://realm_journey.gd")
var glass_seen:= -1
var armory_open:=false
var inventory_open:=false
var ore_seen:=-1
var seal_seen:=-1
var gear_notice:=""
var gear_notice_age:=0.0
var combat_notice:=""
var combat_notice_until:=0
var combat_success_until:=0
var last_combat_report:Dictionary={}
const FieldReport=preload("res://realm_field_report.gd")
var field_report_until:=0
var field_report_notice:=""
var field_report_last_path:=""

func save_field_report():
	if not joined or departing or dedicated or not frame.get("realm",false):return
	var now:=Time.get_ticks_msec()
	if now<field_report_until:return
	field_report_until=now+FieldReport.COOLDOWN_MS
	var saved:=FieldReport.save(self)
	if not saved.ok:
		field_report_notice="Report not saved • try again"
		return
	field_report_last_path=saved.file
	field_report_notice="Report text copied • screenshot saved locally" if saved.copied and not saved.screenshot.is_empty() else "Report copied • screenshot unavailable" if saved.copied else "Local field report saved • screenshot unavailable"

var aether_seen:=-1
var relic_seen:=-1
var relic_mask_seen:=-1
var test_journal_checked:=false
var test_split_seen:=false
var test_split_exit:=false
var test_split_exit_age:=0.0
var test_seen_zoned:=false
var test_wild_species:=0
var test_saw_hub:=false
var test_saw_gather:=false
var test_saw_craft:=false
var test_saw_delivery:=false
var hud:Control
var name_entry:LineEdit
const Entry=preload("res://eldryth_entry.gd")
const Title=preload("res://eldryth_title.gd")
var entry_path:String=OS.get_executable_path().get_base_dir().path_join(Entry.FILE)
var starting:=false
var race_entry:OptionButton
var style_entry:OptionButton
var identity:Dictionary={}
var input_seq:=0
var action_seq:=0
var send_accum:=0.0
var sim_accum:=0.0
var connect_age:=0.0
var last_snapshot_age:=0.0
const STALL_SECONDS:=2.
const SNAPSHOT_TIMEOUT:=12.
var link_stalled:=false
var link_restored_until:=0
var pitch:=5.2
var distance:=10.0
var yaw:=0.0
var drag:=0
var cursor:=Vector2.ZERO
var test_role:=""
var test_age:=0.0
var test_action_age:=0.0
var test_seen_remote:=false
var test_seen_hit:=false
var test_seen_motion:=false
var test_ever_two:=false
var test_victory:=false
var test_seen_ready:=false
var test_seen_alignment:=false
var test_seen_shield:=false
var test_seen_charge:=false
var test_ready_age:=0.0
var test_invalid_sent:=false
var test_first_pos:Dictionary={}
var test_expected:=2
var host_addr:="127.0.0.1"
var host_port:=DEFAULT_PORT
var test_disconnect_age:=0.0
var departed:Dictionary={}
var disconnect_pending:Dictionary={}
const REJOIN_DELAYS=[1.5,3.,6.,10.,15.]
var reconnect_hero:Dictionary={}
var reconnect_index:=0
var reconnect_at:=0
var reconnect_label:Label
var reconnect_camera:=Vector3.ZERO
var reconnect_route:="auto"
var reconnect_chapter:=-1
var reconnect_clue:Variant=null
var departing:=false
var depart_age:=0.0

func _init(game:Node3D): g=game

func _ready():
	multiplayer.peer_connected.connect(on_peer_connected)
	multiplayer.peer_disconnected.connect(on_peer_disconnected)
	multiplayer.connected_to_server.connect(on_connected)
	multiplayer.connection_failed.connect(func(): if running: lost_link("Could not reach Eldryth. Check that the server is running."))
	multiplayer.server_disconnected.connect(func():
		if running and not hosting:
			if departing and not test_role.is_empty(): test_finish()
			else: lost_link("" if departing else "The host ended the session."))

func local_id()->int:
	return multiplayer.get_unique_id() if running and joined and not dedicated else 0

static func private_ip(raw:String)->String:
	var value:=raw.strip_edges()
	if value=="localhost": return "127.0.0.1"
	if not value.is_valid_ip_address() or ":" in value: return ""
	var parts:=value.split(".")
	if parts.size()!=4: return ""
	var first:=int(parts[0])
	var second:=int(parts[1])
	if first==127 or first==10 or (first==192 and second==168) or (first==172 and second>=16 and second<=31): return value
	return ""

func local_setup(error:=""):
	var keys:=Store.read_keys()
	var existing:bool=keys.ok and keys["keys"].has("127.0.0.1:"+str(DEFAULT_PORT))
	var v:VBoxContainer=g.menu("Eldryth Waystation","Local realm  •  On this computer only",700)
	if not error.is_empty(): g.label(v,error,16,Color("#f6a9a7"))
	if not keys.ok:
		g.label(v,"Your realm key file could not be read. Restore it before playing.",17)
	elif existing:
		g.label(v,"Resume your local realm hero. Your offline campaign is separate.",18)
		g.button(v,"Continue local hero",func(): start_local({"name":"Reincarnate","people":0,"style":0}))
	else:
		g.label(v,"Choose your permanent realm hero. Your campaign save stays separate.",17)
		identity_fields(v)
		g.button(v,"Enter Waystation",func(): start_local(selected_identity()))
	g.label(v,"M tracks an adventure. Press E at its marker. Esc leaves the realm.",16)
	g.button(v,"Back to campaign title",g.main_menu)

func start_local(chosen:Dictionary):
	if running or is_instance_valid(local_root): return
	var keys:=Store.read_keys()
	if not keys.ok:
		local_setup()
		return
	if keys["keys"].has("127.0.0.1:"+str(DEFAULT_PORT)) and not FileAccess.file_exists(ledger_path("127.0.0.1",DEFAULT_PORT)):
		local_setup("Realm save missing. Restore the original local ledger to continue.")
		return
	# A separate SceneMultiplayer root preserves the normal RPC path and
	# dedicated simulation without spawning an unmanaged background process.
	local_root=Node.new()
	local_root.name="LocalAuthority"
	get_tree().root.add_child(local_root,true)
	get_tree().set_multiplayer(SceneMultiplayer.new(),local_root.get_path())
	var mirror:=Node3D.new()
	mirror.name=g.name
	local_root.add_child(mirror)
	local_server=get_script().new(mirror)
	local_server.name=name
	mirror.add_child(local_server)
	var error:String=local_server.open_realm(DEFAULT_PORT,"127.0.0.1")
	if not error.is_empty():
		stop_local()
		local_setup(error)
		return
	if not begin(false,"127.0.0.1",DEFAULT_PORT,chosen,true,true):
		stop_local()
		local_setup("Could not join the local realm. Check your realm key and storage.")
		return
	local_server.local_owner=peer.get_unique_id()

func stop_local():
	if not is_instance_valid(local_root): return
	if local_server.running: local_server.leave()
	get_tree().set_multiplayer(null,local_root.get_path())
	local_root.queue_free()
	local_root=null
	local_server=null

func clear_rejoin():
	retry_point={}
	reconnect_hero={}
	reconnect_chapter=-1
	reconnect_clue=null
	reconnect_at=0
	reconnect_index=0
	reconnect_label=null

func cancel_rejoin():
	clear_rejoin()
	if running: leave()
	else: g.main_menu()

func lost_link(reason:String):
	if departing or hosting or not peer is WebSocketMultiplayerPeer or signed_in.is_empty() or (not joined and reconnect_hero.is_empty()):
		leave(reason)
		return
	if joined:
		reconnect_hero=identity.duplicate()
		reconnect_camera=Vector3(yaw,pitch,distance)
		reconnect_route=route_mode
		reconnect_chapter=story_chapter
		reconnect_clue=story_clue
		retry_point=meeting.target.duplicate()
	if reconnect_index>=REJOIN_DELAYS.size():
		leave("Connection interrupted. Sign in to try again.")
		return
	leave("",true)
	var v:=Title.column(g)
	Title.line(g,v,"E L D R Y T H",16,Title.STAR)
	Title.line(g,v,"Connection interrupted",29,Title.PAPER)
	Title.line(g,v,"Rejoining as "+reconnect_hero.name,21,Color("#badbe8"))
	reconnect_label=Title.line(g,v,"Waiting for the realm…",17,Title.STAR)
	g.button(v,"Cancel",cancel_rejoin)
	reconnect_at=Time.get_ticks_msec()+roundi(1000.*REJOIN_DELAYS[reconnect_index])
	reconnect_index+=1

func update_rejoin():
	var remaining:=reconnect_at-Time.get_ticks_msec()
	if remaining>0:
		if is_instance_valid(reconnect_label):
			reconnect_label.text="Attempt %d of %d   •   %d s"%[reconnect_index,REJOIN_DELAYS.size(),ceili(remaining*.001)]
		return
	reconnect_at=0
	var origin:=Secure.parse(signed_origin)
	if origin.is_empty() or signed_in.is_empty():
		entry_error("Sign in again to return.")
		return
	# A retry can only look up the original hero at the original TLS origin.
	lookup(origin)

func entry_error(reason:String):
	selected_hero.clear()
	clear_rejoin()
	signed_in=""
	signed_origin=""
	starting=false
	var v:=Title.column(g)
	Title.line(g,v,"Eldryth is unavailable",29,Title.PAPER)
	Title.line(g,v,reason,18,Color("#b8d5ea"))
	Title.primary(g,v,"Retry",start_game)
	g.button(v,"Back",g.main_menu)

func start_game():
	if running or starting or reconnect_at>0: return
	selected_hero={}
	delete_requested=false
	delete_expected={}
	if not hosted_origin.is_empty():
		var service:=Secure.parse(hosted_origin)
		if service.is_empty():
			entry_error("The realm address is invalid. Reopen the launcher to check for updates.")
			return
		connect_service(service)
		return
	if not FileAccess.file_exists(entry_path):
		var v:=Title.column(g)
		Title.line(g,v,"E L D R Y T H",16,Title.STAR)
		Title.line(g,v,"Launcher access missing",31,Title.PAPER)
		Title.line(g,v,"This copy has no Eldryth access handoff.",18,Title.PAPER)
		Title.line(g,v,"Run RadicalOrigins.exe from your extracted game folder. If this message persists, ask the host for the corrected invited download.",17,Color("#b8d5ea"))
		Title.line(g,v,"Keep your Windows profile and saved heroes. Working launchers update automatically.",16,Title.STAR)
		g.button(v,"Back",g.main_menu)
		return
	var address:=Entry.read(entry_path)
	if address.is_empty() and FileAccess.file_exists(entry_path):
		var config:=FileAccess.open(entry_path,FileAccess.READ)
		if config!=null and config.get_length()<=66:
			address=Secure.parse(config.get_as_text().strip_edges())
	if address.get("secure",false):
		connect_service(address)
		return
	if address.is_empty():
		entry_error("This private test address is unreadable. No new world was created.")
		return
	var keys:=Store.read_keys()
	if not keys.ok:
		entry_error("Restore the original character key file to continue. Your saves are unchanged.")
		return
	if keys["keys"].has(address.endpoint):
		join_eldryth(address,{"name":"Reincarnate","people":0,"style":0})
	else:
		create_traveler(address)

func connect_service(address:Dictionary):
	if signed_origin==address.endpoint and not signed_in.is_empty():
		lookup(address)
	elif not launch_invite.is_empty():
		launcher_login(address)
	else:
		sign_in(address)

func launcher_login(address:Dictionary):
	if hosted_origin!=Secure.LAUNCH_ORIGIN and address.host!="localhost":
		entry_error("The launcher could not verify Eldryth.")
		return
	var install:=Secure.installation()
	if install.is_empty():
		entry_error("Your saved login could not be read. Your character is safe.")
		return
	var tls:=Secure.client_tls(address.host)
	if tls==null:
		entry_error("Could not verify the server certificate.")
		return
	starting=true
	var v:=Title.column(g)
	Title.line(g,v,"E L D R Y T H",16,Title.STAR)
	Title.line(g,v,"Connecting to Eldryth…",29,Title.PAPER)
	Title.line(g,v,"Signing in and finding your hero",17,Color("#b8d5ea"))
	var req:=HTTPRequest.new()
	login_request=req
	add_child(req)
	req.set_tls_options(tls)
	req.max_redirects=0
	req.body_size_limit=256
	req.timeout=50
	req.accept_gzip=false
	g.button(v,"Cancel",func():
		if login_request==req:
			cancel_login()
			g.main_menu())
	req.request_completed.connect(func(result:int,status:int,_headers:PackedStringArray,body:PackedByteArray):
		if login_request!=req: return
		login_request=null
		req.queue_free()
		starting=false
		var code:=body.get_string_from_ascii()
		if result==HTTPRequest.RESULT_SUCCESS and status==200 and Store.is_key(code):
			signed_in=code
			signed_origin=address.endpoint
			lookup(address)
		elif status==409:
			entry_error("All eight playtest places have been claimed.")
		elif status==403:
			entry_error("This launcher invite is no longer active.")
		else:
			entry_error("Eldryth couldn’t sign you in. Wait a moment and retry.")
	)
	var headers:=PackedStringArray(["Authorization: Bearer "+launch_invite,"X-Eldryth-Install: "+install])
	var url:String=address.endpoint.replace("wss://","https://")+"/join"
	if req.request(url,headers,HTTPClient.METHOD_POST)!=OK:
		cancel_login()
		entry_error("Unable to reach Eldryth. Please retry.")

func cancel_login():
	if is_instance_valid(login_request):
		login_request.cancel_request()
		login_request.queue_free()
	login_request=null
	starting=false

func sign_out():
	if running or starting: return
	clear_rejoin()
	signed_in=""
	signed_origin=""
	realm_key=""
	secure_lookup=false
	selected_hero={}
	delete_requested=false
	delete_expected={}
	identity={}
	g.main_menu()

func sign_in(address:Dictionary):
	var v:=Title.column(g)
	Title.line(g,v,"E L D R Y T H",16,Title.STAR)
	Title.line(g,v,"Welcome, traveler",34,Title.PAPER)
	Title.line(g,v,"Shared realm   •   Private playtest",16,Color("#b8d5ea"))
	pass_field=LineEdit.new()
	pass_field.placeholder_text="Player pass"
	pass_field.secret=true
	pass_field.max_length=48
	pass_field.custom_minimum_size.y=51
	v.add_child(pass_field)
	var hint:Label=Title.line(g,v,"Use your personal pass on any PC to return to your hero.",17,Color("#b8d5ea"))
	var submit:=func():
		var code:=Secure.pass_key(pass_field.text)
		pass_field.clear()
		if code.is_empty():
			hint.text="Check your 32-character player pass."
			return
		signed_in=code
		signed_origin=address.endpoint
		lookup(address)
	pass_field.text_submitted.connect(func(_text):submit.call())
	Title.primary(g,v,"Sign in",submit)
	g.button(v,"Back",g.main_menu)
	pass_field.grab_focus()

func lookup(address:Dictionary):
	join_eldryth(address,{"name":"","people":0,"style":0})

func show_character(card:Array):
	if card.size()!=7 or card[0] not in [HERO_CARD,LEGACY_HERO_CARD] or not card[1] is String or card[1]!=Sim.clean_name(card[1]) or not Store.integer(card[2],0,4) or not Store.integer(card[3],0,3) or not Store.integer(card[4],0,Store.MAX_CLEARS) or not Store.integer(card[5],0,Gear.MAX_AETHER) or not Store.integer(card[6],0,7):
		leave("Character details unavailable. Please sign in again.")
		return
	var address:=Secure.parse(signed_origin)
	leave()
	selected_hero={"name":card[1],"people":int(card[2]),"style":int(card[3])}
	var v:=Title.column(g)
	Title.model(g,selected_hero.people,selected_hero.style)
	Title.line(g,v,"✦     E L D R Y T H     ✦",17,Title.STAR)
	Title.line(g,v,"Select character",32,Title.PAPER)
	v.add_child(HSeparator.new())
	Title.line(g,v,selected_hero.name,34,Color("#f3c781"))
	Title.line(g,v,g.FactionArt.NAMES[selected_hero.people]+"   •   "+Sim.STYLES[selected_hero.style],21,Title.PAPER)
	Title.line(g,v,Store.rank(int(card[4]))+"   •   %d Aether"%int(card[5]),17,Title.STAR)
	Title.line(g,v,"Eternal Order   •   %d / 7 memories"%int(card[6]),17,Color("#badbe8"))
	v.add_child(HSeparator.new())
	Title.primary(g,v,"Enter Eldryth",func():lookup(address))
	# Older authorities can still admit this client, but they do not understand
	# the deletion request. Only advertise deletion after a v2 capability card.
	if card[0]==HERO_CARD:
		g.button(v,"Delete character",func():confirm_character_delete(address))
	g.button(v,"Sign out",sign_out)

func confirm_character_delete(address:Dictionary):
	if selected_hero.is_empty(): return
	delete_expected=selected_hero.duplicate(true)
	var v:=Title.column(g)
	Title.line(g,v,"Delete character",32,Title.PAPER)
	Title.line(g,v,"This permanently removes %s and their progress."%delete_expected.name,19,Color("#f2b09d"))
	Title.line(g,v,"Type the character name to confirm. This cannot be undone.",16,Color("#badbe8"))
	var field:=LineEdit.new()
	field.placeholder_text=delete_expected.name
	field.max_length=24
	field.custom_minimum_size.y=51
	v.add_child(field)
	var erase:Button=g.button(v,"Delete permanently",func():
		if field.text!=String(delete_expected.name): return
		delete_requested=true
		join_eldryth(address,{"name":"","people":0,"style":0}))
	erase.disabled=true
	field.text_changed.connect(func(value):erase.disabled=value!=String(delete_expected.name))
	g.button(v,"Cancel",func():lookup(address))
	field.grab_focus()

func complete_character_delete():
	var address:=Secure.parse(signed_origin)
	leave()
	selected_hero={}
	delete_requested=false
	delete_expected={}
	if address.is_empty(): entry_error("Character removed. Reopen the launcher to create a new hero.")
	else: create_traveler(address)

func create_traveler(address:Dictionary):
	var v:=Title.column(g)
	Title.line(g,v,"E L D R Y T H",16,Title.STAR)
	Title.line(g,v,"Create your hero",35,Title.PAPER)
	identity_fields(v)
	var lore:Label=Title.line(g,v,"",17,Color("#b8d5ea"))
	lore.custom_minimum_size.y=65
	var update:=func(_choice):
		Title.model(g,race_entry.selected,style_entry.selected)
		lore.text=g.FactionArt.DESCRIPTIONS[race_entry.selected]
	race_entry.item_selected.connect(update)
	style_entry.item_selected.connect(update)
	update.call(0)
	Title.primary(g,v,"Enter Eldryth",func():join_eldryth(address,selected_identity()))
	g.button(v,"Back",g.main_menu)

func join_eldryth(address:Dictionary,chosen:Dictionary,legacy_retry:=false):
	if running or starting: return
	starting=true
	var v:=Title.column(g)
	Title.line(g,v,"Entering Eldryth…" if reconnect_hero.is_empty() else "Rejoining Eldryth…",32,Title.PAPER)
	if not reconnect_hero.is_empty():
		Title.line(g,v,"%s   •   Attempt %d of %d"%[reconnect_hero.name,reconnect_index,REJOIN_DELAYS.size()],18,Title.STAR)
	Title.line(g,v,"Esc   Cancel",16,Title.STAR)
	begin(false,address.host,address.port,chosen,false,true,address.get("secure",false),legacy_retry)

func identity_fields(v:VBoxContainer):
	var row:=HBoxContainer.new()
	v.add_child(row)
	var who:Label=g.label(row,"Hero name",16)
	who.custom_minimum_size.x=112
	name_entry=LineEdit.new()
	name_entry.text=identity.get("name","Reincarnate")
	name_entry.max_length=24
	name_entry.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(name_entry)
	var choices:=HBoxContainer.new()
	v.add_child(choices)
	race_entry=OptionButton.new()
	style_entry=OptionButton.new()
	for people in g.FactionArt.NAMES: race_entry.add_item(people)
	for style in Sim.STYLES: style_entry.add_item(style)
	race_entry.select(int(identity.get("people",0)))
	style_entry.select(int(identity.get("style",0)))
	for box in [race_entry,style_entry]:
		box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		choices.add_child(box)

func selected_identity()->Dictionary:
	return {"name":Sim.clean_name(name_entry.text),"people":race_entry.selected,"style":style_entry.selected}

func begin(as_host:bool,address:String,port:int,chosen:Dictionary,loopback_only:=false,realm_client:=false,tls:=false,legacy_retry:=false)->bool:
	if running: return false
	identity=chosen.duplicate(true)
	if tls and (as_host or not realm_client or signed_in.is_empty() or signed_origin!="wss://"+address+":"+str(port)):
		entry_error("Please sign in again.")
		return false
	if not tls and not as_host and private_ip(address).is_empty():
		if test_role.is_empty(): entry_error("Use a private IPv4 address, such as 192.168.x.x.")
		return false
	if port<(1 if tls else 1024) or port>65535: return false
	dedicated=false
	wants_realm=realm_client
	realm_endpoint=""
	realm_key=""
	my_map={}
	camp_services=false
	field_mask=-1
	near_veins.clear()
	supplies.clear()
	near_herbs.clear()
	near_loot.clear()
	near_landmarks.clear()
	near_relays.clear()
	dispatch_view.clear()
	loot_pick_at=Vector3.INF
	loot_pick_until=0
	realm_build=-1
	target_id=0
	reset_combat_report()
	recall_confirm_until=0
	recall_wait_until=0
	sent_field.clear()
	sent_veins.clear()
	sent_herbs.clear()
	sent_loot.clear()
	sent_landmarks.clear()
	sent_relays.clear()
	sent_dispatch.clear()
	sent_counter.clear()
	counter_view.clear()
	near_veins.clear()
	supplies.clear()
	near_herbs.clear()
	near_loot.clear()
	near_landmarks.clear()
	near_relays.clear()
	dispatch_view.clear()
	loot_pick_at=Vector3.INF
	loot_pick_until=0
	sent_maps.clear()
	sent_progress.clear()
	sent_relic_safety.clear()
	sent_armor.clear()
	armor_view.clear()
	sent_loadouts.clear()
	loadout_view.clear()
	sent_resonance.clear()
	sent_champion_link.clear()
	champion_link_view.clear()
	resonance_view.clear()
	sent_weapon.clear()
	weapon_view.clear()
	relic_safe=false
	advancement.clear()
	skill_view=false
	progress_notice_age=0.0
	field_report_until=0
	field_report_notice=""
	field_report_last_path=""
	secure_lookup=tls and chosen.name==""
	if tls:
		realm_key=signed_in
		realm_endpoint=signed_origin
	elif realm_client:
		var data:Dictionary=Store.read_keys()
		if not data.ok:
			if test_role.is_empty(): entry_error("Realm key file unreadable; it was not changed.")
			return false
		realm_endpoint=private_ip(address)+":"+str(port)
		realm_key=data["keys"].get(realm_endpoint,"")
	var err:int
	if tls:
		var options:=Secure.client_tls(address)
		if options==null:
			entry_error("Cannot verify the test server certificate.")
			return false
		var ws:=WebSocketMultiplayerPeer.new()
		peer=ws
		if not hosted_origin.is_empty():
			# Separate admission credential. The game pass stays inside the TLS session.
			var ticket:=("Eldryth/Gateway/1/"+signed_in).sha256_text()
			ws.handshake_headers=PackedStringArray(["Authorization: Bearer "+ticket])
		err=ws.create_client(signed_origin,options)
	else:
		var udp:=ENetMultiplayerPeer.new()
		peer=udp
		if as_host: udp.set_bind_ip("127.0.0.1" if loopback_only else "0.0.0.0")
		err=udp.create_server(port,3,3) if as_host else udp.create_client(private_ip(address),port,3)
	if err!=OK:
		peer=null
		if test_role.is_empty(): entry_error("Network start failed: "+error_string(err))
		return false
	join_wait_until=0
	join_dispatched=false
	join_version_sent=0
	join_legacy_retry=legacy_retry
	join_announced_current=false
	join_probe_early=false
	# Shared local mirror uses the same geometry in-process. A remote
	# authority must advertise the new site before we enable it.
	Sim.Land.Wild.Capital.enabled=not realm_client or is_instance_valid(local_server)
	running=true
	hosting=as_host
	joined=as_host
	host_port=port
	host_addr="127.0.0.1" if as_host else address if tls else private_ip(address)
	if as_host and not loopback_only:
		for address_ in IP.get_local_addresses():
			if not private_ip(address_).is_empty() and not address_.begins_with("127."):
				host_addr=address_;break
	input_seq=0
	action_seq=0
	frame={}
	hub_pages=HubPages.new()
	pending.clear()
	departed.clear()
	disconnect_pending.clear()
	departing=false
	depart_age=0
	sim_accum=0
	send_accum=0
	last_snapshot_age=0
	connect_age=0
	sim=Sim.new() if hosting else null
	if hosting:
		if not sim.add_player(1,identity.name,identity.people,identity.style):
			peer.close();running=false;return false
	multiplayer.server_relay=false
	multiplayer.multiplayer_peer=peer
	if not starting: enter_world()
	if hosting: receive_local(sim.snapshot())
	return true

func start_dedicated(port:int,address:String,qa_expected:=0,qa_previous:=0,qa_split:=false,qa_atlas:=false,qa_frontier:=false,qa_reservoir:=false,qa_social:=false,qa_capacity:=false):
	if running: return
	var binding:=private_ip(address)
	if port<1024 or port>65535 or binding.is_empty() or (not binding.begins_with("127.") and binding not in IP.get_local_addresses()):
		push_error("Realm server requires a local private IPv4 bind address and port 1024-65535.")
		get_tree().quit(2)
		return
	var error:=open_realm(port,binding)
	if not error.is_empty():
		push_error(error)
		get_tree().quit(2)
		return
	Engine.max_fps=40
	realm_qa_expected=qa_expected
	realm_qa_previous=qa_previous
	realm_qa_split=qa_split
	realm_qa_atlas=qa_atlas
	realm_qa_frontier=qa_frontier
	realm_qa_reservoir=qa_reservoir
	realm_qa_social=qa_social
	realm_qa_capacity=qa_capacity
	print("Realm ready: "+binding+":"+str(port)+" | profiles: "+str(realm_store.profiles.size())+" | trusted LAN only")

static func ledger_path(binding:String,port:int)->String:
	return "user://radical_realm_"+binding.replace(".","_")+"_"+str(port)+".json"

func open_realm(port:int,binding:String,tls:TLSOptions=null)->String:
	var err:int
	if tls!=null:
		var ws:=WebSocketMultiplayerPeer.new()
		peer=ws
		err=ws.create_server(Secure.LISTENER,Secure.LOOPBACK,tls)
	else:
		var udp:=ENetMultiplayerPeer.new()
		peer=udp
		udp.set_bind_ip(binding)
		err=udp.create_server(port,Sim.REALM_CAPACITY+2,3)
	if err!=OK:
		return "Realm port unavailable. Close any running realm server and try again."
	realm_store=Store.new()
	var ledger:=ledger_path(binding,port)
	if not realm_store.open(ledger):
		peer.close()
		return "Realm ledger unavailable or malformed. No existing data was replaced."
	var shared:=World.new()
	if not shared.survey.open(ledger+".world"):
		shared.close()
		peer.close()
		return "World map unreadable. Restore the realm .world file. No map was replaced."
	dedicated=true
	hosting=true
	joined=true
	running=true
	host_addr=binding
	host_port=port
	sim=shared
	sim.zones[World.HUB].ray.award=save_rescue
	sim.realm_transact=realm_transaction
	sim.result_award=save_realm_clear
	sim.recall_reply=send_recall_result
	multiplayer.server_relay=false
	multiplayer.multiplayer_peer=peer
	receive_local(sim.snapshot())
	return ""

func remove_member(id:int):
	realm_input_seen.erase(id)
	social.remove(id)
	social_notice_sent.erase(id)
	sim.remove_player(id)
	realm_members.erase(id)
	sent_maps.erase(id)
	sent_progress.erase(id)
	sent_relic_safety.erase(id)
	sent_armor.erase(id)
	sent_loadouts.erase(id)
	sent_resonance.erase(id)
	sent_champion_link.erase(id)
	sent_weapon.erase(id)
	sent_field.erase(id)
	sent_veins.erase(id)
	sent_herbs.erase(id)
	sent_loot.erase(id)
	sent_landmarks.erase(id)
	sent_relays.erase(id)
	sent_dispatch.erase(id)
	sent_counter.erase(id)

func realm_transaction(id:int,operation:String)->Dictionary:
	if not dedicated or realm_fault or not realm_members.has(id): return {}
	var zone:int=sim.zone_of(id)
	var field_op:bool=operation=="atlas_brief" or operation in ["atlas_echo_0","atlas_echo_1","atlas_echo_2"]
	if operation=="drink_tonic":
		if zone<0: return {}
	elif zone!=(World.FIELD if field_op else World.HUB): return {}
	var updated:Dictionary=realm_store.transact(realm_members[id],operation)
	if not updated.is_empty(): sim.players[id].advancement=updated.advancement.duplicate()
	if realm_store.last_write_failed:
		realm_fault=true
		sim.hub_fault=true
		push_error("Realm quest progress could not be persisted. Realm interactions paused.")
	return updated

func save_rescue(ids:Array)->bool:
	if not dedicated or realm_fault: return false
	var keys:Array=[]
	for id in ids:
		if not realm_members.has(id) or sim.zone_of(id)!=World.HUB: return false
		keys.append(realm_members[id])
	if not realm_store.rescue(keys):
		realm_fault=true
		sim.hub_fault=true
		sim.zones[World.HUB].hub_fault=true
		push_error("Rescue reward could not be saved. Realm interactions paused.")
		return false
	for id in ids:
		sim.players[id].aether=realm_store.profiles[realm_members[id]].aether
		sim.players[id].advancement=realm_store.profiles[realm_members[id]].advancement.duplicate()
	return true

func save_realm_clear(zone_id:int,zone:RefCounted):
	var tidal_event:bool=zone_id==World.RESERVOIR and zone.reservoir_state==Reservoir.VICTORY
	var public_event:bool=zone_id==World.FRONTIER and zone.frontier_state==Frontier.VICTORY
	if not dedicated or (zone.phase not in ["victory","wilds_victory"] and not public_event and not tidal_event) or zone.run_number==int(realm_awarded_runs.get(zone_id,0)): return
	var expedition:bool=zone.phase=="wilds_victory"
	# World calls this before any victory frame/return. Each zone has its own
	# run number and atomic reward. Ashglass requires actual participation.
	realm_awarded_runs[zone_id]=zone.run_number
	var eligible:Array=[]
	var member_keys:Array=[]
	for id in zone.players:
		if (expedition or public_event or tidal_event) and (not zone.players[id].field_contrib or sim.pending_travel.get(id,-1)==World.HUB): continue
		if not realm_members.has(id):
			realm_fault=true
			sim.hub_fault=true
			zone.award_state=2
			return
		eligible.append(id)
		member_keys.append(realm_members[id])
	if tidal_event and member_keys.is_empty():
		zone.award_state=1
		return
	var saved:bool=realm_store.record_tidal(member_keys) if tidal_event else realm_store.record_heartwood(member_keys) if public_event else realm_store.record_expedition(member_keys) if expedition else realm_store.record_clear(member_keys)
	if not saved:
		realm_fault=true
		sim.hub_fault=true
		zone.award_state=2
		push_error("Realm result could not be saved. Further runs are paused.")
		return
	var field:="tidal" if tidal_event else "heartwood" if public_event else "expeditions" if expedition else "clears"
	for id in eligible:
		zone.players[id][field]=realm_store.profiles[realm_members[id]][field]
		zone.players[id].aether=realm_store.profiles[realm_members[id]].aether
		zone.players[id].advancement=realm_store.profiles[realm_members[id]].advancement.duplicate()
	zone.award_state=1

func enter_world():
	g.remove_overlay()
	if is_instance_valid(g.hud): g.hud.hide()
	g.active=false
	yaw=0
	pitch=5.2
	distance=10
	switch_zone(wants_realm)
	hud=HUD.new()
	hud.trial=self
	g.ui.add_child(hud)
	chat_panel=SocialPanel.new()
	hud.add_child(chat_panel)
	chat_panel.field.text_submitted.connect(func(_value:String): if chat_open: submit_chat())

# Both sides of the western boundary are rendered in one resident scene.
# Rebase only the presentation when the server changes coordinate systems.
# Do not reuse enemy IDs across simulations or interpolate an old telegraph.
func change_shore(to_wilds:bool):
	if to_wilds:
		near_loot.clear()
		near_landmarks.clear()
		near_relays.clear()
		dispatch_view.clear()
		Sim.Relays.update(outpost_art.get("relays",[]),near_relays)
		for entry in outpost_art.get("provisions",{}).values(): entry.root.queue_free()
		if outpost_art.has("provisions"): outpost_art.provisions.clear()
		for entry in outpost_art.get("loot",{}).values(): entry.root.queue_free()
		if outpost_art.has("loot"): outpost_art.loot.clear()
	var shift:= -Sim.VERGE if to_wilds else Sim.VERGE
	zone_outpost=not to_wilds
	zone_wilds=to_wilds
	coast_root.position= -Sim.VERGE if to_wilds else Vector3.ZERO
	verge_root.position=Sim.VERGE
	for id in warnings.keys(): clear_warning(id)
	for n in foe_art.values(): n.queue_free()
	foe_art.clear()
	if is_instance_valid(route_art): route_art.hide()
	route_target=Vector3.INF
	for id in player_art.keys():
		if id!=local_id():
			player_art[id].queue_free()
			player_art.erase(id)
		else:
			player_art[id].position+=shift
	g.cam.position+=shift
	var me:Dictionary=frame.players.get(local_id(),{})
	if not me.is_empty() and g.cam.position.distance_to(me.p)>28:
		# Earned town shortcut, result or recovery. No flight over the map.
		g.cam.position=me.p+Vector3(1,pitch,distance).rotated(Vector3.UP,yaw)

# Only the authority may introduce walkable crossings. Unknown builds
# deliberately use the conservative legacy geography until announced.
func modern_crossings()->bool:
	return realm_build>=3027 or (not wants_realm and hosting) or is_instance_valid(local_server)

func realm_height(p:Vector3)->float:
	return Outpost.Reach.height_at(p,modern_crossings())

func apply_crossing_view():
	if not is_instance_valid(coast_root): return
	var modern:=modern_crossings()
	var land=coast_root.get_node_or_null("Continent")
	if is_instance_valid(land): land.set_crossings(modern)
	var basin=coast_root.get_node_or_null("BasinGround")
	if is_instance_valid(basin): basin.mesh=Outpost.Reach.ground_mesh(modern)
	for name_ in ["ReedlightBridge","HighreachBridge","TrailWaymark11","TrailWaymark12","TrailWaymark13","TrailWaymark14"]:
		var node=coast_root.get_node_or_null(name_)
		if is_instance_valid(node): node.visible=modern
	var cover=coast_root.get_node_or_null("NaturalGroundCover")
	if is_instance_valid(cover): cover.set_crossings(modern,func(p:Vector3): return Outpost.Reach.cover_height(p,modern_crossings()))

# Read a real nearby roadside post; no automatic routing or map reveal.
func nearby_waymark(p:Vector3)->int:
	if not is_instance_valid(coast_root):return -1
	var best:=14.*14.
	var chosen:=-1
	for i in range(Outpost.Reach.Waymarks.SIGNS.size() if modern_crossings() else 11):
		var post=coast_root.get_node_or_null("TrailWaymark"+str(i))
		if not is_instance_valid(post) or not post.visible: continue
		var d:=Vector2(post.position.x-p.x,post.position.z-p.z).length_squared()
		if d<best:
			best=d
			chosen=i
	return chosen

func switch_zone(to_outpost:bool,to_wilds:=false,to_frontier:=false,to_reservoir:=false):
	if not to_outpost: pitch=maxf(pitch,3.)
	if (to_outpost or to_wilds) and (zone_outpost or zone_wilds) and is_instance_valid(coast_root) and coast_root.get_parent()==g.world:
		if to_wilds!=zone_wilds: change_shore(to_wilds)
		return
	coast_root=null
	verge_root=null
	# The server controls the phase; clients rebuild only the visual scene.
	# Actor transforms, roster and inventory continue to come from snapshots.
	release_drag()
	rally_art.clear()
	route_art=null
	route_target=Vector3.INF
	player_art.clear()
	foe_art.clear()
	warnings.clear()
	relay_art.clear()
	outpost_art.clear()
	wild_art.clear()
	frontier_art.clear()
	reservoir_art.clear()
	g.clear_world()
	g.hero=null
	g.guide=null
	g.gate=null
	zone_outpost=to_outpost
	zone_wilds=to_wilds
	zone_frontier=to_frontier
	zone_reservoir=to_reservoir
	g.atmosphere(0 if zone_outpost or zone_reservoir or zone_wilds else 1 if zone_frontier else 2)
	g.cam.position=Vector3(0,8,18)
	g.cam.look_at(Vector3(0,1,10))
	if zone_outpost or zone_wilds:
		var scene:Node3D=g.world
		coast_root=g.node(scene,-Sim.VERGE if zone_wilds else Vector3.ZERO)
		coast_root.name="Windreach"
		g.world=coast_root
		outpost_art=Outpost.create(g,false,modern_crossings())
		apply_crossing_view()
		verge_root=g.node(coast_root,Sim.VERGE)
		verge_root.name="Ashglass"
		g.world=verge_root
		wild_art=Wilds.create(g)
		g.world=scene
		prepare_site_labels()
		for mesh in verge_root.find_children("*","MeshInstance3D",true,false):
			mesh.visibility_range_end=86
		return
	if zone_frontier:
		frontier_art=FrontierArt.create(g)
		return
	if zone_reservoir:
		reservoir_art=ReservoirArt.create(g)
		prepare_site_labels()
		return
	build_arena()

func prepare_site_labels():
	for child in g.world.find_children("*","Label3D",true,false):
		Vista.readable_label(child)

func build_arena():
	# Original circular sanctum in a separate training dimension. All collision
	# coordinates are identical to the server simulation.
	var floor:MeshInstance3D=g.box(g.world,Vector3(0,-.23,0),Vector3(34,.46,40),Color("#354a55"))
	g.ground_surface(floor,Color("#3c515d"),Color("#657987"),1.6,true)
	for side in [-1,1]:
		g.box(g.world,Vector3(side*16.6,1,0),Vector3(1.2,2,40),Color("#263c4e"))
		g.box(g.world,Vector3(side*16.05,2.03,0),Vector3(.16,.13,39.5),Color("#6ecfc9"),true)
		g.box(g.world,Vector3(0,1,side*19.6),Vector3(34,2,1.2),Color("#263c4e"))
		g.box(g.world,Vector3(0,2.03,side*19.05),Vector3(33,.13,.16),Color("#6ecfc9"),true)
		for z in [-17,-8,0,8,17]:
			g.cylinder(g.world,Vector3(side*17.4,2.3,z),.40,.72,4.6,Color("#31495d"))
			g.RegionArt.gem(g,g.world,Vector3(side*17.4,4.95,z),.33,.95,Color("#71e6dc"))
	for p in Sim.PILLARS:
		var pillar:Node3D=g.node(g.world,p)
		g.cylinder(pillar,Vector3(0,.25,0),1.04,1.04,.50,Color("#344a5c"))
		g.cylinder(pillar,Vector3(0,1.45,0),.66,.84,2.2,Color("#456576"))
		g.ring(pillar,Vector3(0,2.6,0),.61,Color("#83d9ca"))
		g.RegionArt.gem(g,pillar,Vector3(0,3.25,0),.35,.96,Color("#7ae8d1"))
	for r in [4.0,8.8,14.6]: g.ring(g.world,Vector3(0,.09,0),r,Color("#568b91"))
	for i in range(8):
		var a:=TAU*i/8
		var line:Node3D=g.box(g.world,Vector3(cos(a)*10.1,.035,sin(a)*10.1),Vector3(5,.025,.13),Color("#5fa7a7"),true)
		line.rotation.y=-a
	var beacon:Node3D=g.node(g.world,Sim.BEACON)
	g.cylinder(beacon,Vector3(0,.13,0),1.45,1.65,.26,Color("#534d3e"))
	g.ring(beacon,Vector3(0,.29,0),1.3,Color("#efc880"))
	g.RegionArt.gem(g,beacon,Vector3(0,1.28,0),.44,1.23,Color("#edc67d"))
	g.floating(beacon,Vector3(0,2.55,0),"CONVERGENCE",Color("#efc880"))
	relay_art.clear()
	for i in range(Sim.RELAYS.size()):
		# Recessed original technological floor plates, with three states:
		# unpowered, waiting for a member, and held by a living member.
		var pad:Node3D=g.node(g.world,Sim.RELAYS[i])
		g.cylinder(pad,Vector3(0,.015,0),1.90,2.02,.07,Color("#233947"))
		g.ring(pad,Vector3(0,.085,0),Sim.RELAY_RADIUS,Color("#50697d"))
		for j in range(6):
			var a:=TAU*j/6
			var socket:Node3D=g.box(pad,Vector3(cos(a)*1.63,.09,sin(a)*1.63),Vector3(.62,.12,.14),Color("#577484"))
			socket.rotation.y=-a
		var waiting:Node3D=g.node(pad,Vector3.ZERO)
		g.ring(waiting,Vector3(0,.11,0),1.86,Color("#ffc575"))
		for j in range(4):
			var a:=TAU*j/4+PI/4
			g.box(waiting,Vector3(cos(a)*1.72,.55,sin(a)*1.72),Vector3(.13,1.0,.13),Color("#e1a958"),true)
		var linked:Node3D=g.node(pad,Vector3.ZERO)
		g.ring(linked,Vector3(0,.14,0),1.86,Color("#71f8d4"))
		g.ring(linked,Vector3(0,.11,0),1.24,Color("#71f8d4"))
		for j in range(4):
			var a:=TAU*j/4+PI/4
			g.box(linked,Vector3(cos(a)*1.72,.82,sin(a)*1.72),Vector3(.13,1.55,.13),Color("#71f8d4"),true)
		var plate:Label3D=g.floating(pad,Vector3(0,2.50,0),"RELAY "+str(i+1),Color("#ffc575"))
		plate.pixel_size=.0057
		waiting.hide()
		linked.hide()
		plate.hide()
		relay_art.append({"waiting":waiting,"linked":linked,"plate":plate})

func on_peer_connected(id:int):
	if running and hosting:
		if peer is WebSocketMultiplayerPeer and pending.size()>=Sim.REALM_CAPACITY+2:
			peer.disconnect_peer(id)
			return
		pending[id]=0.0
		if dedicated: receive_map.rpc_id(id,Release.packet())

func on_peer_disconnected(id:int):
	if running and hosting:
		pending.erase(id)
		disconnect_pending.erase(id)
		departed[id]=true
		remove_member(id)

func on_connected():
	if not running or hosting or join_dispatched: return
	if wants_realm:
		# Current TLS clients must not mistake a delayed release packet for
		# an old authority. Probe the current protocol on the authenticated
		# socket immediately. A specific pre-admission rejection is the
		# only reason to make one legacy attempt at the same origin.
		if peer is WebSocketMultiplayerPeer and not join_legacy_retry:
			dispatch_join(Sim.Land.Wild.Capital.JOIN_VERSION)
		else: join_wait_until=Time.get_ticks_msec()+2500
	else: dispatch_join(VERSION)

func dispatch_join(version:int):
	if not running or hosting or joined or join_dispatched: return
	join_dispatched=true
	join_wait_until=0
	join_version_sent=version
	join_probe_early=version==Sim.Land.Wild.Capital.JOIN_VERSION and not join_announced_current
	# Do not render the world until acceptance. Version 26 is the
	# authority's geometry contract, even if its announcement was late.
	if wants_realm and not is_instance_valid(local_server):
		Sim.Land.Wild.Capital.enabled=version==Sim.Land.Wild.Capital.JOIN_VERSION
	var preview:=secure_lookup and selected_hero.is_empty() and reconnect_hero.is_empty()
	var requested_people:int=DELETE_REQUEST if delete_requested else PREVIEW_REQUEST if preview else int(identity.people)
	request_join.rpc_id(1,version,identity.name,requested_people,HERO_CARD_CAPABILITY if requested_people==PREVIEW_REQUEST else identity.style,wants_realm,realm_key)

@rpc("any_peer","call_remote","reliable",0)
func request_join(version:int,name_:String,people:int,style:int,realm_client:bool,key:String):
	if not running or not hosting: return
	var id:=multiplayer.get_remote_sender_id()
	if not pending.has(id): return
	if local_owner!=0 and id!=local_owner:
		deny_join.rpc_id(id,"This local session is private.")
		return
	var account_request:=dedicated and peer is WebSocketMultiplayerPeer and name_.is_empty() and people in [PREVIEW_REQUEST,DELETE_REQUEST]
	if dedicated and sim.players.size()>=Sim.REALM_CAPACITY and not account_request:
		if realm_qa_capacity: capacity_join_denied=true
		deny_join.rpc_id(id,"Realm is full (8/8). Try again after a hero leaves.")
		return
	# Authenticate only a pending connection. No ledger changes when full,
	# mismatched protocol, or malformed creation parameters. A dedicated realm
	# admits to the overworld and restores wilderness progress there.
	# Reject earlier clients before any pass lookup, creation, deletion,
	# slot reservation or map access. The launcher can patch on restart.
	if dedicated and version!=Sim.Land.Wild.Capital.JOIN_VERSION:
		pending.erase(id)
		disconnect_pending[id]=0.
		deny_join.rpc_id(id,CURRENT_VERSION_DENIAL)
		return
	if (not dedicated and version!=VERSION) or realm_client!=dedicated or realm_fault or (sim.players.size()>=(Sim.REALM_CAPACITY if dedicated else Sim.MAX_PLAYERS) and not account_request) or (not dedicated and sim.phase not in ["lobby","victory","defeat"]):
		deny_join.rpc_id(id,LEGACY_VERSION_DENIAL)
		return
	if name_.length()>24 or key.length()>64:
		deny_join.rpc_id(id,"Invalid trial identity.")
		return
	var issued:=""
	if dedicated:
		var entry:Dictionary
		if peer is WebSocketMultiplayerPeer:
			if not Store.is_key(key) or not pass_list.has(key.sha256_text()):
				pending.erase(id)
				disconnect_pending[id]=0.
				deny_join.rpc_id(id,"Player pass not recognized.")
				return
			entry=realm_store.resume(key)
			if entry.is_empty():
				if name_.is_empty():
					pending.erase(id)
					disconnect_pending[id]=0.
					needs_hero.rpc_id(id)
					return
				entry=realm_store.create(name_,people,style,key)
				if not entry.is_empty(): entry.key=""
		else:
			entry=realm_store.create(name_,people,style) if key.is_empty() else realm_store.resume(key)
		if entry.is_empty() or entry.hash in realm_members.values():
			deny_join.rpc_id(id,"Realm profile unavailable, already connected, or invalid key.")
			return
		var profile:Dictionary=entry.profile
		if peer is WebSocketMultiplayerPeer and name_.is_empty() and people==DELETE_REQUEST:
			var fog:String=sim.survey.path+"."+String(entry.hash)+".fog"
			var tomb:String=fog+".deleting"
			if FileAccess.file_exists(tomb) or (FileAccess.file_exists(fog) and DirAccess.rename_absolute(fog,tomb)!=OK):
				deny_join.rpc_id(id,"Character map could not be prepared for deletion.")
				return
			var removed:Dictionary=realm_store.erase_profile(key)
			if removed.is_empty():
				if FileAccess.file_exists(tomb): DirAccess.rename_absolute(tomb,fog)
				deny_join.rpc_id(id,"Character deletion could not be saved.")
				return
			if FileAccess.file_exists(tomb): DirAccess.remove_absolute(tomb)
			sim.zones[World.HUB].forget_loot(entry.hash)
			sim.zones[World.HUB].forget_dispatch(entry.hash)
			sim.forget_local_return(entry.hash)
			pending.erase(id)
			disconnect_pending[id]=0.
			needs_hero.rpc_id(id)
			return
		# The pass owner may inspect one saved character without spawning or
		# reserving a slot. Admission rechecks identity and capacity on Enter.
		if peer is WebSocketMultiplayerPeer and name_.is_empty() and people==PREVIEW_REQUEST:
			var memories:=0
			for i in range(7):
				if int(profile.story[i])&Sim.Story.CLAIM: memories+=1
			pending.erase(id)
			disconnect_pending[id]=0.
			accept_join.rpc_id(id,[HERO_CARD if style==HERO_CARD_CAPABILITY else LEGACY_HERO_CARD,profile.name,profile.people,profile.style,profile.clears,profile.aether,memories],"")
			return
		if not sim.add_player(id,profile.name,profile.people,profile.style):
			deny_join.rpc_id(id,"Realm cannot admit a new party member.")
			return
		if not sim.personal[id].open(sim.survey.path+"."+entry.hash+".fog"):
			sim.remove_player(id)
			deny_join.rpc_id(id,"Personal map unreadable. Restore your exploration record.")
			return
		realm_members[id]=entry.hash
		# Server-side only, never included in a replicated roster.
		sim.players[id].commission_owner=entry.hash
		if peer is WebSocketMultiplayerPeer: realm_input_seen[id]=Time.get_ticks_msec()
		sim.apply_profile(sim.players[id],profile)
		sim.personal[id].resume(sim.players[id])
		sim.resume_local_return(id)
		issued=entry.key
	else:
		if not key.is_empty() or not sim.add_player(id,name_,people,style):
			deny_join.rpc_id(id,"Trial cannot admit this hero.")
			return
	pending.erase(id)
	accept_join.rpc_id(id,Protocol.encode(sim.snapshot_for(id) if dedicated else sim.snapshot()),issued)
	# The accepted snapshot and build announcement share the reliable
	# channel. A direct expedition return may never enter HUB, so sending
	# the post-admission identity only alongside the first hub map would
	# leave the resumed client unaware of negotiated features.
	if dedicated:
		receive_map.rpc_id(id,Release.packet())
		receive_map.rpc_id(id,PackedInt32Array([Sim.Camps.FEATURE,1]))

@rpc("authority","call_remote","reliable",0)
func needs_hero():
	if running and not hosting and not joined and secure_lookup and peer is WebSocketMultiplayerPeer:
		if delete_requested:
			complete_character_delete()
			return
		if not reconnect_hero.is_empty() or not selected_hero.is_empty():
			leave("The server could not find your original hero. No replacement was created.")
			return
		var address:=Secure.parse(signed_origin)
		leave()
		create_traveler(address)

func can_retry_legacy(reason:String)->bool:
	return not joined and running and not departing and not hosting and wants_realm and peer is WebSocketMultiplayerPeer and not join_legacy_retry and not join_announced_current and join_version_sent==Sim.Land.Wild.Capital.JOIN_VERSION and reason==LEGACY_VERSION_DENIAL and not signed_in.is_empty() and not Secure.parse(signed_origin).is_empty()

@rpc("authority","call_remote","reliable",0)
func deny_join(reason:String):
	if running and not hosting:
		if not test_probe.is_empty():
			if test_probe=="capacity" and reason.contains("Realm is full"):
				print("PASS: ninth realm connection denied without creating a profile")
				test_finish()
			elif reason.contains("already connected, or invalid key"):
				print("PASS: realm rejected "+test_probe+" key")
				test_finish()
			else: test_fail("Probe rejected for unexpected reason: "+reason)
		elif not test_role.is_empty(): test_fail("Join denied: "+reason)
		elif can_retry_legacy(reason):
			# The known legacy guard refuses before lookup, creation, deletion,
			# slot reservation or any durable write. Never retry an ambiguous
			# timeout or disconnected mutation. Keep exactly the original
			# chosen identity, selected hero, credentials and reconnect budget.
			var origin:=Secure.parse(signed_origin)
			var chosen:=identity.duplicate(true)
			leave("",true)
			join_eldryth(origin,chosen,true)
		elif not joined and join_legacy_retry and reason==CURRENT_VERSION_DENIAL:
			leave("Eldryth changed during sign-in. Retry to return to your hero.")
		# A previous socket can outlive the client when only one direction
		# drops. Retry the existing lookup within its original attempt budget.
		elif not joined and not reconnect_hero.is_empty() and reason in [
			"Realm profile unavailable, already connected, or invalid key.",
			"Realm is full (8/8). Try again after a hero leaves."]:
			lost_link(reason)
		else: leave(reason)

@rpc("authority","call_remote","reliable",0)
func accept_join(packet:Array,issued_key:String):
	if running and not hosting and not joined:
		if not test_probe.is_empty():
			test_fail("Realm accepted an unauthorized probe");return
		if secure_lookup and peer is WebSocketMultiplayerPeer and reconnect_hero.is_empty() and selected_hero.is_empty():
			if packet.is_empty() or packet[0] not in [HERO_CARD,LEGACY_HERO_CARD] or not issued_key.is_empty():
				leave("This server needs the character selection update.")
				return
			show_character(packet)
			return
		var data:=Protocol.decode(packet)
		if data.is_empty() or not data.players.has(multiplayer.get_unique_id()) or data.realm!=wants_realm: return
		if wants_realm:
			if realm_key.is_empty():
				if not Store.save_key(realm_endpoint,issued_key):
					if not test_role.is_empty(): test_fail("Local realm key could not be saved")
					else: leave("Could not save your realm key; check your local storage.")
					return
				realm_key=issued_key
			elif not issued_key.is_empty():
				if not test_role.is_empty(): test_fail("Server unexpectedly replaced the existing key")
				else: leave("Realm key changed unexpectedly; original key preserved.")
				return
			var profile:Dictionary=data.players[multiplayer.get_unique_id()]
			if secure_lookup and not selected_hero.is_empty() and (profile.name!=selected_hero.name or profile.people!=selected_hero.people or profile.style!=selected_hero.style):
				leave("The selected character changed. Sign in again.")
				return
			selected_hero={}
			if not reconnect_hero.is_empty() and (profile.name!=reconnect_hero.name or profile.people!=reconnect_hero.people or profile.style!=reconnect_hero.style):
				leave("Unexpected hero on return. Please verify the realm.")
				return
			if test_capacity_index>=0:
				if profile.name!="Capacity Hero %d"%test_capacity_index or profile.style!=test_capacity_index%4:
					test_fail("Capacity identity mismatch");return
				print("PASS: capacity profile admitted %d"%test_capacity_index)
			if test_realm_previous>=0:
				var previous_other:=0 if test_frontier or test_reservoir else test_realm_previous
				var prior_relic:=Gear.BULWARK if test_frontier and test_realm_style==1 and test_realm_previous>0 else Gear.NONE
				if profile.aether!=(test_realm_previous*3 if test_reservoir else previous_other*6) or profile.relic!=prior_relic or profile.relics!=(1 if prior_relic else 0):
					test_fail("Stored Aether or relic ownership did not survive reconnect");return
				if prior_relic!=0 and profile.max_hp!=Sim.base_hp(profile.style)+Gear.health(prior_relic):
					test_fail("Persisted relic health effect missing");return
				if profile.tidal!=(test_realm_previous if test_reservoir else 0) or profile.heartwood!=(test_realm_previous if test_frontier and test_realm_style==1 else 0) or profile.atlas!=(Atlas.COMPLETE if test_atlas and test_realm_style==1 and test_realm_previous>0 else 0) or profile.clears!=previous_other or profile.commissions!=previous_other or profile.expeditions!=previous_other or profile.ore!=0 or profile.seal!=0 or profile.commission_active or profile.style!=test_realm_style or profile.name!="Realm "+Sim.STYLES[test_realm_style]:
					test_fail("Stored profile identity or clear count did not survive reconnect")
					return
				print("PASS: realm profile loaded with %d prior Tideglass clears"%profile.tidal if test_reservoir else "PASS: realm profile loaded with "+str(profile.heartwood)+" prior Heartwood defenses" if test_frontier else "PASS: realm profile loaded with "+str(profile.clears)+" prior clears")
			identity={"name":profile.name,"people":profile.people,"style":profile.style}
		elif not issued_key.is_empty(): return
		if starting:
			starting=false
			enter_world()
		if not reconnect_hero.is_empty():
			yaw=reconnect_camera.x
			pitch=reconnect_camera.y
			distance=reconnect_camera.z
			route_mode=reconnect_route
			story_chapter=reconnect_chapter
			story_clue=reconnect_clue
			meeting.target=retry_point.duplicate()
			gear_notice="Reconnected   •   "+identity.name
			gear_notice_age=6.
			clear_rejoin()
		joined=true
		last_snapshot_age=0
		receive_local(data)

@rpc("any_peer","call_remote","reliable",0)
func request_leave():
	if hosting and running:
		var id:=multiplayer.get_remote_sender_id()
		if sim.players.has(id):
			remove_member(id)
			disconnect_pending[id]=0.0

func request_exit():
	if not running or departing: return
	if hosting or not joined:
		leave()
		return
	departing=true
	depart_age=0.0
	release_drag()
	request_leave.rpc_id(1)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func move_intent(seq:int,dir:Vector2):
	if hosting and running:
		var id:=multiplayer.get_remote_sender_id()
		if sim.movement(id,seq,dir) and realm_input_seen.has(id):
			realm_input_seen[id]=Time.get_ticks_msec()

@rpc("any_peer","call_remote","reliable",0)
func action_intent(seq:int,code:int):
	if hosting and running:
		if dedicated and realm_fault: return
		var id:=multiplayer.get_remote_sender_id()
		# Capability is per admitted connection, never stored as progression.
		if dedicated and code in [Protocol.EXPANDED_VIEW_ACTION,Protocol.ALTERNATE_POSE_ACTION,Sim.Relays.CAPABILITY,Sim.Counter.CAPABILITY,Sim.Loadouts.CAPABILITY,Sim.Dispatch.CAPABILITY,Sim.Resonance.CAPABILITY,Sim.ChampionLink.CAPABILITY]:
			if not sim.players.has(id): return
			var owner:Dictionary=sim.players[id]
			if seq<=int(owner.last_action) or seq>int(owner.last_action)+10000: return
			owner.last_action=seq
			if code==Protocol.EXPANDED_VIEW_ACTION: owner.expanded_view=true
			elif code==Protocol.ALTERNATE_POSE_ACTION: owner.alternate_pose_view=true
			elif code==Sim.Relays.CAPABILITY: owner.relay_view=true
			elif code==Sim.Counter.CAPABILITY: owner.counter_view=true
			elif code==Sim.Loadouts.CAPABILITY: owner.loadout_view=true
			elif code==Sim.Resonance.CAPABILITY: owner.resonance_view=true
			elif code==Sim.ChampionLink.CAPABILITY: owner.champion_link_view=true
			else: owner.dispatch_view=true
			return
		sim.action(id,seq,code)

@rpc("any_peer","call_remote","reliable",0)
func chat_intent(channel:int,message:String):
	if hosting and running: route_social(multiplayer.get_remote_sender_id(),channel,message,false)

@rpc("any_peer","call_remote","reliable",0)
func rally_intent():
	if hosting and running: route_social(multiplayer.get_remote_sender_id(),Social.ZONE,"",true)

func route_social(id:int,channel:int,message:String,ping:bool):
	var now:=Time.get_ticks_msec()
	var is_meet:=not ping and channel==Social.MEET_CHANNEL
	var routed:Dictionary=social.route_ping(sim,id,now,dedicated) if ping else social.route_meet(sim,id,message,now,dedicated) if is_meet else social.route_chat(sim,id,channel,message,now,dedicated)
	if routed.is_empty():
		# Never amplify invalid traffic into broadcasts. At most one brief
		# private rejection per two seconds, and only for admitted peers.
		if sim.players.has(id) and now-int(social_notice_sent.get(id,-2000))>=2000:
			social_notice_sent[id]=now
			if id==1 and not dedicated: show_social_notice(ping or is_meet)
			elif id in multiplayer.get_peers(): receive_social_notice.rpc_id(id,ping or is_meet)
		return
	for recipient in routed.recipients:
		for event in [routed.fallback,routed.event] if routed.has("fallback") else [routed.event]:
			if recipient==1 and not dedicated: receive_social_local(event)
			elif recipient in multiplayer.get_peers(): receive_social.rpc_id(recipient,event)

@rpc("authority","call_remote","reliable",0)
func receive_social(event:Dictionary):
	if running and joined and not hosting: receive_social_local(event)

@rpc("authority","call_remote","reliable",0)
func receive_social_notice(ping:bool):
	if running and joined and not hosting: show_social_notice(ping)

func show_social_notice(ping:bool):
	social_notice="Rally unavailable • wait or finish arriving" if ping else "Message not sent • slow down or check text"
	social_notice_until=Time.get_ticks_msec()+3000

func expire_silent_tls_members(now:int):
	if not dedicated or not peer is WebSocketMultiplayerPeer or now<realm_lease_check_at: return
	realm_lease_check_at=now+1000
	for id in realm_input_seen.keys():
		if now-int(realm_input_seen[id])<TLS_INPUT_LEASE_MS: continue
		if not realm_members.has(id):
			realm_input_seen.erase(id)
			continue
		# Same orderly removal/checkpoint as departure. Do not assign a new
		# identity, transfer possession, or accept a duplicate live socket.
		remove_member(id)
		pending.erase(id)
		disconnect_pending.erase(id)
		departed[id]=true
		if id in multiplayer.get_peers(): peer.disconnect_peer(id,true)
		print("Eldryth: silent admitted TLS connection released")

func current_zone()->int:
	return Sim.zone_for_phase(frame.get("phase","lobby"))

func receive_social_local(event:Dictionary):
	if not Social.valid_event(event,frame.get("realm",false)): return
	if event.channel==Social.ZONE and event.zone!=current_zone(): return
	var entry:=event.duplicate(true)
	entry.received=Time.get_ticks_msec()
	if entry.kind==Social.CHAT:
		chat_records.append(entry)
		if chat_records.size()>Social.HISTORY: chat_records.pop_front()
	elif entry.kind==Social.MEET:
		if not wants_realm or realm_build<Social.MEET_BUILD: return
		if entry.id==local_id(): meeting.choose(true,entry.received)
		else: meeting.offer_home(entry,local_id(),entry.received)
	else:
		if wants_realm: meeting.offer(entry,local_id(),entry.received)
		rally_markers[entry.id]=entry
		if is_instance_valid(rally_art.get(entry.id)): rally_art[entry.id].queue_free()
		rally_art.erase(entry.id)

func send_chat(channel:int,message:String):
	if link_stalled: return
	if not running or not joined or departing or dedicated: return
	if hosting: route_social(1,channel,message,false)
	else: chat_intent.rpc_id(1,channel,message)

func send_rally():
	if link_stalled: return
	if not running or not joined or departing or dedicated: return
	if hosting: route_social(1,Social.ZONE,"",true)
	else: rally_intent.rpc_id(1)

func refresh_chat():
	if not is_instance_valid(chat_panel): return
	var note:=social_notice if Time.get_ticks_msec()<social_notice_until else ""
	if note.is_empty() and not chat_open and not map_open and not link_stalled and meeting.available(Time.get_ticks_msec()):
		var seconds:=ceili((meeting.pending.until-Time.get_ticks_msec())*.001)
		note="F   Meet %s • %ds"%[str(meeting.pending.name).left(12),seconds] if meeting.pending.get("home",false) else "F   Track %s’s rally   •   %d s"%[str(meeting.pending.name).left(16),seconds]
	chat_panel.update_panel(hud.size,chat_records,chat_open,frame.get("realm",false),chat_channel,not journal_open and not armory_open and joined and not departing,note,wants_realm and realm_build>=Social.MEET_BUILD)

func open_chat():
	if link_stalled: return
	if not joined or not is_instance_valid(chat_panel) or departing or journal_open or armory_open or map_open: return
	chat_open=true
	release_drag()
	send_move(Vector2.ZERO)
	chat_panel.field.clear()
	refresh_chat()
	chat_panel.field.grab_focus()

func close_chat():
	chat_open=false
	if is_instance_valid(chat_panel):
		chat_panel.field.release_focus()
		chat_panel.field.clear()
		refresh_chat()

func submit_chat():
	if link_stalled: return
	if not chat_open or not is_instance_valid(chat_panel): return
	var message:String=chat_panel.field.text
	close_chat()
	if message.strip_edges().to_lower()=="/meet" and wants_realm:
		if realm_build>=Social.MEET_BUILD: send_chat(Social.MEET_CHANNEL,"")
		else:
			social_notice="Use H to track the Waystation on this realm"
			social_notice_until=Time.get_ticks_msec()+4000
	elif not message.strip_edges().is_empty(): send_chat(chat_channel,message)

func chat_command_event(event:InputEvent)->bool:
	if not (event is InputEventKey and event.pressed and not event.echo): return false
	if event.physical_keycode in [KEY_ESCAPE,KEY_TAB]: return true
	return event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER] and (not is_instance_valid(chat_panel) or not chat_panel.field.has_focus())

func reset_social():
	meeting.clear()
	meeting.pending={}
	danger={}
	if is_instance_valid(vane): vane.queue_free()
	vane=null
	partner.reset()
	close_chat()
	chat_channel=Social.ZONE
	social=Social.new()
	chat_records.clear()
	social_notice=""
	social_notice_until=0
	social_notice_sent.clear()
	rally_markers.clear()
	rally_art.clear()

func social_zone_changed():
	partner.reset()
	# Cross-zone chat persists during the connection; nearby chat and pings
	# belong only to the previous zone. Do not carry a pending local draft.
	close_chat()
	chat_records=chat_records.filter(func(e):return e.channel==Social.REALM)
	rally_markers.clear()
	for art in rally_art.values():
		if is_instance_valid(art): art.queue_free()
	rally_art.clear()

func update_rallies():
	var now:=Time.get_ticks_msec()
	for id in rally_markers.keys():
		var entry:Dictionary=rally_markers[id]
		if entry.zone!=current_zone() or now-entry.received>=int(Social.PING_LIFETIME*1000):
			rally_markers.erase(id)
			if is_instance_valid(rally_art.get(id)): rally_art[id].queue_free()
			rally_art.erase(id)
			continue
		if not is_instance_valid(g.world): continue
		if not is_instance_valid(rally_art.get(id)):
			var marker:Node3D=g.node(g.world,entry.p)
			if zone_outpost: marker.position.y=realm_height(entry.p)
			marker.name="RallyBeacon"
			g.ring(marker,Vector3(0,.11,0),1.25,Social.RALLY_COLOR)
			g.ring(marker,Vector3(0,.18,0),.83,Social.RALLY_COLOR)
			g.box(marker,Vector3(0,1.60,0),Vector3(.075,3.2,.075),Social.RALLY_COLOR,true)
			g.RegionArt.gem(g,marker,Vector3(0,3.18,0),.24,.62,Social.RALLY_COLOR)
			var label:Label3D=g.floating(marker,Vector3(0,3.82,0),str(entry.name)+" • Rally",Social.RALLY_COLOR)
			label.pixel_size=.0046
			rally_art[id]=marker
		rally_art[id].visible=true

@rpc("authority","call_remote","unreliable_ordered",2)
func receive_frame(packet:Array):
	if running and joined and not hosting:
		var data:=Protocol.decode(packet,false,realm_build>=Protocol.ALTERNATE_POSE_BUILD)
		if not data.is_empty(): receive_local(data)

@rpc("authority","call_remote","unreliable",2)
func receive_hub_page(page:Array):
	if running and joined and not hosting and wants_realm:
		var decoded:=hub_pages.push(page,int(frame.get("tick",-1)),realm_build>=Protocol.ALTERNATE_POSE_BUILD)
		if not decoded.is_empty() and decoded.players.has(local_id()): receive_local(decoded)

func send_recall_result(id:int,code:int):
	if hosting and running and sim.players.has(id): receive_map.rpc_id(id,Sim.Recall.packet(code))

func counter_status()->Dictionary:
	if not joined or departing or link_stalled or realm_build<Sim.Counter.BUILD or counter_view.get("zone",-1)!=current_zone() or counter_view.get("state",0)==0: return {}
	var me:Dictionary=frame.get("players",{}).get(local_id(),{})
	if me.is_empty() or me.hp<=0 or me.travel_lock>0 or frame.get("hub_fault",false) or frame.get("phase","") not in ["wave","wilds","outpost","frontier","reservoir"]: return {}
	var left:float=maxf(0.,float(counter_view.seconds)-float(Time.get_ticks_msec()-counter_received_at)/1000.)
	if left<=0.: return {}
	var foe:Dictionary=frame.get("foes",{}).get(counter_view.foe,{})
	if counter_view.state==Sim.Counter.READY and (foe.is_empty() or foe.hp<=0.): return {}
	return {"state":counter_view.state,"foe":counter_view.foe,"seconds":left,"name":Sim.Target.name_for(foe,frame.phase) if not foe.is_empty() else ""}

func reset_combat_report():
	counter_view.clear()
	combat_notice=""
	combat_notice_until=0
	combat_success_until=0
	last_combat_report={}

func receive_combat_report(packet:PackedInt32Array):
	var report:=Report.read(packet)
	if report.is_empty() or report.zone!=current_zone() or report.sequence<=int(last_combat_report.get("sequence",0)): return
	var me:Dictionary=frame.get("players",{}).get(local_id(),{})
	if me.is_empty() or not is_instance_valid(hud): return
	last_combat_report=report
	var now:=Time.get_ticks_msec()
	if report.result>=Report.COOLDOWN and now<combat_success_until: return
	combat_notice=Report.text_for(report,HUD.ability_name(me.style,5 if report.skill==Sim.Kit.ALTERNATE else report.skill-1))
	if report.skill==Sim.Kit.ALTERNATE and me.style==3 and report.result==Report.NO_TARGET:
		combat_notice="Radiant Pulse • No injured ally nearby"
	combat_notice_until=now+1900
	if report.result==Report.DAMAGE:
		combat_success_until=now+660

func recall_available()->bool:
	return joined and wants_realm and frame.get("phase","")=="outpost" and realm_build>=Sim.Recall.BUILD

func return_to_town():
	if not recall_available() or link_stalled or departing or not frame.players.has(local_id()): return
	var me:Dictionary=frame.players[local_id()]
	map_open=false
	release_drag()
	var now:=Time.get_ticks_msec()
	if recall_wait_until>now: return
	if me.hp<=0:
		gear_notice="Return unavailable while downed"
		gear_notice_age=4.
		return
	if recall_confirm_until<now:
		var target:=Sim.Recall.destination(me.p,frame.get("towns",0))
		gear_notice="U again • Return to "+Sim.Recall.label(target)
		gear_notice_age=4.
		recall_confirm_until=now+4000
		return
	recall_confirm_until=0
	recall_wait_until=now+6000
	gear_notice="Requesting safe return…"
	gear_notice_age=5.
	send_move(Vector2.ZERO)
	send_action(Sim.Recall.ACTION)

@rpc("authority","call_remote","reliable",0)
func receive_map(packet:PackedInt32Array):
	if not running or not wants_realm or hosting: return
	if not joined:
		# Older clients ignore this existing reliable RPC before admission.
		# Do not interpret any other map/feature data or make mutations here.
		if Release.read(packet)>=Sim.Land.Wild.Capital.BUILD:
			join_announced_current=true
			if not join_dispatched: dispatch_join(Sim.Land.Wild.Capital.JOIN_VERSION)
		return
	if not packet.is_empty() and packet[0]==Sim.Choices.FEATURE:
		if realm_build>=Sim.Choices.BUILD:
			var accepted:=Sim.Choices.read(packet,local_id())
			if not accepted.is_empty():
				weapon_view=accepted
				attach_weapon_view(frame)
		return
	if not packet.is_empty() and packet[0]==Sim.Armor.FEATURE:
		if realm_build>=Sim.Armor.BUILD:
			var accepted:=Sim.Armor.read(packet,local_id())
			if not accepted.is_empty():
				armor_view=accepted
				attach_armor_view(frame)
		return
	if not packet.is_empty() and packet[0]==Sim.Loadouts.FEATURE:
		if realm_build>=Sim.Loadouts.BUILD:
			var accepted:=Sim.Loadouts.read(packet,local_id())
			if not accepted.is_empty():
				loadout_view=accepted
				attach_loadout_view(frame)
		return
	if not packet.is_empty() and packet[0]==Sim.ChampionLink.FEATURE:
		if realm_build>=Sim.ChampionLink.BUILD:
			var accepted:=Sim.ChampionLink.read(packet)
			if not accepted.is_empty():
				champion_link_view=accepted
		return
	if not packet.is_empty() and packet[0]==Sim.Resonance.FEATURE:
		if realm_build>=Sim.Resonance.BUILD:
			var accepted:=Sim.Resonance.read(packet,local_id())
			if not accepted.is_empty():
				resonance_view=accepted
				attach_resonance_view(frame)
		return
	if not packet.is_empty() and packet[0]==Sim.Counter.FEATURE:
		if realm_build>=Sim.Counter.BUILD:
			var view:=Sim.Counter.read(packet)
			if not view.is_empty():
				counter_view=view
				counter_received_at=Time.get_ticks_msec()
		return
	if not packet.is_empty() and packet[0]==Report.FEATURE:
		if realm_build>=Report.BUILD: receive_combat_report(packet)
		return
	var safe:=Gear.read_safety(packet)
	if safe>=0:
		relic_safe=safe==1
		return
	var progress:=Sim.Progress.read(packet)
	if not progress.is_empty():
		if not advancement.is_empty() and progress[0]>=advancement[0]:
			var before:int=Sim.Progress.level(advancement[0])
			var after:int=Sim.Progress.level(progress[0])
			if after>before:
				progress_notice="Level %d!  •  K to train"%after
				progress_notice_age=7.0
			elif progress[0]>advancement[0]:
				progress_notice="+%d XP"%(progress[0]-advancement[0])
				progress_notice_age=3.0
		advancement=progress
		return
	if Sim.Recall.read(packet):
		if realm_build<Sim.Recall.BUILD: return
		recall_wait_until=0
		var result:=int(packet[1])
		gear_notice="Returned to "+Sim.Recall.label(result) if result>=0 else "Move away from danger, wait 8s, then try U" if result==Sim.Recall.DANGER else "You are already at the closest hearth" if result==Sim.Recall.ALREADY else "Safe return unavailable"
		gear_notice_age=5.
		return
	var remote_build:=Release.read(packet)
	if remote_build>=0:
		var before:=modern_crossings()
		realm_build=remote_build
		if before!=modern_crossings(): apply_crossing_view()
		if remote_build>=Protocol.EXPANDED_VIEW_BUILD:
			send_action(Protocol.EXPANDED_VIEW_ACTION)
		if remote_build>=Protocol.ALTERNATE_POSE_BUILD:
			send_action(Protocol.ALTERNATE_POSE_ACTION)
		if remote_build>=Sim.Relays.BUILD: send_action(Sim.Relays.CAPABILITY)
		if remote_build>=Sim.Counter.BUILD: send_action(Sim.Counter.CAPABILITY)
		if remote_build>=Sim.Loadouts.BUILD: send_action(Sim.Loadouts.CAPABILITY)
		if remote_build>=Sim.Resonance.BUILD: send_action(Sim.Resonance.CAPABILITY)
		if remote_build>=Sim.ChampionLink.BUILD: send_action(Sim.ChampionLink.CAPABILITY)
		if remote_build>=Sim.Dispatch.BUILD: send_action(Sim.Dispatch.CAPABILITY)
		return
	if Sim.Camps.feature(packet):
		camp_services=true
		if not my_map.is_empty(): my_map["camp_services"]=true
		frame["camp_services"]=true
		return
	if not packet.is_empty() and packet[0]==Sim.Dispatch.FEATURE:
		if realm_build>=Sim.Dispatch.BUILD:
			var accepted:Variant=Sim.Dispatch.read(packet)
			if accepted is Dictionary:
				if accepted.stage in [Sim.Dispatch.CHECKPOINT,Sim.Dispatch.DELIVERY] and dispatch_view.get("stage",0) not in [Sim.Dispatch.CHECKPOINT,Sim.Dispatch.DELIVERY]:
					meeting.clear()
					route_mode="dispatch"
				elif accepted.stage not in [Sim.Dispatch.CHECKPOINT,Sim.Dispatch.DELIVERY] and route_mode=="dispatch":route_mode="auto"
				dispatch_view=accepted
		return
	if not packet.is_empty() and packet[0]==Sim.Relays.FEATURE:
		if realm_build>=Sim.Relays.BUILD:
			var relay_view:Variant=Sim.Relays.read(packet)
			if relay_view is Dictionary:
				near_relays=relay_view
				frame["near_relays"]=near_relays
		return
	var landmark_view:Variant=Landmarks.read(packet)
	if landmark_view is Dictionary:
		near_landmarks=landmark_view
		frame["near_landmarks"]=near_landmarks
		return
	# New authorities publish the legacy resin-only view first for older
	# clients, then the typed view. Never replace a typed view with legacy.
	if not packet.is_empty() and packet[0]==Sim.Loot.FEATURE and realm_build>=Sim.Loot.BUILD: return
	var loot_view:Variant=Sim.Loot.read(packet)
	if loot_view is Dictionary:
		near_loot=loot_view
		frame["near_loot"]=near_loot
		return
	var field_supplies:=Sim.Herbs.read(packet)
	if not field_supplies.is_empty():
		var next:Array=field_supplies.stock
		if not supplies.is_empty():
			var me:Dictionary=frame.get("players",{}).get(local_id(),{})
			if not me.is_empty():
				var picked:=Sim.Loot.nearest(me.p,near_loot)
				if picked>0:
					var kind:int=near_loot[picked].get("kind",Sim.Loot.RESIN)
					if next[kind]>supplies[kind]:
						loot_pick_at=near_loot[picked].p
						loot_pick_until=Time.get_ticks_msec()+2000
				var site:=Landmarks.nearby(me.p,Landmarks.REACH)
				if site>=0 and near_landmarks.has(site) and next[Landmarks.KINDS[site]]>supplies[Landmarks.KINDS[site]]:
					loot_pick_at=Landmarks.POINTS[site]
					loot_pick_until=Time.get_ticks_msec()+2000
			for i in range(3):
				if next[i]>supplies[i]:
					gear_notice="+%d %s"%[next[i]-supplies[i],Sim.Supplies.NAMES[i]]
					gear_notice_age=4.
			if next[2]<supplies[2]:
				gear_notice="Wayfarer tonic used"
				gear_notice_age=3.
		supplies=next
		near_herbs=field_supplies.nodes
		frame["near_herbs"]=near_herbs
		return
	var local_veins:Variant=Sim.Veins.read(packet)
	if local_veins is Dictionary:
		near_veins=local_veins
		frame["near_veins"]=near_veins
		return
	var mask:=Sim.FieldJobs.read(packet)
	if mask>=0:
		field_mask=mask
		frame["field_mask"]=mask
		return
	var decoded:=Protocol.decode_map(packet)
	if decoded.is_empty(): return
	decoded["camp_services"]=camp_services
	var previous:Array=my_map.get("story",[])
	my_map=decoded
	frame.merge(my_map,true)
	if previous.is_empty() or previous==decoded.story: return
	for i in range(7):
		var delta:int=previous[i]^decoded.story[i]
		if not delta: continue
		if delta&Sim.Story.CLAIM:
			gear_notice=Sim.Story.Lore.REGIONS[i].reward+"   •   +2 Aether"
		elif delta&Sim.Story.TALK:
			if not departing and not chat_open: open_story()
			return
		elif delta&7: gear_notice="+1 Memory fragment   •   I   Inventory"
		else: gear_notice="Guardian defeated   •   L   Story"
		if Sim.Story.ready(decoded.story[i],i) and not (delta&Sim.Story.CLAIM):
			gear_notice="Ready   •   Return to "+Sim.Story.Lore.REGIONS[i].npc
		gear_notice_age=5.

func attach_weapon_view(data:Dictionary):
	if realm_build<Sim.Choices.BUILD or weapon_view.is_empty() or not data.has("phase") or Sim.zone_for_phase(data.phase)!=weapon_view.zone: return
	for id in data.get("players",{}):
		var item:int=weapon_view.roster.get(id,-1)
		if item<0: continue
		data.players[id].weapon_choice=[weapon_view.mask if id==local_id() else (1<<(item-1) if item>0 else 0),item]

func attach_armor_view(data:Dictionary):
	if realm_build<Sim.Armor.BUILD or armor_view.is_empty() or not data.has("phase") or Sim.zone_for_phase(data.phase)!=armor_view.zone: return
	for id in data.get("players",{}):
		var item:int=armor_view.roster.get(id,-1)
		if item<0: continue
		data.players[id].armor=[armor_view.mask if id==local_id() else (1<<(item-1) if item>0 else 0),item]

func attach_loadout_view(data:Dictionary):
	if realm_build<Sim.Loadouts.BUILD or loadout_view.is_empty() or not data.has("phase") or Sim.zone_for_phase(data.phase)!=loadout_view.zone: return
	for id in data.get("players",{}):
		if loadout_view.roster.has(id): data.players[id].gear_set=loadout_view.roster[id]

func attach_resonance_view(data:Dictionary):
	if realm_build<Sim.Resonance.BUILD or resonance_view.is_empty() or not data.has("phase") or Sim.zone_for_phase(data.phase)!=resonance_view.zone: return
	for id in data.get("players",{}):
		if resonance_view.roster.has(id): data.players[id].resonance=resonance_view.roster[id]

func receive_local(data:Dictionary):
	if hosting and dedicated and sim.players.has(local_id()):
		relic_safe=sim.zones[sim.zone_of(local_id())].relic_safe(sim.players[local_id()])
	if int(data.get("tick",-1))<=int(frame.get("tick",-1)): return
	hub_pages.discard_through(int(data.tick))
	if not frame.is_empty() and Sim.zone_for_phase(data.phase)!=current_zone():
		if data.phase!="outpost":
			near_relays.clear()
			dispatch_view.clear()
			if route_mode=="dispatch":route_mode="auto"
		if counter_view.get("zone",-1)!=Sim.zone_for_phase(data.phase): counter_view.clear()
		if resonance_view.get("zone",-1)!=Sim.zone_for_phase(data.phase): resonance_view.clear()
		if data.phase!="outpost": champion_link_view.clear()
		social_zone_changed()
	if wants_realm and not hosting:
		var who:=local_id()
		if data.phase=="outpost" and frame.has("phase"):
			if frame.phase=="outpost" and data.players.has(who):
				var owner:Dictionary=data.players[who]
				var before_story:Array=frame.get("story",Sim.Story.EMPTY)
				var after_story:Array=data.get("story",Sim.Story.EMPTY)
				var here:=Sim.Land.Sites.nearby(owner.p)
				if here>=0 and current_route()=="story" and (int(after_story[here])&Sim.Story.TALK) and not (int(before_story[here])&Sim.Story.TALK):
					story_chapter=here
					story_clue=null
				if route_mode=="rescue" and (data.get("ray",0)&7)==7 and (frame.get("ray",0)&7)!=7:
					var center:=Sim.RayEvent.center((data.ray>>3)&3)
					if owner.p.distance_to(center)<=Sim.RayEvent.BANK_RADIUS:
						route_mode="auto" if owner.glass&Sim.Dial.BOOTS else "river"
				elif route_mode=="river" and owner.glass&Sim.Dial.BOOTS: route_mode="auto"
			if route_mode=="ashglass" and frame.phase in Sim.WILD_PHASES:
				route_mode="auto"
			if frame.players.has(who) and data.players.has(who):
				var old:Dictionary=frame.players[who]
				var now:Dictionary=data.players[who]
				if route_mode=="commission" and now.commissions>old.commissions: route_mode="auto"
				elif field_mask>=0 and now.commission_active and not old.commission_active and Sim.Camps.keeper(now.p)>=0:
					meeting.clear()
					route_mode="commission"
		if my_map.is_empty():
			my_map={"chart":World.Survey.blank(),"broad":World.Survey.blank(),"provinces":0,"towns":0}
		data.merge(my_map,true)
		data["camp_services"]=camp_services
		data["field_mask"]=field_mask
		data["near_veins"]=near_veins
		data["near_herbs"]=near_herbs
		data["near_loot"]=near_loot
		data["near_landmarks"]=near_landmarks
		data["near_relays"]=near_relays
	if link_stalled:
		link_stalled=false
		link_restored_until=Time.get_ticks_msec()+2200
	if not frame.is_empty() and frame.phase!=data.phase:
		target_id=0
		combat_notice_until=0
		combat_success_until=0
	attach_armor_view(data)
	attach_weapon_view(data)
	attach_loadout_view(data)
	attach_resonance_view(data)
	frame=data
	if selected_target().is_empty(): target_id=0
	if wants_realm and not hosting:
		partner.sync(data.players,local_id())
		meeting.sync(data.phase=="outpost",data.players.get(local_id(),{}),Time.get_ticks_msec())
	last_snapshot_age=0

func send_move(dir:Vector2):
	if link_stalled: return
	if not joined or departing or dedicated: return
	input_seq+=1
	if hosting: sim.movement(1,input_seq,dir)
	else: move_intent.rpc_id(1,input_seq,dir)

func targeting_available()->bool:
	return joined and (realm_build>=Sim.Target.BUILD or (hosting and not wants_realm))

func selected_target()->Dictionary:
	var own:Dictionary=frame.get("players",{}).get(local_id(),{})
	var e:Dictionary=frame.get("foes",{}).get(target_id,{})
	if not targeting_available() or own.is_empty() or own.hp<=0 or e.is_empty() or e.hp<=0 or own.p.distance_to(e.p)>Sim.Target.SELECT_RANGE: return {}
	return e

func target_line_clear(me:Dictionary,e:Dictionary)->bool:
	if me.is_empty() or e.is_empty(): return false
	# Older hosted authorities predate cover validation. Do not promise a block
	# in client presentation until the authority reports the matching rule set.
	if realm_build<Sim.Target.COVER_BUILD and not (hosting and not wants_realm): return true
	match frame.get("phase",""):
		"frontier": return Sim.Target.clear_line(me.p,e.p,Sim.Frontier.OBSTACLES,Sim.Frontier.TREE_RADIUS)
		"reservoir": return Sim.Target.clear_line(me.p,e.p,Sim.Reservoir.COLUMNS,1.05)
		_: return Sim.Target.clear_line(me.p,e.p,Sim.PILLARS,Sim.PILLAR_RADIUS)

func cycle_target():
	var own:Dictionary=frame.get("players",{}).get(local_id(),{})
	if not targeting_available() or own.is_empty() or own.hp<=0: return
	var ordered:=Sim.Target.ordered(frame.foes,own.p)
	if ordered.is_empty(): target_id=0;return
	var ids:=ordered.map(func(e):return e.id)
	target_id=ids[(ids.find(target_id)+1)%ids.size()]

func click_target(at:Vector2)->int:
	var own:Dictionary=frame.get("players",{}).get(local_id(),{})
	if not targeting_available() or own.is_empty() or own.hp<=0 or not is_instance_valid(g.cam): return 0
	var picked:=0
	var score:=INF
	for e in Sim.Target.ordered(frame.foes,own.p):
		var n:Node3D=foe_art.get(e.id)
		if not is_instance_valid(n): continue
		var foot:=n.global_position+Vector3.UP*.2
		var head:=n.to_global(Vector3.UP*float(e.profile.plate))
		if g.cam.is_position_behind(head) or g.cam.is_position_behind(foot): continue
		var a:Vector2=g.cam.unproject_position(foot)
		var b:Vector2=g.cam.unproject_position(head)
		var closest:=Geometry2D.get_closest_point_to_segment(at,a,b)
		var radius:=clampf(a.distance_to(b)*.34,13.,72.)
		var hit:=at.distance_to(closest)
		if hit<=radius:
			var rating:float=hit/radius+g.cam.global_position.distance_to(foot)*.005
			if rating<score: picked=e.id;score=rating
	target_id=picked
	return picked

func alternate_available()->bool:
	return joined and (realm_build>=Sim.Kit.ALTERNATE_BUILD or (hosting and not wants_realm))

func explicit_rescue_available()->bool:
	return frame.get("realm",false) and realm_build>=Sim.Revive.BUILD

func nearby_rescue()->Dictionary:
	if not explicit_rescue_available() or frame.get("hub_fault",false) or frame.get("phase","") not in Sim.Revive.PHASES: return {}
	if frame.phase=="reservoir" and Reservoir.result(frame.reservoir_state): return {}
	var me:Dictionary=frame.get("players",{}).get(local_id(),{})
	var clear:=func(origin:Vector3,target:Vector3)->bool:
		return target_line_clear({"p":origin},{"p":target})
	return Sim.Revive.nearest(me,frame.get("players",{}),clear)

func send_action(code:int):
	if link_stalled: return
	if not joined or departing or dedicated: return
	if code==Sim.Kit.ALTERNATE and not alternate_available(): return
	if code==5:
		var ally:=nearby_rescue()
		if not ally.is_empty(): code=Sim.Revive.encode(ally.id)
	var cleric_pulse:bool=code==Sim.Kit.ALTERNATE and frame.get("players",{}).get(local_id(),{}).get("style",-1)==3
	if code in [1,2,Sim.Kit.ALTERNATE] and not cleric_pulse and target_id>0 and targeting_available():
		if selected_target().is_empty():
			target_id=0
			combat_notice="Target lost • choose another foe"
			combat_notice_until=Time.get_ticks_msec()+1900
			return
		code=Sim.Target.encode(code,target_id)
		if code==0: return
	action_seq+=1
	if hosting: sim.action(1,action_seq,code)
	else: action_intent.rpc_id(1,action_seq,code)

func physical_move()->Vector2:
	if journal_open or armory_open or chat_open or map_open: return Vector2.ZERO
	var direction:=Vector3(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),0,float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	direction=direction.normalized().rotated(Vector3.UP,yaw)
	return Vector2(direction.x,direction.z)

func _process(dt:float):
	if reconnect_at>0:
		update_rejoin()
		return
	if not running: return
	if dedicated and Store.Checkpoint.failed:
		get_tree().quit(3)
		return
	var delta:=minf(dt,.15)
	connect_age+=dt
	if join_wait_until>0 and Time.get_ticks_msec()>=join_wait_until and not join_dispatched:
		dispatch_join(VERSION)
	last_snapshot_age+=dt
	if departing:
		depart_age+=dt
		if depart_age>4:
			if not test_role.is_empty(): test_fail("Orderly leave timed out")
			else: leave()
		return
	if joined and not departing and not hosting and peer is WebSocketMultiplayerPeer and not link_stalled and last_snapshot_age>=STALL_SECONDS:
		# Stop once if the uplink still works. Never queue combat, crafting
		# or movement against a frozen view. The server clock keeps running.
		send_move(Vector2.ZERO)
		link_stalled=true
		story_choice=-1
	var connect_limit:=45. if peer is WebSocketMultiplayerPeer else 12.
	if not hosting and (not joined and connect_age>connect_limit or joined and last_snapshot_age>SNAPSHOT_TIMEOUT):
		if not test_role.is_empty(): test_fail("Connection or snapshot timeout")
		else: lost_link("Connection timed out.")
		return
	if hosting:
		expire_silent_tls_members(Time.get_ticks_msec())
		for id in disconnect_pending.keys():
			disconnect_pending[id]+=dt
			if disconnect_pending[id]>.35:
				disconnect_pending.erase(id)
				if id in multiplayer.get_peers(): peer.disconnect_peer(id)
		for id in pending.keys():
			pending[id]+=dt
			if pending[id]>8:
				pending.erase(id)
				peer.disconnect_peer(id)
	if joined:
		if not dedicated: send_accum+=delta
		if not dedicated and send_accum>=Sim.TICK:
			send_accum=fmod(send_accum,Sim.TICK)
			if test_role.is_empty(): send_move(physical_move())
			else: bot_input()
		if hosting:
			sim_accum+=delta
			while sim_accum>=Sim.TICK:
				sim_accum-=Sim.TICK
				sim.step()
				var data:Dictionary=sim.snapshot()
				receive_local(data)
				var packets:Dictionary={}
				var paged:Dictionary={}
				var hub_rosters:Dictionary={}
				var zone_loadouts:Dictionary={}
				var zone_resonance:Dictionary={}
				var private_packet:=Protocol.encode(data) if not dedicated else []
				for id in sim.players.keys():
					var receipts:Array=sim.players[id].get("combat_receipts",[])
					sim.players[id].combat_receipts=[]
					if id==1 or id not in multiplayer.get_peers(): continue
					if peer is ENetMultiplayerPeer:
						var endpoint:ENetPacketPeer=peer.get_peer(id)
						if endpoint==null or endpoint.get_state()!=ENetPacketPeer.STATE_CONNECTED: continue
					else:
						var socket:WebSocketPeer=peer.get_peer(id)
						if socket==null or socket.get_ready_state()!=WebSocketPeer.STATE_OPEN: continue
						if socket.get_current_outbound_buffered_amount()>32768: continue
					if not dedicated:
						receive_frame.rpc_id(id,private_packet)
						continue
					var zone:int=sim.zone_of(id)
					if zone==World.HUB:
						var own:=Protocol.encode_map(sim.personal[id],sim.players[id].story)
						if sent_maps.get(id)!=own:
							receive_map.rpc_id(id,own)
							sent_maps[id]=own
						var mask:int=sim.zones[World.HUB].field_mask(sim.players[id])
						if sent_field.get(id,-1)!=mask:
							receive_map.rpc_id(id,Sim.FieldJobs.packet(mask))
							sent_field[id]=mask
						if not sent_veins.has(id) or sim.tick%10<2:
							var packet_:=Sim.Veins.packet(sim.players[id],sim.zones[World.HUB].node_claims(sim.players[id],sim.zones[World.HUB].vein_return),sim.zones[World.HUB].tick)
							if sent_veins.get(id)!=packet_:
								receive_map.rpc_id(id,packet_)
								sent_veins[id]=packet_
					for receipt in receipts:
						receive_map.rpc_id(id,receipt)
					var safety_packet:=Gear.safety_packet(sim.zones[zone].relic_safe(sim.players[id]))
					if sent_relic_safety.get(id)!=safety_packet:
						receive_map.rpc_id(id,safety_packet)
						sent_relic_safety[id]=safety_packet
					if Sim.Choices.enabled():
						var weapon_packet:=Sim.Choices.packet(zone,sim.zones[zone].players,id)
						if sent_weapon.get(id)!=weapon_packet:
							receive_map.rpc_id(id,weapon_packet)
							sent_weapon[id]=weapon_packet
					if Sim.Armor.enabled():
						var armor_packet:=Sim.Armor.packet(zone,sim.zones[zone].players,id)
						if sent_armor.get(id)!=armor_packet:
							receive_map.rpc_id(id,armor_packet)
							sent_armor[id]=armor_packet
					if sim.players[id].get("loadout_view",false):
						if not zone_loadouts.has(zone): zone_loadouts[zone]=Sim.Loadouts.packet(zone,sim.zones[zone].players)
						var sets_packet:PackedInt32Array=zone_loadouts[zone]
						if sent_loadouts.get(id)!=sets_packet:
							receive_map.rpc_id(id,sets_packet)
							sent_loadouts[id]=sets_packet
					if sim.players[id].get("resonance_view",false):
						if not zone_resonance.has(zone): zone_resonance[zone]=Sim.Resonance.packet(zone,sim.zones[zone].players)
						var resonance_packet:PackedInt32Array=zone_resonance[zone]
						if sent_resonance.get(id)!=resonance_packet:
							receive_map.rpc_id(id,resonance_packet)
							sent_resonance[id]=resonance_packet
					if sim.players[id].get("champion_link_view",false):
						var link_packet:=Sim.ChampionLink.packet(sim.players[id],sim.zones[World.HUB].foes,sim.zones[World.HUB].players,sim.zones[World.HUB].tick,zone==World.HUB)
						if sent_champion_link.get(id)!=link_packet:
							receive_map.rpc_id(id,link_packet)
							sent_champion_link[id]=link_packet
					var progress_packet:=Sim.Progress.packet(sim.players[id].advancement)
					if sent_progress.get(id)!=progress_packet:
						receive_map.rpc_id(id,progress_packet)
						sent_progress[id]=progress_packet
					if not sent_herbs.has(id) or sim.tick%10<2:
						var herb_packet:=Sim.Herbs.packet(sim.players[id],sim.zones[World.HUB].node_claims(sim.players[id],sim.zones[World.HUB].herb_return),sim.zones[World.HUB].tick,zone==World.HUB)
						if sent_herbs.get(id)!=herb_packet:
							receive_map.rpc_id(id,herb_packet)
							sent_herbs[id]=herb_packet
					var stash:Dictionary=sim.zones[World.HUB].loot_cache(sim.players[id])
					var loot_packet:=Sim.Loot.typed_packet(sim.players[id].p,stash,sim.zones[World.HUB].tick,zone==World.HUB)
					if sent_loot.get(id)!=loot_packet:
						receive_map.rpc_id(id,Sim.Loot.packet(sim.players[id].p,stash,sim.zones[World.HUB].tick,zone==World.HUB))
						receive_map.rpc_id(id,loot_packet)
						sent_loot[id]=loot_packet
					var landmark_packet:=Landmarks.packet(sim.players[id].p,sim.zones[World.HUB].landmark_return,sim.zones[World.HUB].tick,zone==World.HUB)
					if sent_landmarks.get(id)!=landmark_packet:
						receive_map.rpc_id(id,landmark_packet)
						sent_landmarks[id]=landmark_packet
					if sim.players[id].get("relay_view",false):
						var relay_packet:=Sim.Relays.packet(sim.players[id].p,sim.zones[World.HUB].relay_states,sim.zones[World.HUB].tick,zone==World.HUB,sim.zones[World.HUB].loot_owner(sim.players[id]))
						if sent_relays.get(id)!=relay_packet:
							receive_map.rpc_id(id,relay_packet)
							sent_relays[id]=relay_packet
					if sim.players[id].get("dispatch_view",false):
						var dispatch_packet:=Sim.Dispatch.packet(sim.players[id],sim.zones[World.HUB].tick,zone==World.HUB)
						if sent_dispatch.get(id)!=dispatch_packet:
							receive_map.rpc_id(id,dispatch_packet)
							sent_dispatch[id]=dispatch_packet
					if sim.players[id].get("counter_view",false):
						var counter_packet:PackedInt32Array=sim.zones[zone].counter_packet(sim.players[id])
						if sent_counter.get(id)!=counter_packet:
							receive_map.rpc_id(id,counter_packet)
							sent_counter[id]=counter_packet
					# Each traveler receives a bounded nearby view. Older clients
					# retain their original three-species frames.
					var alternate:bool=sim.players[id].get("alternate_pose_view",false)
					var cache_key:int=zone*2+int(alternate)
					if zone==World.HUB:
						packets.erase(cache_key)
						var view:=data.duplicate(false)
						view.node_cd=sim.zones[World.HUB].node_timers(sim.players[id])
						var expanded:bool=sim.players[id].get("expanded_view",false)
						view.foes=Sim.Story.visible(data.foes,sim.players[id].p,expanded)
						# Only immutable per-tick public roster rows are shared. The
						# recipient-specific node timers and foe selection are not.
						if not hub_rosters.has(alternate): hub_rosters[alternate]=Protocol.roster_rows(data,alternate)
						packets[cache_key]=Protocol.encode_shared(view,hub_rosters[alternate])
						paged[cache_key]=Protocol.hub_pages(packets[cache_key],expanded)
					if not packets.has(cache_key):
						packets[cache_key]=Protocol.encode(sim.snapshot_for(id),alternate)
						paged[cache_key]=[]
					if paged[cache_key].is_empty(): receive_frame.rpc_id(id,packets[cache_key])
					else:
						for page in paged[cache_key]: receive_hub_page.rpc_id(id,page)
	if dedicated:
		if realm_qa_expected>0: realm_server_qa(dt)
		return
	if starting: return
	render(delta)
	for i in range(g.effects.size()-1,-1,-1):
		g.effects[i].t-=delta
		if g.effects[i].t<=0:
			if is_instance_valid(g.effects[i].n): g.effects[i].n.queue_free()
			g.effects.remove_at(i)
	if not test_role.is_empty() and test_probe.is_empty(): network_test_update(dt)

func can_use_armory()->bool:
	var me:Dictionary=frame.get("players",{}).get(local_id(),{})
	return not me.is_empty() and frame.get("realm",false) and frame.get("phase","")=="outpost" and not frame.get("hub_fault",false) and me.travel_lock<=.05 and me.hp>0 and (me.p.distance_to(Sim.WORKSHOP)<=Sim.USE_REACH or (camp_services and Sim.Camps.forge(me.p)>=0))

func can_swap_relics()->bool:
	var me:Dictionary=frame.get("players",{}).get(local_id(),{})
	if me.is_empty() or not frame.get("realm",false) or frame.get("phase","")!="outpost" or frame.get("hub_fault",false) or me.travel_lock>.05 or me.hp<=0: return false
	# Older authorities have no safety packet and keep forge-only UI.
	return relic_safe if realm_build>=Gear.BUILD else can_use_armory()

func can_fit_stride()->bool:
	return can_use_armory() and frame.players[local_id()].p.distance_to(Sim.WORKSHOP)<=Sim.USE_REACH

func open_armory(inventory:=false):
	skill_view=false
	inventory_open=inventory
	map_open=false
	armory_open=true
	journal_open=false
	release_drag()
	send_move(Vector2.ZERO)

func try_train(index:int):
	if not advancement.is_empty() and frame.get("phase","")=="outpost" and Sim.Progress.can_train(advancement,index):
		send_action(Sim.Progress.FIRST_ACTION+index)

func try_brew():
	if can_use_armory() and Sim.Supplies.can_brew(supplies): send_action(Sim.Supplies.BREW)

func try_tonic():
	if supplies.size()!=3 or supplies[2]<=0 or not frame.get("players",{}).has(local_id()): return
	var me:Dictionary=frame.players[local_id()]
	if me.hp>0 and me.hp<me.max_hp and me.heal<=0: send_action(Sim.Supplies.DRINK)

func try_stride():
	if can_fit_stride() and Sim.Dial.ready(frame.players[local_id()].glass): send_action(Sim.Dial.FORGE)

func try_weapon(item:int):
	if realm_build<Sim.Choices.BUILD or not can_swap_relics() or item not in [0,1,2]: return
	var me:Dictionary=frame.players[local_id()]
	if not me.has("weapon_choice") or item==Sim.Choices.current(me): return
	if not Sim.Choices.owns(me.weapon_choice[0],item):
		if not can_use_armory() or not Sim.Choices.can_craft(me,supplies,item): return
	send_action(Sim.Choices.FIRST_ACTION+item)

func try_armor(item:int):
	if realm_build<Sim.Armor.BUILD or not can_swap_relics() or item not in [0,1,2]: return
	var me:Dictionary=frame.players[local_id()]
	if not me.has("armor") or item==Sim.Armor.current(me): return
	if item!=0 and not Sim.Armor.owns(me.armor[0],item):
		if not can_use_armory() or not Sim.Armor.affordable(me,supplies,item): return
	send_action(Sim.Armor.FIRST_ACTION+item)

func try_relic(item:int):
	if not can_swap_relics() or item<0 or item>Gear.HEARTROOT: return
	var me:Dictionary=frame.players[local_id()]
	if item!=Gear.NONE and not Gear.owns(me.relics,item) and not can_use_armory(): return
	if item==Gear.PRISM and not Gear.owns(me.relics,item) and not Gear.prism_ready(me,frame.get("story",[])): return
	if item==me.relic or (item!=0 and not Gear.owns(me.relics,item) and me.aether<Gear.cost(item)): return
	send_action(Gear.action_code(item))

func can_decide()->bool:
	if frame.get("phase","")!="outpost" or not frame.players.has(local_id()): return false
	var me:Dictionary=frame.players[local_id()]
	return me.hp>0 and not Sim.Story.use(frame.get("story",Sim.Story.EMPTY),me.p,Sim.Story.CHOICE).is_empty()

func journey_cards()->Array:
	if not joined or link_stalled or departing:return []
	return Journey.cards(frame,frame.get("players",{}).get(local_id(),{}),supplies,advancement,realm_build)

func select_journey(index:int):
	if not journal_open or story_page or not journey_page:return
	var cards:=journey_cards()
	if index<0 or index>=cards.size():return
	var action:String=cards[index].action
	match action:
		"skills":
			open_armory(false)
			skill_view=true
		"bag":open_armory(true)
		"map":
			journal_open=false
			map_open=true
			regional_map=false
			continent_map=false
			release_drag()
		_:
			# Preserve explicit story clue if already selected. A suggestion
			# never changes another player's quest or sends a gameplay action.
			if action=="story" and current_route()!="story":
				story_chapter=-1
				story_clue=null
			meeting.clear()
			route_mode=action
			journal_open=false
			release_drag()

func open_story():
	map_open=false
	armory_open=false
	journal_open=true
	story_page=true
	journey_page=false
	story_choice=-1
	release_drag()
	send_move(Vector2.ZERO)

func input_event(event:InputEvent):
	if starting:
		if event is InputEventKey and event.pressed and event.physical_keycode==KEY_ESCAPE: request_exit()
		return
	if not running or dedicated: return
	if chat_open:
		if chat_command_event(event):
			match event.physical_keycode:
				KEY_ESCAPE: close_chat()
				KEY_ENTER,KEY_KP_ENTER: submit_chat()
				KEY_TAB:
					if frame.get("realm",false):
						chat_channel=Social.REALM if chat_channel==Social.ZONE else Social.ZONE
						refresh_chat()
						chat_panel.field.grab_focus()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_F8:
			save_field_report()
			return
		if joined and frame.get("realm",false):
			if event.physical_keycode==KEY_T and not armory_open and not (journal_open and story_page and can_decide()):
				meeting.clear()
				route_mode="story"
				story_chapter=-1
				story_clue=null
				map_open=false
				journal_open=false
				release_drag()
				return
			if event.physical_keycode==KEY_M:
				map_open=not map_open
				regional_map=frame.phase=="outpost" and frame.players.has(local_id()) and Sim.Land.Wild.edge(frame.players[local_id()].p)>0
				continent_map=false
				if frame.players.has(local_id()): regional_center=Regional.centre(frame.players[local_id()].p)
				journal_open=false
				armory_open=false
				release_drag()
				if map_open: send_move(Vector2.ZERO)
				return
			if event.physical_keycode==KEY_K:
				if armory_open and skill_view: armory_open=false
				else:
					open_armory(false)
					skill_view=true
				return
			if event.physical_keycode in [KEY_I,KEY_B]:
				if armory_open and not skill_view: armory_open=false
				else: open_armory(true)
				return
			if event.physical_keycode==KEY_L:
				if journal_open and story_page: journal_open=false
				else: open_story()
				return
			if event.physical_keycode==KEY_J:
				journal_open=not journal_open or story_page
				story_page=false
				if journal_open:
					var own:Dictionary=frame.players.get(local_id(),{})
					memory_page=own.get("glass",0)>0 and frame.phase=="outpost" and Sim.Land.Wild.edge(own.p)>0
					journey_page=not memory_page
				map_open=false
				armory_open=false
				release_drag()
				if journal_open: send_move(Vector2.ZERO)
				return
		if event.physical_keycode==KEY_U and not armory_open and not journal_open:
			return_to_town()
			return
		if map_open:
			if event.physical_keycode==KEY_TAB and frame.phase=="outpost":
				if regional_map:
					regional_map=false
					continent_map=false
				elif continent_map:
					continent_map=false
					regional_map=true
				else: continent_map=true
				if regional_map and frame.players.has(local_id()): regional_center=Regional.centre(frame.players[local_id()].p)
			if event.physical_keycode==KEY_ESCAPE: map_open=false
			if event.physical_keycode==KEY_H and meeting.target.get("scout",false): meeting.clear()
			return
		if armory_open:
			if skill_view:
				if event.physical_keycode==KEY_ESCAPE: armory_open=false
				if event.physical_keycode in [KEY_1,KEY_2,KEY_3]: try_train(event.physical_keycode-KEY_1)
				return
			if event.physical_keycode==KEY_TAB:
				inventory_open=not inventory_open
				return
			if inventory_open and event.physical_keycode!=KEY_ESCAPE: return
			match event.physical_keycode:
				KEY_ESCAPE: armory_open=false
				KEY_1: try_relic(Gear.BULWARK)
				KEY_2: try_relic(Gear.PRISM)
				KEY_3: try_relic(Gear.HEARTROOT)
				KEY_4: try_stride()
				KEY_0: try_relic(Gear.NONE)
			return
		if journal_open:
			if event.physical_keycode==KEY_ESCAPE: journal_open=false
			if story_page and can_decide():
				if event.physical_keycode in [KEY_1,KEY_2,KEY_3]:
					story_choice=event.physical_keycode-KEY_1
				elif event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER] and story_choice>=0:
					send_action(Sim.Story.CHOICE+story_choice)
					story_choice=-1
			elif not story_page:
				if event.physical_keycode==KEY_TAB:
					if journey_page:
						journey_page=false
						memory_page=false
					elif memory_page:
						memory_page=false
						journey_page=true
					else:memory_page=true
				elif journey_page and event.physical_keycode in [KEY_1,KEY_2,KEY_3,KEY_4]:
					select_journey(event.physical_keycode-KEY_1)
			return
		if event.physical_keycode==KEY_R and joined and not link_stalled and frame.get("realm",false) and frame.phase=="outpost" and frame.players.has(local_id()):
			var own:Dictionary=frame.players[local_id()]
			if own.hp>0 and Wayfinder.River.nearby(own.p) and route_mode not in ["rescue","river"]:
				meeting.clear()
				route_mode="river" if (frame.get("ray",0)&7)==7 and not (own.glass&Sim.Dial.BOOTS) else "rescue"
				g.tone(740,.2)
			return
		if event.physical_keycode==KEY_E and can_use_armory() and Sim.Loot.nearest(frame.players[local_id()].p,near_loot)==0:
			var me:Dictionary=frame.players[local_id()]
			if (camp_services and Sim.Camps.forge(me.p)>=0 and (field_mask<0 or not Sim.FieldJobs.craftable(me))) or (route_mode=="river" and Sim.Dial.ready(me.glass) and can_fit_stride()) or not (me.commission_active and me.ore==3 and me.seal==0):
				open_armory()
				return
	if map_open:
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and is_instance_valid(hud):
			if regional_map and frame.phase=="outpost" and frame.players.has(local_id()) and joined and not link_stalled and not departing and frame.players[local_id()].hp>0:
				var point:Variant=Regional.pin(frame,hud.chart_rect(true),regional_center,event.position)
				if point is Vector3:
					meeting.scout(point)
					map_open=false
					g.tone(622,.14)
					return
			var picked:int=hud.wayfinder_hit(event.position)
			if picked>=0:
				if picked==Wayfinder.KEYS.size(): map_open=false
				else:
					meeting.clear()
					route_mode=Wayfinder.KEYS[picked]
					if route_mode=="story":
						story_chapter=-1
						story_clue=null
					map_open=false
		return
	if armory_open:
		if inventory_open and event is InputEventMouseMotion and is_instance_valid(hud):
			hud.bag.rotate_model(hud.size,event)
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and is_instance_valid(hud):
			if skill_view:
				var rank_index:int=hud.skill_hit(event.position)
				if rank_index>=0: try_train(rank_index)
				return
			if inventory_open:
				if frame.players.has(local_id()): hud.bag.click(hud,event.position,frame.players[local_id()])
				return
			var item:int=hud.armory_hit(event.position)
			if item==4: try_stride()
			elif item>=0: try_relic(item)
		return
	if journal_open:
		if journey_page and not story_page and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and is_instance_valid(hud):
			var boxes:=Journey.layout(hud.size)
			for i in range(boxes.buttons.size()):
				if boxes.buttons[i].has_point(event.position):
					select_journey(i)
					break
		return
	if event is InputEventMouseButton and not event.pressed and event.button_index==drag: release_drag()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE: request_exit()
			KEY_ENTER,KEY_KP_ENTER: open_chat()
			KEY_G,KEY_V:
				if link_stalled or not joined or departing or not frame.get("realm",false): return
				var roster:Dictionary=frame.players
				var who:=local_id()
				if not roster.has(who): return
				if event.physical_keycode==KEY_G: partner.cycle(roster,who)
				elif roster.has(partner.peer) and drag==0:
					yaw=partner.facing(roster[who].p,roster[partner.peer].p,yaw)
			KEY_H,KEY_F:
				if link_stalled or not joined or departing or not frame.get("realm",false): return
				if event.physical_keycode==KEY_H and not meeting.target.is_empty():
					meeting.clear()
				elif meeting.choose(event.physical_keycode==KEY_H,Time.get_ticks_msec()):
					g.tone(622,.14)
			KEY_TAB: cycle_target()
			KEY_X: target_id=0
			KEY_P: send_rally()
			KEY_1,KEY_SPACE: send_action(1)
			KEY_2: send_action(2)
			KEY_3: send_action(3)
			KEY_5: try_tonic()
			KEY_6: send_action(Sim.Kit.ALTERNATE)
			KEY_SHIFT: send_action(4)
			KEY_E: send_action(5)
	elif event is InputEventMouseMotion and drag!=0:
		var turn:Vector2=g.camera_delta(event.screen_relative)
		yaw=wrapf(yaw+turn.x,-PI,PI)
		pitch=clampf(pitch+turn.y,1.35 if zone_outpost else 3.,11.0)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE] and drag==0:
			drag=event.button_index
			cursor=event.position
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP: distance=clampf(distance-1,5,15)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: distance=clampf(distance+1,5,15)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if drag==0 and is_instance_valid(hud) and frame.get("realm",false) and hud.select_partner(event.position): return
			var slot:int=hud.hot_slot(event.position) if is_instance_valid(hud) else 0
			if slot==Sim.Supplies.DRINK: try_tonic()
			elif slot>0: send_action(slot)
			elif drag==0 and targeting_available():
				var picked:=click_target(event.position)
				# A single click is selection only. A deliberate double click asks
				# for the basic attack through the normal authoritative action path.
				if event.double_click and picked>0: send_action(1)
			elif not targeting_available(): send_action(1)

func release_drag(restore:=true):
	if drag==0: return
	drag=0
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	if restore and DisplayServer.get_name()!="headless": get_viewport().warp_mouse(cursor)

# Derive ready count from existing acknowledged roster flags. No timer is
# inferred from network latency; the server owns the 8-second window.
func trial_gate_prompt(me:Dictionary)->String:
	if frame.world_counts[2]>0: return "Convergence trial is already in progress"
	if realm_build<3073:
		var cohort:Array=frame.players.values().filter(func(p):return p.p.distance_to(Sim.TRIAL_GATE)<=Sim.GATE_REACH)
		if cohort.size()>Sim.MAX_PLAYERS: return "Convergence groups hold up to four • step out of ring"
		return "E   Cancel ready • waiting for gate cohort" if me.trial_opted else "E   Ready • all heroes in ring must ready"
	var ready:int=frame.players.values().filter(func(p):return p.trial_opted).size()
	if me.trial_opted: return "E   Cancel ready • departing shortly (%d/4)"%ready
	if ready>=Sim.MAX_PLAYERS: return "Departure full (4/4) • next run"
	return "E   Join departure (%d/4)"%ready if ready>0 else "E   Ready • 8s for friends to join"

func prompt()->String:
	var phase:String=frame.get("phase","connecting")
	if departing: return "Leaving session…"
	var me:Dictionary=frame.get("players",{}).get(local_id(),{})
	if frame.get("hub_fault",false): return "Realm storage paused • contact operator"
	if me.get("travel_lock",0.0)>.05: return "Arriving…"
	var rescue_ally:=nearby_rescue()
	if not rescue_ally.is_empty(): return "E   Revive "+rescue_ally.name
	if phase=="outpost":
		if me.is_empty(): return ""
		if frame.hub_fault: return "Realm storage paused • contact operator"
		if me.hp<=0: return "E   Recover at Waystation  •  or wait for a revive"
		if champion_link_view.get("stage",0)==Sim.ChampionLink.EARNED and realm_build>=Sim.ChampionLink.BUILD: return Sim.ChampionLink.hint(champion_link_view)
		var hint:=Sim.Story.prompt(frame.get("story",Sim.Story.EMPTY),me.p)
		if not hint.is_empty(): return hint
		if Sim.Land.Sites.hearth(me.p): return "E   Rest at the hearth" if me.hp<me.max_hp else "Hearth   •   Fully rested"
		var loot_hint:=Sim.Loot.hint(me.p,near_loot,supplies)
		if not loot_hint.is_empty(): return loot_hint
		var landmark_hint:=Landmarks.hint(me.p,near_landmarks,supplies)
		if not landmark_hint.is_empty(): return landmark_hint
		var relay_hint:=Sim.Relays.hint(me.p,near_relays,supplies)
		if not relay_hint.is_empty() and Sim.Relays.interaction(me.p).x>=0: return relay_hint
		var dispatch_hint:=Sim.Dispatch.hint(me.p,dispatch_view)
		if dispatch_hint=="E   Deliver stamped dispatch" and me.aether>=Gear.MAX_AETHER: dispatch_hint="Aether pouch full • spend some before delivery"
		if not dispatch_hint.is_empty(): return dispatch_hint
		if field_mask>=0:
			var job_hint:=Sim.FieldJobs.hint(me,field_mask)
			if not job_hint.is_empty(): return job_hint
			var vein_hint:=Sim.Veins.hint(me,near_veins)
			if not vein_hint.is_empty(): return vein_hint
		var herb_hint:=Sim.Herbs.hint(me.p,near_herbs,supplies)
		if not herb_hint.is_empty(): return herb_hint
		if camp_services:
			if Sim.Camps.rest(me.p)>=0: return "E   Rest at trail hearth" if me.hp<me.max_hp else "Trail hearth   •   Fully rested"
			if Sim.Camps.forge(me.p)>=0: return "E   Field forge   •   Craft or swap relics"
		var dial_hint:=Sim.Dial.hint(me)
		if not dial_hint.is_empty(): return dial_hint
		var rescue:=Sim.RayEvent.hint(frame.get("ray",0),me.p)
		if not rescue.is_empty(): return rescue
		var water:=Sim.Land.Wild.River.hint(me.p,modern_crossings())
		if not water.is_empty(): return water
		if not relay_hint.is_empty(): return relay_hint
		var threat:float=me.p.distance_to(Sim.HUNTS[2])
		if threat<24 and frame.foes.values().any(func(e):return e.profile.id=="mitpal"):
			return "Cinder Crown  •  Elite territory" if threat<12 else "A roar carries from the red spires"
		for site in Sim.HUNTS:
			if me.p.distance_to(site)>12: continue
			if not frame.foes.values().any(func(e):return e.p.distance_to(site)<14):
				return "Hunt clear  •  %d Aether  •  M to choose another route"%me.aether
			if realm_build>=Sim.HUNT_SUPPORT_BUILD and me.style==3: return "Hunt together • Heal wounded attackers to earn personal salvage"
			return "Defeat the guardian  •  Aether and personal salvage" if realm_build>=3022 or (realm_build>=3020 and site==Sim.HUNTS[0]) else "Defeat the guardian  •  1 Aether"
		for z in range(1,5):
			if me.p.distance_to(Sim.PASSES[z])<=6.0:
				if not Sim.discovered(me,z): return "Charting "+Sim.PASS_NAMES[z]
				if me.p.distance_to(Sim.PASSES[z])>4.5: return "Shortcut unlocked  •  Approach "+Sim.PASS_NAMES[z]
				if frame.world_counts[z]>=4: return Sim.PASS_NAMES[z]+" is full (4/4)"
				if z==1: return "Optional Ashglass run  •  Walk north or press E"
				if z==2: return trial_gate_prompt(me) if realm_build>=3073 else "Trial underway" if frame.world_counts[z]>0 else "E   Cancel ready" if me.trial_opted else "E   Ready for Convergence"
				if (z==1 and not frame.field_open) or (z==4 and not Reservoir.admitted(frame.reservoir_state)): return "Crossing closed during encounter"
				return "E   Enter "+Sim.PASS_NAMES[z]+"  •  Shortcut unlocked"
			if me.p.distance_to(Sim.PORTALS[z])<=4.5 and not Sim.discovered(me,z):
				return "Shortcut locked  •  Explore "+Sim.DIRECTIONS[z]+" to find "+Sim.PASS_NAMES[z]
		var context:=Sim.hub_context(me.p)
		match context.get("kind",""):
			"reservoir_gate": return "Tideglass is full (4/4) • wait for a hero to leave" if frame.world_counts[4]>=Sim.MAX_PLAYERS else "E   Travel to Tideglass Reservoir" if Reservoir.admitted(frame.reservoir_state) else "Tideglass floodgate sealed • encounter underway"
			"frontier_gate": return "Heartwood is full (4/4) • wait for a hero to leave" if frame.world_counts[3]>=Sim.MAX_PLAYERS else "E   Travel to Heartwood Frontier"
			"atlas":
				if me.atlas==0: return "E   Accept Echo Atlas"
				if me.atlas==Atlas.READY: return "E   Deliver atlas • earn Wayfinder Compass"
				if me.atlas==Atlas.COMPLETE: return "Vey • The five peoples thank you"
				return "Vey • Follow Maelin in Ashglass"
			"steward":
				if not me.commission_active: return "E   Lumen Commission  •  Optional, repeatable"
				if me.seal==1: return "E   Deliver seal • upgrade Ward"
				return "Ilyra waits for the forged seal"
			"workshop":
				if route_mode=="river" and Sim.Dial.ready(me.glass): return "E   Open forge   •   4   Fit Riverstride"
				if me.commission_active and me.ore==3: return "E   Forge conduit seal (3 Lumenstone)"
				return "E   Forge Riverstride with Renn" if Sim.Dial.ready(me.glass) else "E   Open relic forge  •  I Inventory"
			"ore":
				if not Sim.FieldJobs.harvestable(me): return ""
				if frame.node_cd[context.index]>.01: return "Reforming • "+str(ceili(frame.node_cd[context.index]))+"s"
				return "E   Gather Lumenstone  •  Your share" if realm_build>=3072 else "E   Gather Lumenstone  •  Optional commission"
			"wild_gate":
				return "Ashglass is full (4/4) • wait for a hero to leave" if frame.world_counts[1]>=Sim.MAX_PLAYERS else "E   Ashglass Verge  •  Optional expedition" if frame.field_open else "Ashglass is resolving its current expedition"
			"gate":
				return trial_gate_prompt(me)
		# The host resolves quest interactions before revives in the overworld.
		if not explicit_rescue_available() and me.p.length()>=23:
			for ally in frame.players.values():
				if ally.id!=me.id and ally.hp<=0 and me.p.distance_to(ally.p)<=3.0:
					return "E   Revive "+ally.name
		for e in frame.foes.values():
			var champion:=Sim.Champions.index(e)
			if champion>=0:
				var link:=Sim.ChampionLink.hint(champion_link_view) if champion_link_view.get("champion",-1)==champion else ""
				return Sim.Champions.NAMES[champion]+(" • Enraged" if Sim.Champions.enraged(e) else "")+" • "+(link if not link.is_empty() else "Champion • Dodge the warning • 2 Aether")
			var nearby_name:=Sim.WildEncounters.foe_name(e)
			if not nearby_name.is_empty() and me.p.distance_to(e.p)<24.:
				return nearby_name+("  •  Roaming threat • Fight or detour" if Sim.WildEncounters.roaming(e) else "  •  Optional hunt") + ("  •  Elite" if e.max_hp>=320. else "")
		var landmark:=Landmarks.nearby(me.p,22.)
		if landmark>=0: return Landmarks.NOTES[landmark]
		return ""
	if frame.get("realm",false) and phase in Sim.RESULT_PHASES:
		if frame.get("award_state",0)==2: return "Clear not saved • contact operator"
		if phase=="wilds_victory" and me.get("hp",0)>0 and Atlas.field_index(me.p)>=0 and Atlas.can_chart(me.atlas,Atlas.field_index(me.p)): return "E   Chart remaining echo"
		return "E   Return now • automatically in "+str(ceili(frame.countdown))+"s"
	if phase in ["lobby","victory","defeat"]:
		if me.is_empty(): return ""
		if frame.get("award_state",0)==2: return "Clear not saved • contact realm operator"
		if local_id()==int(frame.get("leader_id",0)):
			var ready:bool=frame.players.values().all(func(p): return p.ready)
			return ("E   Begin trial" if phase=="lobby" else "E   Start another trial") if ready else "Waiting for party readiness"
		return "E   Cancel ready • wait for leader" if me.ready else "E   Ready up"

	if me.is_empty(): return ""
	if phase=="reservoir":
		if Reservoir.result(frame.reservoir_state): return "Reward storage paused" if frame.award_state==2 else "E   Return now • automatically in %ds"%ceili(frame.countdown)
		if me.hp<=0: return "Downed • E regroup at camp or await revive"
		for p in frame.players.values():
			if not explicit_rescue_available() and p.hp<=0 and p.id!=me.id and p.p.distance_to(me.p)<=3.0: return "E   Revive "+p.name
		if me.p.distance_to(Reservoir.CAMP)<=Reservoir.CAMP_REACH: return "E   Return to waystation"
		if frame.reservoir_state==Reservoir.READY and me.p.distance_to(Reservoir.ENGINEER)<=Reservoir.USE_REACH: return "E   Help Engineer Sola restore the pumps"
		var valve:=Reservoir.valve_index(me.p)
		if frame.reservoir_state==Reservoir.PUMPS and valve>=0:
			if frame.guard_mask!=3: return "Defeat both pump guardians"
			if (int(frame.valve_mask)&(1<<valve))!=0: return "Valve latched • activate the other before pressure drops"
			return "E   Activate valve %d"%(valve+1)
		if Reservoir.safe(me.p): return "Safe camp • health recovering"
		return ""
	if phase=="frontier":
		if me.hp<=0: return "Downed • E regroup at camp or await revive"
		for p in frame.players.values():
			if not explicit_rescue_available() and p.hp<=0 and p.id!=me.id and p.p.distance_to(me.p)<3.0: return "E   Revive "+p.name
		if me.p.distance_to(Frontier.CAMP)<=Frontier.CAMP_REACH: return "E   Return to waystation"
		if me.p.distance_to(Frontier.WARDEN)<=Frontier.USE_REACH:
			return "E   Help Warden Elowen awaken the ward" if frame.frontier_state==Frontier.READY else "Defend the grove" if Frontier.active(frame.frontier_state) else "The ward is reforming"
		if Frontier.safe(me.p): return "Safe camp • health recovering"
		return ""
	if me.hp<=0: return "Downed • E return or await ally revive" if phase=="wilds" else "Downed • a nearby ally can revive you"
	for p in frame.players.values():
		if not explicit_rescue_available() and p.hp<=0 and p.id!=me.id and p.p.distance_to(me.p)<3.0: return "E   Revive "+p.name
	if phase=="wilds":
		if me.p.distance_to(Atlas.SCOUT)<=Atlas.REACH:
			if me.atlas==1: return "E   Receive Maelin’s survey instrument"
			if me.atlas==0: return "Maelin • Visit Vey in the waystation"
			return "Maelin • Follow your personal echo markers"
		var echo:=Atlas.field_index(me.p)
		if echo>=0:
			if Atlas.can_chart(me.atlas,echo): return "E   Chart "+Atlas.NAMES[echo]
			if me.atlas>=2 and (Atlas.mask(me.atlas)&(1<<echo))!=0: return "Echo recorded in your atlas"
			return "Find Vey (A) in the waystation" if me.atlas==0 else "Maelin can provide a survey instrument"
		if me.p.distance_to(Sim.WILD_CAMP)<=Sim.WILD_RETREAT_REACH:
			return "Walk south to the coast  •  E to return to town"
		var site:=Sim.wild_context(me.p)
		if site>=0:
			if (int(frame.wild_attuned)&(1<<site))!=0: return "Signal restored"
			if (int(frame.wild_defeated)&(1<<site))!=0: return "E   Restore "+Sim.WILD_NAMES[site]
			return "Defeat this signal's guardian"
		return ""
	if phase in Sim.RELAY_PHASES:
		for i in range(int(frame.link_required)):
			if me.p.distance_to(Sim.RELAYS[i])<=Sim.RELAY_RADIUS: return "Relay "+str(i+1)+" held • stay in the ring"
		return "Step onto an open numbered relay"
	return ""

func orbit_limit(pos:Vector3,bounds:Vector2)->Vector3:
	if zone_outpost:
		var point:=camera_inside(pos-Sim.Land.Wild.CENTER,Sim.Land.Wild.EXTENT)+Sim.Land.Wild.CENTER
		point.y=maxf(point.y,realm_height(point)+1.3)
		return point
	if zone_wilds and pos.z>12:
		# The southern camp opens onto the same coast. Keep the full camera
		# arm here instead of pinning it to the simulation boundary.
		pos.x=clampf(pos.x,-15,15)
		return pos
	return camera_inside(pos,bounds)

# Only play after an accepted ore increase. The moving crystal is local to
# the collector and follows the avatar even if they immediately start walking.
func gather_crystal(own:Dictionary):
	var hero:Node3D=player_art.get(local_id())
	if not is_instance_valid(hero) or frame.phase!="outpost": return
	var point:Vector3=Wayfinder.nearest(own.p,Sim.LUMEN_NODES)
	if field_mask>=0:
		var vein:=Sim.FieldJobs.at(own.p)
		if vein>=0: point=Sim.FieldJobs.point(vein)
		else:
			var c:Variant=Sim.Veins.at(own.p)
			if c!=null: point=Sim.Veins.point(c)
	if own.p.distance_to(point)>Sim.USE_REACH+2: return
	point.y=realm_height(point)
	var gem:Node3D=g.RegionArt.gem(g,hero,hero.to_local(point+Vector3.UP*.96),.2,.58,Color("#72ffed"))
	var fly:=gem.create_tween()
	fly.tween_property(gem,"position",Vector3(0,2.03,.4),.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fly.tween_property(gem,"position",Vector3(0,1,.2),.22)
	fly.parallel().tween_property(gem,"scale",Vector3.ONE*.02,.22)
	fly.tween_callback(gem.queue_free)

func render(dt:float):
	if recall_wait_until>0 and Time.get_ticks_msec()>=recall_wait_until:
		recall_wait_until=0
		gear_notice="Return not confirmed • try U again"
		gear_notice_age=4.
	atlas_notice_age=maxf(0,atlas_notice_age-dt)
	gear_notice_age=maxf(0,gear_notice_age-dt)
	progress_notice_age=maxf(0,progress_notice_age-dt)
	var own:Dictionary=frame.get("players",{}).get(local_id(),{})
	if frame.get("realm",false) and not own.is_empty():
		var stage:int=own.atlas
		if atlas_stage_seen>=0 and stage>atlas_stage_seen:
			atlas_notice="Vey: chart the Order’s fractured light" if stage==1 else "Maelin: survey instrument received" if stage==2 else "Atlas complete • return to Vey" if stage==Atlas.READY else "Wayfinder Compass earned • +8% speed" if stage==Atlas.COMPLETE else "Echo recorded • %d / 3"%Atlas.count(stage)
			atlas_notice_age=3.8
		atlas_stage_seen=stage
		if armory_open and inventory_open and is_instance_valid(hud): hud.bag.prepare(hud,own)
		if ore_seen>=0 and own.ore>ore_seen:
			gather_crystal(own)
			gear_notice="+%d Lumenstone   •   I   Inventory"%(own.ore-ore_seen)
			gear_notice_age=4.
		if seal_seen>=0 and own.seal>seal_seen:
			gear_notice="+1 Conduit Seal   •   Deliver to a keeper" if field_mask>=0 else "+1 Conduit Seal   •   Return to Ilyra"
			gear_notice_age=4.
		ore_seen=own.ore
		seal_seen=own.seal
		if aether_seen>=0:
			if relic_seen!=int(own.relic) or relic_mask_seen!=int(own.relics):
				gear_notice="Relic stowed" if own.relic==0 else str(Gear.ITEMS[own.relic].name)+" equipped"
				gear_notice_age=3.2
			elif own.aether>aether_seen and gear_notice_age<4.:
				gear_notice="+%d Aether shards • I Inventory"%(own.aether-aether_seen)
				gear_notice_age=3.2
		if glass_seen>=0 and glass_seen!=int(own.glass):
			if own.glass&Sim.Dial.BOOTS:
				gear_notice="Riverstride fitted  •  +35% wilderness speed"
				g.tone(880,.27)
			elif own.glass&Sim.Dial.MEMORY and not (glass_seen&Sim.Dial.MEMORY):
				gear_notice="You remember this river  •  J to read"
				g.tone(528,.32)
			else:
				gear_notice="Sunweave ready  •  Take it to Renn’s forge" if Sim.Dial.ready(own.glass) else "Sunweave  %d / 2  •  J for your notes"%Sim.Dial.count(own.glass)
				g.tone(720,.17)
			gear_notice_age=4.5
		glass_seen=own.glass
		aether_seen=own.aether
		relic_seen=own.relic
		relic_mask_seen=own.relics
	if not frame.is_empty():
		var desired:bool=frame.phase=="outpost"
		var desired_wild:bool=frame.phase in Sim.WILD_PHASES
		var desired_frontier:bool=frame.phase=="frontier"
		var desired_reservoir:bool=frame.phase=="reservoir"
		if desired!=zone_outpost or desired_wild!=zone_wilds or desired_frontier!=zone_frontier or desired_reservoir!=zone_reservoir: switch_zone(desired,desired_wild,desired_frontier,desired_reservoir)
		if desired:
			Outpost.update(g,outpost_art,frame,local_id(),realm_height)
			Landmarks.animate(outpost_art.get("landmarks",[]),g.clock)
			Sim.Relays.update(outpost_art.get("relays",[]),near_relays)
			Sim.Dispatch.update(outpost_art.get("dispatches",[]),dispatch_view)
			for ring in outpost_art.get("champions",[]): ring.visible=realm_build>=Sim.Champions.BUILD
			for camp in outpost_art.get("camps",[]): camp.visible=camp_services
			if not own.is_empty() and frame.get("realm",false):
				var tracking:=current_route() in ["rescue","river"]
				Wayfinder.River.update(g,outpost_art,own,route() if tracking else {},tracking,realm_height,dt)
		if desired_wild: Wilds.update(g,wild_art,frame,local_id())
		if desired_frontier: FrontierArt.update(g,frontier_art,frame)
		if desired_reservoir: ReservoirArt.update(g,reservoir_art,frame)
	var roster:Dictionary=frame.get("players",{})
	var enemies:Dictionary=frame.get("foes",{})
	var mask:int=frame.get("link_mask",0)
	var required:int=frame.get("link_required",0)
	for i in range(relay_art.size()):
		var pad:Dictionary=relay_art[i]
		var lit:bool=(mask&(1<<i))!=0
		pad.waiting.visible=i<required and not lit
		pad.linked.visible=i<required and lit
		pad.plate.visible=i<required
		pad.plate.text="RELAY "+str(i+1)+(" • LINKED" if lit else " • OPEN")
		pad.plate.modulate=Color("#71f8d4") if lit else Color("#ffc575")
	for id in player_art.keys():
		if not roster.has(id): player_art[id].queue_free();player_art.erase(id)
	for id in roster:
		var p:Dictionary=roster[id]
		if not player_art.has(id):
			var style:String=Sim.STYLES[p.style]
			var n:Node3D=g.FactionArt.create(g,p.p,p.people,style,0)
			if id==local_id(): Feedback.mark_local(n)
			g.ring(n,Vector3(0,.10,0),.72,Color("#7df5ff") if id==local_id() else Color("#8cdda7"))
			var plate:Label3D=g.floating(n,Vector3(0,3.15,0),p.name,Color("#f1d490") if id==local_id() else Color("#a5efb2"))
			plate.name="TrialName"
			Vista.readable_label(plate)
			plate.visible=id!=local_id()
			plate.visibility_range_end=26
			n.set_meta("action_id",p.action_id)
			n.set_meta("ore",p.ore)
			n.set_meta("pose_kind","interact")
			n.set_meta("pose_duration",.50)
			n.set_meta("until",0.0)
			player_art[id]=n
		var n:Node3D=player_art[id]
		if id==local_id(): Feedback.sample(g,n,Vector2(p.hp,p.max_hp),false)
		if n.has_node("Rig/PaxMantle"):
			var cloak:Node3D=n.get_node("Rig/PaxMantle")
			cloak.rotation.x=-.09+.043*sin(g.clock*2.7)
		var target:Vector3=p.p
		if zone_outpost: target.y=realm_height(target)
		var moving:=n.position.distance_to(target)>.09
		n.position=target if n.position.distance_to(target)>4.0 else n.position.lerp(target,minf(1,dt*14))
		n.rotation.y=lerp_angle(n.rotation.y,float(p.yaw),minf(1,dt*14))
		n.rotation.z=1.20 if p.hp<=0 else 0.0
		n.get_node("TrialName").text=p.name+(" • DOWN" if p.hp<=0 else "")
		if frame.get("realm",false):
			var tier:=3 if p.clears>=5 else 2 if p.clears>=3 else 1 if p.clears>=1 else 0
			if tier!=int(n.get_meta("realm_tier",-1)):
				n.set_meta("realm_tier",tier)
				if n.has_node("RealmCrest"): n.get_node("RealmCrest").free()
				var crest:Node3D=g.node(n,Vector3.ZERO)
				crest.name="RealmCrest"
				for j in range(tier):
					g.ring(crest,Vector3(0,.15+j*.055,0),.83+j*.12,Color("#edc67d") if j==0 else Color("#92ead7") if j==1 else Color("#bda2ff"))
			var sigil:=mini(3,int(p.expeditions))
			if sigil!=int(n.get_meta("pathfinder_tier",-1)):
				n.set_meta("pathfinder_tier",sigil)
				if n.has_node("PathfinderSigil"): n.get_node("PathfinderSigil").free()
				var emblem:Node3D=g.node(n,Vector3(0,2.75,0))
				emblem.name="PathfinderSigil"
				for j in range(sigil):
					g.RegionArt.gem(g,emblem,Vector3((j-float(sigil-1)*.5)*.24,0,0),.095,.25,Color("#e3a16e"))
		if frame.get("realm",false):
			GearArt.equip(g,n,p.relic)
			Sim.Weapon.equip(n,Sim.Weapon.tier(p) if realm_build>=Sim.Weapon.BUILD else 0,Sim.Choices.current(p) if realm_build>=Sim.Choices.BUILD else 0)
			Sim.Armor.equip(n,Sim.Armor.current(p) if realm_build>=Sim.Armor.BUILD else 0)
			Sim.Armguard.equip(g,n,Sim.Armguard.tier(p) if realm_build>=Sim.Armguard.BUILD else 0)
			Sim.Loadouts.equip(g,n,int(p.get("gear_set",0)) if realm_build>=Sim.Loadouts.BUILD else 0)
			Sim.Resonance.equip(g,n,int(p.get("resonance",0)) if realm_build>=Sim.Resonance.BUILD else 0)
			if p.glass&Sim.Dial.BOOTS: Outpost.DialArt.stride(g,n,g.clock,moving)
			if p.relic!=Gear.BULWARK and n.has_node("EquippedRelic"): n.get_node("EquippedRelic").position.y=1.48+sin(g.clock*2.0)*.065
		if frame.get("realm",false) and p.atlas==Atlas.COMPLETE and not n.has_node("WayfinderCompass"):
			AtlasArt.compass(g,n)
		if frame.get("realm",false) and p.heartwood>0 and not n.has_node("HeartwoodInsignia"):
			FrontierArt.insignia(g,n)
		if frame.get("realm",false) and p.tidal>0 and not n.has_node("TideglassMedallion"):
			ReservoirArt.medallion(g,n)
		if id==local_id():
			for decoration in ["RealmCrest","PathfinderSigil","WayfinderCompass","HeartwoodInsignia","TideglassMedallion"]:
				if n.has_node(decoration): n.get_node(decoration).visible=g.show_earned_badges
		if p.action_id!=n.get_meta("action_id"):
			var herb_pick:bool=zone_outpost and p.action==5 and p.p.distance_to(p.fx)<=Sim.Herbs.REACH and Sim.Herbs.at(p.fx)!=null
			var loot_pick:bool=zone_outpost and id==local_id() and p.action==5 and Time.get_ticks_msec()<loot_pick_until and p.fx.distance_to(loot_pick_at)<.3
			var harvesting:bool=zone_outpost and (p.ore>int(n.get_meta("ore",p.ore)) or herb_pick or loot_pick)
			n.set_meta("action_id",p.action_id)
			var kind:="gather" if harvesting else pose_name(p)
			var alternate:bool=Protocol.visual_action(p,true)==Protocol.ALTERNATE_VISUAL
			var duration:=.95 if harvesting else .62 if alternate else .50
			n.set_meta("pose_kind",kind)
			n.set_meta("pose_duration",duration)
			n.set_meta("until",g.clock+duration)
			if n.has_meta("anim"): g.play_actor(n,g.PlayerActions.clip(kind),duration if harvesting or alternate else 0.)
			if harvesting:
				# A dedicated sound and crystal flight, not sword/healing FX.
				if id==local_id(): g.gather_sound()
			else:
				play_fx(p,n)
				if id==local_id(): g.tone([330,670,510,780][p.style] if alternate else 460 if p.action<=2 else 640,.16 if alternate else .12)
		n.set_meta("ore",p.ore)
		if p.hp>0:
			var acting:bool=g.clock<float(n.get_meta("until"))
			if not acting or not n.has_meta("anim"):
				g.animate_actor(n,moving,false)
				if acting and n.has_node("Rig"): g.PlayerActions.pose(n.get_node("Rig"),String(n.get_meta("pose_kind")),clampf(1.0-(float(n.get_meta("until"))-g.clock)/float(n.get_meta("pose_duration")),0,1))
		else: g.play_actor(n,"Idle")
	for id in foe_art.keys():
		if not enemies.has(id):
			# Snapshot removal may mean AOI culling or a zone transfer, not death.
			# Never manufacture a defeat cue when the authority did not send one.
			foe_art[id].queue_free()
			foe_art.erase(id)
			clear_warning(id)
	for id in enemies:
		var e:Dictionary=enemies[id]
		var at:Vector3=e.p
		if zone_outpost: at.y=realm_height(at)
		if not foe_art.has(id):
			var n:Node3D=g.EnemyArt.create(g,at,e.profile)
			var plate:Label3D=g.floating(n,Vector3(0,e.profile.plate,0),"Convergence Sentinel" if e.profile.id=="vault" else "Ashglass "+e.profile.role if zone_wilds else e.profile.role if zone_frontier or zone_reservoir or zone_outpost else "Trial "+e.profile.role,Color("#ee9b9c"))
			if zone_outpost and e.has("chapter"):
				plate.text=Sim.Story.Lore.REGIONS[e.chapter].enemy
				plate.visibility_range_end=20
			elif zone_outpost:
				plate.text=Sim.Target.name_for(e,"outpost")+"  •  "+Sim.Target.threat(e.max_hp)
				plate.modulate=Color("#ff9565") if e.max_hp>=320. else Color("#ee9b9c")
				if Sim.Champions.index(e)>=0:
					plate.name="ChampionPlate"
					Sim.Champions.adorn(g,n,e)
				elif Sim.WildEncounters.roaming(e): Sim.WildEncounters.adorn(g,n,e)
				elif e.profile.id=="mitpal" and e.p.distance_to(Sim.HUNTS[2])<Sim.WILD_LEASH+3.:
					plate.text="Cinder Crown  •  Elite"
					plate.modulate=Color("#ff9565")
					n.scale*=1.28
			Vista.readable_label(plate)
			plate.visibility_range_begin=0.0
			if e.profile.id=="vault":
				var shield:Node3D=g.node(n,Vector3.ZERO)
				shield.name="RelayShield"
				for h in [.24,1.7,3.0]:
					g.ring(shield,Vector3(0,h,0),2.24 if h<3 else 1.70,Color("#edca70"))
				g.floating(shield,Vector3(0,5.5,0),"RELAY SHIELD",Color("#ffcf7d"))
				shield.hide()
			foe_art[id]=n
		var n:Node3D=foe_art[id]
		if n.has_node("ChampionPlate"):
			var plate:Label3D=n.get_node("ChampionPlate")
			var enraged:=Sim.Champions.enraged(e)
			plate.text=Sim.Target.name_for(e,"outpost")+("  •  Enraged" if enraged else "  •  Champion")
			plate.modulate=Color("#ff7147") if enraged else Color("#ffd18a")
			var fury:=n.get_node_or_null("EncounterRig/ChampionCrest/ChampionFury")
			if fury: fury.visible=enraged
		Feedback.sample(g,n,Vector2(e.hp,e.max_hp),true)
		if n.has_node("RelayShield"):
			n.get_node("RelayShield").visible=frame.phase=="shield"
		var moving:=Vector2(n.position.x-at.x,n.position.z-at.z).length()>.08
		n.position=at if n.position.distance_to(at)>5. else n.position.lerp(at,minf(1,dt*13))
		if zone_outpost: n.position.y=realm_height(n.position)
		n.rotation.y=lerp_angle(n.rotation.y,float(e.yaw),minf(1,dt*12))
		if not e.cast.is_empty():
			if not warnings.has(id) or int(warnings[id].seq)!=int(e.sequence):
				clear_warning(id)
				warnings[id]={"node":Combat.warning(g,e.cast,realm_height if zone_outpost else Callable()),"seq":e.sequence}
				CreatureFeedback.warn(g,n)
			var progress:=1.0-float(e.wind)/float(e.cast.duration)
			Combat.warning_progress(warnings[id].node,progress)
			g.EnemyArt.animate(n,g.clock,"wind",progress)
		else:
			clear_warning(id)
			g.EnemyArt.animate(n,g.clock,"move" if moving else "idle")
	if player_art.has(local_id()):
		var local:Node3D=player_art[local_id()]
		var bounds:=Wayfinder.extent(Wayfinder.zone(frame.phase))
		var target:=orbit_limit(local.position+Vector3(1.0,pitch,distance).rotated(Vector3.UP,yaw),bounds)
		var arm:=Vector2(target.x-local.position.x,target.z-local.position.z).length()
		if arm<distance:
			target.y=local.position.y+maxf(3.0,pitch*arm/distance)
		# The camera cannot drift through perimeter walls on arrival or orbit.
		# Shortening the camera arm near the boundary prevents wall occlusion.
		if frame.phase=="outpost" and g.cam.position.distance_to(target)>55.:
			# A returning traveler may be kilometres from the title camera.
			g.cam.position=target
		g.cam.position=orbit_limit(g.cam.position.lerp(target,minf(1,dt*9)),bounds)
		var focus:=local.position+Vector3(0,1.5,-.5).rotated(Vector3.UP,yaw)
		g.cam.look_at(focus)
		if zone_outpost: Outpost.clear_view(outpost_art,g.cam.position,focus)
	update_wayfinder()
	update_rallies()
	refresh_chat()
	danger={}
	if roster.has(local_id()) and not link_stalled and not departing:
		var hero:Dictionary=roster[local_id()]
		danger=Sense.danger(enemies,hero,yaw)
	if is_instance_valid(vane): vane.hide()
	if danger.get("direction",-1)>=0:
		if not is_instance_valid(vane):
			vane=Sense.vane()
			g.world.add_child(vane)
		vane.position=roster[local_id()].p+Vector3.UP*.19
		vane.rotation.y=yaw-int(danger.direction)*TAU/8.
		vane.show()
	if wants_realm and not hosting: partner.update(g,roster,player_art,local_id(),link_stalled)
	if is_instance_valid(hud): hud.queue_redraw()

static func camera_inside(target:Vector3,bounds:Vector2)->Vector3:
	target.x=clampf(target.x,-bounds.x+.85,bounds.x-.85)
	target.z=clampf(target.z,-bounds.y+.85,bounds.y-.85)
	return target

func current_route()->String:
	if not meeting.target.is_empty(): return "meeting"
	if route_mode!="auto" or frame.get("phase","")!="outpost": return route_mode
	# A side job in the save must never displace the main journey on arrival.
	return "story" if not frame.get("story",Sim.Story.EMPTY)[7] else "free"

func route()->Dictionary:
	if frame.is_empty(): return {}
	var me:Dictionary=frame.get("players",{}).get(local_id(),{})
	if not meeting.target.is_empty():
		if frame.phase=="outpost" and me.get("hp",0)>0 and not frame.get("hub_fault",false):
			return Wayfinder.trail_guide(meeting.objective(),frame,me,modern_crossings()) if meeting.target.name.is_empty() else meeting.objective()
		return Wayfinder.resolve("return",frame,me)
	var mode:=current_route()
	var goal:=Sim.Dispatch.objective(dispatch_view) if mode=="dispatch" and frame.phase=="outpost" else Wayfinder.resolve(mode,frame,me,story_chapter,story_clue,supplies)
	if goal.is_empty() and mode=="dispatch": goal=Wayfinder.resolve("auto",frame,me,story_chapter,story_clue)
	if mode=="story" and goal.has("chapter"):
		story_chapter=goal.chapter
		story_clue=goal.get("p")
	return Wayfinder.trail_guide(goal,frame,me,modern_crossings())

func update_wayfinder():
	var guidance:=route()
	var target:Variant=guidance.get("p")
	var meet_here:bool=zone_outpost and not meeting.target.is_empty() and target is Vector3 and not guidance.get("trail",false)
	if meet_here:
		var at:Vector3=target
		at.y=realm_height(at)
		var local:Dictionary=frame.players.get(local_id(),{})
		meeting.draw_lantern(g,at,not link_stalled and not local.is_empty() and local.p.distance_to(target)<100.)
		if is_instance_valid(route_art): route_art.hide()
		return
	meeting.draw_lantern(g,Vector3.ZERO,false)
	# Foes move; guide to the current objective in the HUD but avoid creating
	# a misleading gold goal ring under hostile units or a live relay.
	var dynamic_target:bool=frame.get("foes",{}).values().any(func(e):return e.p==target)
	if not Wayfinder.precision(guidance,frame.get("players",{}).get(local_id(),{}).get("p",Vector3.ZERO)) or guidance.get("hostile",false) or dynamic_target or not is_instance_valid(g.world):
		if is_instance_valid(route_art): route_art.hide()
		return
	if not is_instance_valid(route_art):
		route_art=g.node(g.world,Vector3.ZERO)
		g.ring(route_art,Vector3(0,.19,0),.95,Color("#f3d58c"))
		g.ring(route_art,Vector3(0,.21,0),1.15,Color("#e0b45d"))
		var diamond:Node3D=g.RegionArt.gem(g,route_art,Vector3(0,3.9,0),.24,.65,Color("#ffe2a1"))
		diamond.name="GuideDiamond"
		route_target=Vector3.INF
	if route_target!=target:
		route_target=target
		route_art.position=target
		if zone_outpost and Sim.Land.Wild.edge(target)>0: route_art.position.y=realm_height(target)
	route_art.show()
	var gem:Node3D=route_art.get_node("GuideDiamond")
	gem.position.y=3.9+sin(g.clock*2.3)*.20
	gem.rotation.y=g.clock*.8

func pose_name(p:Dictionary)->String:
	match Protocol.visual_action(p,true):
		Protocol.ALTERNATE_VISUAL: return ["bulwark_strike","astral_lance","opening_cut","radiant_pulse"][p.style]
		1: return "bolt" if int(p.style) in [1,3] else "strike_a"
		2: return ["earthshatter","astral","nightfall","sanctuary"][p.style]
		3: return ["iron_guard","resonance","shadowstep","recovery"][p.style]
		4: return "dodge"
		_: return "interact"

func play_fx(p:Dictionary,n:Node3D):
	var from:Vector3=n.position
	var target:Vector3=p.fx
	if zone_outpost: target.y=realm_height(target)
	match Protocol.visual_action(p,true):
		Protocol.ALTERNATE_VISUAL:
			match int(p.style):
				0: g.SkillFX.bulwark_strike(g,n,target,float(p.yaw))
				1: g.SkillFX.astral_lance(g,from+Vector3.UP*1.35,target+Vector3.UP*1.2)
				2: g.SkillFX.opening_cut(g,target,float(p.yaw))
				3: g.SkillFX.radiant_pulse(g,from)
		1:
			if p.style in [1,3]: g.SkillFX.bolt(g,from+Vector3(0,1.4,0),target+Vector3(0,1.2,0),Color("#b4dcff") if p.style==1 else Color("#f2e5a1"))
			else: g.SkillFX.slash(g,from,float(p.yaw),Color("#f0ba78") if p.style==0 else Color("#c6a8f1"))
		2:
			match int(p.style):
				0: g.SkillFX.earthshatter(g,from,5.0)
				1: g.SkillFX.astral(g,target,5.0)
				2: g.SkillFX.nightfall(g,from,target,float(p.yaw))
				3: g.SkillFX.restoration(g,from,"sanctuary")
		3:
			match int(p.style):
				0: g.SkillFX.restoration(g,from,"guard")
				1: g.SkillFX.restoration(g,from,"phase")
				2: g.SkillFX.trail(g,from+Vector3(0,0,.7).rotated(Vector3.UP,float(p.yaw)),from,Color("#c6a8f1"),"feint")
				3: g.SkillFX.restoration(g,from,"recovery")
		4: g.SkillFX.trail(g,target,from,Color("#8ee6e1"),"dodge")
		5: g.SkillFX.restoration(g,from if zone_outpost else target,"recovery")

func clear_warning(id:int):
	if warnings.has(id):
		if is_instance_valid(warnings[id].node): warnings[id].node.queue_free()
		warnings.erase(id)

func leave(reason:="",retry:=false):
	if not running: return
	if not retry: clear_rejoin()
	reset_social()
	if dedicated:
		running=false
		if peer!=null: peer.close()
		multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
		peer=null
		realm_members.clear()
		realm_input_seen.clear()
		realm_lease_check_at=0
		pass_list.clear()
		if sim!=null: sim.close()
		if world_guard: world_guard.close()
		sim=null
		return
	running=false
	join_wait_until=0
	join_dispatched=false
	join_version_sent=0
	join_legacy_retry=false
	join_announced_current=false
	join_probe_early=false
	Sim.Land.Wild.Capital.enabled=true
	release_drag()
	link_stalled=false
	link_restored_until=0
	joined=false
	hosting=false
	if peer!=null: peer.close()
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	peer=null
	sim=null
	frame={}
	hub_pages=HubPages.new()
	pending.clear()
	disconnect_pending.clear()
	departing=false
	realm_key=""
	my_map={}
	camp_services=false
	field_mask=-1
	near_veins.clear()
	supplies.clear()
	near_herbs.clear()
	near_loot.clear()
	near_landmarks.clear()
	near_relays.clear()
	dispatch_view.clear()
	loot_pick_at=Vector3.INF
	loot_pick_until=0
	realm_build=-1
	target_id=0
	reset_combat_report()
	recall_confirm_until=0
	recall_wait_until=0
	sent_field.clear()
	sent_veins.clear()
	sent_herbs.clear()
	sent_loot.clear()
	sent_landmarks.clear()
	sent_relays.clear()
	sent_dispatch.clear()
	sent_counter.clear()
	counter_view.clear()
	near_veins.clear()
	supplies.clear()
	near_herbs.clear()
	near_loot.clear()
	near_landmarks.clear()
	near_relays.clear()
	dispatch_view.clear()
	loot_pick_at=Vector3.INF
	loot_pick_until=0
	sent_maps.clear()
	sent_progress.clear()
	sent_relic_safety.clear()
	sent_armor.clear()
	armor_view.clear()
	sent_loadouts.clear()
	loadout_view.clear()
	sent_resonance.clear()
	sent_champion_link.clear()
	champion_link_view.clear()
	resonance_view.clear()
	sent_weapon.clear()
	weapon_view.clear()
	relic_safe=false
	advancement.clear()
	skill_view=false
	progress_notice_age=0.0
	field_report_until=0
	field_report_notice=""
	field_report_last_path=""
	atlas_stage_seen=-1
	atlas_notice=""
	atlas_notice_age=0
	journal_open=false
	armory_open=false
	map_open=false
	route_mode="auto"
	story_chapter=-1
	story_clue=null
	route_art=null
	route_target=Vector3.INF
	gear_notice=""
	story_page=false
	story_choice=-1
	gear_notice_age=0.0
	glass_seen= -1
	ore_seen= -1
	seal_seen= -1
	inventory_open=false
	memory_page=false
	journey_page=false
	aether_seen=-1
	relic_seen=-1
	relic_mask_seen=-1
	player_art.clear()
	foe_art.clear()
	warnings.clear()
	relay_art.clear()
	outpost_art.clear()
	wild_art.clear()
	frontier_art.clear()
	reservoir_art.clear()
	coast_root=null
	verge_root=null
	if is_instance_valid(hud): hud.queue_free()
	hud=null
	chat_panel=null
	starting=false
	var local_session:=is_instance_valid(local_root)
	if local_session: stop_local.call_deferred()
	g.preview()
	if retry: return
	if reason.is_empty(): g.main_menu()
	elif local_session: local_setup(reason)
	else: entry_error(reason)

# Actual two-process network QA. Bots send the same intent RPCs as keyboard input.
func start_network_test(role:String,port:int,expected:=2,style:=-1):
	test_role=role
	test_expected=expected
	var chosen:Dictionary={"name":"Host" if role=="host" else "Guest","people":1 if role=="host" else 3,"style":clampi(style,0,3) if style>=0 else 1 if role=="host" else 3}
	if not begin(role=="host","127.0.0.1",port,chosen,true): test_fail("ENet start failed")

func start_realm_probe(port:int,kind:String):
	test_role="realm-probe"
	test_probe=kind
	if not begin(false,"127.0.0.1",port,{"name":"Probe","people":0,"style":0},true,true): test_fail("Probe could not connect")

func start_realm_test(port:int,expected:int,style:int,previous:int,split:=false,atlas_run:=false,frontier_run:=false,reservoir_run:=false,social_run:=false):
	test_split=split
	test_atlas=atlas_run
	test_frontier=frontier_run
	test_reservoir=reservoir_run
	test_social=social_run
	test_role="realm-client"
	test_expected=expected
	test_realm_previous=previous
	test_realm_style=clampi(style,0,3)
	var chosen:Dictionary={"name":"Realm "+Sim.STYLES[test_realm_style] if previous==0 else "Ignored Rename","people":test_realm_style,"style":test_realm_style if previous==0 else (test_realm_style+1)%4}
	if not begin(false,"127.0.0.1",port,chosen,true,true): test_fail("Realm client connection failed")

func start_capacity_test(port:int,index:int):
	test_role="realm-capacity"
	test_expected=Sim.REALM_CAPACITY
	test_capacity_index=index
	var name_:="Capacity Hero %d"%index
	if not begin(false,"127.0.0.1",port,{"name":name_,"people":index%5,"style":index%4},true,true): test_fail("Capacity client could not connect")

func capacity_server_qa():
	var counts:Array=sim.counts()
	if counts==[8,0,0,0,0] and not capacity_full_seen:
		var packet:=Protocol.encode(sim.snapshot())
		var pages:=Protocol.hub_pages(packet)
		if pages.size()!=2 or pages.any(func(page):return var_to_bytes(page).size()>=1200) or realm_store.profiles.size()!=8:
			test_fail("Hub capacity or page budget incorrect");return
		capacity_full_seen=true
		print("PASS: eight real realm peers admitted to the shared Waystation")
	if counts==[2,0,0,2,4] and not capacity_split_seen and sim.capacity_denied>0:
		if not capacity_full_seen or sim.capacity_denied<=0:
			test_fail("Combat capacity guard not exercised");return
		capacity_split_seen=true
		print("PASS: eight heroes distributed across three zones, fifth Tideglass entrant denied")
	if capacity_split_seen and counts==[8,0,0,0,0] and not capacity_return_seen:
		capacity_return_seen=true
		print("PASS: all eight heroes returned to the same Waystation")
	if capacity_return_seen and sim.players.is_empty():
		if not capacity_join_denied or realm_store.profiles.size()!=8 or is_instance_valid(g.world) or sim.players.has(1) or social.chats_sent!=24:
			test_fail("Capacity admission/cleanup or realm chat failed");return
		print("PASS: ninth admission denied before persistence, all 24 realm messages accepted, all peers departed")
		test_finish()
	elif realm_qa_age>140: test_fail("Capacity scenario timed out")

func realm_server_qa(dt:float):
	realm_qa_age+=dt
	if realm_qa_age>340:
		test_fail("Dedicated realm timed out");return
	if realm_fault:
		test_fail("Dedicated realm save failed");return
	if realm_qa_capacity:
		capacity_server_qa()
		return
	if realm_qa_social:
		if sim.players.is_empty() and departed.size()>=realm_qa_expected:
			if social.chats_sent!=6 or social.pings_sent!=3 or social.rejected<9 or not social.messages.is_empty() or not social.pings.is_empty() or is_instance_valid(g.world) or sim.players.has(1):
				test_fail("Social routing, abuse rejection, or cleanup failed");return
			print("PASS: dedicated realm delivered 6 accepted chats and 3 rallies; rejected invalid and excessive requests, cleared peer rate state")
			test_finish()
		elif realm_qa_age>90: test_fail("Social realm timed out")
		return
	if realm_qa_reservoir:
		reservoir_server_qa(dt)
		return
	if realm_qa_frontier:
		frontier_server_qa(dt)
		return
	var wild:RefCounted=sim.zones[World.FIELD]
	var arena:RefCounted=sim.zones[World.TRIAL]
	if realm_qa_split and not realm_qa_split_seen and sim.counts()==[1,2,1,0,0]:
		realm_qa_split_seen=true
		print("PASS: server simultaneously hosted one waystation resident, two Ashglass adventurers and one trial participant")
	if wild.phase=="wilds_victory" and not realm_qa_wild_won:
		var needed:=2 if realm_qa_split else realm_qa_expected
		if wild.award_state!=1 or wild.wild_attuned!=7 or wild.wild_defeated!=7 or wild.players.size()!=needed or not wild.players.values().all(func(p):return p.expeditions==realm_qa_previous+1 and p.clears==realm_qa_previous):
			test_fail("Expedition completion or atomic award incorrect");return
		realm_qa_wild_won=true
		print("PASS: dedicated server restored three Ashglass signals and awarded the party one durable Pathfinder Sigil")
	if arena.phase=="victory" and not realm_qa_won:
		if is_instance_valid(g.world) or is_instance_valid(g.cam) or is_instance_valid(g.ui) or is_instance_valid(g.sfx) or sim.players.has(1):
			test_fail("Dedicated server created a local player or gameplay scene");return
		var needed:=1 if realm_qa_split else realm_qa_expected
		if (not realm_qa_split and not realm_qa_wild_won) or arena.players.size()!=needed or arena.award_state!=1 or sim.rejected<2:
			test_fail("Dedicated realm victory state, roster, or intent validation failed");return
		for p in arena.players.values():
			if p.clears!=realm_qa_previous+1 or p.commissions!=realm_qa_previous+1 or p.expeditions!=realm_qa_previous+(0 if realm_qa_split else 1) or p.hp>p.max_hp or p.max_hp!=Sim.base_hp(p.style)+Sim.ward_bonus(p.commissions):
				test_fail("Dedicated realm clear, commission, or Ward count incorrect");return
		realm_qa_won=true
		print("PASS: dedicated server awarded "+str(needed)+" profiles exactly one durable clear and verified durable commission Ward")
	if realm_qa_won and realm_qa_wild_won:
		if realm_qa_split and not realm_qa_split_checked:
			if not realm_qa_split_seen or realm_store.profiles.size()!=4:
				test_fail("Missing simultaneous zone occupancy");return
			for p in realm_store.profiles.values():
				if p.commissions!=1 or p.expeditions!=(1 if p.style in [0,3] else 0) or p.clears!=(1 if p.style==1 else 0):
					test_fail("Cross-zone reward leakage");return
			realm_qa_split_checked=true
			print("PASS: simultaneous zone rewards remained isolated; waystation resident received no combat credit")
		realm_qa_depart_age+=dt
		if sim.players.is_empty() and departed.size()>=realm_qa_expected:
			if realm_qa_atlas:
				for p in realm_store.profiles.values():
					if p.atlas!=(Atlas.COMPLETE if p.style==1 else 0):
						test_fail("Personal Atlas progression leaked or was incomplete");return
				print("PASS: dedicated server persisted one personal Echo Atlas Compass, other profiles untouched")
			print("PASS: dedicated server ran without a local hero, rejected invalid intents and removed all peers")
			test_finish()
		elif realm_qa_depart_age>22: test_fail("Realm departure cleanup timed out")

func reservoir_server_qa(dt:float):
	var zone:RefCounted=sim.zones[World.RESERVOIR]
	if zone.reservoir_state==Reservoir.BOSS: realm_qa_reservoir_boss=true
	if zone.reservoir_state==Reservoir.VICTORY and not realm_qa_reservoir_won:
		if not realm_qa_reservoir_boss or zone.award_state!=1 or sim.counts()!=[0,0,0,0,2] or sim.rejected<2 or is_instance_valid(g.world) or sim.players.has(1):
			test_fail("Tideglass authority result incorrect");return
		for p in zone.players.values():
			if p.tidal!=realm_qa_previous+1 or p.aether!=3*(realm_qa_previous+1) or not p.field_contrib or p.heartwood!=0 or p.clears!=0 or p.commissions!=0 or p.expeditions!=0:
				test_fail("Tideglass personal reward incorrect");return
		realm_qa_reservoir_won=true
		print("PASS: reservoir restored both valves and defeated custodian, both contributors received durable Tideglass rewards")
	if realm_qa_reservoir_won:
		realm_qa_depart_age+=dt
		if sim.players.is_empty() and departed.size()>=realm_qa_expected:
			if zone.reservoir_state!=Reservoir.READY: test_fail("Reservoir failed to reset");return
			print("PASS: dedicated server ran without a local hero, rejected invalid intents and removed all peers")
			test_finish()
		elif realm_qa_depart_age>40: test_fail("Tideglass departure timed out")

func frontier_server_qa(dt:float):
	var front:RefCounted=sim.zones[World.FRONTIER]
	if front.frontier_state==Frontier.BOSS: realm_qa_frontier_boss=true
	if front.frontier_state==Frontier.VICTORY and not realm_qa_frontier_won:
		if not realm_qa_frontier_boss or front.award_state!=1 or sim.counts()!=[0,0,0,2,0] or sim.rejected<2 or is_instance_valid(g.world) or sim.players.has(1):
			test_fail("Frontier event, award, roster, or dedicated authority incorrect");return
		for p in front.players.values():
			if p.heartwood!=(realm_qa_previous+1 if p.style==1 else 0) or p.field_contrib!=(p.style==1) or p.clears!=0 or p.commissions!=0 or p.expeditions!=0 or p.aether!=(2 if p.style==1 else 0):
				test_fail("Public event gave incorrect contribution reward");return
		realm_qa_frontier_won=true
		print("PASS: public encounter defeated surge and colossus, one durable Heartwood reward, safe witness received none")
	if realm_qa_frontier_won and not realm_qa_frontier_reset and front.frontier_state==Frontier.READY:
		if sim.counts()!=[0,0,0,2,0] or front.players.values().any(func(p):return p.field_contrib):
			test_fail("Public reset displaced residents or retained contribution");return
		realm_qa_frontier_reset=true
		print("PASS: public encounter reformed without teleporting residents")
	if realm_qa_frontier_reset:
		realm_qa_depart_age+=dt
		if sim.players.is_empty() and departed.size()>=realm_qa_expected:
			for p in realm_store.profiles.values():
				var expected_item:=Gear.BULWARK if realm_qa_previous==0 else Gear.HEARTROOT
				var expected_mask:=1 if realm_qa_previous==0 else 5
				if p.aether!=0 or p.relic!=(expected_item if p.style==1 else 0) or p.relics!=(expected_mask if p.style==1 else 0):
					test_fail("Durable forge balance, ownership or equipment incorrect");return
			print("PASS: server persisted earned Aether spend and personal relic loadout; witness remained unarmed")
			print("PASS: dedicated server ran without a local hero, rejected invalid intents and removed all peers")
			test_finish()
		elif realm_qa_depart_age>35: test_fail("Frontier departure timed out")

func split_local_target()->int:
	if test_realm_style==1: return World.TRIAL
	if test_realm_style in [0,3]: return World.FIELD
	return World.HUB

func expected_here(phase:String)->int:
	if not test_split: return test_expected
	return 2 if phase in Sim.WILD_PHASES else 1 if phase!="outpost" else test_expected

func atlas_bot_target(me:Dictionary,target:Vector3):
	if frame.phase=="outpost" and target in [Reservoir.GATE,Frontier.GATE]:
		target=Sim.PASSES[Sim.PORTALS.find(target)]
	var diff:Vector3=target-me.p
	send_move(Vector2(diff.x,diff.z).normalized() if diff.length()>1.6 else Vector2.ZERO)
	test_action_age+=Sim.TICK
	if diff.length()<=1.6 and test_action_age>.45:
		send_action(5)
		test_action_age=0
	elif me.hp<me.max_hp*.65 and me.heal<=.01:
		send_action(3)

func bot_input():
	var roster:Dictionary=frame.get("players",{})
	var me:Dictionary=roster.get(local_id(),{})
	if me.is_empty(): return
	var phase:String=frame.get("phase","lobby")
	if not hosting and not test_invalid_sent:
		move_intent.rpc_id(1,9999,Vector2(1000,0))
		action_intent.rpc_id(1,9999,99)
		if test_frontier: action_intent.rpc_id(1,9998,Gear.action_code(Gear.BULWARK))
		test_invalid_sent=true
	if test_capacity_index>=0:
		if test_capacity_stage==1 and phase=="outpost" and capacity_chat_seen("Gather"):
			if test_capacity_index<5: atlas_bot_target(me,Reservoir.GATE)
			elif test_capacity_index<7 and frame.world_counts[4]==4: atlas_bot_target(me,Frontier.GATE)
			else: send_move(Vector2.ZERO)
		elif test_capacity_stage==3 and phase=="reservoir": atlas_bot_target(me,Reservoir.CAMP)
		elif test_capacity_stage==3 and phase=="frontier": atlas_bot_target(me,Frontier.CAMP)
		else: send_move(Vector2.ZERO)
		return
	if test_social:
		# Two clients enter an independent dungeon; a third remains in the
		# waystation. No combat/ledger mutations are needed to exercise chat.
		if not test_social_done and me.style in [1,3] and phase=="outpost": atlas_bot_target(me,Reservoir.GATE)
		elif test_social_done and phase=="reservoir": atlas_bot_target(me,Reservoir.CAMP)
		else: send_move(Vector2.ZERO)
		return
	if test_reservoir:
		if phase=="outpost":
			if not test_reservoir_won: atlas_bot_target(me,Reservoir.GATE)
			return
		if phase=="reservoir":
			if Reservoir.result(frame.reservoir_state) or frame.world_counts[4]<2:
				send_move(Vector2.ZERO)
				return
			if me.hp<=0:
				send_action(5)
				return
			if frame.reservoir_state==Reservoir.READY:
				if me.style==1: atlas_bot_target(me,Reservoir.ENGINEER)
				else: send_move(Vector2.ZERO)
				return
			if frame.reservoir_state==Reservoir.PUMPS and frame.guard_mask==3:
				var target:Vector3=Reservoir.VALVES[0 if me.style==1 else 1]
				if me.style!=1 and frame.valve_mask==0:
					var diff:Vector3=target-me.p
					send_move(Vector2(diff.x,diff.z).normalized() if diff.length()>1.6 else Vector2.ZERO)
				else: atlas_bot_target(me,target)
				return
			if frame.reservoir_state==Reservoir.BOSS and me.p.z>Reservoir.FLOOD_Z-1.2:
				var diff:=Vector3(0,0,-10)-Vector3(me.p)
				send_move(Vector2(diff.x,diff.z).normalized())
				return
	if test_frontier:
		if phase=="outpost":
			if test_frontier_reset:
				var diff:Vector3=Sim.WORKSHOP-me.p
				send_move(Vector2(diff.x,diff.z).normalized() if diff.length()>1.6 and not armory_open else Vector2.ZERO)
			else: atlas_bot_target(me,Frontier.GATE)
			return
		if phase=="frontier":
			if test_frontier_reset:
				atlas_bot_target(me,Frontier.CAMP)
				return
			if me.hp<=0:
				send_action(5)
				return
			if me.style!=1 or frame.world_counts[3]<2 or test_frontier_won:
				send_move(Vector2.ZERO)
				return
			if frame.frontier_state==Frontier.READY:
				atlas_bot_target(me,Frontier.WARDEN)
				return
			if not Frontier.active(frame.frontier_state):
				send_move(Vector2.ZERO)
				return
	if phase=="outpost":
		if test_atlas and me.style==1 and me.atlas in [0,Atlas.READY] and not test_victory:
			atlas_bot_target(me,Atlas.CARTOGRAPHER)
			return
		if test_victory or test_split_exit or (test_split and test_wild_returned):
			send_move(Vector2.ZERO)
			return
		var target:Vector3=Sim.WILDS_GATE if me.expeditions<=test_realm_previous else Sim.TRIAL_GATE
		if test_split: target=Sim.WILDS_GATE if split_local_target()==World.FIELD else Sim.TRIAL_GATE
		var interact:=false
		var distance_limit:=1.9
		var total:int=int(frame.world_counts[0])+int(frame.world_counts[1])+int(frame.world_counts[2])+int(frame.world_counts[3])+int(frame.world_counts[4])
		if me.commissions<=test_realm_previous:
			if not me.commission_active or me.seal==1:
				target=Sim.STEWARD
				interact=true
			elif me.ore<3:
				var ordered:Array=roster.keys()
				ordered.sort()
				var index:int=ordered.find(local_id())%Sim.LUMEN_NODES.size()
				target=Sim.LUMEN_NODES[index]
				interact=frame.node_cd[index]<=.01
			else:
				target=Sim.WORKSHOP
				interact=true
		else:
			if test_split and split_local_target()==World.HUB:
				send_move(Vector2.ZERO)
				return
			distance_limit=2.6
			var wild:bool=target==Sim.WILDS_GATE
			target=Sim.PASSES[1 if wild else 2]
			if test_split:
				interact=total==4 and (frame.field_open if wild else frame.world_counts[1]==2 and frame.world_counts[2]==0 and not me.trial_opted)
			elif wild:
				# First hero enters alone, then the other residents follow.
				# Every client must observe the split before the expedition.
				interact=total==test_expected and frame.field_open and (frame.world_counts[1]>0 or local_id()==int(frame.leader_id) and roster.size()==test_expected and roster.values().all(func(p):return p.p.distance_to(target)<=Sim.GATE_REACH and p.commissions>test_realm_previous))
			else:
				interact=roster.size()==test_expected and frame.world_counts[2]==0 and not me.trial_opted and roster.values().all(func(p):return p.p.distance_to(target)<=Sim.GATE_REACH and p.expeditions>test_realm_previous)
		var diff:Vector3=target-me.p
		send_move(Vector2(diff.x,diff.z).normalized() if diff.length()>distance_limit else Vector2.ZERO)
		if interact and diff.length()<=distance_limit: test_ready_age+=Sim.TICK
		else: test_ready_age=0
		var delay:=.70 if me.commissions>test_realm_previous else .40
		if diff.length()<=distance_limit and interact and test_ready_age>delay:
			send_action(5)
			test_ready_age=0
		return
	if phase=="wilds" and (roster.size()<expected_here(phase) or (test_split and not test_split_seen)):
		send_move(Vector2.ZERO)
		return
	if phase not in Sim.WILD_PHASES and phase!="lobby" and test_split and not test_split_seen:
		send_move(Vector2.ZERO)
		return
	if phase=="lobby":
		# Real ready intents; guest waits for echoed state before toggling again.
		send_move(Vector2(0, -1) if test_age<2.2 else Vector2.ZERO)
		test_ready_age+=Sim.TICK
		if local_id()!=int(frame.leader_id) and not me.ready and test_ready_age>1.0:
			send_action(5)
			test_ready_age=0
		if local_id()==int(frame.leader_id):
			if roster.size()==test_expected and test_age>4.0 and roster.values().all(func(p):return p.ready):
				if test_ready_age>1.0: send_action(5)
			else: test_ready_age=0

		return
	if phase in Sim.RELAY_PHASES:
		var living:Array=[]
		for id in roster:
			if roster[id].hp>0: living.append(id)
		living.sort()
		var required:int=frame.link_required
		var rank:int=living.find(local_id())
		var move:=Vector2.ZERO
		if me.hp>0 and rank>=0 and rank<required:
			var diff:Vector3=Sim.RELAYS[rank]-me.p
			if diff.length()>.55: move=Vector2(diff.x,diff.z).normalized()
		send_move(move)
		if me.hp<me.max_hp*.72 and me.heal<=.01: send_action(3)
		elif me.style==3 and me.power<=.01: send_action(2)
		return
	if phase=="wilds":
		if test_atlas:
			var mapper:Dictionary={}
			for p in roster.values():
				if p.style==1: mapper=p;break
			if not mapper.is_empty() and mapper.atlas<Atlas.READY:
				# Let the designated player receive a briefing, then fight
				# normally. Chart defeated territories while others fight.
				if mapper.atlas==1:
					if me.id==mapper.id: atlas_bot_target(me,Atlas.SCOUT)
					else: send_move(Vector2.ZERO)
					return
				if mapper.hp<=0 and me.hp>0 and frame.foes.is_empty():
					atlas_bot_target(me,mapper.p)
					return
				if me.id==mapper.id:
					var best_echo:=-1
					var best_echo_distance:=INF
					for i in range(Atlas.POINTS.size()):
						if not Atlas.can_chart(me.atlas,i) or (int(frame.wild_defeated)&(1<<i))==0: continue
						var dist:float=me.p.distance_to(Atlas.POINTS[i])
						if dist<best_echo_distance:
							best_echo=i
							best_echo_distance=dist
					if best_echo>=0:
						atlas_bot_target(me,Atlas.POINTS[best_echo])
						return
				# Do not finish the shared expedition before the QA mapper
				# has all personal readings. Ordinary players are never held.
				if frame.foes.is_empty():
					send_move(Vector2.ZERO)
					return
		# Recover any available field signal before moving to the next guardian.
		var free_sites:int=int(frame.wild_defeated)&~int(frame.wild_attuned)
		var best:=-1
		var best_distance:=INF
		for i in range(Sim.WILD_SITES.size()):
			if (free_sites&(1<<i))==0: continue
			var d:float=me.p.distance_to(Sim.WILD_SITES[i])
			if d<best_distance:
				best_distance=d
				best=i
		if best>=0 and (me.field_contrib or frame.foes.is_empty()):
			var diff:Vector3=Sim.WILD_SITES[best]-me.p
			send_move(Vector2(diff.x,diff.z).normalized() if best_distance>1.8 else Vector2.ZERO)
			if best_distance<=1.8:
				test_action_age+=Sim.TICK
				if test_action_age>.4:
					send_action(5)
					test_action_age=0
			return
	if phase not in ["wave","wilds","frontier","reservoir"]:
		send_move(Vector2.ZERO)
		return
	var nearest:Dictionary={}
	for e in frame.foes.values():
		if nearest.is_empty() or me.p.distance_to(e.p)<me.p.distance_to(nearest.p): nearest=e
	if nearest.is_empty(): return
	var direction:Vector3=nearest.p-me.p
	var movement:=Vector2.ZERO
	var dist:=direction.length()
	var melee:bool=me.style in [0,2]
	if dist>(2.9 if melee else 7.2): movement=Vector2(direction.x,direction.z).normalized()
	if dist<(1.6 if melee else 4.3): movement=-Vector2(direction.x,direction.z).normalized()
	for e in frame.foes.values():
		if not e.cast.is_empty() and Combat.contains(e.cast,me.p):
			movement=Vector2(-direction.z,direction.x).normalized()
			if me.dodge<=.01:
				send_move(movement);send_action(4)
	send_move(movement)
	# One action each few ticks; the server still enforces cooldown and reach.
	test_action_age+=Sim.TICK
	if test_action_age>.19:
		test_action_age=0
		if me.hp<me.max_hp*.66 and me.heal<=.01: send_action(3)
		elif me.power<=.01: send_action(2)
		elif me.basic<=.01: send_action(1)
		for p in roster.values():
			if p.hp<=0 and p.id!=me.id and p.p.distance_to(me.p)<3.0: send_action(5)

func phase_is_outpost()->bool:
	return frame.get("phase","")=="outpost"

func network_test_update(dt:float):
	test_age+=dt
	if test_age>325: test_fail("Trial timed out; phase "+str(frame.get("phase","connecting")));return
	var roster:Dictionary=frame.get("players",{})
	var phase_now:String=frame.get("phase","connecting")
	var needed:=expected_here(phase_now)
	if frame.get("realm",false) and roster.has(local_id()):
		var counts:Array=frame.world_counts
		if counts[Sim.zone_for_phase(phase_now)]!=roster.size():
			test_fail("Received cross-zone actor roster");return
		if counts[0]>0 and counts[1]>0: test_seen_zoned=true
		if test_split and counts==[1,2,1,0,0]: test_split_seen=true
	if test_capacity_index>=0 and roster.has(local_id()):
		capacity_client_qa(phase_now,roster[local_id()])
		return
	if test_social and roster.has(local_id()):
		social_client_qa(phase_now,roster[local_id()],dt)
		return
	if test_realm_previous<0 and roster.size()==test_expected and not test_social_party_sent:
		test_social_party_sent=true
		send_chat(Social.ZONE,"Party ready "+str(roster[local_id()].style))
		send_rally()
	if test_realm_previous<0 and test_social_party_sent and not test_social_party_seen:
		if chat_records.size()==test_expected and rally_markers.size()==test_expected:
			test_social_party_seen=true
			print("PASS: private trial host and remote peers exchanged party chat and rally beacons")
	if test_reservoir and roster.has(local_id()):
		reservoir_client_qa(phase_now,roster[local_id()])
		return
	if test_frontier and roster.has(local_id()):
		frontier_client_qa(phase_now,roster[local_id()],dt)
		return
	if roster.size()==needed:
		test_ever_two=true
		for id in roster:
			if id==local_id(): continue
			var p:Dictionary=roster[id]
			test_seen_remote=true
			if not test_first_pos.has(id): test_first_pos[id]=p.p
			if p.p.distance_to(test_first_pos[id])>.8: test_seen_motion=true
			if p.hits>0: test_seen_hit=true
	if (phase_now=="lobby" or phase_now=="wave") and roster.size()==needed and roster.values().all(func(p):return p.ready): test_seen_ready=true
	if test_split and phase_now=="outpost" and test_split_seen:
		if not test_split_exit and roster.size()==4 and roster.values().all(func(p):return p.commissions==1 and p.expeditions==(1 if p.style in [0,3] else 0) and p.clears==(1 if p.style==1 else 0)):
			if split_local_target()==World.FIELD and not test_wild_returned and not test_wild_won: test_fail("Field client missed completed expedition");return
			if split_local_target()==World.TRIAL and not test_victory: test_fail("Trial client missed completed encounter");return
			test_split_exit=true
		if test_split_exit:
			test_split_exit_age+=dt
			if test_split_exit_age>1.3:
				print("PASS: observed simultaneous isolated zone rosters and exact distinct role rewards")
				request_exit()
			return
	if test_atlas and roster.has(local_id()):
		if not test_journal_checked and phase_now=="outpost":
			var shortcut:=InputEventKey.new()
			shortcut.physical_keycode=KEY_J
			shortcut.pressed=true
			input_event(shortcut)
			if not journal_open or physical_move()!=Vector2.ZERO: test_fail("Realm journal did not open or stop movement");return
			shortcut.physical_keycode=KEY_ESCAPE
			input_event(shortcut)
			if journal_open or not running or not joined: test_fail("Escape did not close realm journal");return
			test_journal_checked=true
			print("PASS: dedicated realm J journal opens and Escape closes without leaving")
		var own:Dictionary=roster[local_id()]
		if own.style==1:
			if own.atlas in range(2,Atlas.COMPLETE): test_atlas_seen|=Atlas.mask(own.atlas)
			if own.atlas==Atlas.COMPLETE and not test_atlas_done:
				if not player_art.has(local_id()) or not player_art[local_id()].has_node("WayfinderCompass") or (test_realm_previous==0 and test_atlas_seen!=7):
					test_fail("Missing personal Atlas stages or visual Compass");return
				test_atlas_done=true
				print("PASS: Echo Atlas Compass earned with all three individual readings" if test_realm_previous==0 else "PASS: Echo Atlas Compass retained after restart")
		elif own.atlas!=0:
			test_fail("Quest stage leaked to another profile");return
		if phase_now=="outpost" and (outpost_art.is_empty() or not outpost_art.has("atlas") or outpost_art.atlas.ring.visible!=(own.atlas in [0,Atlas.READY])):
			test_fail("Cartographer quest marker differs from personal state");return
		if phase_now in Sim.WILD_PHASES:
			if wild_art.is_empty() or not wild_art.has("atlas") or wild_art.atlas.echoes.size()!=3:
				test_fail("Survey scout and echo art missing");return
			for i in range(3):
				if wild_art.atlas.echoes[i].available.visible!=(Atlas.can_chart(own.atlas,i) and phase_now!="wilds_defeat"):
					test_fail("Echo marker disagrees with personal progress");return
	if phase_is_outpost():
		if test_wild_won and not test_wild_returned:
			var returned:Dictionary=roster.get(local_id(),{})
			if not zone_outpost or returned.get("expeditions",-1)!=test_realm_previous+1:
				test_fail("Expedition return or persistent reward missing");return
			test_wild_returned=true
			test_seen_hit=false
			test_seen_ready=false
			print("PASS: returned from Ashglass to the shared waystation with Pathfinder Sigil")
		if test_victory and not test_split:
			if not zone_outpost or outpost_art.is_empty():
				test_fail("Return to waystation art missing");return
			print("PASS: returned to the shared waystation after victory")
			request_exit()
			return
		var me:Dictionary=roster.get(local_id(),{})
		if not me.is_empty():
			test_saw_hub=true
			if me.ore>0: test_saw_gather=true
			if me.seal==1: test_saw_craft=true
			if me.commissions>test_realm_previous: test_saw_delivery=true
			if outpost_art.is_empty() or outpost_art.deposits.size()!=Sim.LUMEN_NODES.size():
				test_fail("Missing dedicated waystation world art");return
			var can_harvest:=Sim.FieldJobs.harvestable(me)
			for i in range(outpost_art.deposits.size()):
				var deposit:Dictionary=outpost_art.deposits[i]
				if deposit.root.visible!=can_harvest or deposit.crystals.visible!=(can_harvest and frame.node_cd[i]<=.01):
					test_fail("Personal deposit art differs from eligibility and server state");return
	var phase:String=frame.get("phase","connecting")
	if phase in Sim.WILD_PHASES:
		if not zone_wilds or wild_art.is_empty() or wild_art.signals.size()!=3:
			test_fail("Ashglass field art missing");return
		for e in frame.foes.values():
			var species:int=Protocol.SPECIES.find(e.profile.id)-3
			if species<0 or species>2:
				test_fail("Unexpected Ashglass guardian");return
			test_wild_species|=1<<species
		for i in range(3):
			var stage:=2 if (int(frame.wild_attuned)&(1<<i))!=0 else 1 if (int(frame.wild_defeated)&(1<<i))!=0 else 0
			if stage==1: test_wild_available|=1<<i
			for j in range(3):
				if wild_art.signals[i].states[j].visible!=(stage==j):
					test_fail("Signal visual state differs from server");return
		if phase=="wilds_defeat": test_fail("Party defeated in Ashglass");return
		if phase=="wilds_victory" and not test_wild_won:
			var me:Dictionary=roster.get(local_id(),{})
			if frame.award_state!=1 or frame.wild_attuned!=7 or test_wild_species!=7 or test_wild_available!=7 or me.get("expeditions",-1)!=test_realm_previous+1:
				test_fail("Ashglass combat, progress, or durable reward missing");return
			if not player_art.has(local_id()) or not player_art[local_id()].has_node("PathfinderSigil") or player_art[local_id()].get_node("PathfinderSigil").get_child_count()<1:
				test_fail("Pathfinder Sigil visual missing");return
			test_wild_won=true
			print("PASS: defeated three distinct roaming guardians, restored all three signals, observed shared visual states and earned Pathfinder Sigil")
	if phase=="alignment": test_seen_alignment=true
	if phase=="shield": test_seen_shield=true
	if phase in Sim.RELAY_PHASES:
		if relay_art.size()!=Sim.RELAYS.size(): test_fail("Relay mesh creation missing");return
		for i in range(relay_art.size()):
			var art:Dictionary=relay_art[i]
			var occupied:bool=(int(frame.link_mask)&(1<<i))!=0
			if art.waiting.visible!=(i<int(frame.link_required) and not occupied) or art.linked.visible!=(i<int(frame.link_required) and occupied):
				test_fail("Relay visual state disagrees with host");return
		if phase=="shield":
			for id in frame.foes:
				if not foe_art.has(id) or not foe_art[id].has_node("RelayShield") or not foe_art[id].get_node("RelayShield").visible:
					test_fail("Sentinel shield visual missing");return
		if frame.get("link_progress",0)>.4: test_seen_charge=true
	if phase=="defeat": test_fail("Party defeated during bot test");return
	if frame.get("phase")=="victory" and not test_victory:
		if test_realm_previous<0 and not test_social_party_seen: test_fail("Private trial social exchange missing");return
		if not test_ever_two or (needed>1 and (not test_seen_remote or not test_seen_motion or not test_seen_hit)): test_fail("Remote roster/movement/attack missing");return
		if needed==1 and roster.get(local_id(),{}).get("hits",0)<=0: test_fail("Solo trial did not register real combat");return
		if not test_seen_ready or not test_seen_alignment or not test_seen_shield or not test_seen_charge or frame.get("alignments",0)!=2: test_fail("Missing ready check or linked relay and shield objectives");return
		if hosting and sim.rejected<2: test_fail("Invalid client intents were not rejected");return
		if test_realm_previous>=0:
			var me:Dictionary=roster.get(local_id(),{})
			if test_atlas and me.style==1 and (not test_atlas_done or me.atlas!=Atlas.COMPLETE): test_fail("Missing delivered personal Echo Atlas");return
			if (not test_split and not test_wild_returned) or not test_saw_hub or not test_saw_gather or not test_saw_craft or not test_saw_delivery or zone_outpost or me.get("commissions",-1)!=test_realm_previous+1 or me.get("expeditions",-1)!=test_realm_previous+(0 if test_split else 1):
				test_fail("Waystation quest, crafting, delivery or zone travel missing");return
			print("PASS: gathered shared Lumenstone, forged seal, delivered commission and equipped Ward before entering arena")
			if frame.award_state!=1 or me.get("clears",-1)!=test_realm_previous+1:
				test_fail("Realm victory was not durably credited");return
			if not player_art.has(local_id()) or not player_art[local_id()].has_node("RealmCrest") or player_art[local_id()].get_node("RealmCrest").get_child_count()<1:
				test_fail("Earned realm rank crest missing");return
			print("PASS: realm profile advanced to "+str(me.clears)+" clears with visible rank crest")
		if test_realm_previous>=0 and test_expected>1 and not test_seen_zoned and not test_split: test_fail("No independent zone occupancy observed");return
		test_victory=true
		if needed==1:
			print("PASS: solo dedicated realm completed real combat, both relay alignments and visual states, all three waves and shared victory")
		else:
			print("PASS: "+test_role+" observed %d real ENet peers, replicated ready check, remote movement and hits, both relay alignments and visual states, all three waves and shared victory"%test_expected)
		if not hosting:
			if test_realm_previous<0: request_exit()
			return
	if hosting and test_victory:
		test_disconnect_age+=dt
		if roster.size()==1 and departed.size()>=test_expected-1:
			print("PASS: host rejected invalid client intents and cleaned up disconnected peers")
			test_finish()
		elif test_disconnect_age>12: test_fail("Guest disconnect was not observed")

func capacity_chat_seen(prefix:String)->bool:
	for i in range(Sim.REALM_CAPACITY):
		if not chat_records.any(func(e):return e.channel==Social.REALM and e.name=="Capacity Hero %d"%i and e.text==prefix+" "+str(i)): return false
	return true

func capacity_client_qa(phase_now:String,me:Dictionary):
	if test_age>125: test_fail("Capacity client timed out at stage %d"%test_capacity_stage);return
	var expected:=Sim.REALM_CAPACITY
	if test_capacity_stage==0:
		if frame.world_counts!=[8,0,0,0,0] or hub_pages.completed<=0 or player_art.size()!=expected: return
		if not World.Survey.known(frame.chart,Sim.arrival_position(0)):
			return # Reliable map may arrive after the first unreliable roster.
		if test_capacity_index==0:
			var before_action:=action_seq
			social_key(KEY_M)
			if not map_open or physical_move()!=Vector2.ZERO or journal_open or armory_open:
				test_fail("Wayfinder failed to open or focus");return
			social_key(KEY_1)
			var click:=InputEventMouseButton.new()
			click.button_index=MOUSE_BUTTON_LEFT
			click.position=HUD.wayfinder_layout(hud.size).rows[6].get_center()
			click.pressed=true
			input_event(click)
			if map_open or route_mode!="tideglass" or route().p!=Sim.PASSES[4] or action_seq!=before_action:
				test_fail("Map click changed combat or failed to track Tideglass");return
			update_wayfinder()
			if not is_instance_valid(route_art) or route_art.position!=Sim.PASSES[4]:
				test_fail("Waypoint marker failed to follow selected activity");return
			social_key(KEY_M)
			social_key(KEY_ESCAPE)
			if map_open or departing:
				test_fail("Map Escape incorrectly departed");return
			route_mode="auto"
			print("PASS: live Wayfinder map key, mouse route selection, marker position, Escape and no combat intent")
		send_chat(Social.REALM,"Gather "+str(test_capacity_index))
		test_capacity_stage=1
		print("PASS: complete paged eight-hero roster and eight 3D avatars")
		return
	if test_capacity_stage==1:
		if not capacity_chat_seen("Gather"): return
		if frame.world_counts!=[2,0,0,2,4]: return
		if player_art.size()!=frame.players.size(): return
		if test_capacity_index<5 and phase_now=="outpost":
			if me.p.distance_to(Sim.PASSES[4])>4.5 or not prompt().contains("full (4/4)"): return
			print("PASS: fifth entrant remained in Waystation and saw full-gate prompt")
		elif (test_capacity_index<5 and phase_now!="reservoir") or (test_capacity_index in [5,6] and phase_now!="frontier") or (test_capacity_index==7 and phase_now!="outpost"):
			test_fail("Incorrect zone in eight-hero split");return
		send_chat(Social.REALM,"Split "+str(test_capacity_index))
		test_capacity_stage=2
		test_capacity_page_before=hub_pages.completed
		print("PASS: observed eight realm members across three isolated zones")
		return
	if test_capacity_stage==2:
		if not capacity_chat_seen("Split"): return
		test_capacity_stage=3
		return
	if test_capacity_stage==3:
		if frame.world_counts!=[8,0,0,0,0] or phase_now!="outpost" or me.travel_lock>.05 or hub_pages.completed<=test_capacity_page_before or player_art.size()!=expected: return
		send_chat(Social.REALM,"Returned "+str(test_capacity_index))
		test_capacity_stage=4
		print("PASS: complete eight-hero paged roster restored after independent travel")
		return
	if test_capacity_stage==4 and capacity_chat_seen("Returned") and not departing:
		print("PASS: received all 24 authoritative realm messages during gather, split and return")
		request_exit()

func social_key(code:Key,character:=0):
	var key:=InputEventKey.new()
	key.physical_keycode=code
	key.keycode=code
	key.unicode=character
	key.pressed=true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	var released:=key.duplicate() as InputEventKey
	released.pressed=false
	Input.parse_input_event(released)
	Input.flush_buffered_events()

func social_type(message:String):
	for index in range(message.length()):
		var c:=message.unicode_at(index)
		var key:=KEY_SPACE if c==32 else KEY_0+c-48 if c>=48 and c<=57 else KEY_A+posmod(c-65,32)
		social_key(key,c)

func social_client_qa(phase_now:String,me:Dictionary,dt:float):
	if test_age>80:
		test_fail("Social client timed out at stage %d"%test_social_stage);return
	if test_social_done:
		if phase_now=="outpost" and not departing:
			if me.style in [1,3]:
				if not rally_markers.is_empty() or not rally_art.is_empty() or chat_records.any(func(e):return e.channel==Social.ZONE):
					test_fail("Nearby communication survived zone change");return
				if chat_records.size()!=3:
					test_fail("Realm chat did not survive travel");return
				print("PASS: travel removed nearby history and markers, retained realm messages")
				request_exit()
			else:
				test_social_age+=dt
				if test_social_age>7.5:
					if not rally_markers.is_empty() or not rally_art.is_empty(): test_fail("Rally expired but art remained");return
					print("PASS: rally beacon expired without changing progression")
					request_exit()
		return
	if test_social_stage==0:
		if frame.world_counts!=[1,0,0,0,2] or me.travel_lock>.05: return
		# Exercise the same composer shortcut, cancellation and real text widget.
		social_key(KEY_ENTER)
		if not chat_open or not chat_panel.visible or physical_move()!=Vector2.ZERO or not chat_panel.field.has_focus():
			test_fail("Chat composer not focused or movement not paused");return
		var before_action:=action_seq
		social_type("cancelled draft")
		if chat_panel.field.text!="cancelled draft" or action_seq!=before_action or journal_open or armory_open:
			test_fail("Native typing did not remain isolated from gameplay");return
		social_key(KEY_ESCAPE)
		if chat_open or not chat_panel.field.text.is_empty() or departing:
			test_fail("Escape failed to cancel chat safely");return
		social_key(KEY_ENTER)
		social_type("Local "+str(me.style))
		if chat_panel.field.text!="Local "+str(me.style) or action_seq!=before_action:
			test_fail("Native typed local message differs or affected combat");return
		social_key(KEY_ENTER)
		if chat_open: test_fail("Enter did not submit chat");return
		social_key(KEY_P)
		# Requests with invalid channel, control chars and too-soon duplicates.
		chat_intent.rpc_id(1,99,"invalid")
		chat_intent.rpc_id(1,Social.ZONE,"bad\nline")
		chat_intent.rpc_id(1,Social.ZONE,"spam")
		rally_intent.rpc_id(1)
		test_social_age=0
		test_social_stage=1
		return
	if test_social_stage==1:
		test_social_age+=dt
		if test_social_age<1.25: return
		social_key(KEY_ENTER)
		social_key(KEY_TAB)
		if chat_channel!=Social.REALM or chat_panel.mode.text!="REALM":
			test_fail("Chat channel selection failed");return
		social_type("Realm "+str(me.style))
		if chat_panel.field.text!="Realm "+str(me.style): test_fail("Native typed realm message differs");return
		social_key(KEY_ENTER)
		test_social_stage=2
		test_social_age=0
		return
	if test_social_stage==2:
		var local_styles:Array=[1,3] if me.style in [1,3] else [0]
		var local_records:Array=chat_records.filter(func(e):return e.channel==Social.ZONE)
		var global_records:Array=chat_records.filter(func(e):return e.channel==Social.REALM)
		if local_records.size()>local_styles.size() or global_records.size()>3 or rally_markers.size()>local_styles.size():
			test_fail("Cross-zone communication or spam leaked");return
		if local_records.size()!=local_styles.size() or global_records.size()!=3 or rally_markers.size()!=local_styles.size(): return
		for style in local_styles:
			if not local_records.any(func(e):return e.text=="Local "+str(style) and e.name=="Realm "+Sim.STYLES[style] and e.zone==current_zone()):
				test_fail("Local chat identity or payload incorrect");return
			if not rally_markers.values().any(func(e):return e.name=="Realm "+Sim.STYLES[style] and e.zone==current_zone() and rally_art.has(e.id) and is_instance_valid(rally_art[e.id])):
				test_fail("Local rally marker or authoritative name missing");return
		for style in [0,1,3]:
			if not global_records.any(func(e):return e.text=="Realm "+str(style) and e.name=="Realm "+Sim.STYLES[style]):
				test_fail("Global chat missing source identity");return
		# Open history shows exact literal text, without BBCode parsing.
		if test_social_age==0:
			social_key(KEY_ENTER)
			if not chat_panel.log.get_parsed_text().contains("Realm "+str(me.style)) or not chat_panel.log.get_parsed_text().contains("Local "+str(me.style)):
				test_fail("Rendered chat history missing messages");return
			social_key(KEY_ESCAPE)
		test_social_age+=dt
		if test_social_age<.4: return
		test_social_done=true
		test_social_age=0
		print("PASS: real chat composer, nearby-only messages and 3D rallies, realm-wide messages, spam rejected")

func reservoir_client_qa(phase_now:String,me:Dictionary):
	if phase_now=="reservoir":
		if not zone_reservoir or reservoir_art.is_empty():
			test_fail("Missing reservoir scene");return
		var stage:int=frame.reservoir_state
		if reservoir_art.gate.visible!=(stage in [Reservoir.READY,Reservoir.PUMPS]):
			test_fail("Floodgate art does not match authority");return
		for i in range(2):
			if reservoir_art.valves[i].lit.visible!=((int(frame.valve_mask)&(1<<i))!=0):
				test_fail("Timed valve art does not match authority");return
		if stage==Reservoir.PUMPS and not frame.foes.is_empty(): test_reservoir_pumps=true
		if stage==Reservoir.PUMPS and frame.valve_mask!=0 and frame.valve_time>0: test_reservoir_valve=true
		if stage==Reservoir.BOSS and frame.foes.values().any(func(e):return e.profile.id=="tideglass"): test_reservoir_boss=true
		if stage==Reservoir.FAILED:
			test_fail("Reservoir failed");return
		if stage==Reservoir.VICTORY and not test_reservoir_won:
			if not test_reservoir_pumps or not test_reservoir_valve or not test_reservoir_boss or frame.award_state!=1 or me.tidal!=test_realm_previous+1 or me.aether!=3*(test_realm_previous+1) or not me.field_contrib or not player_art.has(local_id()) or not player_art[local_id()].has_node("TideglassMedallion"):
				test_fail("Reservoir encounter or reward missing");return
			test_reservoir_won=true
			print("PASS: Tideglass guardians, timed valves, floodgate and custodian; durable reward and medallion")
	elif phase_now=="outpost" and test_reservoir_won:
		if me.tidal!=test_realm_previous+1 or me.aether!=3*(test_realm_previous+1):
			test_fail("Reservoir return lost progress");return
		if not departing:
			print("PASS: Tideglass auto-returned to waystation")
			request_exit()

func frontier_client_qa(phase_now:String,me:Dictionary,dt:float):
	if phase_now=="outpost" and not test_armory_checked:
		var shortcut:=InputEventKey.new()
		shortcut.pressed=true
		shortcut.physical_keycode=KEY_I
		input_event(shortcut)
		if not armory_open or journal_open or physical_move()!=Vector2.ZERO: test_fail("Satchel shortcut failed");return
		shortcut.physical_keycode=KEY_J
		input_event(shortcut)
		if not journal_open or armory_open: test_fail("Journal did not replace satchel");return
		shortcut.physical_keycode=KEY_I
		input_event(shortcut)
		if journal_open or not armory_open: test_fail("Satchel did not replace journal");return
		shortcut.physical_keycode=KEY_ESCAPE
		input_event(shortcut)
		if armory_open or not joined or not running: test_fail("Escape did not close satchel");return
		test_armory_checked=true
		print("PASS: separate realm I Inventory and J journal, Escape closes without leaving")
	if phase_now=="frontier":
		if not zone_frontier or frontier_art.is_empty():
			test_fail("Missing frontier scene");return
		var stage:int=frame.frontier_state
		if not frontier_art.states[stage].visible:
			test_fail("Ward visual stage mismatch");return
		if stage==Frontier.SURGE and not frame.foes.is_empty(): test_frontier_surge=true
		if stage==Frontier.BOSS and frame.foes.values().any(func(e):return e.profile.id=="heartwood"): test_frontier_boss=true
		if stage==Frontier.FAILED:
			test_fail("Public encounter timed out");return
		if stage==Frontier.VICTORY and not test_frontier_won:
			if not test_frontier_surge or not test_frontier_boss or frame.award_state!=1 or me.heartwood!=(test_realm_previous+1 if me.style==1 else 0) or me.field_contrib!=(me.style==1) or not player_art.has(local_id()) or player_art[local_id()].has_node("HeartwoodInsignia")!=(me.style==1) or (me.style!=1 and not Frontier.safe(me.p)) or me.aether!=(2 if me.style==1 else 0):
				test_fail("Public encounter stage, credit or insignia mismatch");return
			test_frontier_won=true
			print("PASS: frontier surge and colossus, personal reward and visible insignia" if me.style==1 else "PASS: frontier surge and colossus, safe witness not rewarded")
		if test_frontier_won and stage==Frontier.READY and not test_frontier_reset:
			test_frontier_reset=true
			print("PASS: frontier reformed while resident remained in zone")
	elif phase_now=="outpost" and test_frontier_reset:
		if not zone_outpost or me.heartwood!=(test_realm_previous+1 if me.style==1 else 0):
			test_fail("Frontier retreat lost personal progress");return
		if not test_armory_returned:
			test_armory_returned=true
			print("PASS: frontier returned individually to waystation")
		if can_use_armory(): armory_client_qa(me,dt)

func click_relic(item:int):
	var buttons:=HUD.armory_layout(hud.size)
	var rect:Rect2=buttons.stow if item==0 else buttons.buttons[item-1]
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=rect.get_center()
	input_event(click)
	test_armory_age=0.0

func armory_client_qa(me:Dictionary,dt:float):
	test_armory_age+=dt
	if test_armory_age>6: test_fail("Relic forge snapshot timed out");return
	var first:=test_realm_previous==0
	var target:=Gear.BULWARK if first else Gear.HEARTROOT
	if test_armory_step==0:
		var shortcut:=InputEventKey.new()
		shortcut.pressed=true
		shortcut.physical_keycode=KEY_E
		input_event(shortcut)
		if not armory_open: test_fail("E at Renn did not open the forge");return
		if me.style==1:
			click_relic(target)
		else:
			# Bypass the cosmetic disabled button: server must refuse.
			send_action(Gear.action_code(Gear.BULWARK))
			test_armory_age=0
		test_armory_step=1
		return
	if test_armory_age<.65: return
	if me.style!=1:
		if me.aether!=0 or me.relic!=0 or me.relics!=0 or player_art[local_id()].has_node("EquippedRelic"):
			test_fail("Insufficient-funds witness acquired equipment");return
		print("PASS: insufficient-funds forge request rejected by server")
		request_exit()
		return
	var wanted_mask:=1 if first else 5
	if test_armory_step==1:
		if me.relic!=target: return
		if me.aether!=0 or me.relics!=wanted_mask or me.max_hp!=Sim.base_hp(me.style)+Gear.health(target) or not player_art[local_id()].has_node("EquippedRelic") or int(player_art[local_id()].get_node("EquippedRelic").get_meta("item"))!=target:
			test_fail("Purchased relic effect, balance, or model mismatch");return
		print("PASS: real forge click spent two Aether, equipped persistent 3D relic")
		if first:
			request_exit()
			return
		click_relic(Gear.BULWARK)
		test_armory_step=2
	elif test_armory_step==2 and me.relic==Gear.BULWARK:
		if me.max_hp!=Sim.base_hp(me.style)+24 or me.aether!=0 or me.relics!=5:
			test_fail("Free swap changed currency or missed health bonus");return
		click_relic(0)
		test_armory_step=3
	elif test_armory_step==3 and me.relic==0:
		if player_art[local_id()].has_node("EquippedRelic") or me.max_hp!=Sim.base_hp(me.style):
			test_fail("Stowed equipment retained effect or art");return
		click_relic(Gear.HEARTROOT)
		test_armory_step=4
	elif test_armory_step==4 and me.relic==Gear.HEARTROOT:
		if me.relics!=5 or me.aether!=0:
			test_fail("Swapping owned relics consumed Aether");return
		print("PASS: owned relic swap and stow through UI, effects and model update without spending")
		request_exit()

func test_finish(code:=0):
	if running: leave()
	if is_instance_valid(g.sfx):
		g.sfx.stop()
		g.sfx.stream=null
	await get_tree().create_timer(.35).timeout
	get_tree().quit(code)

func test_fail(reason:String):
	push_error("NETWORK QA failed: "+reason)
	test_finish(1)
