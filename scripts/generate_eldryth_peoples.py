"""Build original Eldryth modular race meshes in Blender (no external assets).
blender -b -t 2 --python scripts/generate_eldryth_peoples.py -- game/assets/peoples
Blender coordinates X horizontal, Y front, Z up. Parts are built in local
joint coordinates and joined by part; the client attaches the exported mesh
nodes to existing authoritative presentation pivots (not collision bodies).
"""
import bpy, math, sys
from mathutils import Vector
from pathlib import Path
out=Path(sys.argv[sys.argv.index("--")+1]).resolve();out.mkdir(parents=True,exist_ok=True)
TAU=math.tau
def clear():
    bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
def mat(name, rgb, metal=0.0, rough=.66, glow=0.0):
    m=bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color=(*rgb,1);m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*rgb,1);p.inputs["Metallic"].default_value=metal
    p.inputs["Roughness"].default_value=rough
    p.inputs["Emission Color"].default_value=(*rgb,1);p.inputs["Emission Strength"].default_value=glow
    return m
# Values in linear RGB; restrained dark surfaces with rich highlights.
cloth=mat("CultureCloth",(.16,.20,.24),.04,.82)
panel=mat("CulturePanel",(.31,.38,.42),.27,.55)
trim=mat("CultureTrim",(.49,.37,.22),.42,.46)
accent=mat("CultureLumen",(.11,.55,.69),.15,.35,.55)
under=mat("Undersuit",(.032,.047,.063),.10,.85)
coal=mat("Recess",(.013,.022,.032),.04,.87)
ivory=mat("Bone ceramic",(.67,.59,.43),.04,.62)
stone=mat("Stone slate",(.23,.28,.18),.04,.84)
green=mat("Mitpal skin",(.20,.29,.12),.0,.77)
skin=mat("Pax skin",(.53,.30,.19),0,.72)
skin_shadow=mat("Pax skin plane",(.37,.19,.13),0,.76)
hair=mat("Pax dark hair",(.052,.028,.019),0,.77)
white=mat("Eye ceramic",(.9,.85,.68),0,.42)
iris=mat("Pax iris",(.09,.32,.27),0,.45)
metal=mat("Brushed alloy",(.38,.45,.51),.5,.39)
purple=mat("Ether face",(.55,.49,.68),.12,.49)
maroon=mat("Actorian hide",(.22,.077,.10),.03,.89)

def mesh(name,v,f,mats,indices=None,smooth=False):
    me=bpy.data.meshes.new(name); me.from_pydata(v,[],f);me.update()
    o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o)
    for m in mats: me.materials.append(m)
    for p in me.polygons:
        p.use_smooth=smooth
        if indices: p.material_index=indices[p.index]
    return o
def ell(name,center,scale,m,seg=12,rings=6,smooth=True):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=rings,location=center)
    o=bpy.context.object;o.name=name;o.scale=scale;o.data.materials.append(m)
    for p in o.data.polygons:p.use_smooth=smooth
    return o
def loft(name,ringdata,m,segments=12,smooth=False):
    # (z, centerX, centerY, radiusX, radiusY), bottom to top.
    v=[(x+rx*math.cos(TAU*i/segments),y+ry*math.sin(TAU*i/segments),z)
       for z,x,y,rx,ry in ringdata for i in range(segments)]
    n=segments;L=len(ringdata)
    f=[tuple(reversed(range(n)))]
    for j in range(L-1):
        for i in range(n):f.append((j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i))
    f.append(tuple(range((L-1)*n,L*n)))
    return mesh(name,v,f,[m],smooth=smooth)
def piece(name,points,y,depth,material,edgemat=None):
    n=len(points);v=[(x,y-depth/2,z) for x,z in points]+[(x,y+depth/2,z) for x,z in points]
    f=[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    o=mesh(name,v,f,[material,edgemat or material],[0,0]+[1]*n)
    # Correct normals for either winding, bevel the silhouette.
    bpy.ops.object.select_all(action="DESELECT");o.select_set(True);bpy.context.view_layer.objects.active=o
    bpy.ops.object.mode_set(mode="EDIT");bpy.ops.mesh.select_all(action="SELECT");bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode="OBJECT")
    b=o.modifiers.new("Edge highlight","BEVEL");b.width=.009;b.segments=1;b.material=1
    bpy.ops.object.modifier_apply(modifier=b.name)
    return o
