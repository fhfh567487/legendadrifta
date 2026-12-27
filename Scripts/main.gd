extends Node3D

# DRIFT LEGENDS — standalone Godot 4 arcade drift game.
# WASD / arrows: drive | Space: handbrake | Tab: garage | C: camera | Esc: close garage

const CARS = [
    {"name":"Hachi-Roku", "price":0, "power":1.0, "grip":1.00, "rarity":"COMMON", "color":Color("#e8e8e8")},
    {"name":"Silvia S13", "price":4500, "power":1.18, "grip":0.94, "rarity":"RARE", "color":Color("#40a9ff")},
    {"name":"Supra MK4", "price":14000, "power":1.42, "grip":1.04, "rarity":"EPIC", "color":Color("#ff9d32")},
    {"name":"Skyline R34", "price":32000, "power":1.68, "grip":1.10, "rarity":"LEGENDARY", "color":Color("#4169e1")},
    {"name":"RX-7 Spirit", "price":58000, "power":1.90, "grip":0.91, "rarity":"LEGENDARY", "color":Color("#f04f68")}
]
const UPGRADE_COST = {"ENGINE":1800, "TURBO":2400, "SUSPENSION":1600, "BRAKES":1300}
const SAVE_PATH = "user://drift_legends_save.json"
const CASE_COST = 2500

var cash = 10000
var owned = ["Hachi-Roku"]
var selected_car = "Hachi-Roku"
var upgrades = {"ENGINE":0, "TURBO":0, "SUSPENSION":0, "BRAKES":0}
var score = 0.0
var lifetime_score = 0
var best_score = 0
var car_root
var camera
var speed = 0.0
var yaw = PI
var velocity = Vector3.ZERO
var camera_far = true
var handbrake = false
var garage
var garage_list
var cash_label
var speed_label
var score_label
var toast_label
var toast_time = 0.0
var smoke_clock = 0.0
var rng = RandomNumberGenerator.new()
var menu_active = true
var selected_track = "TOKYO NIGHT LOOP"
var menu_root
var menu_content
var legacy_panel
var menu_art
var menu_hotspots: Array = []
var hud_root
var menu_panel
var menu_content_panel
var profile_panel
var player_name_label
var profile_level_label
var profile_xp_label
var profile_xp_bar
var menu_cash_label
var menu_stars_label
var page_title_label
var nav_buttons: Array = []
var route_label
var location_label
var car_caption_label
var nitro_label
var nitro = 100.0
var stars = 0
var player_level = 1
var player_xp = 0
var daily_reward_date = ""
var master_volume = 0.8
var wheel_rays = []
var wheel_visuals = []
var car_visual
var drift_paid = 0.0
const WHEEL_RADIUS = 0.48
const SUSPENSION_REST = 0.20
const SUSPENSION_TRAVEL = 0.24
const SUSPENSION_SPRING = 30000.0
const SUSPENSION_DAMPING = 3800.0
const TIRE_GRIP = 1.55

func _ready():
    rng.randomize()
    _load_save()
    _build_world()
    _spawn_car()
    _build_ui()
    _refresh_hud()

func _material(hex_color, metallic = 0.0, roughness = 0.8):
    var material = StandardMaterial3D.new()
    material.albedo_color = hex_color if typeof(hex_color) == TYPE_COLOR else Color(hex_color)
    material.metallic = metallic
    material.roughness = roughness
    return material

func _box(parent, node_name, size, position, hex_color, metallic = 0.0):
    var mesh_instance = MeshInstance3D.new()
    mesh_instance.name = node_name
    var mesh = BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.position = position
    if hex_color is Material:
        mesh_instance.material_override = hex_color
    else:
        mesh_instance.material_override = _material(hex_color, metallic)
    parent.add_child(mesh_instance)
    return mesh_instance

func _build_world():
    var world_env = WorldEnvironment.new()
    var environment = Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    var sky_material = ProceduralSkyMaterial.new()
    sky_material.sky_top_color = Color("#071020")
    sky_material.sky_horizon_color = Color("#293348")
    sky_material.ground_bottom_color = Color("#090d16")
    sky_material.ground_horizon_color = Color("#293348")
    environment.sky.sky_material = sky_material
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#65718b")
    environment.ambient_light_energy = 0.42
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = environment
    add_child(world_env)

    var moonlight = DirectionalLight3D.new()
    moonlight.rotation_degrees = Vector3(-32, -25, 0)
    moonlight.light_energy = 0.34
    moonlight.light_color = Color("#9bbaff")
    moonlight.shadow_enabled = true
    add_child(moonlight)

    _static_box(self, "TokyoWorldFloor", Vector3(4000,1.0,3000), Vector3(800,-0.5,100), "#151b27", 0.08)
    _build_tokyo_district()
    _build_tokyo_loop()
    _build_touge_pass()
    _build_tokyo_landmarks()
    _build_industrial_map()

    camera = Camera3D.new()
    camera.current = true
    camera.fov = 48
    camera.near = 0.08
    camera.far = 1800
    add_child(camera)
    camera.global_position = Vector3(6.5,3.0,-7.5)

func _static_box(parent, node_name, size, position, color, metallic = 0.0):
    var body = StaticBody3D.new()
    body.name = node_name
    body.position = position
    parent.add_child(body)
    var collision = CollisionShape3D.new()
    var shape = BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    _box(body, node_name+"_Visual", size, Vector3.ZERO, color, metallic)
    return body

func _add_road_segment(a: Vector3, b: Vector3, width: float, with_rails: bool):
    var delta = b-a
    var length = delta.length()
    if length < 0.2:
        return
    var forward = delta.normalized()
    var right = forward.cross(Vector3.UP).normalized()
    if right.length() < 0.1:
        right = Vector3.RIGHT
    var up = right.cross(forward).normalized()
    var basis = Basis(right, up, -forward).orthonormalized()
    var center = (a+b)*0.5 - up*0.15
    var road = StaticBody3D.new()
    road.name = "TougeRoadSegment" if with_rails else "TokyoRoadSegment"
    road.transform = Transform3D(basis, center)
    add_child(road)

    var slab_size = Vector3(width,0.30,length+0.8)
    var slab_shape = BoxShape3D.new()
    slab_shape.size = slab_size
    var slab_collision = CollisionShape3D.new()
    slab_collision.shape = slab_shape
    road.add_child(slab_collision)
    var slab_mesh = BoxMesh.new()
    slab_mesh.size = slab_size
    var slab_visual = MeshInstance3D.new()
    slab_visual.mesh = slab_mesh
    slab_visual.material_override = _material("#171d27",0.16,0.32)
    road.add_child(slab_visual)

    if with_rails:
        for side in [-1.0,1.0]:
            var rail_pos = Vector3(side*(width*0.5+0.12),0.66,0)
            var rail_size = Vector3(0.28,1.25,length+0.8)
            var rail_shape = BoxShape3D.new()
            rail_shape.size = rail_size
            var rail_collision = CollisionShape3D.new()
            rail_collision.shape = rail_shape
            rail_collision.position = rail_pos
            road.add_child(rail_collision)
            var rail_mesh = BoxMesh.new()
            rail_mesh.size = rail_size
            var rail_visual = MeshInstance3D.new()
            rail_visual.mesh = rail_mesh
            rail_visual.position = rail_pos
            rail_visual.material_override = _material("#e2e8ee" if int(abs(a.x+b.z))%2==0 else "#e85a43",0.58,0.3)
            road.add_child(rail_visual)

func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
    var t2 = t*t
    var t3 = t2*t
    return 0.5*((2.0*p1)+(-p0+p2)*t+(2.0*p0-5.0*p1+4.0*p2-p3)*t2+(-p0+3.0*p1-3.0*p2+p3)*t3)

func _build_route(points: Array, road_width: float, mountain: bool):
    var samples: Array[Vector3] = []
    for i in range(points.size()-1):
        var p0: Vector3 = points[max(0,i-1)]
        var p1: Vector3 = points[i]
        var p2: Vector3 = points[i+1]
        var p3: Vector3 = points[min(points.size()-1,i+2)]
        for step in range(10):
            samples.append(_catmull_rom(p0,p1,p2,p3,float(step)/10.0))
    samples.append(points[points.size()-1])
    for i in range(samples.size()-1):
        _add_road_segment(samples[i],samples[i+1],road_width,mountain)
    return samples

