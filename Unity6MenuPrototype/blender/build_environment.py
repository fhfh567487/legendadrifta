#!/usr/bin/env python3
"""Procedural Tokyo night environment for DRIFT LEGENDS.
Run: blender -b -P build_environment.py
Outputs .blend, FBX, preview PNG and a manifest under Assets/Models/Environment.
"""
import json, math
from pathlib import Path
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parent
OUT = PROJECT / "Assets" / "Models" / "Environment"
PREVIEW = HERE / "preview"
OUT.mkdir(parents=True, exist_ok=True)
PREVIEW.mkdir(parents=True, exist_ok=True)
BLEND = OUT / "Tokyo_Night_Environment.blend"
FBX = OUT / "Tokyo_Night_Environment.fbx"
PNG = PREVIEW / "Tokyo_Night_Environment_Preview.png"
REPORT = OUT / "environment_manifest.json"

# Clean scene and collections.
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
for datablocks in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
    for block in list(datablocks):
        if block.users == 0:
            datablocks.remove(block)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.render.resolution_x = 1920
scene.render.resolution_y = 1080
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.filepath = str(PNG)
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
scene.world.color = (.008, .008, .02)

ENV = bpy.data.collections.new("TOKYO_NIGHT_ENVIRONMENT")
scene.collection.children.link(ENV)
CAM = bpy.data.collections.new("PREVIEW_CAMERA_AND_LIGHTS")
scene.collection.children.link(CAM)

def link(obj, coll=ENV):
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    coll.objects.link(obj)
    return obj

def material(name, color, metallic=0.0, roughness=.5, emission=None, power=0.0, alpha=1.0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, alpha)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color, alpha)
    p.inputs["Metallic"].default_value = metallic
    p.inputs["Roughness"].default_value = roughness
    if "Alpha" in p.inputs:
        p.inputs["Alpha"].default_value = alpha
    if emission and "Emission Color" in p.inputs:
        p.inputs["Emission Color"].default_value = (*emission, 1)
        p.inputs["Emission Strength"].default_value = power
    if alpha < 1:
        m.surface_render_method = "DITHERED"
    return m

asphalt = material("Wet_Asphalt_PBR", (.025,.032,.052), .38,.12)
roadline = material("Road_Marking_Reflective", (.68,.70,.78), .15,.24, (.22,.25,.34), .35)
concrete = material("Dark_Concrete", (.075,.085,.11), .18,.78)
red = material("Torii_Vermilion_Lacquer", (.62,.018,.028), .35,.27, (.55,.008,.012), .55)
redglow = material("Torii_Red_Neon", (.9,.025,.035), .12,.25, (1,.008,.015), 4.5)
steel = material("Bridge_Steel", (.11,.14,.19), .75,.32)
glass = material("Building_Glass_Night", (.012,.026,.055), .55,.19)
window_cyan = material("Windows_Cyan", (.025,.38,.55), .25,.22, (.015,.32,.75), 2.2)
window_warm = material("Windows_Warm", (.72,.24,.055), .1,.32, (1,.19,.035), 1.7)
purple = material("Tokyo_Violet_Sign", (.18,.012,.34), .25,.25, (.48,.025,.9), 2.4)
moonmat = material("Moon_Emission", (.72,.78,1), .05,.7, (.55,.68,1), 1.8)
bark = material("Sakura_Bark", (.16,.055,.045), .05,.82)
petal1 = material("Sakura_Pale_Pink", (.95,.42,.64), .05,.48, (.35,.08,.18), .25)
petal2 = material("Sakura_Hot_Pink", (.82,.12,.38), .08,.42, (.35,.025,.11), .3)
lampmat = material("Street_Lamp_White", (.65,.75,1), .1,.2, (.35,.55,1), 5)

