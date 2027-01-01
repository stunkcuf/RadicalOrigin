from pathlib import Path
import shutil,re
base=Path('r135/base/game')
work=Path('r135/work/game')
fix=Path('r135/fixture')
fix.mkdir(exist_ok=True)
for name in ['eldryth_title.gd','faction_art.gd','water_surface.gdshader','release_info.gd']:
    shutil.copy((work if name=='eldryth_title.gd' else base)/name,fix/name)
shutil.copytree(base/'assets',fix/'assets',dirs_exist_ok=True)
def method(s,name):
    m=re.search(r'^(?:static )?func '+re.escape(name)+r'\([^\n]*\n(?:\t[^\n]*\n|\n)*',s,re.M)
    assert m, name
    return m.group().rstrip()+'\n\n'
game=(base/'game.gd').read_text()
sim=(base/'trial_sim.gd').read_text()
region=(base/'region_art.gd').read_text()
trial=(work/'trial_runtime.gd').read_text()
(fix/'sim_fixture.gd').write_text('extends RefCounted\n'+re.search(r'^const STYLES=.*$',sim,re.M).group()+'\n\n'+method(sim,'clean_name'))
(fix/'region_fixture.gd').write_text('extends RefCounted\n'+method(region,'gem'))
(fix/'controller.gd').write_text('''extends Node
const Title=preload("res://eldryth_title.gd")
const Sim=preload("res://sim_fixture.gd")
var g:Node3D
var identity={"name":"Preview Tester","people":0,"style":0}
var race_entry:OptionButton
var style_entry:OptionButton
var name_entry:LineEdit
var captured_identity:Dictionary={}
func join_eldryth(_address:Dictionary,chosen:Dictionary):
	captured_identity=chosen
	Title.column(g)
'''+''.join(method(trial,name) for name in ['create_traveler','identity_fields','selected_identity']))
(fix/'host.gd').write_text('''extends Node3D
const Title=preload("res://eldryth_title.gd")
const FactionArt=preload("res://faction_art.gd")
const TrialSim=preload("res://sim_fixture.gd")
const RegionArt=preload("res://region_fixture.gd")
var hero:Node3D
var world:Node3D
var cam:Camera3D
var ui:CanvasLayer
var overlay:Control
var active:=false
var overlay_can_resume:=false
var overlay_screen:=""
var motes: Array=[]
var mat_cache:Dictionary={}
func _ready():
	ui=CanvasLayer.new()
	add_child(ui)
	Title.stage(self)
func clear_world():
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world=Node3D.new()
	add_child(world)
	motes.clear()
func atmosphere(_index:int):
	cam=Camera3D.new()
	world.add_child(cam)
	cam.current=true
	cam.fov=64
	cam.far=220
func stop_camera_drag():
	pass
func main_menu():
	Title.column(self)
'''+''.join(method(game,name) for name in ['material','mesh','box','ball','cylinder','ring','node','remove_overlay','theme_for','label','button']))
(fix/'project.godot').write_text('''config_version=5
[application]
config/name="Isolated creation inspection source fixture"
[display]
window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
[rendering]
renderer/rendering_method="gl_compatibility"
''')
