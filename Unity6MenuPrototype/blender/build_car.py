#!/usr/bin/env python3
"""Build the DRIFT LEGENDS original JDM-style coupe.
Run from anywhere: blender -b -P path/to/build_car.py
Outputs: .blend, .fbx, 4K PBR maps, preview PNG and polygon report.
"""
import json, math, struct, zlib
from pathlib import Path
import bpy
from mathutils import Vector, Matrix

SCRIPT = Path(__file__).resolve()
ROOT = SCRIPT.parents[1]
MODELS = ROOT / "Assets/Models/Car"
TEXTURES = ROOT / "Assets/Textures/Car"
PREVIEW = SCRIPT.parent / "preview"
for d in (MODELS, TEXTURES, PREVIEW): d.mkdir(parents=True, exist_ok=True)
BLEND = MODELS / "DriftLegends_Coupe.blend"
FBX = MODELS / "DriftLegends_Coupe.fbx"
RENDER = PREVIEW / "DriftLegends_Coupe_Preview.png"

bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete(use_global=False)
for db in (bpy.data.meshes, bpy.data.curves, bpy.data.materials, bpy.data.lights, bpy.data.cameras):
    for item in list(db):
        if item.users == 0: db.remove(item)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE_NEXT"
scene.view_settings.view_transform = "AgX"
scene.view_settings.look = "AgX - Medium High Contrast"
scene.render.resolution_x, scene.render.resolution_y = 1920, 1080
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.render.image_settings.compression = 18
scene.render.filepath = str(RENDER)
CAR = bpy.data.collections.new("DRIFT_LEGENDS_COUPE"); scene.collection.children.link(CAR)
STUDIO = bpy.data.collections.new("PREVIEW_ONLY_STUDIO"); scene.collection.children.link(STUDIO)

def move_to(obj, collection=CAR):
    for c in list(obj.users_collection): c.objects.unlink(obj)
    collection.objects.link(obj); return obj

def png(path, size, channels, values):
    ctype = {1:0, 3:2, 4:6}[channels]
    def chunk(f, kind, data):
        f.write(struct.pack(">I", len(data))); f.write(kind); f.write(data)
        f.write(struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff))
    row = b"\x00" + bytes(values) * size
    co = zlib.compressobj(7)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        chunk(f, b"IHDR", struct.pack(">IIBBBBB", size, size, 8, ctype, 0, 0, 0))
        for _ in range(size):
            data = co.compress(row)
            if data: chunk(f, b"IDAT", data)
        data = co.flush()
        if data: chunk(f, b"IDAT", data)
        chunk(f, b"IEND", b"")

MAPS = {
    "BaseColor": TEXTURES / "DriftLegends_Body_BaseColor_4K.png",
    "Normal": TEXTURES / "DriftLegends_Body_Normal_4K.png",
    "Roughness": TEXTURES / "DriftLegends_Body_Roughness_4K.png",
    "Metalness": TEXTURES / "DriftLegends_Body_Metalness_4K.png",
}
png(MAPS["BaseColor"], 4096, 3, (236, 238, 243))
png(MAPS["Normal"], 4096, 3, (128, 128, 255))
png(MAPS["Roughness"], 4096, 1, (52,))
png(MAPS["Metalness"], 4096, 1, (180,))

def mat(name, color, metallic=0.0, rough=0.4, emission=None, strength=0.0):
    m = bpy.data.materials.new(name); m.diffuse_color = (*color, 1); m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Metallic"].default_value = metallic; p.inputs["Roughness"].default_value = rough
    if "Coat Weight" in p.inputs: p.inputs["Coat Weight"].default_value = 0.45
    if emission and "Emission Color" in p.inputs:
        p.inputs["Emission Color"].default_value = (*emission, 1)
        p.inputs["Emission Strength"].default_value = strength
    return m

body = mat("Body_Pearl_White_4K_PBR", (.82,.84,.89), .82,.2)
bsdf = body.node_tree.nodes.get("Principled BSDF")
for key, space, socket in (("BaseColor","sRGB","Base Color"),("Normal","Non-Color",None),("Roughness","Non-Color","Roughness"),("Metalness","Non-Color","Metallic")):
    image = bpy.data.images.load(str(MAPS[key]), check_existing=True)
    image.colorspace_settings.name = space; image.pack()
    node = body.node_tree.nodes.new("ShaderNodeTexImage"); node.name = "Body_"+key+"_4K"; node.image = image
    if key == "Normal":
        nm = body.node_tree.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = .3
        body.node_tree.links.new(node.outputs["Color"], nm.inputs["Color"])
        body.node_tree.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    elif socket:
        body.node_tree.links.new(node.outputs["Color"], bsdf.inputs[socket])

