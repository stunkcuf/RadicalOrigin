"""Build six original modular Eldryth creature models with Blender.

blender -b -t 2 --python scripts/generate_eldryth_creatures.py -- game/assets/creatures

No external meshes, textures or generators are used.  Every mesh is built from
the geometry below. Blender uses Z-up; glTF export converts it for Godot.
"""
import bpy, math, sys
from mathutils import Matrix, Vector
from pathlib import Path

OUT=Path(sys.argv[sys.argv.index("--")+1]).resolve(); OUT.mkdir(parents=True,exist_ok=True)
TAU=math.tau

def clear():
    bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(use_global=False)

def material(name,color,metal=0.0,rough=.7,glow=0.0):
    m=bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color=(*color,1); m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*color,1)
    p.inputs["Metallic"].default_value=metal; p.inputs["Roughness"].default_value=rough
    p.inputs["Emission Color"].default_value=(*color,1); p.inputs["Emission Strength"].default_value=glow
    return m

hide=material("CreatureHide",(.16,.20,.19),0,.84)
shell=material("CreatureCarapace",(.29,.34,.31),.12,.62)
bone=material("CreatureBone",(.68,.62,.48),0,.68)
metal=material("CreatureMetal",(.30,.36,.43),.58,.40)
dark=material("CreatureRecess",(.025,.035,.045),.05,.9)
lumen=material("CreatureLumen",(.85,.22,.12),.18,.31,1.7)
leaf=material("CreatureGrowth",(.23,.37,.19),0,.88)
crystal=material("CreatureCrystal",(.33,.60,.68),.18,.34,.35)

def smooth(o):
    for p in o.data.polygons: p.use_smooth=True
    return o

def ell(name,p,s,m,segments=12,rings=6):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments,ring_count=rings,location=p)
    o=bpy.context.object; o.name=name; o.scale=s; o.data.materials.append(m)
    return smooth(o)

def cube(name,p,s,m,bevel=.04):
    bpy.ops.mesh.primitive_cube_add(location=p); o=bpy.context.object; o.name=name; o.scale=s
    o.data.materials.append(m); bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if bevel:
        b=o.modifiers.new("Readable bevel","BEVEL"); b.width=bevel; b.segments=1
        bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier=b.name)
    return o

def cone_between(name,a,b,r1,r2,m,vertices=9):
    a=Vector(a); b=Vector(b); d=b-a
    bpy.ops.mesh.primitive_cone_add(vertices=vertices,radius1=r1,radius2=r2,depth=d.length,location=(a+b)/2)
    o=bpy.context.object; o.name=name; o.data.materials.append(m)
    o.rotation_mode="QUATERNION"; o.rotation_quaternion=Vector((0,0,1)).rotation_difference(d.normalized())
    return smooth(o)

