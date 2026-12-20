extends RefCounted
## Local, opt-in QA bundle. No network request, identity token, player names,
## chat, peer IDs, account key, or install directory in the text report.
const FOLDER="user://bug_reports"
const VERSION=1
const COOLDOWN_MS=5000
const Sim=preload("res://trial_sim.gd")
const Release=preload("res://release_info.gd")

static func coords(p:Vector3)->Array:
	return [snappedf(p.x,.1),snappedf(p.z,.1)]

static func assemble(t)->Dictionary:
	var frame:Dictionary=t.frame
	var me:Dictionary=frame.get("players",{}).get(t.local_id(),{})
	if me.is_empty():return {}
	var phase:String=frame.get("phase","unknown")
	var p:Vector3=me.p
	var result:Dictionary={"format":VERSION,"captured_utc":Time.get_datetime_string_from_system(true)+"Z","client_build":Release.BUILD,
		"realm_build":t.realm_build,"mode":"local" if is_instance_valid(t.local_root) else "shared",
		"phase":phase,"zone":t.current_zone(),"position_xz_m":coords(p),"snapshot_tick":int(frame.get("tick",-1)),
		"snapshot_age_ms":roundi(maxf(0.,t.last_snapshot_age)*1000.),"link_stalled":t.link_stalled,
		"client_fps":Engine.get_frames_per_second(),"viewport_px":[int(t.get_viewport().get_visible_rect().size.x),int(t.get_viewport().get_visible_rect().size.y)],
		"people":int(me.people),"class":Sim.STYLES[me.style],"health":[snappedf(me.hp,.1),snappedf(me.max_hp,.1)],
		"route":t.current_route(),"commissions":[int(me.commissions),bool(me.commission_active),int(me.ore),int(me.seal)],
		"expedition_clears":int(me.expeditions),"heartwood_clears":int(me.heartwood),"tidal_clears":int(me.tidal),
		"mastery":t.advancement.duplicate(),"supplies":t.supplies.duplicate(),"chest":me.get("armor",[]).duplicate(),
		"weapon":me.get("weapon_choice",[]).duplicate(),"cooldowns_s":[snappedf(me.basic,.05),snappedf(me.power,.05),snappedf(me.heal,.05),snappedf(me.dodge,.05)],
		"nearby_heroes":maxi(0,frame.get("players",{}).size()-1),"nearby_foes":frame.get("foes",{}).size()}
	if t.realm_build>=Sim.Resonance.BUILD and me.get("resonance",-1) in [0,1,2,3,4]:
		result["resonance"]=Sim.Resonance.NAMES[int(me.resonance)]
	if phase=="outpost":
		result["area"]=Sim.Land.title(p,t.modern_crossings())
		var dispatch:Dictionary=t.dispatch_view
		if not dispatch.is_empty():
			result["dispatch"]={"route":int(dispatch.route),"stage":int(dispatch.stage),"seconds":int(dispatch.seconds),"near":int(dispatch.near)}
	var foe:Dictionary=t.selected_target()
	if not foe.is_empty():
		result["target"]={"name":Sim.Target.name_for(foe,phase),"position_xz_m":coords(foe.p),"health":[snappedf(foe.hp,.1),snappedf(foe.max_hp,.1)],"range_m":snappedf(p.distance_to(foe.p),.1)}
	# Whitelist numeric receipt fields rather than serializing an arbitrary
	# snapshot or combat log. Never include raw network or admission packets.
	var receipt:Dictionary=t.last_combat_report
	if not receipt.is_empty() and int(receipt.get("zone",-1))==t.current_zone():
		var allowed:Dictionary={}
		for key in ["sequence","skill","result","damage","hits","kills"]:
			if receipt.has(key) and (receipt[key] is int or receipt[key] is float):allowed[key]=receipt[key]
		result["last_combat_receipt"]=allowed
	return result

static func save(t,folder:=FOLDER)->Dictionary:
	var report:=assemble(t)
	if report.is_empty():return {"ok":false}
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK:return {"ok":false}
	var stem:="eldryth-%d-%d"%[int(Time.get_unix_time_from_system()),Time.get_ticks_usec()]
	var screenshot:=""
	# A real player can choose to attach this local PNG later. Rendered names
	# and HUD may appear in it; do not copy/upload the image automatically.
	if DisplayServer.get_name()!="headless":
		var viewport:Viewport=t.get_viewport()
		var tex:=viewport.get_texture()
		if tex!=null:
			var pixels:=tex.get_image()
			if pixels!=null and not pixels.is_empty() and pixels.save_png(folder.path_join(stem+".png"))==OK:
				screenshot=stem+".png"
	report["screenshot"]=screenshot if not screenshot.is_empty() else "unavailable"
	var body:=JSON.stringify(report,"  ")+"\n"
	var path:=folder.path_join(stem+".json")
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:
		if not screenshot.is_empty():DirAccess.remove_absolute(ProjectSettings.globalize_path(folder.path_join(screenshot)))
		return {"ok":false}
	file.store_string(body)
	file.flush()
	var ok:=file.get_error()==OK
	file.close()
	if not ok:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if not screenshot.is_empty():DirAccess.remove_absolute(ProjectSettings.globalize_path(folder.path_join(screenshot)))
		return {"ok":false}
	var copied:=DisplayServer.get_name()!="headless"
	if copied:DisplayServer.clipboard_set(body)
	return {"ok":true,"file":path,"screenshot":screenshot,"copied":copied}