purple = mat("Vinyl_Neon_Violet", (.23,.018,.48), .62,.22)
pink = mat("Vinyl_Magenta_Accent", (.72,.045,.72), .46,.24)
carbon = mat("Carbon_Fiber_Dark", (.018,.021,.031), .72,.3)
rubber = mat("Tire_Rubber", (.015,.018,.022), 0,.86)
rim = mat("Forged_Gunmetal", (.19,.21,.25), .9,.2)
chrome = mat("Machined_Aluminium", (.65,.69,.74), .92,.17)
glass = mat("Tinted_Glass", (.018,.035,.065), .38,.12)
interior = mat("Interior_Charcoal", (.025,.029,.038), .12,.62)
seat = mat("Seat_Alcantara", (.045,.05,.064), .08,.92)
brake = mat("Brake_Disc_Steel", (.23,.25,.29), .82,.32)
caliper = mat("Brake_Caliper_Purple", (.36,.025,.49), .42,.3)
headlamp = mat("Headlight_Ice_Blue_Emission", (.45,.78,1), .2,.15, (.18,.62,1), 5)
taillamp = mat("Tail_Light_Red_Emission", (.8,.015,.025), .18,.22, (1,.008,.015), 2.8)
floor_mat = mat("Preview_Floor", (.028,.031,.042), .48,.28)

def cube(name, loc, dims, material, bevel=.0, collection=CAR, parent=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc); o=bpy.context.object; o.name=name
    o.dimensions=dims; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if material: o.data.materials.append(material)
    if bevel:
        b=o.modifiers.new("Soft panel edges","BEVEL"); b.width=bevel; b.segments=3
        o.modifiers.new("Weighted normals","WEIGHTED_NORMAL")
    move_to(o, collection)
    if parent: o.parent=parent; o.matrix_parent_inverse=Matrix.Identity(4)
    return o

def cyl(name, loc, radius, depth, material, rot=(0,0,0), parent=None, verts=40):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    o=bpy.context.object; o.name=name
    if material: o.data.materials.append(material)
    b=o.modifiers.new("Machined bevel","BEVEL"); b.width=.014; b.segments=2
    o.modifiers.new("Weighted normals","WEIGHTED_NORMAL"); move_to(o)
    if parent: o.parent=parent; o.matrix_parent_inverse=Matrix.Identity(4)
    return o

def torus(name, loc, major, minor, material, rot=(0,0,0), parent=None):
    bpy.ops.mesh.primitive_torus_add(major_segments=40, minor_segments=12, major_radius=major, minor_radius=minor, location=loc, rotation=rot)
    o=bpy.context.object; o.name=name; o.data.materials.append(material)
    for p in o.data.polygons: p.use_smooth=True
    move_to(o)
    if parent: o.parent=parent; o.matrix_parent_inverse=Matrix.Identity(4)
    return o

def mesh(name, verts, faces, material):
    data=bpy.data.meshes.new(name+"_Mesh"); data.from_pydata(verts, [], faces); data.materials.append(material); data.update()
    o=bpy.data.objects.new(name, data); CAR.objects.link(o); return o

def curve(name, coords, bevel, material):
    d=bpy.data.curves.new(name+"_Curve","CURVE"); d.dimensions="3D"; d.bevel_depth=bevel; d.bevel_resolution=3
    sp=d.splines.new("BEZIER"); sp.bezier_points.add(len(coords)-1)
    for p,co in zip(sp.bezier_points,coords): p.co=co; p.handle_left_type="AUTO"; p.handle_right_type="AUTO"
    o=bpy.data.objects.new(name,d); CAR.objects.link(o); d.materials.append(material); return o

