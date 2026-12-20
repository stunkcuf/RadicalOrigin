extends RefCounted
const Site=preload("res://capital_beacon_site.gd")
const ApprovedMesh=preload("res://assets/world/capital-beacon-v1.glb")
## Approved GLB unchanged; the separately approved light beam is replicated
## using the same dimensions from the private playable preview.
static func mount(parent:Node3D)->Node3D:
	if not Site.enabled:return null
	var root:=Node3D.new()
	root.name="CapitalBeaconApprovedV1"
	parent.add_child(root)
	root.position=Site.CENTER+Vector3.UP*Site.BASE_Y
	var model:=ApprovedMesh.instantiate() as Node3D
	model.name="ApprovedBeaconV1"
	root.add_child(model)
	for part in model.find_children("*","MeshInstance3D",true,false):
		part.visibility_range_end=810.
	var beam:=MeshInstance3D.new()
	var geometry:=CylinderMesh.new()
	geometry.top_radius=.145
	geometry.bottom_radius=.145
	geometry.height=30.
	geometry.radial_segments=12
	beam.mesh=geometry
	beam.name="ApprovedPreviewBeam"
	beam.position.y=65.2
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color(1.,.74,.26)
	material.emission_enabled=true
	material.emission=material.albedo_color
	material.emission_energy_multiplier=4.
	material.roughness=.35
	beam.material_override=material
	beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visibility_range_end=810.
	root.add_child(beam)
	return root