func _build_tokyo_district():
    var road_mat = _material("#161c27",0.12,0.3)
    for z in range(-320,321,80):
        var road_mesh = _box(self,"ShibuyaStreet",Vector3(760,0.09,24),Vector3(0,0.025,z),road_mat)
        road_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for x in range(-320,321,80):
        var road_mesh = _box(self,"ShibuyaStreet",Vector3(24,0.09,760),Vector3(x,0.03,0),road_mat)
        road_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

    var dash_mat = _material("#f3d16b",0.15,0.34)
    for x in range(-320,321,26):
        for z in [-320.0, -240.0, -160.0, -80.0, 0.0, 80.0, 160.0, 240.0, 320.0]:
            _box(self,"LaneDash",Vector3(8,0.035,0.22),Vector3(x,0.09,z),dash_mat)

    var building_count = 0
    for ix in range(-4,4):
        for iz in range(-4,4):
            if abs(ix) <= 1 and abs(iz) <= 1:
                continue
            building_count += 1
            var x = float(ix)*80.0+40.0
            var z = float(iz)*80.0+40.0
            var height = rng.randf_range(24.0,76.0)
            var width = rng.randf_range(34.0,43.0)
            var depth = rng.randf_range(34.0,43.0)
            var tint = Color.from_hsv(rng.randf_range(0.58,0.69),0.34,rng.randf_range(0.13,0.25))
            var building = _static_box(self,"TokyoBuilding",Vector3(width,height,depth),Vector3(x,height*0.5,z),tint,0.24)
            var window_colors = ["#18c9ef","#ff4c9a","#ffd16a","#7a85ff"]
            for floor_idx in range(max(2,int(height/8.0))):
                for window_idx in range(3):
                    var wx = -width*0.31+float(window_idx)*width*0.31
                    var wy = -height*0.36+float(floor_idx)*7.0
                    var win_color = window_colors[(building_count+floor_idx+window_idx)%window_colors.size()]
                    _box(building,"NeonWindow",Vector3(2.4,2.8,0.14),Vector3(wx,wy,-depth*0.5-0.09),win_color)
            if building_count%3==0:
                _add_sign(building,"TOKYO",Vector3(0,height*0.18,-depth*0.5-0.22),Color("#00eaff"))
            elif building_count%3==1:
                _add_sign(building,"RAMEN",Vector3(0,height*0.18,-depth*0.5-0.22),Color("#ff557d"))

    # Wide avenue and a wet-looking central crossing.
    _box(self,"ShibuyaCrossing",Vector3(88,0.025,28),Vector3(0,0.085,0),_material("#202633",0.2,0.24))
    for i in range(9):
        _box(self,"CrosswalkStripe",Vector3(3.0,0.035,24),Vector3(-34+i*8.5,0.11,0),_material("#dbe2ed",0.04,0.52))
    _add_sign(self,"SHIBUYA",Vector3(0,13,-13),Color("#ff3f9f"))
    _add_sign(self,"DRIFT CLUB",Vector3(0,9,13),Color("#00eaff"))

    # Street lamps in the downtown blocks.
    for x in range(-280,281,80):
        for z in [-200.0,0.0,200.0]:
            _box(self,"StreetLampPost",Vector3(0.22,7.0,0.22),Vector3(x+13,3.5,z+13),"#283746",0.58)
            var lamp_mesh = _box(self,"StreetLampGlow",Vector3(1.8,0.24,0.8),Vector3(x+13,7.1,z+13),"#ff53a9",0.15)
            var lamp = OmniLight3D.new()
            lamp.position = Vector3(x+13,6.8,z+13)
            lamp.light_color = Color("#ff4f9a")
            lamp.omni_range = 17
            lamp.light_energy = 0.75
            add_child(lamp)

func _add_sign(parent: Node3D, text_value: String, local_pos: Vector3, glow: Color):
    var board = _box(parent,"NeonSignBoard",Vector3(13.0,3.3,0.3),local_pos,"#101a2b",0.4)
    var board_material = _material("#101a2b",0.4,0.28)
    board_material.emission_enabled = true
    board_material.emission = glow*0.12
    board.material_override = board_material

    # Build luminous pseudo-kanji glyphs from actual geometry, avoiding font-dependent 3D text.
    var glyph_count = min(7,max(3,text_value.length()))
    var first_x = local_pos.x-float(glyph_count-1)*0.82
    for glyph_index in range(glyph_count):
        var gx = first_x+float(glyph_index)*1.64
        var pattern = (glyph_index+text_value.length())%4
        var bar_w = 0.94 if pattern%2==0 else 0.68
        _box(parent,"NeonGlyphTop",Vector3(bar_w,0.13,0.08),Vector3(gx,local_pos.y+0.86,local_pos.z-0.22),glow)
        _box(parent,"NeonGlyphBottom",Vector3(bar_w,0.13,0.08),Vector3(gx,local_pos.y-0.86,local_pos.z-0.22),glow)
        _box(parent,"NeonGlyphLeft",Vector3(0.13,1.58,0.08),Vector3(gx-bar_w*0.5,local_pos.y,local_pos.z-0.22),glow)
        _box(parent,"NeonGlyphRight",Vector3(0.13,1.58,0.08),Vector3(gx+bar_w*0.5,local_pos.y,local_pos.z-0.22),glow)
        if pattern!=1:
            _box(parent,"NeonGlyphMiddle",Vector3(bar_w,0.12,0.08),Vector3(gx,local_pos.y,local_pos.z-0.22),glow)
        if pattern==2:
            _box(parent,"NeonGlyphDiagonal",Vector3(0.12,1.45,0.08),Vector3(gx,local_pos.y,local_pos.z-0.27),glow)

func _build_tokyo_loop():
    var city_route = [
        Vector3(-150,0.09,160),Vector3(-150,0.09,80),Vector3(-95,0.09,35),
        Vector3(-15,0.09,15),Vector3(85,0.09,20),Vector3(155,0.09,-35),
        Vector3(150,0.09,-120),Vector3(85,0.09,-170),Vector3(-5,0.09,-160),
        Vector3(-100,0.09,-115),Vector3(-175,0.09,-45),Vector3(-150,0.09,160)
    ]
    _build_route(city_route,18.0,false)
    _add_sign(self,"TOKYO NIGHT LOOP",Vector3(-150,7,170),Color("#00eaff"))

func _build_touge_pass():
    var mountain_route = [
        Vector3(420,0.10,300),Vector3(480,4,245),Vector3(550,10,185),
        Vector3(565,17,105),Vector3(520,25,45),Vector3(445,31,15),
        Vector3(400,39,-55),Vector3(450,46,-130),Vector3(540,54,-185),
        Vector3(625,62,-145),Vector3(655,69,-55),Vector3(620,77,30),
        Vector3(545,85,95),Vector3(470,92,145),Vector3(420,96,210)
    ]
    var samples = _build_route(mountain_route,14.0,true)

    # Dark, layered mountain silhouettes around the pass.
    for i in range(12):
        var hill = MeshInstance3D.new()
        var hill_mesh = SphereMesh.new()
        hill_mesh.radius = 1.0
        hill_mesh.height = 2.0
        hill.mesh = hill_mesh
        hill.scale = Vector3(rng.randf_range(42.0,76.0),rng.randf_range(22.0,44.0),rng.randf_range(55.0,95.0))
        hill.position = Vector3(rng.randf_range(330.0,900.0),rng.randf_range(18.0,42.0),rng.randf_range(-310.0,590.0))
        hill.material_override = _material("#111f2a",0.0,1.0)
        add_child(hill)

    for i in range(46):
        var x = rng.randf_range(340,850)
        var z = rng.randf_range(-280,560)
        var candidate = Vector3(x,0,z)
        var near_road = false
        for p in samples:
            if Vector2(p.x,p.z).distance_to(Vector2(x,z)) < 22.0:
                near_road = true
                break
        if near_road:
            continue
        _add_touge_tree(Vector3(x,rng.randf_range(0,10),z),rng.randf_range(0.75,1.55))
    for i in range(8):
        var side = -1.0 if i%2==0 else 1.0
        var px = 415.0+side*25.0
        var pz = 260.0-float(i)*46.0
        _box(self,"TougeDirectionBoard",Vector3(2.0,3.0,0.22),Vector3(px,2,pz),"#e5e9f2",0.25)
        _add_sign(self,"TOUGE",Vector3(px,3.5,pz-0.15),Color("#ff674f"))

func _add_touge_tree(position: Vector3, scale_value: float):
    var trunk = MeshInstance3D.new()
    var trunk_mesh = CylinderMesh.new()
    trunk_mesh.top_radius = 0.16*scale_value
    trunk_mesh.bottom_radius = 0.25*scale_value
    trunk_mesh.height = 3.2*scale_value
    trunk.mesh = trunk_mesh
    trunk.position = position+Vector3(0,1.6*scale_value,0)
    trunk.material_override = _material("#332b28")
    add_child(trunk)
    var crown = MeshInstance3D.new()
    var crown_mesh = CylinderMesh.new()
    crown_mesh.top_radius = 0.0
    crown_mesh.bottom_radius = 1.25*scale_value
    crown_mesh.height = 3.4*scale_value
    crown.mesh = crown_mesh
    crown.position = position+Vector3(0,4.0*scale_value,0)
    crown.material_override = _material("#102e31",0.05,0.92)
    add_child(crown)

func _build_tokyo_landmarks():
    # Tokyo tower-inspired orange lattice silhouette, built from original primitives.
    var tower_x = 285.0
    var tower_z = -250.0
    _box(self,"TowerBase",Vector3(26,3,26),Vector3(tower_x,1.5,tower_z),"#242d3c",0.45)
    for side in [-1.0,1.0]:
        for other in [-1.0,1.0]:
            var leg = _box(self,"TowerLeg",Vector3(1.7,105,1.7),Vector3(tower_x+side*10,53,tower_z+other*10),"#e76a43",0.45)
            leg.rotation.z = side*other*0.12
    for y in [28.0,58.0,88.0]:
        _box(self,"TowerCrossBeam",Vector3(22,1.2,1.2),Vector3(tower_x,y,tower_z),"#e76a43",0.45)
        _box(self,"TowerCrossBeam",Vector3(1.2,1.2,22),Vector3(tower_x,y,tower_z),"#e76a43",0.45)
    _box(self,"TowerObservationDeck",Vector3(18,3.0,18),Vector3(tower_x,72,tower_z),"#f18a5c",0.35)
    _add_sign(self,"TOKYO",Vector3(tower_x,94,tower_z-12),Color("#ff654f"))
    var tower_light = OmniLight3D.new()
    tower_light.position = Vector3(tower_x,90,tower_z)
    tower_light.light_color = Color("#ff684b")
    tower_light.omni_range = 65
    tower_light.light_energy = 1.1
    add_child(tower_light)