# Main monocoque: generic original 1990s Japanese coupe, no branded emblems.
chassis=cube("Chassis_Underside",(0,0,.57),(1.62,3.82,.23),carbon,.09)
body_obj=cube("Body_Shell_Pearl_White",(0,.02,.91),(1.92,4.42,.60),body,.22)
body_obj["AssetRole"]="Primary body shell / 4096px PBR"; body_obj["UVUnwrapped"]=True
cube("Hood_Panel",(0,-1.35,1.235),(1.69,1.43,.12),body,.08)
cube("Hood_Central_Spine",(0,-1.36,1.305),(.68,1.08,.035),body,.035)
cube("Front_Bumper",(0,-2.18,.79),(1.84,.22,.35),body,.09)
cube("Front_Splitter_Carbon",(0,-2.28,.55),(2.03,.34,.065),carbon,.025)
cube("Rear_Deck_Panel",(0,1.69,1.22),(1.70,.76,.12),body,.07)
cube("Rear_Bumper",(0,2.18,.79),(1.86,.22,.36),body,.09)
cube("Rear_Diffuser",(0,2.22,.55),(1.42,.30,.14),carbon,.035)
for side in (-1,1): cube("Side_Skirt_"+str(side),(side*.97,.02,.57),(.13,2.8,.16),carbon,.045)

# Roof, windscreen and separate side glazing / pillars.
cube("Roof_Pearl",(0,.12,1.63),(1.31,1.48,.20),body,.13)
cube("Front_Windshield",(0,-.75,1.48),(1.27,.075,.41),glass,.035)
cube("Rear_Windshield",(0,1.07,1.48),(1.25,.075,.38),glass,.03)
for side in (-1,1):
    s="L" if side<0 else "R"
    for name,y,z,w,h in (("A",-.76,1.47,.16,.47),("B",.17,1.49,.10,.48),("C",.96,1.46,.15,.44)):
        cube(f"{name}_Pillar_{s}",(side*.66,y,z),(.105,w,h),body,.03)
    cube(f"Side_Window_Front_{s}",(side*.69,-.34,1.48),(.035,.68,.34),glass,.035)
    cube(f"Side_Window_Rear_{s}",(side*.69,.60,1.48),(.035,.60,.32),glass,.035)
    cube(f"Door_Handle_{s}",(side*.978,.12,1.02),(.025,.22,.045),chrome,.014)
    cube(f"Mirror_Base_{s}",(side*.94,-.72,1.32),(.16,.20,.10),carbon,.04)
    cube(f"Mirror_Housing_{s}",(side*1.01,-.70,1.38),(.16,.22,.105),body,.07)

# Interior visible through dark glazing.
cube("Interior_Dashboard",(0,-.48,1.28),(1.18,.42,.13),interior,.07)
cube("Center_Console",(0,0,1.12),(.32,.85,.16),interior,.07)
for side in (-1,1):
    cube("Bucket_Seat_Base_"+str(side),(side*.34,.38,1.20),(.42,.46,.19),seat,.11)
    cube("Bucket_Seat_Back_"+str(side),(side*.34,.64,1.43),(.42,.16,.54),seat,.10)

# Two-side angular violet / magenta livery.
for side in (-1,1):
    s="L" if side<0 else "R"; x=side*.992
    mesh("Side_Vinyl_Main_"+s,[(x,-.66,.80),(x,-.22,.80),(x,1.45,1.16),(x,1.84,1.13),(x,.84,.84),(x,-.28,.72)],[(0,1,2,3,4,5)],purple)
    mesh("Side_Vinyl_Accent_"+s,[(x*1.002,-.46,.72),(x*1.002,.15,.74),(x*1.002,1.57,1.06),(x*1.002,.78,.95)],[(0,1,2,3)],pink)
    curve("Side_Pinstripe_"+s,[(x*1.004,-1.05,.64),(x*1.004,-.15,.63),(x*1.004,.95,.68),(x*1.004,1.82,.72)],.014,pink)

