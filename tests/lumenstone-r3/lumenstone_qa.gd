extends SceneTree
var count:=0
var failed:=0
var g:Node
var db:RefCounted
var ids:Dictionary={}
func _initialize():run.call_deferred()
func check(ok:bool,msg:String):
	count+=1
	if not ok:
		failed+=1
		push_error(msg)
func tris(mesh:ArrayMesh)->int:
	var n:=0
	for s in mesh.get_surface_count():n+=mesh.surface_get_array_index_len(s)/3
	return n
func part(scene:Node3D,name_:String)->MeshInstance3D:
	for m:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
		if str(m.name).to_lower().begins_with(name_):return m
	return null
func transact(id:int,op:String)->Dictionary:return db.transact(ids[id].hash,op)
func run():
	if not OS.get_environment("XDG_DATA_HOME").contains("lumenstone-isolated") or not "--isolated-local-qa" in OS.get_cmdline_user_args():quit(3);return
	var V=load("res://lumenstone_vein_r3.gd")
	var F=load("res://trail_commissions.gd")
	var Land=load("res://reach_art.gd")
	var Props=load("res://field_object.gd")
	var W=load("res://realm_world.gd")
	var base:="res://assets/lumenstone_r3/lumenstone-"
	var a:Node3D=load(base+"active-r3.glb").instantiate()
	var s:Node3D=load(base+"reforming-r3.glb").instantiate()
	var b:Node3D=load(base+"growth-r3.glb").instantiate()
	var h:=part(a,"host")
	var hs:=part(s,"host")
	var c:=part(a,"active crystal")
	var cg:=part(b,"active crystal")
	print("Exact groups ",h," ",hs," ",c," ",cg)
	check(V.build_cache(),"cache")
	if V.hosts.size()!=4 or V.growths.size()!=4:quit(2);return
	var exp_h:=[38998,19190,7658,3754]
	var exp_c:=[20628,8655,3900,1508]
	for i in 4:
		check(tris(V.hosts[i])==exp_h[i],"host triangle tier "+str(i))
		check(tris(V.growths[i])==exp_c[i],"growth triangle tier "+str(i))
		for mesh in [V.hosts[i],V.growths[i]]:
			var original:ArrayMesh=V.hosts[0] if mesh==V.hosts[i] else V.growths[0]
			check(mesh.get_surface_count()==original.get_surface_count(),"surface count")
			for j in mesh.get_surface_count():
				check(mesh.surface_get_material(j)==original.surface_get_material(j),"material resource identical")
				var arr:Array=mesh.surface_get_arrays(j)
				check(arr[Mesh.ARRAY_NORMAL].size()==arr[Mesh.ARRAY_VERTEX].size(),"normals")
				check(arr[Mesh.ARRAY_COLOR].size()==arr[Mesh.ARRAY_VERTEX].size(),"colors")
				check(arr[Mesh.ARRAY_TEX_UV].size()==arr[Mesh.ARRAY_VERTEX].size(),"UV")
	check(V.host_transform.is_equal_approx(V.relative(a,h)) and V.growth_transform.is_equal_approx(V.relative(a,c)),"exact pivots")
	if hs!=null:
		check(V.relative(a,h).is_equal_approx(V.relative(s,hs)),"spent host pivot")
		for j in h.mesh.get_surface_count():check(h.mesh.surface_get_arrays(j)==hs.mesh.surface_get_arrays(j),"spent exact host")
	if cg!=null:
		check(V.relative(a,c).is_equal_approx(V.relative(b,cg)),"growth pivot")
		for j in c.mesh.get_surface_count():check(c.mesh.surface_get_arrays(j)==cg.mesh.surface_get_arrays(j),"standalone exact growth")
	a.free();s.free();b.free()
	g=load("res://main.tscn").instantiate()
	root.add_child(g);g.clear_world();g.overlay.hide()
	var veins:Array=F.art(g,Land.height_at)
	check(veins.size()==21,"all 21 existing anchors")
	var crowd_tri:=0
	for i in veins.size():
		var d:Dictionary=veins[i]
		var v:Node3D=d.vein_r3
		F.update(veins,0)
		var p:Vector3=F.point(i);p.y=Land.height_at(p)
		check(d.root.position.is_equal_approx(p),"terrain ground anchor "+str(i))
		check(is_equal_approx(v.rotation.y, float(posmod(i,19))*.63),"unchanged heading")
		check(d.root.find_children("*","CollisionShape3D",true,false).is_empty(),"no new collision")
		check(v.terrain_fit.basis.is_orthonormal(),"rigid fit preserves geometry")
		check(v.terrain_fit.origin.y<=0. and v.terrain_fit.origin.y>=-.2551,"bounded base embed")
		for j in 10:
			var dist:float=[5.,15.,13.,11.,37.,35.,31.,57.,55.,51.][j]
			var expected:int=[0,1,1,0,2,2,1,3,3,2][j]
			v.evaluate(p+Vector3.RIGHT*dist)
			check(v.loaded and v.tier==expected,"LOD hysteresis "+str([i,j,v.tier]))
			check(v.host.mesh==V.hosts[expected] and v.growth.mesh==V.growths[expected],"shared meshes")
			check(v.host.transform.is_equal_approx(v.terrain_fit*V.host_transform) and v.growth.transform.is_equal_approx(v.terrain_fit*V.growth_transform),"shared fit preserves pivots")
		v.evaluate(p+Vector3.RIGHT*5.)
		var host_id:int=v.host.get_instance_id()
		var host_mesh:Resource=v.host.mesh
		var anchor:Transform3D=v.host.transform
		F.update(veins,1<<i)
		check(v.host.visible and not v.growth.visible and v.host.mesh==host_mesh and v.host.get_instance_id()==host_id and v.host.transform==anchor and d.label.text=="Vein reforming","only growth changes")
		F.update(veins,0)
		check(v.host.visible and v.growth.visible and v.host.get_instance_id()==host_id and v.host.mesh==host_mesh,"same host restored")
		v.evaluate(p+Vector3.RIGHT*75.)
		check(v.loaded and v.tier==3,"retain at 75")
		crowd_tri+=tris(v.host.mesh)+tris(v.growth.mesh)
		v.evaluate(p+Vector3.RIGHT*91.)
		check(not v.loaded and v.host.mesh==null and v.growth.mesh==null,"detach >90")
		v.evaluate(p+Vector3.RIGHT*75.)
		check(not v.loaded,"not load >74")
		v.evaluate(p+Vector3.RIGHT*73.)
		check(v.loaded and v.tier==3,"reload at 73")
		F.update(veins,-1)
		v.evaluate(p+Vector3.RIGHT*5.)
		check(not d.root.visible and not v.loaded,"hidden mask detach")
		var legacy:Dictionary=Props.veins(d.root,i)
		check(legacy.has("crystals") and legacy.has("spent") and not legacy.has("vein_r3"),"Waystation unchanged")
		legacy.crystals.free();legacy.spent.free()
		var lo:=0.
		var hi:=0.
		var sx:=0.
		var sz:=0.
		for k in 32:
			var dx:=cos(k*TAU/32.)*1.1
			var dz:=sin(k*TAU/32.)*1.1
			var dy:float=Land.height_at(p+Vector3(dx,0,dz))-p.y
			sx+=dx*dy/(16*1.21)
			sz+=dz*dy/(16*1.21)
		for k in 32:
			var edge:=p+Vector3(cos(k*TAU/32.),0,sin(k*TAU/32.))*1.1
			var dy:float=Land.height_at(edge)-p.y
			lo=minf(lo,dy);hi=maxf(hi,dy)
		var reslo:=0.
		var reshi:=0.
		for k in 32:
			var dx:=cos(k*TAU/32.)*1.1
			var dz:=sin(k*TAU/32.)*1.1
			var res:float=Land.height_at(p+Vector3(dx,0,dz))-p.y-dx*sx-dz*sz
			reslo=minf(reslo,res);reshi=maxf(reshi,res)
		var projected:Vector3=v.global_basis*v.terrain_fit.basis.y
		check(projected.dot(Vector3(-sx,1,-sz).normalized())>.99999,"fit normal matches terrain")
		check(is_equal_approx(v.terrain_residual,reshi-reslo),"measured curved terrain residual")
		print("anchor ",i," ",p," relief ",lo," to ",hi," slope ",v.terrain_slope," residual ",reslo," to ",reshi," fit base ",v.terrain_fit.origin.y)
	print("21 synthetic far submissions: ",crowd_tri," triangles vs ",21*(exp_h[0]+exp_c[0])," full detail; not GPU timing")
	# Canonical transactions and personal depletion masks for two independent identities.
	var store=load("res://realm_store.gd")
	db=store.new();check(db.open("user://lumenstone.json"),"isolated store")
	var world:RefCounted=W.new();world.realm_transact=transact
	var z:RefCounted=world.zones[0]
	for id in [2,3]:
		ids[id]=db.create("Lumen QA "+str(id),0,1)
		check(world.add_player(id,ids[id].profile.name,0,1),"fresh synthetic hero")
		var pl:Dictionary=world.players[id]
		world.apply_profile(pl,db.profiles[ids[id].hash]);pl.commission_owner=ids[id].hash
		pl.p=z.Camps.POINTS[0]+z.Camps.KEEPER_OFFSET;pl.travel_lock=0.
		check(z.field_use(pl) and pl.commission_active,"accept via server")
	var pl_a:Dictionary=world.players[2]
	var pl_b:Dictionary=world.players[3]
	for pl in [pl_a,pl_b]:pl.p=F.point(0);pl.hub_cd=0.
	check(z.field_use(pl_a) and pl_a.ore==1,"authoritative harvest")
	check(z.field_mask(pl_a)==1 and z.field_mask(pl_b)==0 and pl_b.ore==0,"personal mask no shared depletion")
	F.update(veins,z.field_mask(pl_a));var v:Node3D=veins[0].vein_r3
	v.evaluate(v.global_position+Vector3.RIGHT*5.)
	check(not v.growth.visible and v.host.visible,"accepted A mask displays spent")
	F.update(veins,z.field_mask(pl_b))
	check(v.growth.visible and v.host.visible,"accepted B mask displays available")
	pl_a.hub_cd=0.;check(z.field_use(pl_a) and pl_a.ore==1,"repeat no ore")
	check(z.field_use(pl_b) and pl_b.ore==1,"B can independently harvest")
	for i in [1,2]:
		pl_a.p=F.point(i);pl_a.hub_cd=0.
		check(z.field_use(pl_a) and pl_a.ore==i+1,"gather next ore")
	pl_a.p=z.Camps.POINTS[0]+z.Camps.FORGE_OFFSET;pl_a.hub_cd=0.
	check(z.field_use(pl_a) and pl_a.seal==1 and pl_a.ore==0,"forge seal")
	pl_a.p=z.Camps.POINTS[0]+z.Camps.KEEPER_OFFSET;pl_a.hub_cd=0.
	check(z.field_use(pl_a) and not pl_a.commission_active and pl_a.commissions==1,"deliver commission")
	var cell:Vector2i=Vector2i.ZERO
	var found:=false
	for x in range(-40,41):
		if found:break
		for y in range(-45,-5):
			cell=Vector2i(x,y)
			if z.Veins.valid(cell):found=true;break
	check(found,"valid generated wilderness cell")
	if found:
		var dynamic:Dictionary=F.deposit(g,z.Veins.point(cell),Land.height_at,cell.x+cell.y)
		dynamic.root.show()
		var dyn:Node3D=dynamic.vein_r3
		dyn.evaluate(dyn.global_position+Vector3.RIGHT*5.)
		check(dyn.host.mesh==V.hosts[0] and dyn.growth.visible,"dynamic vein approved mesh")
		pl_b.p=z.Veins.point(cell);pl_b.hub_cd=0.
		check(z.field_use(pl_b) and pl_b.ore==2,"dynamic authoritative harvest")
		Props.state(dynamic,false)
		check(dyn.host.visible and not dyn.growth.visible,"dynamic spent render")
		pl_b.hub_cd=0.
		check(z.field_use(pl_b) and pl_b.ore==2,"dynamic repeat denied")
		dynamic.root.queue_free()
	var cold:RefCounted=store.new()
	check(cold.open("user://lumenstone.json") and cold.profiles==db.profiles,"cold durable reward")
	print("LUMENSTONE R3: ",count-failed,"/",count," checks. Ore A/B ",pl_a.ore,"/",pl_b.ore," A commissions ",pl_a.commissions)
	g.queue_free();await process_frame;await process_frame
	quit(0 if failed==0 else 2)