func _build_industrial_map():
    var file = FileAccess.open("res://Assets/Maps/industrial_map_data.json", FileAccess.READ)
    if file == null:
        push_warning("Industrial map data is missing")
        return
    var compressed_data = Marshalls.base64_to_raw(file.get_as_text().strip_edges())
    var decoded_data = compressed_data.decompress(10952, FileAccess.COMPRESSION_GZIP)
    var data = JSON.parse_string(decoded_data.get_string_from_utf8())
    if typeof(data) != TYPE_DICTIONARY:
        push_warning("Industrial map data is invalid")
        return
    var origin_x = float(data.get("origin_x", 1400.0))
    # Elevated industrial terrain base; the original BeamNG map uses Z-up coordinates.
    _static_box(self, "IndustrialGround", Vector3(1100, 2.0, 1100),
        Vector3(origin_x, 32.0, 0.0), "#34383a", 0.02)

    var object_root = Node3D.new()
    object_root.name = "IndustrialStaticObjects"
    add_child(object_root)
    for item in data.get("objects", []):
        if item.size() < 9:
            continue
        var px = origin_x + float(item[0])
        var py = float(item[1])
        var pz = float(item[2])
        var sx = max(0.35, float(item[3]))
        var sy = max(0.35, float(item[5]))
        var sz = max(0.35, float(item[4]))
        var yaw_value = float(item[6])
        var annotation = str(item[7])
        var model_name = str(item[8]).to_lower()
        var tint = Color("#59636a")
        if "container" in model_name:
            tint = Color("#8b5541") if "brown" in model_name else Color("#426b7c")
        elif "bld" in model_name or "warehouse" in model_name or annotation == "BUILDINGS":
            tint = Color("#777a78")
        elif "barrier" in model_name or "bollard" in model_name or "pillar" in model_name:
            tint = Color("#b4b1a7")
        elif "fence" in model_name or "rail" in model_name:
            tint = Color("#59646a")
        elif "crane" in model_name:
            tint = Color("#d4a84e")
        var body = _static_box(object_root, "Industrial_" + model_name.get_basename(),
            Vector3(sx, sy, sz), Vector3(px, py + sy * 0.5, pz), tint, 0.18)
        body.rotation.y = -yaw_value

    # Rebuild the wider road ribbons from the source map's road spline nodes.
    var road_tool = SurfaceTool.new()
    road_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var road_vertex_count = 0
    for road in data.get("roads", []):
        if road.size() < 2:
            continue
        var nodes = road[0]
        var half_width = float(road[1]) * 0.5
        for i in range(nodes.size() - 1):
            var a: Vector3 = Vector3(origin_x + float(nodes[i][0]), float(nodes[i][1]) + 0.18, float(nodes[i][2]))
            var b: Vector3 = Vector3(origin_x + float(nodes[i + 1][0]), float(nodes[i + 1][1]) + 0.18, float(nodes[i + 1][2]))
            var forward = Vector3(b.x - a.x, 0.0, b.z - a.z)
            if forward.length() < 1.0:
                continue
            forward = forward.normalized()
            var side = Vector3(-forward.z, 0.0, forward.x) * half_width
            var a1 = a - side
            var a2 = a + side
            var b1 = b - side
            var b2 = b + side
            road_tool.set_normal(Vector3.UP)
            road_tool.add_vertex(a1)
            road_tool.add_vertex(b1)
            road_tool.add_vertex(b2)
            road_tool.add_vertex(a1)
            road_tool.add_vertex(b2)
            road_tool.add_vertex(a2)
            road_vertex_count += 6
    if road_vertex_count > 0:
        var road_mesh = road_tool.commit()
        var road_body = StaticBody3D.new()
        road_body.name = "IndustrialRoadNetwork"
        add_child(road_body)
        var road_visual = MeshInstance3D.new()
        road_visual.mesh = road_mesh
        road_visual.material_override = _material("#303235", 0.05, 0.88)
        road_body.add_child(road_visual)
        var road_collision = CollisionShape3D.new()
        var road_shape = ConcavePolygonShape3D.new()
        road_shape.set_faces(road_mesh.get_faces())
        road_collision.shape = road_shape
        road_body.add_child(road_collision)

func _car_data(car_name):
    for car in CARS:
        if car.name == car_name:
            return car
    return CARS[0]

func _spawn_car():
    if is_instance_valid(car_root):
        car_root.queue_free()
    wheel_rays.clear()
    wheel_visuals.clear()
    car_root = RigidBody3D.new()
    car_root.name = "PlayerDriftCar"
    car_root.mass = 1250.0
    car_root.linear_damp = 0.08
    car_root.angular_damp = 1.15
    car_root.continuous_cd = true
    car_root.can_sleep = false
    car_root.position = Vector3(0,0.06,0)
    car_root.rotation.y = PI
    car_root.freeze = true
    add_child(car_root)

    var chassis_collision = CollisionShape3D.new()
    chassis_collision.name = "ChassisCollision"
    var chassis_shape = BoxShape3D.new()
    chassis_shape.size = Vector3(1.92,0.58,3.75)
    chassis_collision.shape = chassis_shape
    chassis_collision.position = Vector3(0,0.55,0)
    car_root.add_child(chassis_collision)

    var data = _car_data(selected_car)
    var visual_resource = load("res://Assets/Cars/HachiRoku.glb") as PackedScene
    if visual_resource != null:
        car_visual = visual_resource.instantiate()
        car_visual.name = "DetailedJDMBody"
        car_root.add_child(car_visual)
        var paint_mesh = car_visual.find_child("Paint",true,false)
        if paint_mesh is MeshInstance3D:
            paint_mesh.material_override = _material(data.color,0.76,0.22)
        # GLB tyre and rim meshes are replaced with animated wheel assemblies.
        for baked_name in ["Rubber","Rim","Brake"]:
            var baked_wheel_mesh = car_visual.find_child(baked_name,true,false)
            if baked_wheel_mesh is MeshInstance3D:
                baked_wheel_mesh.visible = false
    else:
        push_error("HachiRoku.glb is missing. Build the project with the model generation workflow.")
        _box(car_root,"EmergencyBody",Vector3(2.15,0.72,4.3),Vector3(0,0.55,0),data.color,0.72)

    # Four spring raycasts and matching animated visual wheels.
    for x in [-1.06,1.06]:
        for z in [1.34,-1.34]:
            var front_wheel = z>0
            wheel_visuals.append(_create_wheel_assembly(car_root,x,z,front_wheel))
            var ray = RayCast3D.new()
            ray.name = "FrontSuspension" if front_wheel else "RearSuspension"
            ray.position = Vector3(x*0.86,0.55,z)
            ray.target_position = Vector3(0,-1.05,0)
            ray.enabled = true
            ray.collide_with_bodies = true
            ray.collide_with_areas = false
            car_root.add_child(ray)
            wheel_rays.append({"ray":ray,"front":front_wheel,"side":x})

    car_root.freeze = menu_active
    car_root.sleeping = false
    velocity = Vector3.ZERO
    yaw = PI

func _create_wheel_assembly(parent: Node3D, x: float, z: float, front: bool) -> Dictionary:
    var steer_root = Node3D.new()
    steer_root.name = "SteeredFrontWheel" if front else "RearWheel"
    steer_root.position = Vector3(x,0.43,z)
    parent.add_child(steer_root)

    var spin_root = Node3D.new()
    spin_root.name = "WheelSpin"
    steer_root.add_child(spin_root)

    var tire = MeshInstance3D.new()
    var tire_mesh = CylinderMesh.new()
    tire_mesh.top_radius = WHEEL_RADIUS
    tire_mesh.bottom_radius = WHEEL_RADIUS
    tire_mesh.height = 0.32
    tire_mesh.radial_segments = 40
    tire_mesh.rings = 2
    tire.mesh = tire_mesh
    tire.rotation.z = PI*0.5
    tire.material_override = _material("#090c11",0.02,0.9)
    spin_root.add_child(tire)

    var disc = MeshInstance3D.new()
    var disc_mesh = CylinderMesh.new()
    disc_mesh.top_radius = 0.315
    disc_mesh.bottom_radius = 0.315
    disc_mesh.height = 0.055
    disc_mesh.radial_segments = 40
    disc.mesh = disc_mesh
    disc.rotation.z = PI*0.5
    disc.material_override = _material("#7d8996",0.88,0.25)
    spin_root.add_child(disc)

    for side in [-0.17,0.17]:
        var rim_face = MeshInstance3D.new()
        var face_mesh = CylinderMesh.new()
        face_mesh.top_radius = 0.275
        face_mesh.bottom_radius = 0.275
        face_mesh.height = 0.045
        face_mesh.radial_segments = 40
        rim_face.mesh = face_mesh
        rim_face.position.x = side
        rim_face.rotation.z = PI*0.5
        rim_face.material_override = _material("#b9c9d8",0.92,0.2)
        spin_root.add_child(rim_face)

        for spoke_index in range(10):
            var angle = TAU*float(spoke_index)/10.0
            var spoke = MeshInstance3D.new()
            var spoke_mesh = BoxMesh.new()
            spoke_mesh.size = Vector3(0.055,0.31,0.055)
            spoke.mesh = spoke_mesh
            spoke.position = Vector3(side,0.14*sin(angle),0.14*cos(angle))
            spoke.rotation.x = angle
            spoke.material_override = _material("#d7e1eb",0.9,0.18)
            spin_root.add_child(spoke)

    var hub = MeshInstance3D.new()
    var hub_mesh = CylinderMesh.new()
    hub_mesh.top_radius = 0.105
    hub_mesh.bottom_radius = 0.105
    hub_mesh.height = 0.36
    hub_mesh.radial_segments = 32
    hub.mesh = hub_mesh
    hub.rotation.z = PI*0.5
    hub.material_override = _material("#e2e8f0",0.96,0.16)
    spin_root.add_child(hub)

    var caliper = _box(spin_root,"BrakeCaliper",Vector3(0.10,0.24,0.15),Vector3(0.18,0.13,0.22),"#c64048",0.55)
    return {"steer_root":steer_root,"spin_root":spin_root,"front":front}


    car_root.freeze = menu_active
    car_root.sleeping = false
    velocity = Vector3.ZERO
    yaw = PI