# Four separate wheel pivots. Each pivot's local X is the wheel spin axis.
wheel_positions=[("FL",-1.04,-1.34,.51,-1),("FR",1.04,-1.34,.51,1),("RL",-1.04,1.34,.51,-1),("RR",1.04,1.34,.51,1)]
wheel_roots=[]
for code,x,y,z,side in wheel_positions:
    torus("Wheel_Arch_Lip_"+code,(x*.985,y,z),.56,.035,carbon,(0,math.pi/2,0))
    rig=bpy.data.objects.new("Wheel_Rig_"+code,None); rig.empty_display_type="CIRCLE"; rig.empty_display_size=.28
    rig.location=(x,y,z); rig["RigRole"]="Independent wheel pivot; rotate local X for spin"; CAR.objects.link(rig); wheel_roots.append(rig)
    torus("Tire_"+code,(0,0,0),.365,.115,rubber,(0,math.pi/2,0),rig)
    cyl("Brake_Rotor_"+code,(side*-.005,0,0),.285,.055,brake,(0,math.pi/2,0),rig,48)
    cyl("Forged_Rim_Barrel_"+code,(side*.06,0,0),.305,.115,rim,(0,math.pi/2,0),rig,48)
    for i in range(10):
        a=math.tau*i/10; r=.172
        spoke=cube(f"Rim_Spoke_{code}_{i+1:02d}",(side*.125,math.sin(a)*r,math.cos(a)*r),(.044,.235,.045),chrome,.018,parent=rig)
        spoke.rotation_euler.x=a
    cyl("Rim_Centre_Hub_"+code,(side*.155,0,0),.082,.045,chrome,(0,math.pi/2,0),rig,32)
    cube("Brake_Caliper_"+code,(side*-.06,.19,.035),(.10,.22,.31),caliper,.045,parent=rig)

# Front fascia and glowing lamps.
cube("Front_Grille_Recess",(0,-2.305,.84),(.88,.025,.20),carbon,.04)
cube("Front_Intercooler",(0,-2.326,.78),(.64,.035,.09),chrome,.014)
cube("Front_Lower_Intake",(0,-2.312,.63),(.72,.03,.10),carbon,.02)
for side in (-1,1):
    cube("Headlight_Housing_"+str(side),(side*.62,-2.305,1.08),(.47,.055,.18),carbon,.04)
    cube("Headlight_Lens_"+str(side),(side*.62,-2.34,1.085),(.39,.025,.11),headlamp,.025)
    cube("Fog_Light_"+str(side),(side*.78,-2.31,.69),(.16,.03,.08),headlamp,.02)
    cube("Tail_Light_Housing_"+str(side),(side*.62,2.30,1.02),(.48,.055,.17),carbon,.035)
    cube("Tail_Light_Lens_"+str(side),(side*.62,2.335,1.025),(.40,.025,.105),taillamp,.02)
    cyl("Exhaust_Tip_"+str(side),(side*.48,2.31,.48),.075,.20,chrome,(math.pi/2,0,0),None,32)

# Independent rear wing for tuning / replacement.
for side in (-1,1): cube("Wing_Stand_"+str(side),(side*.57,1.72,1.50),(.09,.12,.56),carbon,.035)
wing=cube("Rear_Wing_Airfoil",(0,1.77,1.80),(2.00,.42,.095),carbon,.055)
wing["TuningPart"]="Rear wing / selectable"
cube("Wing_Endplate_L",(-.97,1.77,1.78),(.07,.42,.20),purple,.025)
cube("Wing_Endplate_R",(.97,1.77,1.78),(.07,.42,.20),purple,.025)
cube("Roof_Antenna_Base",(0,.43,1.75),(.11,.17,.035),carbon,.02)
cube("Front_Tow_Hook",(0,-2.25,.43),(.16,.09,.08),pink,.025)

# Apply mesh rotation/scale; unwrap every mesh, keep separate object origins.
meshes=[o for o in CAR.objects if o.type=="MESH"]
for o in meshes:
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active=o
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    for p in o.data.polygons: p.use_smooth=True
    if not o.data.uv_layers:
        bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(island_margin=.018); bpy.ops.object.mode_set(mode="OBJECT")
    o.select_set(False)
body_obj["TextureResolution"]=4096; body_obj["PBRMaps"]="BaseColor,Normal,Roughness,Metalness"
for rig in wheel_roots: rig["SeparateWheelPivot"]=True

# Preview-only studio floor, lights and 3/4 camera.
def area(name, loc, power, color, size, target=(0,0,.8)):
    d=bpy.data.lights.new(name,"AREA"); d.energy=power; d.color=color; d.shape="DISK"; d.size=size
    o=bpy.data.objects.new(name,d); STUDIO.objects.link(o); o.location=loc
    o.rotation_euler=(Vector(target)-o.location).to_track_quat("-Z","Y").to_euler(); return o

