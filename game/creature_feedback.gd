extends RefCounted
## Original procedural creature audio and short-lived impact presentation.
## This module never chooses a target, applies damage or edits authority state.

const SPECIES_TONE={
	"forest":72.0,"dusk":96.0,"relay":168.0,"shore":112.0,
	"astral":246.0,"mitpal":82.0,"warden":58.0,"vault":68.0,
	"tideglass":128.0,"heartwood":64.0
}
const SPECIES_COLOR={
	"forest":"#9fca78","dusk":"#d39bc8","relay":"#8fc8ff",
	"shore":"#7edbd5","astral":"#d7a5ff","mitpal":"#efbd6d",
	"warden":"#ff875d","vault":"#73e4df","tideglass":"#9eefff",
	"heartwood":"#a8e5ad"
}
static var streams:Dictionary={}

static func species(n:Node3D)->String:
	return String(n.get_meta("encounter_species","forest"))

static func color_for(kind:String)->Color:
	return Color(String(SPECIES_COLOR.get(kind,"#ffc37d")))

static func stream_for(kind:String,event:String)->AudioStreamWAV:
	var key:=kind+":"+event
	if streams.has(key): return streams[key]
	var rate:=22050
	var duration:=.28 if event=="hit" else .52 if event=="warn" else .72
	var count:=int(rate*duration)
	var data:=PackedByteArray()
	data.resize(count*2)
	var base:float=float(SPECIES_TONE.get(kind,105.0))
	var seed:int=abs(hash(kind+event))%65535+1
	for i in range(count):
		var t:=float(i)/float(rate)
		var u:=t/duration
		seed=(seed*1103515245+12345)&0x7fffffff
		var noise:float=(float(seed&65535)/32767.5-1.0)
		var env:=pow(maxf(0.0,1.0-u),2.2)
		var wave:=0.0
		if event=="warn":
			var sweep:=base*(.72+u*1.20)
			wave=(sin(TAU*sweep*t)+.38*sin(TAU*sweep*2.01*t))*env
		elif event=="defeat":
			var fall:=base*(1.65-u*.92)
			wave=(sin(TAU*fall*t)+.45*sin(TAU*fall*.49*t)+noise*.18)*env
		else:
			wave=(sin(TAU*base*1.7*t)+noise*.55)*exp(-t*18.0)
		# Mechanical and crystalline families retain recognizable timbres.
		if kind in ["relay","mitpal","warden"]: wave+=sin(TAU*base*4.0*t)*env*.22
		elif kind in ["astral","shore","vault","tideglass"]: wave+=sin(TAU*base*2.51*t)*env*.28
		data.encode_s16(i*2,int(clampf(wave,-1.0,1.0)*24500.0))
	var audio:=AudioStreamWAV.new()
	audio.format=AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate=rate
	audio.data=data
	streams[key]=audio
	return audio

static func play_at(g:Node,p:Vector3,kind:String,event:String):
	# Dedicated/headless processes have no listener. Avoid retaining silent
	# AudioStreamPlayer3D nodes under dummy audio drivers during long QA runs.
	if DisplayServer.get_name()=="headless": return
	var loudness:float=float(g.get("volume"))
	if loudness<=0.0 or not is_instance_valid(g.world): return
	var player:=AudioStreamPlayer3D.new()
	player.name="Creature"+event.capitalize()
	player.position=p
	player.stream=stream_for(kind,event)
	player.volume_db=linear_to_db(clampf(loudness,0.02,1.0))
	player.max_distance=30.0
	player.unit_size=3.0
	player.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	g.world.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

static func burst(g:Node,p:Vector3,kind:String,event:String):
	if not is_instance_valid(g.world): return
	var tint:=color_for(kind)
	var root:Node3D=g.node(g.world,p)
	root.name="Creature"+event.capitalize()+"FX"
	root.set_meta("creature_feedback",event)
	var count:=6 if event=="hit" else 11
	for i in range(count):
		var a:=TAU*float(i)/float(count)
		var shard:Node3D=g.box(root,Vector3(0,.10,0),Vector3(.055,.18,.055),tint,true)
		shard.rotation=Vector3(a*.23,a,a*.51)
		var reach:=.72 if event=="hit" else 1.65
		var lift:=.28+float(i%3)*.26
		var tween:=shard.create_tween().set_parallel()
		tween.tween_property(shard,"position",Vector3(sin(a)*reach,lift,cos(a)*reach),.28 if event=="hit" else .55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(shard,"scale",Vector3.ONE*.04,.22 if event=="hit" else .45).set_delay(.10)
	var ring:Node3D=g.ring(root,Vector3(0,-p.y+.14,0),.78 if event=="hit" else 1.5,tint)
	ring.scale=Vector3(.24,.45,.24)
	ring.create_tween().tween_property(ring,"scale",Vector3(1.0,.45,1.0),.25 if event=="hit" else .52)
	g.effects.append({"n":root,"t":.38 if event=="hit" else .72})

static func hit(g:Node,n:Node3D):
	var now:=Time.get_ticks_msec()
	if now-int(n.get_meta("creature_hit_sound",0))>90:
		n.set_meta("creature_hit_sound",now)
		play_at(g,n.position,species(n),"hit")
	n.set_meta("creature_hurt_until",float(g.clock)+.22)
	burst(g,n.position+Vector3(0,minf(float(n.get_meta("plate_height",2.2))*.48,1.55),0),species(n),"hit")

static func warn(g:Node,n:Node3D):
	play_at(g,n.position,species(n),"warn")
	n.set_meta("creature_warn_until",float(g.clock)+.52)

static func defeat(g:Node,n:Node3D):
	var kind:=species(n)
	play_at(g,n.position,kind,"defeat")
	burst(g,n.position+Vector3(0,minf(float(n.get_meta("plate_height",2.2))*.42,1.45),0),kind,"defeat")