func _physics_process(delta):
    if not is_instance_valid(car_root) or menu_active or car_root.freeze:
        return

    var throttle = float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
    var steer_input = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
    handbrake = Input.is_key_pressed(KEY_SPACE)
    var nitro_active = Input.is_key_pressed(KEY_SHIFT) and nitro > 0.5 and throttle > 0.0
    var forward = car_root.global_transform.basis.z.normalized()
    var car_right = forward.cross(Vector3.UP).normalized()
    var forward_speed = car_root.linear_velocity.dot(forward)
    var side_speed_body = car_root.linear_velocity.dot(car_right)
    var current_speed = car_root.linear_velocity.length()
    var speed_factor = clamp(current_speed/13.0,0.18,1.0)
    var steering_angle = steer_input*0.72*lerp(1.0,0.68,speed_factor)
    var data = _car_data(selected_car)
    var engine_force = 4300.0*(1.0+int(upgrades.ENGINE)*0.12+int(upgrades.TURBO)*0.16)*float(data.power)
    for wheel_visual in wheel_visuals:
        if wheel_visual.front:
            wheel_visual.steer_root.rotation.y = -steering_angle
        wheel_visual.spin_root.rotate_x(forward_speed*delta/WHEEL_RADIUS)
    if nitro_active:
        engine_force *= 1.8
        nitro = max(0.0,nitro-24.0*delta)
    else:
        nitro = min(100.0,nitro+5.0*delta)

    var average_rear_slip = 0.0
    var rear_count = 0
    for wheel_data in wheel_rays:
        var ray: RayCast3D = wheel_data.ray
        ray.force_raycast_update()
        if not ray.is_colliding():
            continue

        var contact = ray.get_collision_point()
        var normal = ray.get_collision_normal().normalized()
        var ray_distance = ray.global_position.distance_to(contact)
        var rest_distance = WHEEL_RADIUS+SUSPENSION_REST
        var compression = clamp(rest_distance-ray_distance,0.0,SUSPENSION_TRAVEL)
        var offset = contact-car_root.global_position
        var point_velocity = car_root.linear_velocity+car_root.angular_velocity.cross(offset)
        var normal_velocity = point_velocity.dot(normal)
        var spring_force = max(0.0,compression*SUSPENSION_SPRING-normal_velocity*SUSPENSION_DAMPING)
        if spring_force <= 0.0:
            continue

        var wheel_forward = forward
        if wheel_data.front:
            wheel_forward = forward.rotated(normal,-steering_angle)
        wheel_forward = wheel_forward.slide(normal).normalized()
        var wheel_right = wheel_forward.cross(normal).normalized()
        var longitudinal_speed = point_velocity.dot(wheel_forward)
        var lateral_speed = point_velocity.dot(wheel_right)

        var drift_assist = handbrake or (abs(steer_input)>0.18 and abs(longitudinal_speed)>5.0)
        var mu = TIRE_GRIP*(1.10+int(upgrades.SUSPENSION)*0.035)
        if not wheel_data.front and drift_assist:
            mu *= 0.24 if handbrake else 0.48
        var max_tire_force = spring_force*mu
        var lateral_response = 2100.0 if wheel_data.front else (650.0 if drift_assist else 1550.0)
        var lateral_force = clamp(-lateral_speed*lateral_response,-max_tire_force,max_tire_force)

        var longitudinal_force = 0.0
        if wheel_data.front:
            if throttle < 0.0 and abs(longitudinal_speed)>1.2:
                longitudinal_force = -sign(longitudinal_speed)*2600.0*abs(throttle)
        else:
            if throttle >= 0.0:
                longitudinal_force = throttle*engine_force
            elif abs(longitudinal_speed)>1.2:
                longitudinal_force = -sign(longitudinal_speed)*(3400.0+int(upgrades.BRAKES)*600.0)*abs(throttle)
            else:
                longitudinal_force = throttle*engine_force*0.48
            if handbrake:
                longitudinal_force -= sign(longitudinal_speed)*(3000.0+int(upgrades.BRAKES)*220.0)

        longitudinal_force = clamp(longitudinal_force,-max_tire_force,max_tire_force)
        var total_force = normal*spring_force + wheel_right*lateral_force + wheel_forward*longitudinal_force
        car_root.apply_force(total_force,offset)

        if not wheel_data.front:
            average_rear_slip += abs(lateral_speed)/max(abs(longitudinal_speed),1.0)
            rear_count += 1

    # Friendly arcade yaw assist: steering + handbrake gently help the rear rotate.
    if current_speed > 3.0 and abs(steer_input) > 0.01:
        var yaw_assist = current_speed*(245.0 if handbrake else 145.0)
        car_root.apply_torque(Vector3.UP*(-steer_input*yaw_assist))

    # Mild downforce and body damping keep the car readable without killing slides.
    car_root.apply_central_force(-Vector3.UP*current_speed*current_speed*1.1)
    car_root.apply_torque(Vector3(-car_root.angular_velocity.x*850.0,-car_root.angular_velocity.y*38.0,-car_root.angular_velocity.z*1150.0))
    speed = current_speed*3.6

    var rear_slip = average_rear_slip/max(rear_count,1)
    var drifting = current_speed>5.0 and rear_slip>0.10 and (handbrake or abs(steer_input)>0.16)
    if drifting:
        _emit_smoke(delta)
        var points = (current_speed*0.55+rear_slip*18.0)*delta
        drift_paid += points
        lifetime_score += int(points*2.0)
        best_score = max(best_score,lifetime_score)
        if drift_paid >= 120.0:
            var payout = int(drift_paid/120.0)*35
            cash += payout
            _add_player_xp(max(1,payout*2))
            drift_paid = fmod(drift_paid,120.0)
            _toast("TOKYO DRIFT  +$%d" % payout)
            _save_game()
            _refresh_hud()

    if car_root.global_position.y < -15.0 or abs(car_root.global_position.x)>1100.0 or abs(car_root.global_position.z)>1100.0:
        _respawn_car()
    _update_camera(delta)
    _refresh_hud()

func _respawn_car():
    var start = _track_start()
    car_root.freeze = true
    car_root.global_position = start+Vector3.UP*0.85
    car_root.rotation = Vector3(0,_track_heading(),0)
    car_root.linear_velocity = Vector3.ZERO
    car_root.angular_velocity = Vector3.ZERO
    car_root.freeze = false
    _toast("CAR RESET")

func _emit_smoke(delta):
    if not is_instance_valid(car_root):
        return
    smoke_clock += delta
    if smoke_clock < 0.075:
        return
    smoke_clock = 0.0
    for side in [-1.0,1.0]:
        var puff = MeshInstance3D.new()
        var mesh = SphereMesh.new()
        mesh.radius = 0.20
        mesh.height = 0.40
        puff.mesh = mesh
        var mat = StandardMaterial3D.new()
        mat.albedo_color = Color(0.68,0.72,0.78,0.32)
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        puff.material_override = mat
        var local_pos = Vector3(side*0.9,0.32,-1.35)
        puff.global_position = car_root.global_transform*local_pos
        add_child(puff)
        var tween = create_tween()
        tween.tween_property(puff,"scale",Vector3(3.0,3.0,3.0),0.72)
        tween.parallel().tween_property(puff,"transparency",1.0,0.72)
        tween.tween_callback(puff.queue_free)

func _track_start() -> Vector3:
    if selected_track == "AKINA TOUGE":
        return Vector3(420,0.15,300)
    if selected_track == "DRIFT INDUSTRIAL":
        return Vector3(1245,40.5,-155)
    return Vector3(-150,0.15,160)

func _track_heading() -> float:
    if selected_track == "AKINA TOUGE":
        var direction = Vector3(480-420,0,245-300).normalized()
        return atan2(direction.x,direction.z)
    if selected_track == "DRIFT INDUSTRIAL":
        return 0.0
    return PI

func _update_camera(delta):
    if not is_instance_valid(car_root):
        return
    if menu_active:
        var orbit = Time.get_ticks_msec()*0.000035
        var offset = Vector3(7.5*cos(orbit),3.0,-7.8+2.2*sin(orbit))
        camera.global_position = camera.global_position.lerp(car_root.global_position+offset,clamp(delta*3.5,0.0,1.0))
        camera.look_at(car_root.global_position+Vector3(0,0.85,0),Vector3.UP)
    else:
        var forward = car_root.global_transform.basis.z.normalized()
        var target = car_root.global_position-forward*(12.0 if camera_far else 7.0)+Vector3.UP*(5.2 if camera_far else 3.0)
        camera.global_position = camera.global_position.lerp(target,clamp(delta*4.5,0.0,1.0))
        camera.look_at(car_root.global_position+forward*2.3+Vector3.UP*1.0,Vector3.UP)


func _style_panel(color):
    var style = StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = 12
    style.corner_radius_top_right = 12
    style.corner_radius_bottom_left = 12
    style.corner_radius_bottom_right = 12
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    style.border_width_left = 1
    style.border_width_right = 1
    style.border_width_top = 1
    style.border_width_bottom = 1
    style.border_color = Color(0.18,0.68,0.82,0.28)
    style.shadow_color = Color(0.0,0.0,0.0,0.28)
    style.shadow_size = 7
    return style

