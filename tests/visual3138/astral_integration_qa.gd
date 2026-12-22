extends SceneTree
## The exact approved clip is exercised through the production EnemyArt entry
## point and the unchanged packed multiplayer cast schema, with isolated saves.
const Art=preload("res://enemy_art.gd")
const C=preload("res://enemy_combat.gd")
const P=preload("res://trial_protocol.gd")
const Sim=preload("res://trial_sim.gd")
const Legacy=preload("fixtures/legacy_trial_protocol_3087.gd")
const Driver=preload("res://astral_motion.gd")
var g:Node
var checks:=0
var failures:=0

func check(ok:bool,message:String):
	checks+=1
	if not ok:
		failures+=1
		push_error(message)

func _initialize(): call_deferred("run")

func cast_packet(kind:String,enraged:bool,progress:float)->Dictionary:
	var sim:=Sim.new()
	sim.phase="wave";sim.wave=2
	var origin:=Vector3(0,0,3)
	var c:=C.cast(kind,origin,Vector3.ZERO,enraged)
	sim.foes={1:{"id":1,"p":origin,"hp":90.,"max_hp":100.,"yaw":0.,"profile":C.profile(4,1 if kind=="lance" else 0),"sequence":1,"cast":c,"wind":c.duration*(1.-progress)}}
	var packet:=P.encode(sim.snapshot())
	check(packet[2][0][0].size()==5 and packet[2][0][1].size()==11,"Legacy wire row width")
	var frame:=P.decode(packet)
	if frame.is_empty(): return {}
	return frame.foes[1]

