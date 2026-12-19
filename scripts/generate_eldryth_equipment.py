"""Original Radical Origins Arms of Eldryth collection.
Run: blender -b -t 2 --python scripts/generate_eldryth_equipment.py -- game/assets/equipment
Coordinates are Blender X/Z silhouette, +Y front. Export glTF Y-up.
No external textures, models, or generator services.
"""
import bpy
import math
from pathlib import Path
import sys

out = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
out.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

def mat(name, color, metallic=.15, roughness=.52, emission=0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Metallic"].default_value = metallic
    p.inputs["Roughness"].default_value = roughness
    if emission:
        p.inputs["Emission Color"].default_value = (*color, 1)
        p.inputs["Emission Strength"].default_value = emission
    return m

steel = mat("Moon alloy", (.37,.52,.60), .55)
edge = mat("Polished moon alloy", (.75,.84,.86), .65, .35)
dark = mat("Night alloy", (.047,.08,.12), .40)
gold = mat("Old sun bronze", (.63,.34,.13), .6)
cloth = mat("Ink hide", (.075,.042,.058), .0, .85)
cyan = mat("Lumen crystal", (.08,.72,.85), .1, .28, 1.1)
violet = mat("Veilglass", (.43,.13,.75), .1, .32, 1.0)
amber = mat("Sun amber", (.98,.44,.07), .1,.32, .85)
mint = mat("Dawn crystal", (.18,.89,.49), .1,.3, .9)

def prism(name, profile, depth, y, face, rim, bevel=.012):
    # Use a counterclockwise outline in X/Z, and recalculate face normals.
    n = len(profile)
    verts = [(x,y-depth/2,z) for x,z in profile] + [(x,y+depth/2,z) for x,z in profile]
    faces = [tuple(range(n)),tuple(reversed(range(n,2*n)))] + [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(face)
    obj.data.materials.append(rim)
    for poly in obj.data.polygons:
        poly.material_index = 0 if poly.index < 2 else 1
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    if bevel:
        b = obj.modifiers.new("Forged bevel","BEVEL")
        b.width=bevel
        b.segments=1
        b.material=1
        bpy.ops.object.modifier_apply(modifier=b.name)
    obj.select_set(False)
    return obj

def diamond(name,x,z,rx,rz,y,depth,material,bevel=.006):
    return prism(name,[(x-rx,z),(x,z-rz),(x+rx,z),(x,z+rz)],depth,y,material,material,bevel)

def bar(name,x,z,rx,rz,y,depth,material):
    return prism(name,[(x-rx,z-rz),(x+rx,z-rz),(x+rx,z+rz),(x-rx,z+rz)],depth,y,material,material,.008)

def cylinder(name,z,radius,depth,material,y=0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=10,radius=radius,depth=depth,location=(0,y,z))
    o=bpy.context.object
    o.name=name
    o.data.materials.append(material)
    o.select_set(False)
    return o

def grip(staff=False):
    cylinder("Leather grip", -.055,.064,.33,cloth)
    for z in [-.19,-.115,-.04,.035,.11]:
        cylinder("Grip binding",z,.075,.024,dark if staff else gold)
    cylinder("Pommel",-.25,.095,.085,gold)

def facet(name,z,r,half_height,material,y=0):
    v=[(0,y,z+half_height),(r,y,z),(0,y+r,z),(-r,y,z),(0,y-r,z),(0,y,z-half_height)]
    f=[(0,1,2),(0,2,3),(0,3,4),(0,4,1),(5,2,1),(5,3,2),(5,4,3),(5,1,4)]
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(v,[],f); mesh.update()
    o=bpy.data.objects.new(name,mesh); bpy.context.collection.objects.link(o); o.data.materials.append(material)

def shaft():
    cylinder("Alloy shaft",.35,.055,1.62,dark)
    grip(True)
    for z in [.22,.79,1.03]:
        cylinder("Forged collar",z,.092,.095,gold)
    for y in [-.057,.057]:
        bar("Shaft inlay",0,.56,.018,.25,y,.018,steel)

def blade():
    grip()
    prism("Broad tempered blade",[(-.125,.16),(-.16,.45),(-.13,.87),(-.085,1.02),(0,1.18),(.085,1.02),(.13,.87),(.16,.45),(.125,.16)],.102,0,steel,edge,.023)
    prism("Guard",[(-.28,.26),(-.23,.12),(-.08,.08),(.08,.08),(.23,.12),(.28,.26),(.18,.22),(0,.17),(-.18,.22)],.14,0,gold,edge,.016)
    for sign in [-1,1]:
        prism("Blade channel",[(-.047,.23),(-.04,.81),(0,.99),(.04,.81),(.047,.23)],.016,sign*.059,dark,edge,.004)
        for z in [.35,.52,.69]:
            diamond("Amber inlay",0,z,.024,.065,sign*.069,.018,amber)
    facet("Pommel stone",-.29,.076,.09,amber)

def rogue():
    grip()
    prism("Veil crescent",[(-.07,.1),(-.18,.33),(-.08,.66),(.11,.84),(.26,.88),(.12,.70),(.025,.46),(.09,.27),(.085,.1)],.09,0,steel,edge,.021)
    prism("Hooked knuckle guard",[(-.23,.26),(-.29,.17),(-.17,.055),(.15,.04),(.23,.13),(.18,.20),(.09,.13),(-.12,.13)],.13,0,dark,gold)
    for sign in [-1,1]:
        prism("Veilglass vein",[(-.035,.19),(-.083,.34),(-.009,.55),(.113,.75),(.058,.55),(-.018,.33),(.014,.19)],.019,sign*.056,violet,violet,.005)
        diamond("Guard jewel",0,.13,.043,.05,sign*.078,.035,gold)

def focus(dawn=False):
    shaft()
    if dawn:
        for s in [-1,1]:
            prism("Open sun frame",[(s*x,z) for x,z in [(0,1.02),(.22,1.08),(.33,1.34),(.24,1.56),(0,1.68),(0,1.56),(.16,1.48),(.23,1.34),(.15,1.17),(0,1.13)]],.10,0,gold,edge,.014)
            diamond("Sunray",s*.32,1.35,.076,.115,0,.09,mint)
        facet("Dawn heart",1.35,.145,.205,mint)
        diamond("Crown",0,1.67,.09,.13,0,.10,gold)
    else:
        for s in [-1,1]:
            prism("Split astral cage",[(s*x,z) for x,z in [(.035,1.03),(.27,1.17),(.31,1.42),(.18,1.65),(.08,1.73),(.13,1.48),(.18,1.37),(.14,1.23),(.035,1.16)]],.12,0,dark,edge,.017)
            diamond("Cage conductor",s*.23,1.27,.047,.10,.074,.032,cyan)
            diamond("Cage conductor back",s*.23,1.27,.047,.10,-.074,.032,cyan)
        facet("Astral shard",1.40,.155,.30,cyan)
        cylinder("Crystal seat",1.07,.12,.07,gold)

def shield():
    outline=[(-.33,.39),(-.22,.47),(.22,.47),(.33,.39),(.30,-.15),(.13,-.37),(0,-.49),(-.13,-.37),(-.30,-.15)]
    prism("Bulwark forged frame",outline,.145,0,dark,gold,.026)
    inner=[(x*.82,z*.82) for x,z in outline]
    prism("Recessed shield plate",inner,.06,.087,steel,edge,.017)
    for s in [-1,1]:
        prism("Raised wing",[(s*x,z) for x,z in [(.055,.26),(.235,.34),(.237,.06),(.17,-.13),(.06,-.055)]],.035,.13,dark,gold,.008)
        diamond("Corner stud",s*.23,.335,.036,.05,.164,.025,gold)
        diamond("Lumen ribbon",s*.145,.11,.035,.17,.16,.025,cyan)
    diamond("Forged central boss",0,0,.13,.245,.145,.075,gold)
    diamond("Lumen heart",0,0,.085,.185,.201,.055,cyan)
    for z in [-.22,.19]:
        bar("Leather arm strap",0,z,.20,.05,-.096,.054,cloth)
        for x in [-.16,.16]:
            diamond("Strap rivet",x,z,.029,.036,-.134,.03,gold)
    bar("Grip",-.05,0,.057,.135,-.13,.08,dark)

def export(name, builder):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    builder()
    # Join all pieces: one mesh with material surfaces, and origin at grip.
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active=bpy.context.selected_objects[0]
    bpy.ops.object.join()
    obj=bpy.context.object
    obj.name=name
    bpy.context.scene.cursor.location=(0,0,0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.export_scene.gltf(filepath=str(out/(name+".glb")),export_format="GLB",use_selection=True,export_yup=True,export_apply=True,export_animations=False)
    print(name, len(obj.data.vertices), len(obj.data.polygons))

for name,builder in [("vanguard",blade),("veilblade",rogue),("astral_focus",focus),("dawn_censer",lambda:focus(True)),("lumen_bulwark",shield)]:
    export(name,builder)