func _button(parent, text, callback, height = 42):
    var button = Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(0,height)
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.add_theme_font_size_override("font_size",14)
    button.add_theme_color_override("font_color",Color("#f5f2ff"))
    button.add_theme_color_override("font_hover_color",Color.WHITE)
    button.add_theme_color_override("font_pressed_color",Color("#f1dcff"))
    var normal_style = _style_panel(Color(0.055,0.035,0.105,0.96))
    normal_style.border_color = Color(0.38,0.20,0.62,0.72)
    var hover_style = _style_panel(Color(0.18,0.055,0.32,0.98))
    hover_style.border_color = Color("#d34dff")
    hover_style.shadow_color = Color(0.60,0.10,1.0,0.24)
    hover_style.shadow_size = 12
    var pressed_style = _style_panel(Color(0.30,0.08,0.48,1.0))
    pressed_style.border_color = Color("#f0a4ff")
    button.add_theme_stylebox_override("normal",normal_style)
    button.add_theme_stylebox_override("hover",hover_style)
    button.add_theme_stylebox_override("pressed",pressed_style)
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    button.pivot_offset = Vector2(90,20)
    button.resized.connect(func(): button.pivot_offset = button.size*0.5)
    button.mouse_entered.connect(func():
        var hover_tween = button.create_tween()
        hover_tween.tween_property(button,"scale",Vector2(1.025,1.025),0.11)
    )
    button.mouse_exited.connect(func():
        var leave_tween = button.create_tween()
        leave_tween.tween_property(button,"scale",Vector2.ONE,0.12)
    )
    button.button_down.connect(func():
        var press_tween = button.create_tween()
        press_tween.tween_property(button,"scale",Vector2(0.985,0.985),0.06)
    )
    button.button_up.connect(func():
        var release_tween = button.create_tween()
        release_tween.tween_property(button,"scale",Vector2.ONE,0.10)
    )
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _build_ui():
    var layer = CanvasLayer.new()
    add_child(layer)

    # In-game HUD is kept separate from the main menu.
    hud_root = Control.new()
    hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(hud_root)

    var hud_card = PanelContainer.new()
    hud_card.position = Vector2(18,16)
    hud_card.custom_minimum_size = Vector2(292,148)
    hud_card.add_theme_stylebox_override("panel",_style_panel(Color(0.025,0.04,0.075,0.92)))
    hud_root.add_child(hud_card)
    var hud_stack = VBoxContainer.new()
    hud_card.add_child(hud_stack)
    var hud_title = Label.new()
    hud_title.text = "DRIFT  /  LEGENDS"
    hud_title.add_theme_font_size_override("font_size",20)
    hud_title.add_theme_color_override("font_color",Color("#d66cff"))
    hud_stack.add_child(hud_title)
    cash_label = Label.new()
    cash_label.add_theme_font_size_override("font_size",18)
    cash_label.add_theme_color_override("font_color",Color("#85ffb1"))
    hud_stack.add_child(cash_label)
    speed_label = Label.new()
    speed_label.add_theme_font_size_override("font_size",28)
    speed_label.add_theme_color_override("font_color",Color.WHITE)
    hud_stack.add_child(speed_label)
    score_label = Label.new()
    score_label.add_theme_color_override("font_color",Color("#ffc76b"))
    hud_stack.add_child(score_label)
    var drift_hint = Label.new()
    drift_hint.text = "EASY DRIFT  /  SPACE + A-D"
    drift_hint.add_theme_font_size_override("font_size",11)
    drift_hint.add_theme_color_override("font_color",Color("#93b9d1"))
    hud_stack.add_child(drift_hint)
    nitro_label = Label.new()
    nitro_label.text = "NITRO  100%  [SHIFT]"
    nitro_label.add_theme_color_override("font_color",Color("#63ddff"))
    hud_stack.add_child(nitro_label)

    var bottom = HBoxContainer.new()
    bottom.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    bottom.position = Vector2(18,-58)
    hud_root.add_child(bottom)
    _button(bottom,"GARAGE  [TAB]",_toggle_garage,42)
    _button(bottom,"RESPAWN",_respawn_car,42)
    _button(bottom,"CAMERA  [C]",func(): camera_far = not camera_far,42)

    menu_root = Control.new()
    menu_root.name = "MainMenu"
    menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(menu_root)

    # The reference artwork is only the cinematic backdrop. Menu widgets are real controls.
    _build_menu_art()
    if is_instance_valid(menu_art):
        menu_art.z_index = -20

    var cinematic_tint = ColorRect.new()
    cinematic_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    cinematic_tint.color = Color(0.008,0.006,0.025,0.10)
    cinematic_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
    menu_root.add_child(cinematic_tint)

    menu_panel = PanelContainer.new()
    menu_panel.name = "LiveNavigationPanel"
    menu_panel.add_theme_stylebox_override("panel",_style_panel(Color(0.012,0.010,0.035,0.97)))
    menu_root.add_child(menu_panel)

    var nav_stack = VBoxContainer.new()
    nav_stack.name = "NavigationStack"
    nav_stack.add_theme_constant_override("separation",5)
    menu_panel.add_child(nav_stack)

    var logo_row = HBoxContainer.new()
    logo_row.add_theme_constant_override("separation",5)
    nav_stack.add_child(logo_row)
    var logo_drift = Label.new()
    logo_drift.text = "DRIFT"
    logo_drift.add_theme_font_size_override("font_size",31)
    logo_drift.add_theme_color_override("font_color",Color("#ffffff"))
    logo_drift.add_theme_color_override("font_shadow_color",Color("#9d36ff"))
    logo_drift.add_theme_constant_override("shadow_offset_x",2)
    logo_drift.add_theme_constant_override("shadow_offset_y",2)
    logo_row.add_child(logo_drift)
    var logo_legends = Label.new()
    logo_legends.text = "LEGENDS"
    logo_legends.add_theme_font_size_override("font_size",31)
    logo_legends.add_theme_color_override("font_color",Color("#d45cff"))
    logo_legends.add_theme_constant_override("shadow_offset_x",1)
    logo_legends.add_theme_constant_override("shadow_offset_y",2)
    logo_row.add_child(logo_legends)

    var brand_subtitle = Label.new()
    brand_subtitle.text = "TOKYO NIGHT RUN  /  SEASON 01"
    brand_subtitle.add_theme_font_size_override("font_size",10)
    brand_subtitle.add_theme_color_override("font_color",Color("#70ddff"))
    nav_stack.add_child(brand_subtitle)

    var logo_divider = ColorRect.new()
    logo_divider.custom_minimum_size = Vector2(0,2)
    logo_divider.color = Color("#b14cff")
    nav_stack.add_child(logo_divider)

    nav_buttons.clear()
    var viewport_size = get_viewport_rect().size
    var compact = viewport_size.x < 1050.0 or viewport_size.y < 680.0
    var nav_height = 47 if not compact else 34
    var start_button = _button(nav_stack,"▶   НАЧАТЬ ГОНКУ",_start_game,nav_height)
    start_button.add_theme_font_size_override("font_size",16 if not compact else 12)
    start_button.add_theme_stylebox_override("normal",_style_panel(Color(0.30,0.035,0.57,0.99)))
    start_button.add_theme_stylebox_override("hover",_style_panel(Color(0.48,0.07,0.80,1.0)))
    nav_buttons.append(start_button)
    nav_buttons.append(_button(nav_stack,"▦   ГАРАЖ",_show_cars,nav_height))
    nav_buttons.append(_button(nav_stack,"⚙   ТЮНИНГ",_show_upgrades,nav_height))
    nav_buttons.append(_button(nav_stack,"◇   КЕЙСЫ",_show_cases,nav_height))
    nav_buttons.append(_button(nav_stack,"⌖   ВЫБОР КАРТ",_show_maps,nav_height))
    nav_buttons.append(_button(nav_stack,"☼   НАСТРОЙКИ",_show_settings,nav_height))
    nav_buttons.append(_button(nav_stack,"↪   ВЫХОД",_exit_game,nav_height))

    var nav_spacer = Control.new()
    nav_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    nav_stack.add_child(nav_spacer)

    var bottom_divider = ColorRect.new()
    bottom_divider.custom_minimum_size = Vector2(0,1)
    bottom_divider.color = Color(0.58,0.27,0.88,0.65)
    nav_stack.add_child(bottom_divider)
    var discord_button = _button(nav_stack,"◈   ПРИСОЕДИНИТЬСЯ К DISCORD",_open_community,34 if not compact else 27)
    discord_button.add_theme_font_size_override("font_size",12 if not compact else 10)
    var version_label = Label.new()
    version_label.text = "DRIFT LEGENDS  •  v1.1.0"
    version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    version_label.add_theme_font_size_override("font_size",10)
    version_label.add_theme_color_override("font_color",Color("#8990b9"))
    nav_stack.add_child(version_label)

    # Dynamic profile values and currency controls.
    profile_panel = PanelContainer.new()
    profile_panel.name = "LivePlayerProfile"
    profile_panel.add_theme_stylebox_override("panel",_style_panel(Color(0.012,0.010,0.035,0.96)))
    menu_root.add_child(profile_panel)
    var profile_row = HBoxContainer.new()
    profile_row.add_theme_constant_override("separation",10)
    profile_panel.add_child(profile_row)

    var avatar = Label.new()
    avatar.text = "P"
    avatar.custom_minimum_size = Vector2(48,48)
    avatar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    avatar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    avatar.add_theme_font_size_override("font_size",25)
    avatar.add_theme_color_override("font_color",Color("#ffffff"))
    avatar.add_theme_stylebox_override("normal",_style_panel(Color(0.25,0.08,0.40,0.98)))
    profile_row.add_child(avatar)

    var profile_info = VBoxContainer.new()
    profile_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    profile_info.add_theme_constant_override("separation",2)
    profile_row.add_child(profile_info)
    player_name_label = Label.new()
    player_name_label.text = "PLAYER"
    player_name_label.add_theme_font_size_override("font_size",15)
    player_name_label.add_theme_color_override("font_color",Color("#ffffff"))
    profile_info.add_child(player_name_label)
    profile_level_label = Label.new()
    profile_level_label.add_theme_font_size_override("font_size",11)
    profile_level_label.add_theme_color_override("font_color",Color("#d7a7ff"))
    profile_info.add_child(profile_level_label)
    profile_xp_bar = ProgressBar.new()
    profile_xp_bar.custom_minimum_size = Vector2(120,9)
    profile_xp_bar.show_percentage = false
    profile_xp_bar.add_theme_stylebox_override("background",_style_panel(Color(0.10,0.08,0.16,1.0)))
    profile_xp_bar.add_theme_stylebox_override("fill",_style_panel(Color("#b34dff")))
    profile_info.add_child(profile_xp_bar)
    profile_xp_label = Label.new()
    profile_xp_label.add_theme_font_size_override("font_size",9)
    profile_xp_label.add_theme_color_override("font_color",Color("#9ba6c8"))
    profile_info.add_child(profile_xp_label)

    var wallet = VBoxContainer.new()
    wallet.add_theme_constant_override("separation",3)
    profile_row.add_child(wallet)
    var cash_row = HBoxContainer.new()
    cash_row.add_theme_constant_override("separation",4)
    wallet.add_child(cash_row)
    menu_cash_label = Label.new()
    menu_cash_label.custom_minimum_size = Vector2(83,0)
    menu_cash_label.text = "$ "+str(cash)
    menu_cash_label.add_theme_font_size_override("font_size",13)
    menu_cash_label.add_theme_color_override("font_color",Color("#9dffbd"))
    cash_row.add_child(menu_cash_label)
    var cash_plus = _button(cash_row,"+",_open_cash_store,27)
    cash_plus.custom_minimum_size = Vector2(28,27)
    var star_row = HBoxContainer.new()
    star_row.add_theme_constant_override("separation",4)
    wallet.add_child(star_row)
    menu_stars_label = Label.new()
    menu_stars_label.custom_minimum_size = Vector2(83,0)
    menu_stars_label.text = "★ "+str(stars)
    menu_stars_label.add_theme_font_size_override("font_size",13)
    menu_stars_label.add_theme_color_override("font_color",Color("#ffe17a"))
    star_row.add_child(menu_stars_label)
    var star_plus = _button(star_row,"+",_open_star_store,27)
    star_plus.custom_minimum_size = Vector2(28,27)

    menu_content_panel = PanelContainer.new()
    menu_content_panel.name = "MenuSectionPanel"
    menu_content_panel.visible = false
    menu_content_panel.modulate.a = 0.0
    menu_content_panel.add_theme_stylebox_override("panel",_style_panel(Color(0.014,0.012,0.045,0.97)))
    menu_root.add_child(menu_content_panel)
    var content_stack = VBoxContainer.new()
    content_stack.add_theme_constant_override("separation",8)
    menu_content_panel.add_child(content_stack)
    var content_header = HBoxContainer.new()
    content_stack.add_child(content_header)
    page_title_label = Label.new()
    page_title_label.text = "DRIFT LEGENDS"
    page_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page_title_label.add_theme_font_size_override("font_size",18)
    page_title_label.add_theme_color_override("font_color",Color("#e4a0ff"))
    content_header.add_child(page_title_label)
    _button(content_header,"×",_show_home,32)
    var content_separator = ColorRect.new()
    content_separator.custom_minimum_size = Vector2(0,2)
    content_separator.color = Color("#a83dff")
    content_stack.add_child(content_separator)
    var content_scroll = ScrollContainer.new()
    content_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    content_stack.add_child(content_scroll)
    garage_list = VBoxContainer.new()
    garage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    garage_list.add_theme_constant_override("separation",7)
    content_scroll.add_child(garage_list)

    var version_corner = PanelContainer.new()
    version_corner.anchor_left = 0.88
    version_corner.anchor_top = 0.94
    version_corner.anchor_right = 0.985
    version_corner.anchor_bottom = 0.99
    version_corner.add_theme_stylebox_override("panel",_style_panel(Color(0.012,0.010,0.035,0.90)))
    menu_root.add_child(version_corner)
    var version_corner_label = Label.new()
    version_corner_label.text = "v1.1.0  •  TOKYO"
    version_corner_label.add_theme_font_size_override("font_size",10)
    version_corner_label.add_theme_color_override("font_color",Color("#cba3ff"))
    version_corner.add_child(version_corner_label)

    toast_label = Label.new()
    toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    toast_label.position = Vector2(-270,-95)
    toast_label.size = Vector2(540,42)
    toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast_label.add_theme_font_size_override("font_size",20)
    toast_label.add_theme_color_override("font_color",Color("#ffe28a"))
    layer.add_child(toast_label)

    _layout_menu()
    get_viewport().size_changed.connect(_layout_menu)
    _show_home()
    _refresh_profile()
    _refresh_hud()
    menu_active = true
    menu_root.visible = true
    hud_root.visible = false

    menu_root.modulate = Color(1,1,1,0)
    var entrance = create_tween()
    entrance.tween_property(menu_root,"modulate",Color.WHITE,0.65)
    menu_panel.scale = Vector2(0.97,0.97)
    menu_panel.pivot_offset = menu_panel.size*0.5
    var panel_entrance = create_tween()
    panel_entrance.tween_property(menu_panel,"scale",Vector2.ONE,0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    for i in range(nav_buttons.size()):
        var nav_button: Button = nav_buttons[i]
        nav_button.modulate.a = 0.0
        var button_entrance = create_tween()
        button_entrance.tween_interval(0.08+float(i)*0.045)
        button_entrance.tween_property(nav_button,"modulate:a",1.0,0.20)

func _layout_menu():
    if not is_instance_valid(menu_panel) or not is_instance_valid(profile_panel) or not is_instance_valid(menu_content_panel):
        return
    var viewport_size = get_viewport_rect().size
    var compact = viewport_size.x < 1050.0 or viewport_size.y < 680.0
    menu_panel.anchor_left = 0.018
    menu_panel.anchor_top = 0.025
    menu_panel.anchor_right = 0.405 if not compact else 0.455
    menu_panel.anchor_bottom = 0.975
    menu_panel.offset_left = 0
    menu_panel.offset_top = 0
    menu_panel.offset_right = 0
    menu_panel.offset_bottom = 0
    profile_panel.anchor_left = 0.625 if not compact else 0.465
    profile_panel.anchor_top = 0.020
    profile_panel.anchor_right = 0.985
    profile_panel.anchor_bottom = 0.205 if not compact else 0.255
    profile_panel.offset_left = 0
    profile_panel.offset_top = 0
    profile_panel.offset_right = 0
    profile_panel.offset_bottom = 0
    menu_content_panel.anchor_left = 0.415 if not compact else 0.465
    menu_content_panel.anchor_top = 0.245 if not compact else 0.285
    menu_content_panel.anchor_right = 0.665 if not compact else 0.985
    menu_content_panel.anchor_bottom = 0.94
    menu_content_panel.offset_left = 0
    menu_content_panel.offset_top = 0
    menu_content_panel.offset_right = 0
    menu_content_panel.offset_bottom = 0

func _build_menu_art():
    var encoded = ""
    var artwork_parts = [
        "res://Assets/UI/main_menu_part01.b64",
        "res://Assets/UI/main_menu_data_02.b64",
        "res://Assets/UI/main_menu_data_03.b64",
        "res://Assets/UI/main_menu_data_04.b64",
        "res://Assets/UI/main_menu_data_05.b64",
        "res://Assets/UI/main_menu_data_06.b64",
        "res://Assets/UI/main_menu_data_07.b64",
        "res://Assets/UI/main_menu_data_08.b64",
        "res://Assets/UI/main_menu_data_09.b64"
    ]
    for part_path in artwork_parts:
        var part_file = FileAccess.open(part_path,FileAccess.READ)
        if part_file == null:
            push_error("Main menu artwork data is missing: "+part_path)
            return
        encoded += part_file.get_as_text().strip_edges()
    var image = Image.new()
    var image_error = image.load_webp_from_buffer(Marshalls.base64_to_raw(encoded))
    if image_error != OK:
        push_error("Unable to decode DRIFT LEGENDS main menu artwork")
        return
    var texture = ImageTexture.create_from_image(image)
    menu_art = TextureRect.new()
    menu_art.name = "CinematicTokyoBackground"
    menu_art.texture = texture
    menu_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    menu_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    menu_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    menu_root.add_child(menu_art)

func _set_menu_visual_mode(show_art: bool):
    if not is_instance_valid(menu_content_panel):
        return
    if show_art:
        menu_content_panel.visible = false
        menu_content_panel.modulate.a = 0.0
    else:
        menu_content_panel.visible = true
        menu_content_panel.modulate.a = 0.0
        var panel_tween = create_tween()
        panel_tween.tween_property(menu_content_panel,"modulate:a",1.0,0.22)
func _show_settings():
    _set_menu_visual_mode(false)
    _clear_garage()
    page_title_label.text = "НАСТРОЙКИ"
    _section("ЭКРАН")
    var current_mode = DisplayServer.window_get_mode()
    var fullscreen_text = "ВКЛЮЧИТЬ ПОЛНЫЙ ЭКРАН" if current_mode != DisplayServer.WINDOW_MODE_FULLSCREEN else "ОКОННЫЙ РЕЖИМ"
    _button(garage_list,fullscreen_text,_toggle_fullscreen,48)

    var vsync_mode = DisplayServer.window_get_vsync_mode()
    var vsync_text = "V-SYNC: ВКЛЮЧЁН" if vsync_mode != DisplayServer.VSYNC_DISABLED else "V-SYNC: ВЫКЛЮЧЕН"
    _button(garage_list,vsync_text,_toggle_vsync,44)

    _section("ЗВУК")
    var volume_label = Label.new()
    volume_label.text = "Громкость: %d%%" % int(master_volume*100.0)
    volume_label.add_theme_color_override("font_color",Color("#d8c8ed"))
    garage_list.add_child(volume_label)
    var volume_slider = HSlider.new()
    volume_slider.min_value = 0.0
    volume_slider.max_value = 1.0
    volume_slider.step = 0.05
    volume_slider.value = master_volume
    volume_slider.custom_minimum_size = Vector2(0,28)
    volume_slider.value_changed.connect(func(value):
        _set_master_volume(value)
        volume_label.text = "Громкость: %d%%" % int(value*100.0)
    )
    garage_list.add_child(volume_slider)

    _section("УПРАВЛЕНИЕ")
    var hint = Label.new()
    hint.text = "W / ↑ — газ\nS / ↓ — тормоз и задний ход\nA / D или ← / → — поворот\nSPACE — ручник и занос\nSHIFT — нитро\nC — смена камеры\nTAB — гараж во время заезда"
    hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hint.add_theme_color_override("font_color",Color("#c1d2e5"))
    garage_list.add_child(hint)
    _button(garage_list,"НАЗАД В ГЛАВНОЕ МЕНЮ",_show_home,42)

func _set_master_volume(value: float):
    master_volume = clamp(value,0.0,1.0)
    AudioServer.set_bus_volume_db(0,linear_to_db(max(master_volume,0.001)))

func _toggle_vsync():
    var current_mode = DisplayServer.window_get_vsync_mode()
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if current_mode != DisplayServer.VSYNC_DISABLED else DisplayServer.VSYNC_ENABLED)
    _show_settings()