def diamond(name,x,z,w,h,y,m):
    return piece(name,[(x-w,z),(x,z-h),(x+w,z),(x,z+h)],y,.035,m)
def tube(name,pts,radii,m,n=8):
    v=[];f=[]
    for i,(p,r) in enumerate(zip(pts,radii)):
        p=Vector(p);delta=Vector(pts[min(i+1,len(pts)-1)])-Vector(pts[max(i-1,0)])
        axis=delta.normalized();u=axis.cross(Vector((0,1,0))).normalized()
        if u.length<.01:u=axis.cross(Vector((1,0,0))).normalized()
        w=axis.cross(u).normalized()
        v.extend([tuple(p+r*(u*math.cos(TAU*j/n)+w*math.sin(TAU*j/n))) for j in range(n)])
    f.append(tuple(reversed(range(n))))
    for i in range(len(pts)-1):
        for j in range(n):f.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
    f.append(tuple(range((len(pts)-1)*n,len(pts)*n)))
    return mesh(name,v,f,[m],smooth=True)
def ring(name,center,radius,thickness,m,vertical=False,ratio=1):
    pts=[(center[0]+radius*math.cos(TAU*i/24),center[1]+(0 if vertical else radius*math.sin(TAU*i/24)),center[2]+(radius*ratio*math.sin(TAU*i/24) if vertical else 0)) for i in range(25)]
    return tube(name,pts,[thickness]*len(pts),m,6)