def cube(name, loc, scale, mat, bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o=bpy.context.object; o.name=name; o.dimensions=scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if mat: o.data.materials.append(mat)
    if bevel:
        b=o.modifiers.new("Rounded_Edges","BEVEL"); b.width=bevel; b.segments=2
        o.modifiers.new("Weighted_Normals","WEIGHTED_NORMAL")
    return link(o)

def cylinder(name, loc, radius, depth, mat, vertices=24, rotation=(0,0,0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc, rotation=rotation)
    o=bpy.context.object; o.name=name; o.data.materials.append(mat)
    b=o.modifiers.new("Edge_Bevel","BEVEL"); b.width=min(.08,radius*.12); b.segments=2
    o.modifiers.new("Weighted_Normals","WEIGHTED_NORMAL")
    return link(o)

def sphere(name, loc, radius, mat, scale=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=radius, location=loc)
    o=bpy.context.object; o.name=name
    if scale: o.scale=scale
    o.data.materials.append(mat)
    for p in o.data.polygons: p.use_smooth=True
    return link(o)

def beam(name, a, b, width, depth, mat):
    mid=(Vector(a)+Vector(b))*.5
    delta=Vector(b)-Vector(a)
    o=cube(name, mid, (width,depth,delta.length), mat, min(width,depth)*.12)
    o.rotation_mode="QUATERNION"
    o.rotation_quaternion=delta.to_track_quat("Z","Y")
    return o

def torii(x, y, z=0, prefix="Torii"):
    # Traditional two-post gate, two crossbars and glowing edge details.
    post_w=.34; post_h=5.1; span=7.8
    for s in (-1,1):
        px=x+s*span*.42
        cylinder(prefix+"_Post_"+str(s),(px,y,z+post_h*.5),post_w,post_h,red,16)
        cylinder(prefix+"_Foot_"+str(s),(px,y,z+.25),post_w*1.45,.5,red,16)
        cylinder(prefix+"_Cap_"+str(s),(px,y,z+post_h-.12),post_w*1.2,.22,redglow,16)
    cube(prefix+"_Upper_Lintel",(x,y,z+post_h),(span+.9,.55,.42),red,.12)
    cube(prefix+"_Top_Beam",(x,y,z+post_h+.42),(span+1.6,.68,.36),red,.12)
    cube(prefix+"_Glow_Edge",(x,y-.36,z+post_h+.4),(span+1.55,.045,.07),redglow,.01)
    for s in (-1,1):
        cube(prefix+"_Side_Glow_"+str(s),(x+s*span*.42,y-.19,z+2.7),(.055,.055,4.2),redglow,.01)

# Road and shoulders. The road is long enough to create a strong vanishing point.
cube("Main_Wet_Asphalt",(0,2,-.18),(19,74,.36),asphalt,.08)
cube("Left_Concrete_Curb",(-9.8,2,.02),(.55,74,.48),concrete,.06)
cube("Right_Concrete_Curb",(9.8,2,.02),(.55,74,.48),concrete,.06)
for x in (-7.7,7.7):
    cube("Road_Edge_Line_"+str(x),(x,2,.012),(.10,74,.018),roadline,.01)
for y in range(-31,38,5):
    cube("Lane_Dash_"+str(y),(0,y,.014),(.14,2.1,.018),roadline,.01)
# Wet reflective puddle patches are shallow glossy plates, not transparent decals.
for i,(x,y,sx,sy) in enumerate([(-4,-7,2.7,1.3),(3,-12,3.8,1.5),(-1,4,2.5,1.1),(5,13,2.4,1.0),(-5,21,3.2,1.4)]):
    puddle=material("Puddle_Reflective_"+str(i),(.035,.05,.09),.65,.055)
    cube("Puddle_"+str(i),(x,y,.012),(sx,sy,.012),puddle,.08)

# Torii in middle distance, framed toward the right side of the shot.
torii(4.5,17,0,"Main_Torii")
torii(-10,30,0,"Distant_Torii")

# Elevated expressway with supports, rails, pylons and repeating lights.
cube("Expressway_Deck",(-1,20,7.2),(25,48,.75),steel,.18)
cube("Expressway_Underside",(-1,20,6.72),(24.4,47,.24),concrete,.08)
for x in (-12.6,10.6):
    cube("Expressway_Rail_"+str(x),(x,20,8.0),(.28,48,1.05),steel,.08)
    for y in range(-2,44,4):
        cube("Rail_Light_"+str(x)+"_"+str(y),(x,y,8.58),(.12,.2,.08),lampmat,.03)
for x in (-10,8):
    for y in (5,20,35):
        cube("Bridge_Pier_"+str(x)+"_"+str(y),(x,y,3.2),(.85,.95,6.4),concrete,.12)
# Girder cross beams and underside lamps.
for y in range(-1,43,6):
    cube("Bridge_Cross_Girder_"+str(y),(-1,y,6.75),(24,.32,.34),steel,.05)
    cube("Bridge_Underside_Light_"+str(y),(-1,y,6.56),(.45,.25,.09),lampmat,.04)

# Buildings: dark towers with modular glowing window strips.
def building(name,x,y,w,d,h,seed):
    cube(name+"_Mass",(x,y,h*.5),(w,d,h),glass,.08)
    rng=__import__("random").Random(seed)
    floors=max(3,int(h/1.35)); cols=max(2,int(w/1.1))
    for f in range(floors):
        z=.65+f*1.25
        if z>h-.25: break
        for c in range(cols):
            xx=x-w*.42+c*(w*.84/max(1,cols-1))
            for face in (-1,1):
                yy=y+face*(d*.5+.012)
                if rng.random()<.30: continue
                m=window_warm if rng.random()<.22 else window_cyan
                cube(name+"_Window_"+str(f)+"_"+str(c)+"_"+str(face),(xx,yy,z),(.42,.035,.55),m,.025)
    cube(name+"_Roof_Rim",(x,y,h+.12),(w+.16,d+.16,.22),steel,.035)
    return h
for i,args in enumerate([
    ("Shinjuku_Tower_A",-14,17,5.5,5.5,22),
    ("Shinjuku_Tower_B",-19,27,6.5,6.5,29),
    ("Shinjuku_Tower_C",15,19,6,6,25),
    ("Shinjuku_Tower_D",20,31,7,7,33),
    ("Tokyo_Midrise_A",-15,-2,5,6,13),
    ("Tokyo_Midrise_B",15,-5,5,6,15),
    ("Tokyo_Midrise_C",-20,39,7,7,18),
    ("Tokyo_Midrise_D",22,43,7,7,21),
]):
    building(*args,seed=300+i)

# Original red-white lattice broadcast tower in the far skyline.
tx,ty=0,42
for z in (1,5,10,15,20,25):
    width=5.8*(1-z/32)+.45
    cube("Tower_Crossbar_"+str(z),(tx,ty,z),(width,.35,.28),red if z%2 else concrete,.04)
for side in (-1,1):
    beam("Tower_Leg_"+str(side),(tx+side*3,ty,0),(tx+side*.35,ty,28),.28,.32,red)
for z in range(3,27,4):
    width=5.8*(1-z/32)+.45
    beam("Tower_Lattice_A_"+str(z),(tx-width*.5,ty-.05,z),(tx+width*.5,ty-.05,z+3.5),.11,.12,red)
    beam("Tower_Lattice_B_"+str(z),(tx+width*.5,ty-.05,z),(tx-width*.5,ty-.05,z+3.5),.11,.12,red)
cylinder("Tower_Antenna",(tx,ty,30.5),.09,5,red,12)
for z in (9,18,26):
    torus_obj=None
    sphere("Tower_Warning_Light_"+str(z),(tx,ty-.3,z),.18,redglow)

# Sakura trees: trunks, branches and clustered low-poly blossom crowns.
def sakura(name,x,y,height,seed):
    import random
    rng=random.Random(seed)
    cylinder(name+"_Trunk",(x,y,height*.32),.20,height*.64,bark,12)
    for j in range(5):
        ang=math.tau*j/5
        a=(x,y,height*.40)
        b=(x+math.cos(ang)*1.8,y+math.sin(ang)*1.2,height*.78+rng.uniform(-.3,.5))
        beam(name+"_Branch_"+str(j),a,b,.12,.12,bark)
    for j in range(22):
        ang=rng.random()*math.tau
        radius=rng.uniform(.35,2.1)
        z=height*rng.uniform(.62,1.04)
        loc=(x+math.cos(ang)*radius,y+math.sin(ang)*radius*.72,z)
        size=rng.uniform(.48,.92)
        sphere(name+"_Blossom_Cluster_"+str(j),loc,size,petal1 if j%3 else petal2,(1,.82,.72))
    return height
sakura("Sakura_Left",-8,-1,7.2,11)
sakura("Sakura_Right",11,8,8.0,17)
sakura("Sakura_Back", -12,25,6.5,29)

# Japanese street lamps and a violet vertical sign.
for i,(x,y) in enumerate([(-8,-9),(8,-3),(-8,12),(9,25)]):
    cylinder("Street_Lamp_Pole_"+str(i),(x,y,2.6),.075,5.2,steel,12)
    beam("Street_Lamp_Arm_"+str(i),(x,y,5.1),(x+(-1 if x<0 else 1)*.8,y,5.35),.08,.08,steel)
    sphere("Street_Lamp_Bulb_"+str(i),(x+(-1 if x<0 else 1)*.8,y,5.28),.19,lampmat)
cube("Tokyo_Violet_Banner_Frame",(9.25,15,4.1),(.25,.5,5.0),steel,.06)
cube("Tokyo_Violet_Banner",(9.0,14.72,4.1),(.10,.12,4.45),purple,.02)
# Text is editable geometry, suitable as a sign in the 3D scene.
font=bpy.data.curves.new("Tokyo_Sign_Text_Curve","FONT")
font.body="東京"; font.size=1.25; font.extrude=.012
text_obj=bpy.data.objects.new("Tokyo_Sign_Text",font); ENV.objects.link(text_obj)
text_obj.location=(8.91,14.62,3.55); text_obj.rotation_euler=(math.pi/2,0,math.pi/2)
font.materials.append(lampmat)

# Large moon and atmospheric backdrop.
sphere("Large_Moon",(0,39,30),6.2,moonmat,(1,.22,1))
# Far skyline silhouette blocks.
for i in range(14):
    x=-28+i*4.2
    h=__import__("random").Random(i+50).uniform(8,19)
    cube("Far_Skyline_"+str(i),(x,52,h*.5),(3.8,2,h),material("Far_Building_"+str(i),(.012,.018,.035),.25,.7),.02)

# Subtle fog world volume.
volmat=bpy.data.materials.new("Tokyo_Purple_Atmosphere")
volmat.use_nodes=True
nodes=volmat.node_tree.nodes; links=volmat.node_tree.links
nodes.clear()
out=nodes.new("ShaderNodeOutputMaterial"); vol=nodes.new("ShaderNodeVolumePrincipled")
vol.inputs["Color"].default_value=(.19,.12,.38,1)
vol.inputs["Density"].default_value=.008
links.new(vol.outputs["Volume"],out.inputs["Volume"])
# Keep volume in a large cube so the fog remains local and controllable.
fog=cube("Purple_Atmosphere_Volume",(0,22,12),(70,90,45),None)
fog.data.materials.append(volmat)
fog.display_type="WIRE"

# Lighting setup for preview render.
def area(name, loc, target, color, energy, size):
    data=bpy.data.lights.new(name,"AREA"); data.energy=energy; data.color=color; data.shape="DISK"; data.size=size
    o=bpy.data.objects.new(name,data); CAM.objects.link(o); o.location=loc
    o.rotation_euler=(Vector(target)-o.location).to_track_quat("-Z","Y").to_euler()
    return o
area("Moon_Key",(0,25,26),(0,0,0),(.36,.43,1),4500,18)
area("Violet_Rim",(-9,6,8),(0,0,1),(.48,.08,1),2800,12)
area("Warm_Torii_Fill",(7,18,6),(0,4,1),(1,.12,.08),1900,8)
area("Front_Cool_Fill",(0,-12,9),(0,0,0),(.16,.42,1),2100,10)
sun_data=bpy.data.lights.new("Night_Moonlight","SUN"); sun_data.energy=.28; sun_data.color=(.34,.42,1)
sun=bpy.data.objects.new("Night_Moonlight",sun_data); CAM.objects.link(sun); sun.rotation_euler=(math.radians(24),math.radians(-18),math.radians(-28))

# Low cinematic preview camera, road leads into torii and skyline.
camera_data=bpy.data.cameras.new("Tokyo_Menu_Preview_Camera")
camera=bpy.data.objects.new("Tokyo_Menu_Preview_Camera",camera_data); CAM.objects.link(camera)
camera.location=(15,-24,8.0)
target=Vector((0,13,8.2))
camera.rotation_euler=(target- camera.location).to_track_quat("-Z","Y").to_euler()
camera_data.lens=34
scene.camera=camera
scene.render.image_settings.file_format="PNG"
scene.render.filepath=str(PNG)
scene.use_nodes=True
nt=scene.node_tree; nt.nodes.clear()
rl=nt.nodes.new("CompositorNodeRLayers")
gl=nt.nodes.new("CompositorNodeGlare"); gl.glare_type="FOG_GLOW"; gl.threshold=1.3; gl.quality="MEDIUM"
comp=nt.nodes.new("CompositorNodeComposite")
nt.links.new(rl.outputs["Image"],gl.inputs["Image"]); nt.links.new(gl.outputs["Image"],comp.inputs["Image"])

# Organise and export environment collection only; lights/camera remain in blend.
bpy.ops.object.select_all(action="DESELECT")
for o in ENV.objects:
    if o.type in {"MESH","CURVE","FONT"}: o.select_set(True)
bpy.context.view_layer.objects.active=next((o for o in ENV.objects if o.type=="MESH"),None)
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
bpy.ops.export_scene.fbx(filepath=str(FBX),use_selection=True,apply_scale_options="FBX_SCALE_ALL",object_types={"MESH","EMPTY","OTHER"},bake_space_transform=False)
scene.render.filepath=str(PNG)
bpy.ops.render.render(write_still=True)

manifest={
    "asset":"Tokyo_Night_Environment",
    "engine_source":"Blender procedural bpy",
    "outputs":{"blend":str(BLEND),"fbx":str(FBX),"preview":str(PNG)},
    "features":["wet asphalt road and puddle plates","two vermilion torii gates","elevated expressway with rail lights","eight modular Tokyo buildings","red-white lattice broadcast tower","three stylised sakura trees","street lamps and editable 東京 neon sign","large moon and purple atmosphere volume"],
    "notes":["All environment geometry is procedural and editable.","The scene is an environment asset, not a Unity HDRP scene.","The Blender preview render is generated only when this script is executed in Blender."]
}
REPORT.write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding="utf-8")
print("Environment assets written:", BLEND, FBX, PNG)