func _toggle_fullscreen():
    var current_mode = DisplayServer.window_get_mode()
    if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
    else:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
    _show_settings()

func _open_cash_store():
    _set_menu_visual_mode(false)
    _clear_garage()
    page_title_label.text = "ДЕНЬГИ"
    _section("КАК ЗАРАБАТЫВАТЬ")
    var info = Label.new()
    info.text = "Деньги начисляются за реальные заносы во время заезда. Каждые 120 очков заноса дают $35. Улучшения и новые машины покупаются за заработанные деньги."
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info.add_theme_color_override("font_color",Color("#d3c4e7"))
    garage_list.add_child(info)
    _button(garage_list,"НАЧАТЬ ГОНКУ",_start_game,48)
    _button(garage_list,"НАЗАД",_show_home,38)

func _open_star_store():
    _set_menu_visual_mode(false)
    _clear_garage()
    page_title_label.text = "ЗВЁЗДЫ"
    _section("БЕСПЛАТНЫЕ НАГРАДЫ")
    var info = Label.new()
    info.text = "Звёзды выдаются за повышение уровня и ежедневный вход. За каждый новый уровень — 2 звезды. Ежедневную награду можно забрать один раз в день."
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info.add_theme_color_override("font_color",Color("#d3c4e7"))
    garage_list.add_child(info)
    var today = Time.get_date_string_from_system()
    var reward_text = "НАГРАДА УЖЕ ПОЛУЧЕНА СЕГОДНЯ" if daily_reward_date == today else "ЗАБРАТЬ 1 ★"
    _button(garage_list,reward_text,_claim_daily_stars,48)
    _button(garage_list,"НАЗАД",_show_home,38)