def join_part(name,build):
    before=set(bpy.data.objects);build();objs=[o for o in bpy.data.objects if o not in before and o.type=="MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.join()
    o=bpy.context.object;o.name=name
    bpy.context.scene.cursor.location=(0,0,0);bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    return o

# torso, shoulder and hip dimensions keep hand grip, feet and shield pivots
# consistent across original rig poses. More athletic forms instead of balls.
SH=[.40,.46,.56,.43,.46];HIP=[.19,.19,.25,.15,.19]
def torso(i):
    w=SH[i];h=HIP[i]
    loft("Woven fitted body",[(.77,0,0,h+.12,.17),(.91,0,0,h+.10,.21),(1.14,0,0,w*.60,.20),(1.37,0,0,w*.86,.235),(1.58,0,0,w*.74,.19),(1.68,0,0,.15,.13)],cloth,16,True)
    loft("Layered cuirass",[(1.00,0,.025,w*.60,.21),(1.22,0,.04,w*.70,.25),(1.43,0,.025,w*.86,.245),(1.57,0,.015,w*.74,.19)],panel,12)
    # Sculpted overlapping abdominal armour scales and breastplate crest.
    for z in [1.05,1.17,1.28]:
        piece("Overlapping vambrace scale",[(-w*.59,z+.045),(0,z+.015),(w*.59,z+.045),(w*.49,z-.05),(0,z-.085),(-w*.49,z-.05)],.245,.035,panel,trim)
    for s in [-1,1]:
        piece("Breastplate",[(s*.03,1.29),(s*w*.74,1.34),(s*w*.82,1.49),(s*.18,1.57),(s*.035,1.49)],.25,.075,panel,trim)
        tube("Collar channel",[(s*.08,.21,1.57),(s*.19,.22,1.64),(s*w*.76,.14,1.56)],[.025,.03,.025],trim)
    diamond("Heart sigil",0,1.43,.074,.095,.313,accent)
    loft("Utility belt",[(.87,0,0,h+.12,.22),(.98,0,0,h+.12,.215)],under,12)
    diamond("Buckle",0,.929,.085,.063,.241,trim)
    diamond("Inlay",0,.929,.042,.031,.265,accent)
    for s in [-1,1]:
        piece("Belt skirt",[(s*.06,.89),(s*(h+.14),.9),(s*(h+.13),.64),(s*.14,.59),(s*.075,.73)],.15,.075,cloth,trim)
    loft("Neck collar",[(1.59,0,0,.20,.17),(1.66,0,0,.15,.13),(1.72,0,0,.13,.12)],under,12)
    if i==1:
        # Twin energy cores integrated in backpack, luminous spine.
        loft("Reactor case",[(1.01,0,-.25,.22,.13),(1.19,0,-.30,.29,.13),(1.52,0,-.25,.22,.12)],under,8)
        for s in [-1,1]:
            tube("Coolant pipe",[(s*.19,-.33,1.04),(s*.19,-.36,1.43),(s*.10,-.30,1.53)],[.065,.065,.045],metal)
            tube("Ion seam",[(s*.18,-.41,1.10),(s*.18,-.43,1.39)],[.025,.025],accent)
        for z in [1.10,1.24,1.38]:diamond("Spine",0,z,.06,.05,-.405,accent)
    if i==2:
        # Heavier overlapping stone plates.
        for s in [-1,1]:
            piece("Stone flank",[(s*.18,1.10),(s*.48,1.23),(s*.49,1.42),(s*.27,1.46),(s*.13,1.29)],.235,.14,stone,trim)
    if i==3:
        # Ethereal hovering, layered draped panels instead of concealed thighs.
        loft("Veiled robe",[(.09,0,0,.38,.29),(.22,0,0,.43,.29),(.49,0,0,.32,.24),(.84,0,0,.20,.18)],cloth,16)
        for s in [-1,1]:
            piece("Folded silk",[(s*.03,.87),(s*.19,.82),(s*.43,.25),(s*.29,.12),(s*.08,.25)],.20,.045,panel,trim)
        for z,r in [(.14,.39),(.31,.38)]:
            ring("Floating hem", (0,0,z),r,.020,trim,ratio=.8)
        loft("Lower light",[(.02,0,0,.06,.06),(.13,0,0,.13,.10),(.40,0,0,.04,.04)],accent,8)
        ring("Astral lattice",(0,-.29,1.46),.51,.027,trim,True)
        for s in [-1,1]:
            diamond("Astral prism",s*.52,1.46,.055,.12,-.29,accent)
    if i==4:
        for s in [-1,1]:
            for z in [1.38,1.47,1.56]:
                piece("Layered mantle feather",[(s*.03,z+.07),(s*.36,z+.06),(s*.41,z-.05),(s*.19,z-.13)],.28,.047,maroon,trim)

def arm(i,s):
    heavy=i==2
    w=.22 if heavy else .16
    # Full arm is local shoulder pivot: hand remains at y=-.58 in Godot.
    loft("Upper arm",[( -.39,0,0,.096,.094),(-.27,0,0,.123,.117),(-.08,0,0,.14,.13),( .04,0,0,.13,.13)],green if heavy else under,12,True)
    loft("Forged vambrace",[(-.53,0,.005,.104,.10),(-.45,0,.015,.124,.12),(-.29,0,0,.13,.125),(-.25,0,0,.11,.10)],panel,10)
    loft("Cuff",[(-.55,0,0,.11,.1),(-.49,0,0,.12,.11)],trim,12)
    # Convex vented pauldron with dark lower layer.
    loft("Pauldrons",[(-.19,s*.016,0,w*.70,.18),(-.08,s*.025,0,w,.215),(.04,s*.01,0,w*1.10,.19),(.14,s*.01,0,w*.77,.13),(.17,0,0,w*.45,.07)],stone if heavy else panel,10)
    piece("Pauldron rim",[(-w,-.045),(-w*.62,.12),(w*.62,.12),(w,-.045),(w*.62,-.12),(-w*.62,-.12)],.14,.05,trim)
    diamond("Pauldron sigil",0,.014,.06,.053,.19,accent)
    # Four mitten fingers and thumb have visible knuckles around the grip.
    ell("Glove palm",(0,.008,-.60),(.097,.078,.108),green if heavy else under)
    for j in range(4):
        x=-.062+j*.041
        ell("Knuckle",(x,.060,-.616),(.026,.037,.05),metal if i==1 else panel,8,4)
    ell("Thumb",(-s*.084,.035,-.56),(.043,.045,.063),green if heavy else under)
    if i in [2,4]:
        tube("Pauldron horn",[(s*.10,0,.13),(s*.23,0,.26),(s*.30,.035,.37)],[.081,.042,.005],ivory)
    if i==1:
        for z in [-.35,-.43]: diamond("Status diode",0,z,.065,.029,.132,accent)
    if i==3:
        piece("Luminous fin",[(s*.12,-.1),(s*.26,.09),(s*.30,.35),(s*.14,.19)],0,.048,ivory,accent)
    if i==4:
        for j in range(3): tube("Claw",[(j*.043-.043,.04,-.65),(j*.043-.043,.09,-.72)],[.026,.004],ivory)

def leg(i,s):
    w=.145 if i==2 else .110
    loft("Tapered leg",[(-.49,0,0,w*.78,.10),(-.30,0,0,w,.12),(-.08,0,0,w*1.14,.13),(.03,0,0,w*1.04,.13)],under,12,True)
    loft("Shin guard",[(-.64,0,0,w*.83,.12),(-.46,0,.02,w,.13),(-.34,0,.005,w*.97,.12)],panel,10)
    piece("Knee shield",[(-w*.90,-.28),(0,-.23),(w*.90,-.28),(w*.71,-.39),(0,-.43),(-w*.71,-.39)],.13,.055,trim,panel)
    diamond("Knee crystal",0,-.33,.042,.042,.169,accent)
    loft("Boot",[(-.76,0,.077,w*1.13,.198),(-.70,0,.08,w*1.15,.205),(-.62,0,.044,w,.158),(-.56,0,0,w*.88,.107)],under,12)
    loft("Toe plate",[(-.735,0,.125,w*1.07,.15),(-.66,0,.115,w*.94,.13),(-.63,0,.09,w*.85,.08)],panel,10)
    loft("Sole",[(-.78,0,.078,w*1.15,.21),(-.743,0,.078,w*1.15,.21)],trim,12)

def humanoid_face():
    # Ring-shaped sculpted head with actual jaw, brow, nose, ears and layered hair.
    loft("Face",[(1.73,0,.035,.09,.085),(1.79,0,.042,.125,.115),(1.91,0,0,.177,.154),(2.01,0,0,.183,.155),(2.10,0,-.01,.153,.13),(2.14,0,-.025,.08,.06)],skin,16,True)
    for s in [-1,1]:
        ell("Ear",(s*.175,0,1.93),(.039,.048,.071),skin,10,5)
        ell("Eye socket",(s*.075,.139,1.974),(.066,.034,.036),skin_shadow)
        ell("Eye",(s*.075,.167,1.974),(.050,.021,.023),white)
        ell("Iris",(s*.075,.185,1.974),(.023,.013,.021),iris)
        ell("Pupil",(s*.075,.196,1.974),(.011,.007,.013),coal,8,4)
        tube("Brow",[(s*.027,.155,2.018),(s*.073,.170,2.025),(s*.134,.131,2.014)],[.018,.016,.009],hair)
        ell("Cheek",(s*.105,.126,1.9),(.068,.040,.044),skin)
    # Nose bridge and tip, visible mouth.
    loft("Nose",[(1.889,0,.166,.031,.032),(1.923,0,.183,.034,.045),(1.97,0,.16,.021,.022)],skin,10,True)
    ell("Mouth",(0,.142,1.835),(.053,.012,.010),skin_shadow)
    ell("Lower lip",(0,.143,1.821),(.038,.015,.012),skin)
    loft("Hair cap",[(2.02,0,-.037,.183,.133),(2.085,0,-.017,.179,.157),(2.14,0,-.023,.15,.124),(2.17,0,-.03,.067,.069)],hair,16,True)
    for s in [-1,1]:
        for k in range(4):
            tube("Swept hair",[(s*(.025+.038*k),.125,2.045+.009*k),(s*(.035+.033*k),.045,2.13+.006*k),(s*(.02+.032*k),-.135,2.12-.01*k)],[.031,.043,.027],hair,8)
        ell("Temple hair",(s*.156,-.02,2.00),(.04,.10,.10),hair)
    # Headband leaves actual features exposed.
    tube("Headband",[(-.165,.095,2.05),(-.09,.154,2.083),(0,.166,2.09),(.09,.154,2.083),(.165,.095,2.05)],[.017]*5,trim)
    diamond("Forehead sigil",0,2.085,.036,.048,.18,accent)
def head(i):
    if i==0:humanoid_face();return
    cy=1.90 if i!=4 else 1.97
    if i==1:
        loft("Alloy skull",[(cy-.20,0,.03,.105,.10),(cy-.12,0,0,.18,.154),(cy+.07,0,0,.21,.18),(cy+.18,0,-.01,.16,.14),(cy+.22,0,-.01,.11,.10)],panel,10)
        piece("Faceplate",[(-.17,cy+.10),(-.135,cy-.10),(-.09,cy-.19),(.09,cy-.19),(.135,cy-.10),(.17,cy+.10),(.10,cy+.16),(-.10,cy+.16)],.158,.085,under,metal)
        for s in [-1,1]:
            piece("Visor",[(s*.016,cy+.057),(s*.15,cy+.10),(s*.14,cy+.025),(s*.022,cy+.015)],.213,.027,accent)
            ell("Audio node",(s*.215,0,cy),(.05,.095,.10),metal)
            diamond("Temple light",s*.215,cy,.031,.056,.043,accent)
            tube("Chin seam",[(s*.10,.22,cy-.06),(s*.056,.22,cy-.13)],[.013,.013],metal)
        diamond("Brow module",0,cy+.14,.046,.045,.206,trim)
    elif i==2:
        loft("Buggane head",[(cy-.24,0,.05,.16,.13),(cy-.16,0,.06,.23,.19),(cy+.02,0,0,.263,.21),(cy+.17,0,-.01,.23,.19),(cy+.24,0,-.025,.13,.13)],green,14,True)
        ell("Heavy jaw",(0,.14,cy-.13),(.202,.126,.12),green)
        ell("Broad nose",(0,.225,cy+.007),(.091,.082,.060),green)
        for s in [-1,1]:
            ell("Deep eye",(s*.113,.193,cy+.050),(.071,.040,.043),coal)
            ell("Eye",(s*.113,.231,cy+.05),(.046,.014,.026),accent)
            tube("Heavy brow",[(s*.028,.205,cy+.113),(s*.114,.233,cy+.137),(s*.198,.152,cy+.095)],[.039,.046,.036],stone)
            tube("Tusk",[(s*.15,.23,cy-.20),(s*.20,.28,cy-.11),(s*.18,.30,cy-.012)],[.048,.032,.004],ivory)
            tube("War horn",[(s*.20,-.02,cy+.12),(s*.38,-.04,cy+.20),(s*.45,-.03,cy+.37),(s*.48,.01,cy+.57)],[.095,.070,.038,.006],ivory)
            piece("Cheek guard",[(s*.17,cy+.02),(s*.26,cy-.04),(s*.20,cy-.19),(s*.14,cy-.13)],.15,.042,stone,trim)
        ell("Mouth",(0,.242,cy-.16),(.10,.02,.018),coal)
        diamond("Forehead stone",0,cy+.17,.07,.08,.177,trim)
    elif i==3:
        loft("Ethereal hood",[(cy-.25,0,.01,.125,.13),(cy-.12,0,0,.216,.195),(cy+.09,0,-.01,.21,.19),(cy+.23,0,-.02,.16,.13),(cy+.29,0,-.025,.06,.07)],cloth,12)
        # Sculpted smooth porcelain mask and luminous tapered eye slits.
        loft("Mask",[(cy-.21,0,.12,.075,.036),(cy-.13,0,.13,.137,.068),(cy+.05,0,.12,.175,.09),(cy+.18,0,.11,.12,.054)],purple,12,True)
        for s in [-1,1]:
            piece("Luminous gaze",[(s*.025,cy+.055),(s*.145,cy+.078),(s*.124,cy+.025),(s*.034,cy+.025)],.202,.025,accent)
            tube("Mask gold seam",[(s*.05,.168,cy-.14),(s*.13,.18,cy-.04),(s*.15,.17,cy+.13)],[.013,.013,.016],trim)
            tube("Crown prong",[(s*.18,0,cy+.13),(s*.26,0,cy+.27),(s*.25,0,cy+.49)],[.038,.025,.006],trim)
        ring("Halo",(0,0,cy+.43),.30,.031,trim)
        diamond("Forehead star",0,cy+.12,.04,.075,.213,accent)
    else:
        loft("Wendigo hood",[(cy-.26,0,0,.14,.12),(cy-.16,0,0,.185,.17),(cy+.04,0,-.02,.23,.18),(cy+.24,0,-.02,.16,.13)],under,12)
        # Angular bone mask, cheeks, separate tapered muzzle.
        piece("Bone brow and cheek mask",[(-.185,cy+.11),(-.17,cy-.05),(-.105,cy-.21),(-.045,cy-.15),(0,cy-.21),(.045,cy-.15),(.105,cy-.21),(.17,cy-.05),(.185,cy+.11),(.10,cy+.19),(-.10,cy+.19)],.167,.11,ivory)
        for s in [-1,1]:
            piece("Recessed eye",[(s*.018,cy+.047),(s*.155,cy+.106),(s*.135,cy-.015),(s*.050,cy-.025)],.232,.04,coal)
            piece("Eye glow",[(s*.047,cy+.036),(s*.133,cy+.068),(s*.113,cy+.013),(s*.065,cy+.006)],.257,.018,accent)
            tube("Tear line",[(s*.13,.216,cy-.028),(s*.104,.233,cy-.17),(s*.067,.235,cy-.23)],[.018,.013,.007],trim)
            tube("Antler",[(s*.15,-.015,cy+.16),(s*.29,-.02,cy+.30),(s*.37,-.035,cy+.47),(s*.30,-.025,cy+.67)],[.065,.052,.037,.006],ivory)
            tube("Antler outer tine",[(s*.34,-.03,cy+.43),(s*.51,-.015,cy+.53),(s*.54,.015,cy+.69)],[.034,.022,.004],ivory)
            tube("Antler inner tine",[(s*.285,-.02,cy+.30),(s*.24,.015,cy+.47)],[.032,.003],ivory)
            ring("Antler bronze band",(s*.20,-.015,cy+.21),.061,.013,trim)
        loft("Mask muzzle",[(cy-.23,0,.20,.058,.038),(cy-.16,0,.235,.092,.055),(cy-.067,0,.207,.096,.042)],ivory,8)
        diamond("Muzzle notch",0,cy-.10,.040,.023,.268,coal)

def mantle(i):
    # Local to the existing named mantle joint at (0,1.45,+.19) in Godot.
    for s in [-1,1]:
        piece("Split coat",[(s*.025,.06),(s*.22,.02),(s*.38,-.72),(s*.20,-.99),(s*.065,-.83)],-.055,.045,cloth,trim)
        piece("Coat piping",[(s*.20,.02),(s*.25,.02),(s*.38,-.72),(s*.33,-.74)],-.089,.023,trim)
    diamond("Back crest",0,-.19,.125,.15,-.104,trim)
    diamond("Back crest lumen",0,-.19,.055,.078,-.132,accent)
    if i==4:
        for s in [-1,1]:
            for k in range(4):
                piece("Overlapping feather",[(s*(.015+k*.04),.12-k*.06),(s*(.22+k*.03),.08-k*.07),(s*(.34+k*.023),-.27-k*.115),(s*(.09+k*.025),-.15-k*.08)],-.105-k*.010,.025,maroon,trim)
for i,name in enumerate(["pax","ux13","mitpal","swathern","actorian"]):
    clear()
    join_part("Torso",lambda:torso(i))
    join_part("Cowl" if i==0 else "Head",lambda:head(i))
    for side,s in [("L",-1),("R",1)]:
        join_part("Arm"+side,lambda s=s:arm(i,s))
        join_part("Leg"+side,lambda s=s:leg(i,s))
    if i in [0,4]:join_part("PaxMantle" if i==0 else "VesperMantle",lambda:mantle(i))
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(out/(name+".glb")),export_format="GLB",use_selection=True,export_yup=True,export_apply=True,export_animations=False)
    print("Built",name,sum(len(o.data.polygons) for o in bpy.context.scene.objects if o.type=="MESH"))
