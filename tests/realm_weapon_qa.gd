extends SceneTree
const S=preload("res://trial_sim.gd")
const W=S.Weapon
const B=preload("res://realm_inventory.gd")
func _initialize(): call_deferred("run")
func fail(why:String): push_error(why);quit(2)
func run():
	if not "--isolated-local-qa" in OS.get_cmdline_user_args() or not OS.get_environment("XDG_DATA_HOME").contains("weapon-qa-"): fail("Isolated data required");return
	var sim:=S.new()
	sim.add_player(1,"Rook",0,0)
	var p:Dictionary=sim.players[1]
	for style in range(4):
		p.style=style
		for n in range(3):
			for achievement in ["none","clears","heartwood","tidal"]:
				p.commissions=n
				for key in ["clears","heartwood","tidal"]: p[key]=int(key==achievement)
				var expected:=0 if n<2 else 1 if achievement=="none" else 2
				if W.tier(p)!=expected or not is_equal_approx(W.factor(p),1.+.01*W.BONUS[expected]): fail("Earned threshold");return
				var items:=B.equipment(p,3046)
				var old:=B.equipment(p,3045)
				if items.size()!=old.size()+1 or items.back().id!="weapon" or items.back().tier!=expected or items.back().title!=W.title(style,expected) or items.back().status!="Equipped": fail("Catalog projection");return
	var g:Node3D=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	for people in range(5):
		for style in range(4):
			var actor:Node3D=g.FactionArt.create(g,Vector3.ZERO,people,S.STYLES[style])
			var handle:=actor.get_node(W.PATH)
			var meshes:=handle.find_children("*","MeshInstance3D",true,false)
			if meshes.is_empty(): fail("Missing weapon mesh");return
			for rank_ in [0,1,2,1,0]:
				W.equip(actor,rank_)
				var count:=0
				for mesh in meshes:
					for surface in range(mesh.mesh.get_surface_count()):
						if mesh.get_surface_override_material(surface)!=null: count+=1
				if (rank_>0 and count<=0) or (rank_==0 and count!=0) or handle.get_meta("weapon_tier")!=rank_: fail("Material tier/reversion: %d %d %d changes %d"%[people,style,rank_,count]);return
			actor.free()
	print("PASS: starter/Wayfarer/Resonant thresholds and old-realm compatibility, independent equipped slot, all 20 race/class weapon mesh material tiers and restoration")
	g.queue_free()
	await process_frame
	quit()