func _claim_daily_stars():
    var today = Time.get_date_string_from_system()
    if daily_reward_date == today:
        _toast("ЕЖЕДНЕВНАЯ НАГРАДА УЖЕ ПОЛУЧЕНА")
        return
    daily_reward_date = today
    stars += 1
    _save_game()
    _refresh_profile()
    _toast("ЕЖЕДНЕВНАЯ НАГРАДА: +1 ★")
    _open_star_store()

func _open_community():
    OS.shell_open("https://discord.com/app")
    _toast("ОТКРЫВАЮ DISCORD")

func _exit_game():
    get_tree().quit()

func _show_home():
    var artwork_ready = is_instance_valid(menu_art)
    _set_menu_visual_mode(artwork_ready)
    _clear_garage()
    if is_instance_valid(page_title_label):
        page_title_label.text = "DRIFT LEGENDS"
    _refresh_profile()
    if not artwork_ready:
        _set_menu_visual_mode(false)
        _section("ГЛАВНОЕ МЕНЮ")
        var fallback_info = Label.new()
        fallback_info.text = "Ночной Токио ждёт. Выбери машину, настрой её и выходи на трассу."
        fallback_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        fallback_info.add_theme_font_size_override("font_size",14)
        fallback_info.add_theme_color_override("font_color",Color("#c1d2e5"))
        garage_list.add_child(fallback_info)
        var fallback_stats = Label.new()
        fallback_stats.text = "МАШИНЫ: %d / %d\nДЕНЬГИ: $ %s\nЗВЁЗДЫ: %d" % [owned.size(),CARS.size(),str(cash),stars]
        fallback_stats.add_theme_font_size_override("font_size",15)
        fallback_stats.add_theme_color_override("font_color",Color("#eaf3ff"))
        garage_list.add_child(fallback_stats)

func _cycle_track():
    _show_maps()

func _show_maps():
    _set_menu_visual_mode(false)
    _clear_garage()
    page_title_label.text = "ВЫБОР КАРТ"
    _section("ВЫБЕРИ СВОЮ ТРАССУ")
    var intro = Label.new()
    intro.text = "Все три маршрута доступны. Выбранная трасса сохранится в профиле."
    intro.add_theme_font_size_override("font_size",13)
    intro.add_theme_color_override("font_color",Color("#bdcde0"))
    intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    garage_list.add_child(intro)

    var tokyo_title = "✓  TOKYO NIGHT LOOP" if selected_track=="TOKYO NIGHT LOOP" else "TOKYO NIGHT LOOP"
    _button(garage_list,tokyo_title,func(): _select_track("TOKYO NIGHT LOOP"),54)
    var tokyo_desc = Label.new()
    tokyo_desc.text = "ГОРОД / неоновые улицы / широкие повороты"
    tokyo_desc.add_theme_font_size_override("font_size",12)
    tokyo_desc.add_theme_color_override("font_color",Color("#9eb2c9"))
    garage_list.add_child(tokyo_desc)

    var touge_title = "✓  AKINA TOUGE" if selected_track=="AKINA TOUGE" else "AKINA TOUGE"
    _button(garage_list,touge_title,func(): _select_track("AKINA TOUGE"),54)
    var touge_desc = Label.new()
    touge_desc.text = "ГОРЫ / серпантины / перепады высоты"
    touge_desc.add_theme_font_size_override("font_size",12)
    touge_desc.add_theme_color_override("font_color",Color("#9eb2c9"))
    garage_list.add_child(touge_desc)

    var industrial_title = "✓  DRIFT INDUSTRIAL" if selected_track=="DRIFT INDUSTRIAL" else "DRIFT INDUSTRIAL"
    _button(garage_list,industrial_title,func(): _select_track("DRIFT INDUSTRIAL"),54)
    var industrial_desc = Label.new()
    industrial_desc.text = "ПРОМЗОНА / контейнеры / склады / площадка"
    industrial_desc.add_theme_font_size_override("font_size",12)
    industrial_desc.add_theme_color_override("font_color",Color("#9eb2c9"))
    garage_list.add_child(industrial_desc)

    _section("ВЫБРАНО: "+selected_track)
    _button(garage_list,"НАЗАД В ГЛАВНОЕ МЕНЮ",_show_home,40)

func _select_track(track_name: String):
    selected_track = track_name
    if is_instance_valid(route_label):
        route_label.text = selected_track
    if is_instance_valid(location_label):
        location_label.text = "TOKYO  /  MIDNIGHT DISTRICT" if selected_track=="TOKYO NIGHT LOOP" else ("INDUSTRIAL  /  PORT DISTRICT" if selected_track=="DRIFT INDUSTRIAL" else "AKINA  /  MOUNTAIN PASS")
    _show_maps()
    _save_game()
    _toast("MAP SELECTED: "+selected_track)


func _clear_garage():
    for child in garage_list.get_children():
        child.queue_free()

func _section(text):
    var label = Label.new()
    label.text = text
    label.add_theme_font_size_override("font_size",17)
    label.add_theme_color_override("font_color",Color("#00dcff"))
    garage_list.add_child(label)

func _show_cars():
    _set_menu_visual_mode(false)
    _clear_garage()
    page_title_label.text = "ГАРАЖ"
    _section("ТВОИ АВТОМОБИЛИ")
    for car in CARS:
        var line = car.name+"  •  "+car.rarity
        if selected_car == car.name:
            line += "  ✓ ВЫБРАНА"
        elif owned.has(car.name):
            line += "  • ЕСТЬ"
        else:
            line += "  • $"+_format_currency(int(car.price))
        _button(garage_list,line,func(): _buy_car(car.name),50)
    _section("ДЕНЬГИ: $"+_format_currency(cash)+"   |   МАШИНЫ: "+str(owned.size())+"/5")
    _button(garage_list,"НАЗАД",_show_home,38)