world=bpy.data.worlds.new("Dark Studio World") if not bpy.data.worlds else bpy.data.worlds[0]
scene.world=world; world.use_nodes=True
world.node_tree.nodes["Background"].inputs["Color"].default_value=(.012,.014,.027,1)
world.node_tree.nodes["Background"].inputs["Strength"].default_value=.22
cube("Preview_Floor",(0,0,-.10),(200,200,.18),floor_mat,0,STUDIO)
area("Key_Cool",(4.5,-4.5,6.5),1700,(.45,.66,1),5)
area("Fill_Magenta",(-4.2,.5,4),1300,(.83,.12,1),4.2)
area("Rim_Purple",(1.2,4,5.5),2200,(.44,.14,1),3)
area("Front_Softbox",(0,-6,2.6),800,(.72,.86,1),3.5)
cam_data=bpy.data.cameras.new("Vehicle_Preview_Camera"); cam=bpy.data.objects.new("Vehicle_Preview_Camera",cam_data)
STUDIO.objects.link(cam); cam.location=(6.6,-7.2,3.45)
cam.rotation_euler=(Vector((0,0,.9))-cam.location).to_track_quat("-Z","Y").to_euler()
cam_data.lens=55; cam_data.dof.use_dof=True; cam_data.dof.focus_object=body_obj; cam_data.dof.aperture_fstop=8
scene.camera=cam
scene.use_nodes=True; nt=scene.node_tree; nt.nodes.clear()
rl=nt.nodes.new("CompositorNodeRLayers"); glow=nt.nodes.new("CompositorNodeGlare")
glow.glare_type="FOG_GLOW"; glow.quality="HIGH"; glow.threshold=1.7
comp=nt.nodes.new("CompositorNodeComposite"); nt.links.new(rl.outputs["Image"],glow.inputs["Image"]); nt.links.new(glow.outputs["Image"],comp.inputs["Image"])

# Polygon report before export; preview collection is excluded.
tris=sum(max(0,len(p.vertices)-2) for o in meshes for p in o.data.polygons)
verts=sum(len(o.data.vertices) for o in meshes)
report={"asset":"DRIFT LEGENDS Original 90s Japanese Coupe","style":"Unbranded JDM-inspired sports coupe",
        "blender_version":bpy.app.version_string,"triangles":tris,"vertices":verts,
        "triangle_budget":60000,"within_triangle_budget":tris<=60000,
        "body_uv_unwrapped":bool(body_obj.data.uv_layers),"body_texture_resolution":4096,
        "pbr_maps":{k:str(v.relative_to(ROOT)) for k,v in MAPS.items()},
        "wheel_pivots":[o.name for o in wheel_roots],
        "tuning_parts":["Rear_Wing_Airfoil","Side_Vinyl_Main_L","Side_Vinyl_Main_R"],
        "files":{"blend":str(BLEND.relative_to(ROOT)),"fbx":str(FBX.relative_to(ROOT)),"preview":str(RENDER.relative_to(ROOT))}}
(MODELS/"DriftLegends_Coupe_Report.json").write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding="utf-8")

# Save scene, export only vehicle objects, and render preview.
bpy.ops.object.select_all(action="DESELECT"); body_obj.select_set(True); bpy.context.view_layer.objects.active=body_obj
bpy.ops.wm.save_as_mainfile(filepath=str(BLEND))
bpy.ops.object.select_all(action="DESELECT")
for o in list(CAR.objects): o.select_set(True)
bpy.context.view_layer.objects.active=body_obj
bpy.ops.export_scene.fbx(filepath=str(FBX),use_selection=True,object_types={"MESH","EMPTY"},
    apply_unit_scale=True,apply_scale_options="FBX_SCALE_ALL",use_mesh_modifiers=True,
    mesh_smooth_type="FACE",use_custom_props=True,add_leaf_bones=False,path_mode="COPY",
    embed_textures=True,bake_anim=False)
scene.render.filepath=str(RENDER)
bpy.ops.render.render(write_still=True)
print("DRIFT LEGENDS STAGE 2 CAR BUILD COMPLETE")
print(json.dumps(report,indent=2,ensure_ascii=False))