func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not Driver.enabled():
		push_error("Isolated preview flags required");quit(2);return
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	if not is_instance_valid(g.world):g.world=g.node(g,Vector3.ZERO)
	var np:Node3D=Art.create(g,Vector3.ZERO,C.profile(4,0))
	var rig:=np.get_node("EncounterRig") as Node3D
	if not rig.get_meta("approved_astral_r2",false):
		push_error("Approved rig unavailable");quit(2);return
	var model:=rig.get_node("ApprovedAstralR2") as Node3D
	var skel:Skeleton3D=rig.get_meta("astral_skeleton")
	var anim:AnimationPlayer=rig.get_meta("astral_animator")
	check(skel.get_bone_count()==32,"32 original bones")
	check(model.basis.z.is_equal_approx(Vector3.FORWARD),"Reviewed +Z model rotated into game's -Z heading")
	for clip in Driver.CLIPS:
		check(anim.has_animation(clip),"Missing clip "+clip)
		check(is_equal_approx(anim.get_animation(clip).length,2. if clip=="Idle" else 38./60. if clip=="Walk" else 1.),"Clip length "+clip)
	var meshes:=model.find_children("*","MeshInstance3D",true,false)
	var faces:=0;var surfaces:=0;var textured:=0;var lod:=0
	for part in meshes:
		var mesh:Mesh=part.mesh
		surfaces+=mesh.get_surface_count()
		check(part.skin!=null,"Unskinned original part")
		for i in range(mesh.get_surface_count()):
			if not mesh.get("_surfaces")[i].get("lods",[]).is_empty():lod+=1
			var a:=mesh.surface_get_arrays(i)
			faces+=a[Mesh.ARRAY_INDEX].size()/3
			var mat:=mesh.surface_get_material(i) as StandardMaterial3D
			if mat!=null and mat.albedo_texture!=null: textured+=1
	check(meshes.size()==32 and faces==40618 and surfaces==107 and textured==99,"Exact approved geometry and textures")
	print("GEOMETRY: ",faces," triangles / ",surfaces," surfaces / ",textured," textured surfaces / ",meshes.size()," skinned meshes / ",lod," LOD surfaces")
	check(lod>0,"Generated import LODs")
	var now:=1.
	for kind in ["lance","pulse"]:
		for enraged in [false,true]:
			var e:=cast_packet(kind,enraged,.5)
			check(not e.is_empty(),"Legacy decode accepted")
			var prefix:=Driver.prefix(kind)
			var old_pos:=np.position
			var start_bones:Array=[]
			Art.animate(np,now,"wind",0.,false,e.cast.kind)
			for b in range(skel.get_bone_count()): start_bones.append(skel.get_bone_pose(b))
			Art.animate(np,now+.1,"wind",.5,false,e.cast.kind)
			check(rig.get_meta("astral_clip")==prefix+"_Windup" and is_equal_approx(rig.get_meta("astral_sample"),.5),"Exact decoded windup sample")
			var changed:=false
			for b in range(skel.get_bone_count()):
				if not skel.get_bone_pose(b).is_equal_approx(start_bones[b]): changed=true
			check(changed,"Actual bone poses move")
			check(np.position.is_equal_approx(old_pos),"Server root untouched")
			check(C.contains(e.cast,e.cast.center) and not C.contains(e.cast,Vector3(20,0,20)),"Authority footprint unchanged")
			Art.animate(np,now+.2,"wind",.98,false,e.cast.kind)
			Art.animate(np,now+.25,"idle")
			check(rig.get_meta("astral_clip")=="Idle","Late cancellation does not fabricate a strike")
			Art.animate(np,now+.25,"strike",0.,false,kind,e.cast.recover)
			check(rig.get_meta("astral_clip")==prefix+"_Recover" and is_zero_approx(rig.get_meta("astral_sample")),"Explicit completed cast goes into corresponding recovery")
			Art.animate(np,now+.25+float(e.cast.recover)*.5,"strike",0.,false,kind,e.cast.recover*.5)
			check(is_equal_approx(rig.get_meta("astral_sample"),.5),"Authority recovery timing")
			Art.animate(np,now+.3+float(e.cast.recover),"idle")
			check(rig.get_meta("astral_clip")=="Idle","Recovery ends")
			now+=4.
			Art.animate(np,now,"wind",.25,false,e.cast.kind)
			Art.animate(np,now+.01,"idle")
			check(rig.get_meta("astral_clip")=="Idle","Early remote cancellation does not strike")
			now+=2.
	# Offline explicitly finished strike, even without an inferred late packet.
	var e:=cast_packet("pulse",false,.35)
	Art.animate(np,now,"wind",.35,false,e.cast.kind)
	Art.animate(np,now+.01,"strike",0.,false,"pulse",1.70)
	check(rig.get_meta("astral_clip")=="Collapse_Recover","Explicit offline strike")
	# A moved root interrupts recovery so directed travel is not foot-sliding.
	np.position.z-=.1
	Art.animate(np,now+.03,"move")
	check(rig.get_meta("astral_clip")=="Walk","Travel interrupts recovery")
	var begin:float=rig.get_meta("astral_phase")
	for i in range(38):
		np.position.z-=2.8/60.
		Art.animate(np,now+.05+float(i)/60.,"idle")
	check(absf(wrapf(float(rig.get_meta("astral_phase"))-begin,-.5,.5))<.003,"One 1.7733m gait cycle on interpolated idle flags")
	Art.animate(np,now+1.,"idle")
	check(rig.get_meta("astral_clip")=="Idle","Stopped travel becomes idle")
	np.position.z+=12.
	Art.animate(np,now+1.01,"move")
	check(is_zero_approx(rig.get_meta("astral_phase")) and rig.get_meta("astral_clip")=="Idle","Network correction does not wind walk cycle")
	# Real authority resolves both casts; no added combat pause, packet row
	# expansion or invented recovery when an old snapshot lacks the receipt.
	for kind in ["lance","pulse"]:
		var sim:=Sim.new();sim.realm=true;sim.phase="outpost"
		check(sim.add_player(2,"Astral Test",0,1),"Real resident")
		sim.phase="wave";sim.wave=1
		var p:Dictionary=sim.players[2]
		p.ready=true;p.p=Vector3(0.,0.,1.)
		var at:=Vector3(0.,0.,3.)
		var foe:Dictionary={"id":701,"profile":C.profile(4,1 if kind=="lance" else 0),"p":at,"home":at,"site":0,"alert":true,"hp":300.,"max_hp":300.,"yaw":0.,"cast":C.cast(kind,at,p.p),"wind":.05,"cd":2.,"sequence":1}
		sim.foes={701:foe}
		var hp:float=p.hp
		sim.step()
		check(foe.cast.is_empty() and foe.has("astral_release") and p.hp<hp,"Actual locked "+kind+" resolves and damages")
		var packet:=P.encode(sim.snapshot())
		var data:=P.decode(packet)
		var old:=Legacy.decode(packet)
		check(not data.is_empty() and data.foes[701].astral_release.kind==kind,"Actual receipt round trip")
		check(not old.is_empty() and old.foes[701].cast.is_empty() and not old.foes[701].has("astral_release"),"Exact 3087 ignores presentation marker")
		check(packet[2][0][0].size()==5 and packet[2][0][1].size()==11,"Unchanged wire row")
		var row:PackedFloat32Array=packet[2][0][1]
		var saved:=row.duplicate()
		row[9]=2.;packet[2][0][1]=row
		check(P.decode(packet).is_empty(),"Oversized receipt rejected")
		row=saved.duplicate();row[8]=4.;packet[2][0][1]=row
		check(P.decode(packet).is_empty(),"Wrong attack kind rejected")
		row=saved.duplicate();row[7]=0.;row[8]=0.;row[9]=0.;packet[2][0][1]=row
		check(not P.decode(packet).is_empty() and not P.decode(packet).foes[701].has("astral_release"),"Old inactive row accepted")
		# Actual normal pursuit still moves after cast, despite its appearance receipt.
		p.p=Vector3(0.,0.,-4.)
		sim.step()
		check(foe.p.distance_to(at)>0. and foe.astral_release.remaining<Driver.duration(kind),"Normal pursuit and timer unchanged")
	np.free()
	# Multi-creature CPU-only pose cost; this is not a GPU/FPS benchmark.
	var actors:Array=[]
	for i in range(8): actors.append(Art.create(g,Vector3(i*4,0,0),C.profile(4,i%3)))
	var st:=Time.get_ticks_usec()
	for f in range(240):
		var clock:=float(f)/60.
		for i in range(actors.size()):
			var n:Node3D=actors[i]
			if i%3==0:
				n.position.z-=2.8/60.
				Art.animate(n,clock,"move")
			elif i%3==1: Art.animate(n,clock,"wind",fposmod(clock,1.))
			else: Art.animate(n,clock,"idle")
	var elapsed:=float(Time.get_ticks_usec()-st)/1000.
	for n in actors:
		var r:Node3D=n.get_node("EncounterRig")
		check(r.get_meta("astral_skeleton").get_bone_count()==32,"Independent rigs")
		n.free()
	print("CPU ONLY: eight independent rigs, 1,920 updates, ",elapsed,"ms total, ",elapsed/240.,"ms per eight-rig batch; ",faces*8," source triangles, ",surfaces*8," source surfaces")
	print("RESULT ",checks-failures,"/",checks," passed")
	g.queue_free()
	await process_frame
	quit(0 if failures==0 else 2)