func _show_upgrades():
    _set_menu_visual_mode(false)
    _clear_garage()
    page_title_label.text = "ТЮНИНГ"
    _section("УЛУЧШЕНИЯ ХАРАКТЕРИСТИК")
    for key in ["ENGINE","TURBO","SUSPENSION","BRAKES"]:
        var level = int(upgrades[key])
        var price = int(UPGRADE_COST[key])*(level+1)
        var upgrade_name = "ДВИГАТЕЛЬ" if key=="ENGINE" else ("ТУРБО" if key=="TURBO" else ("ПОДВЕСКА" if key=="SUSPENSION" else "ТОРМОЗА"))
        _button(garage_list,"%s   УР. %d / 5    —    $%s" % [upgrade_name,level,_format_currency(price)],
            func(): _buy_upgrade(key),50)
    _section("ДЕНЬГИ: $"+_format_currency(cash))
    _button(garage_list,"НАЗАД",_show_home,38)

func _show_cases():
    _set_menu_visual_mode(false)
    _clear_garage()
    page_title_label.text = "КЕЙСЫ"
    _section("ОБЫЧНЫЙ КЕЙС")
    _button(garage_list,"ОТКРЫТЬ КЕЙС  —  $2,500",_open_case,50)
    _section("ПРЕМИУМ КЕЙС")
    _button(garage_list,"ОТКРЫТЬ ПРЕМИУМ  —  3 ★",_open_star_case,50)
    var odds = Label.new()
    odds.text = "Шансы обычного кейса:\nОбычная — 45%\nРедкая — 37%\nЭпическая — 15%\nЛегендарная — 3%\n\nПремиум кейс выдаёт одну из топовых машин."
    odds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    odds.add_theme_font_size_override("font_size",14)
    odds.add_theme_color_override("font_color",Color("#c9bbdc"))
    garage_list.add_child(odds)
    _button(garage_list,"НАЗАД",_show_home,38)

func _open_star_case():
    if stars < 3:
        _toast("НУЖНО 3 ★ ДЛЯ ПРЕМИУМ КЕЙСА")
        return
    stars -= 3
    var prize = "Skyline R34" if rng.randi_range(1,100) <= 55 else "RX-7 Spirit"
    if owned.has(prize):
        var refund = int(_car_data(prize).price*0.30)+750
        cash += refund
        _toast("ДУБЛЬ: "+prize+"  +$"+str(refund))
    else:
        owned.append(prize)
        selected_car = prize
        _spawn_car()
        _toast("ЛЕГЕНДАРНАЯ МАШИНА: "+prize+"!")
    _save_game()
    _refresh_profile()
    _refresh_hud()
    _show_cases()

func _buy_car(car_name):
    var data = _car_data(car_name)
    if owned.has(car_name):
        selected_car = car_name
        _spawn_car()
        _toast(car_name+" selected")
    elif cash >= int(data.price):
        cash -= int(data.price)
        owned.append(car_name)
        selected_car = car_name
        _spawn_car()
        _toast("NEW CAR: "+car_name)
    else:
        _toast("NOT ENOUGH CASH")
    _save_game()
    _refresh_hud()
    _refresh_menu_labels()
    _show_cars()

func _buy_upgrade(key):
    var level = int(upgrades[key])
    if level >= 5:
        _toast("MAX LEVEL")
        return
    var price = int(UPGRADE_COST[key])*(level+1)
    if cash < price:
        _toast("NOT ENOUGH CASH")
        return
    cash -= price
    upgrades[key] = level+1
    _toast(key+" UPGRADED!")
    _save_game()
    _refresh_hud()
    _show_upgrades()

func _open_case():
    if cash < CASE_COST:
        _toast("NEED $2,500 FOR A CASE")
        return
    cash -= CASE_COST
    var roll = rng.randi_range(1,100)
    var pool
    if roll <= 3:
        pool = ["Skyline R34","RX-7 Spirit"]
    elif roll <= 18:
        pool = ["Supra MK4","Skyline R34"]
    elif roll <= 55:
        pool = ["Silvia S13","Supra MK4"]
    else:
        pool = ["Hachi-Roku","Silvia S13"]
    var prize = pool[rng.randi_range(0,pool.size()-1)]
    if owned.has(prize):
        var refund = int(_car_data(prize).price*0.35)+500
        cash += refund
        _toast("DUPLICATE: "+prize+"  +$"+str(refund))
    else:
        owned.append(prize)
        selected_car = prize
        _spawn_car()
        _toast("UNLOCKED: "+prize+"!")
    _save_game()
    _refresh_hud()
    _refresh_menu_labels()
    _show_cases()

func _toggle_garage():
    if not is_instance_valid(menu_root):
        return
    if menu_active:
        _start_game()
        return
    menu_root.visible = true
    menu_active = true
    if is_instance_valid(car_root):
        car_root.freeze = true
        car_root.sleeping = false
    hud_root.visible = false
    _show_cars()

func _start_game():
    menu_active = false
    menu_root.visible = false
    hud_root.visible = true
    var start = _track_start()
    car_root.freeze = true
    car_root.global_position = start+Vector3.UP*0.85
    car_root.rotation = Vector3(0,_track_heading(),0)
    car_root.linear_velocity = Vector3.ZERO
    car_root.angular_velocity = Vector3.ZERO
    car_root.sleeping = false
    car_root.freeze = false
    _toast("GO!  W/S = GAS  •  A/D = STEER  •  SPACE + TURN = DRIFT")
    _refresh_hud()

func _refresh_menu_labels():
    if is_instance_valid(car_caption_label):
        car_caption_label.text = "YOUR MACHINE  /  %s" % selected_car.to_upper()
    if is_instance_valid(location_label):
        location_label.text = "TOKYO  /  MIDNIGHT DISTRICT" if selected_track=="TOKYO NIGHT LOOP" else ("INDUSTRIAL  /  PORT DISTRICT" if selected_track=="DRIFT INDUSTRIAL" else "AKINA  /  MOUNTAIN PASS")
    if is_instance_valid(route_label):
        route_label.text = selected_track
    _refresh_profile()

func _xp_to_next_level() -> int:
    return 100 + (player_level-1)*60

func _add_player_xp(amount: int):
    if amount <= 0:
        return
    player_xp += amount
    var levels_gained = 0
    while player_xp >= _xp_to_next_level():
        player_xp -= _xp_to_next_level()
        player_level += 1
        stars += 2
        cash += 500
        levels_gained += 1
    if levels_gained > 0:
        _toast("УРОВЕНЬ %d!  +%d ★  +$%d" % [player_level,levels_gained*2,levels_gained*500])
        _save_game()
    _refresh_profile()

func _refresh_profile():
    if is_instance_valid(player_name_label):
        player_name_label.text = "PLAYER"
    if is_instance_valid(profile_level_label):
        profile_level_label.text = "УРОВЕНЬ %d" % player_level
    if is_instance_valid(profile_xp_bar):
        profile_xp_bar.max_value = _xp_to_next_level()
        profile_xp_bar.value = player_xp
    if is_instance_valid(profile_xp_label):
        profile_xp_label.text = "ОПЫТ  %d / %d XP" % [player_xp,_xp_to_next_level()]
    if is_instance_valid(menu_cash_label):
        menu_cash_label.text = "$ "+_format_currency(cash)
    if is_instance_valid(menu_stars_label):
        menu_stars_label.text = "★ "+str(stars)

func _format_currency(value: int) -> String:
    var raw = str(max(0,value))
    var formatted = ""
    while raw.length() > 3:
        formatted = " "+raw.substr(raw.length()-3,3)+formatted
        raw = raw.substr(0,raw.length()-3)
    return raw+formatted

func _refresh_hud():
    if not is_instance_valid(cash_label):
        return
    cash_label.text = "$ "+_format_currency(cash)
    speed_label.text = "%03d KM/H" % int(speed)
    score_label.text = "DRIFT  %d   •   BEST %d" % [lifetime_score,best_score]
    if is_instance_valid(nitro_label):
        nitro_label.text = "NITRO  %d%%  [SHIFT]" % int(nitro)
    _refresh_profile()

func _toast(text):
    toast_label.text = text
    toast_time = 2.5

func _input(event):
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_TAB and not menu_active:
            _toggle_garage()
        elif event.keycode == KEY_C and not menu_active:
            camera_far = not camera_far
        elif event.keycode == KEY_ESCAPE:
            if menu_active:
                if is_instance_valid(menu_content_panel) and menu_content_panel.visible:
                    _show_home()
            else:
                _toggle_garage()

func _process(delta):
    if toast_time > 0.0:
        toast_time -= delta
        if toast_time <= 0.0:
            toast_label.text = ""
    if menu_active and is_instance_valid(car_root):
        car_root.rotation.y += delta*0.10
        _update_camera(delta)

func _save_game():
    var data = {"cash":cash,"stars":stars,"level":player_level,"xp":player_xp,
        "daily_reward_date":daily_reward_date,"owned":owned,"selected":selected_car,"upgrades":upgrades,
        "best":best_score,"total":lifetime_score,"track":selected_track}
    var file = FileAccess.open(SAVE_PATH,FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(data))

func _load_save():
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file = FileAccess.open(SAVE_PATH,FileAccess.READ)
    if not file:
        return
    var data = JSON.parse_string(file.get_as_text())
    if typeof(data) != TYPE_DICTIONARY:
        return
    cash = int(data.get("cash",cash))
    stars = int(data.get("stars",stars))
    player_level = int(data.get("level",player_level))
    player_xp = int(data.get("xp",player_xp))
    daily_reward_date = str(data.get("daily_reward_date",daily_reward_date))
    owned = data.get("owned",owned)
    selected_car = str(data.get("selected",selected_car))
    selected_track = str(data.get("track",selected_track))
    upgrades = data.get("upgrades",upgrades)
    best_score = int(data.get("best",0))
    lifetime_score = int(data.get("total",0))
    if not owned.has(selected_car):
        selected_car = "Hachi-Roku"