def ring(name,p,major,minor,m,rotation=(0,0,0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major,minor_radius=minor,major_segments=18,minor_segments=6,location=p,rotation=rotation)
    o=bpy.context.object; o.name=name; o.data.materials.append(m); return smooth(o)

def diamond(name,p,s,m):
    x,y,z=p; sx,sy,sz=s
    verts=[(x-sx,y,z),(x+sx,y,z),(x,y-sy,z),(x,y+sy,z),(x,y,z-sz),(x,y,z+sz)]
    faces=[(0,2,5),(2,1,5),(1,3,5),(3,0,5),(2,0,4),(1,2,4),(3,1,4),(0,3,4)]
    me=bpy.data.meshes.new(name); me.from_pydata(verts,[],faces); me.materials.append(m); me.update()
    o=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(o); return o

def join(name,fn,origin=(0,0,0)):
    before=set(bpy.data.objects); fn()
    objects=[o for o in bpy.data.objects if o not in before and o.type=="MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects: o.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]; bpy.ops.object.join()
    o=bpy.context.object; o.name=name
    # Joined vertices are relative to the active primitive, which can have
    # arbitrary rotation, translation and scale. Convert to design/world space
    # first, THEN subtract the anatomical pivot in that same coordinate system.
    # Export identity nodes: Godot supplies the pivot exactly once.
    bpy.context.view_layer.update()
    o.data.transform(Matrix.Translation(-Vector(origin)) @ o.matrix_world)
    o.matrix_world=Matrix.Identity(4)
    o.data.update()
    return o

def claw_hand(p,side):
    ell("Knuckle",p,(.18,.16,.15),shell)
    for j in range(3):
        x=p[0]+(j-1)*.10
        cone_between("Root claw",(x,p[1]+.03,p[2]-.04),(x+(j-1)*.05,p[1]+.23,p[2]-.20),.045,.008,bone,7)

def forest():
    def body():
        ell("Ancient trunk",(0,0,1.35),(.54,.42,.77),hide)
        ell("Moss shoulder",(0,-.02,1.66),(.72,.39,.38),leaf)
        cube("Bark breast",(0,.35,1.40),(.43,.09,.42),shell,.06)
        diamond("Amber heart",(0,.48,1.40),(.15,.08,.20),lumen)
        ell("Rootguard skull",(0,.08,2.03),(.38,.32,.30),hide)
        for s in (-1,1):
            ell("Eye",(s*.14,.36,2.07),(.075,.035,.045),lumen,9,4)
            cone_between("Crown branch",(s*.20,0,2.20),(s*.54,-.02,2.75),.10,.018,hide)
            cone_between("Crown fork",(s*.40,-.01,2.52),(s*.68,.02,2.63),.055,.008,hide)
        for x in (-.32,0,.32):
            ell("Leaf crown",(x,-.02,2.48),(.20,.16,.20),leaf)
    join("Body",body)
    pivots=[(-.56,0,1.62),(.56,0,1.62),(-.31,0,.92),(.31,0,.92)]
    for i,(x,y,z) in enumerate(pivots):
        def limb(x=x,y=y,z=z,i=i):
            side=-1 if x<0 else 1
            if i<2:
                cone_between("Branch arm",(x,y,z),(x+side*.13,.04,z-.50),.20,.14,hide)
                claw_hand((x+side*.13,.11,z-.58),side)
            else:
                cone_between("Root leg",(x,y,z),(x+side*.08,.02,z-.57),.23,.17,hide)
                ell("Stone foot",(x+side*.08,.18,z-.69),(.30,.38,.18),shell)
                for j in range(3):
                    cone_between("Root toe",(x+side*.08+(j-1)*.12,.30,z-.71),(x+side*.10+(j-1)*.16,.58,z-.78),.06,.008,bone,7)
        join("Limb"+str(i),limb,pivots[i])

def dusk():
    def body():
        ell("Howler chest",(0,0,1.00),(.39,.73,.40),hide)
        ell("Ragged mane",(0,.40,1.23),(.54,.39,.43),shell)
        cone_between("Neck",(0,.42,1.18),(0,.75,1.42),.23,.18,hide)
        ell("Bone skull",(0,.84,1.49),(.30,.42,.27),bone)
        ell("Long muzzle",(0,1.17,1.38),(.19,.32,.15),bone)
        for s in (-1,1):
            ell("Eye",(s*.12,1.18,1.54),(.055,.028,.038),lumen,8,4)
            cone_between("Skull horn",(s*.16,.78,1.66),(s*.42,.68,2.07),.08,.009,bone)
            cone_between("Fang",(s*.10,1.40,1.36),(s*.11,1.48,1.20),.038,.005,bone,7)
        cone_between("Tail",(0,-.63,1.0),(0,-1.24,1.33),.13,.035,hide)
        cone_between("Tail plume",(0,-1.23,1.33),(0,-1.55,1.62),.07,.006,shell)
    join("Body",body)
    pivots=[(-.29,.43,.93),(.29,.43,.93),(-.29,-.42,.93),(.29,-.42,.93)]
    for i,p in enumerate(pivots):
        def leg(p=p):
            x,y,z=p; side=-1 if x<0 else 1
            cone_between("Haunch",(x,y,z),(x+side*.08,y+.03,z-.40),.14,.10,hide)
            cone_between("Shin",(x+side*.08,y+.03,z-.40),(x+side*.10,y+.20,z-.82),.10,.055,shell)
            ell("Paw",(x+side*.10,y+.30,z-.84),(.16,.25,.10),hide)
            for j in range(3):
                cone_between("Claw",(x+side*.10+(j-1)*.06,y+.43,z-.86),(x+side*.10+(j-1)*.07,y+.58,z-.90),.026,.003,bone,6)
        join("Limb"+str(i),leg,p)

def relay():
    def body():
        ell("Relay chassis",(0,0,1.05),(.66,.74,.38),dark)
        cube("Armored shell",(0,0,1.27),(.53,.58,.20),metal,.10)
        for s in (-1,1):
            cube("Side battery",(s*.55,.05,1.10),(.13,.38,.19),shell,.05)
            cube("Energy slit",(s*.69,.13,1.10),(.025,.25,.045),lumen,.01)
        ring("Signal loop",(0,-.20,1.48),.35,.055,metal,(math.pi/2,0,0))
        ell("Sensor head",(0,.46,1.51),(.33,.29,.22),metal)
        cube("Visor",(0,.72,1.52),(.21,.035,.055),lumen,.015)
    join("Body",body)
    pivots=[(-.42,.34,1.06),(.42,.34,1.06),(-.42,-.33,1.06),(.42,-.33,1.06)]
    for i,p in enumerate(pivots):
        def leg(p=p):
            x,y,z=p; side=-1 if x<0 else 1; fore=1 if y>0 else -1
            knee=(x+side*.52,y+fore*.23,z-.30)
            cone_between("Upper strut",(x,y,z),knee,.12,.10,metal)
            ell("Charged knee",knee,(.15,.15,.15),lumen)
            cone_between("Lower strut",knee,(x+side*.70,y+fore*.35,.14),.10,.04,shell)
            cube("Foot",(x+side*.70,y+fore*.47,.10),(.21,.27,.08),dark,.04)
        join("Limb"+str(i),leg,p)

def shore():
    def body():
        for j in range(4):
            ell("Tidal segment",(0,-.04*j,.58+j*.25),(.18+.06*j,.22,.20),shell)
        ell("Shoulder shell",(0,0,1.55),(.56,.31,.38),metal)
        ell("Sea mask",(0,.27,1.93),(.29,.24,.31),bone)
        for s in (-1,1):
            ell("Eye",(s*.10,.49,1.98),(.06,.025,.036),lumen,8,4)
            cone_between("Coral horn",(s*.17,.06,2.08),(s*.45,-.02,2.45),.085,.007,crystal)
        diamond("Tidal core",(0,.39,1.53),(.15,.08,.21),lumen)
        ring("Current halo",(0,-.12,1.91),.47,.035,crystal,(math.pi/2,0,0))
    join("Body",body)
    pivots=[(-.43,0,1.55),(.43,0,1.55)]
    for i,p in enumerate(pivots):
        def arm(p=p):
            x,y,z=p; side=-1 if x<0 else 1
            ell("Shell shoulder",(x,y,z),(.27,.25,.27),metal)
            cone_between("Tidal arm",(x,y,z),(x+side*.17,.08,z-.58),.14,.09,bone)
            claw_hand((x+side*.18,.17,z-.66),side)
        join("Limb"+str(i),arm,p)

def astral():
    def body():
        diamond("Astral core",(0,0,1.40),(.46,.31,.78),crystal)
        ring("Orbit one",(0,0,1.43),.65,.045,metal,(math.pi/2,.35,0))
        ring("Orbit two",(0,0,1.43),.82,.035,shell,(math.pi/2,-.42,0))
        diamond("Heart",(0,.37,1.42),(.16,.08,.25),lumen)
        diamond("Crown",(0,0,2.40),(.20,.16,.38),bone)
        diamond("Tail",(0,-.04,.43),(.16,.14,.34),crystal)
    join("Body",body)
    pivots=[(-.43,0,1.50),(.43,0,1.50)]
    for i,p in enumerate(pivots):
        def wing(p=p):
            x,y,z=p; side=-1 if x<0 else 1
            for j in range(3):
                diamond("Wing shard",(x+side*(.22+j*.22),0,z+.28-j*.34),(.17,.11,.43-j*.04),shell)
                diamond("Wing light",(x+side*(.28+j*.21),.10,z+.28-j*.34),(.06,.035,.16),lumen)
        join("Limb"+str(i),wing,p)

def mitpal():
    def body():
        ell("Order torso",(0,0,1.43),(.58,.36,.68),dark)
        cube("Stone breast",(0,.25,1.55),(.48,.12,.49),shell,.09)
        for z in (1.25,1.48,1.71): cube("Gold rib",(0,.40,z),(.40,.045,.045),bone,.015)
        cube("Helm",(0,.04,2.23),(.32,.30,.30),dark,.08)
        cube("Luminous visor",(0,.36,2.27),(.25,.035,.055),lumen,.012)
        cone_between("Crown left",(-.18,0,2.42),(-.47,-.02,2.83),.10,.009,bone)
        cone_between("Crown right",(.18,0,2.42),(.47,-.02,2.83),.10,.009,bone)
        diamond("Order core",(0,.42,1.60),(.18,.07,.24),lumen)
    join("Body",body)
    pivots=[(-.62,0,1.83),(.62,0,1.83),(-.28,0,.95),(.28,0,.95)]
    for i,p in enumerate(pivots):
        def limb(p=p,i=i):
            x,y,z=p; side=-1 if x<0 else 1
            if i<2:
                cube("Stone pauldron",(x,y,z),(.29,.28,.27),shell,.08)
                cone_between("Heavy arm",(x,y,z),(x+side*.08,.03,z-.60),.18,.13,dark)
                cube("Order fist",(x+side*.10,.10,z-.71),(.20,.18,.19),bone,.05)
                cube("Fist lumen",(x+side*.10,.29,z-.71),(.12,.025,.035),lumen,.008)
            else:
                cube("Stone thigh",(x,y,z),(.20,.22,.31),shell,.06)
                cone_between("Heavy shin",(x,y,z-.20),(x+side*.04,.02,z-.65),.16,.12,dark)
                cube("Order boot",(x+side*.04,.17,z-.73),(.24,.31,.15),bone,.05)
        join("Limb"+str(i),limb,p)

for name,builder in (("forest",forest),("dusk",dusk),("relay",relay),("shore",shore),("astral",astral),("mitpal",mitpal)):
    clear(); builder()
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")),export_format="GLB",use_selection=True,export_yup=True,export_apply=True,export_animations=False)
    tris=sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type=="MESH")
    print("Built",name,tris)
