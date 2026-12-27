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

var cash = 5000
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
    mesh_instance.material_override = _material(hex_color, metallic)
    parent.add_child(mesh_instance)
    return mesh_instance

func _build_world():
    var world_env = WorldEnvironment.new()
    var environment = Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.sky.sky_material = ProceduralSkyMaterial.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#899ab8")
    environment.ambient_light_energy = 0.7
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = environment
    add_child(world_env)

    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.3
    sun.shadow_enabled = true
    add_child(sun)

    _box(self, "CityGround", Vector3(700,1,700), Vector3(0,-0.8,0), "#28303a")
    _box(self, "DriftArena", Vector3(190,0.12,150), Vector3(0,-0.22,0), "#171b22")
    _box(self, "NorthRoad", Vector3(390,0.12,28), Vector3(0,-0.2,-125), "#171b22")
    _box(self, "SouthRoad", Vector3(390,0.12,28), Vector3(0,-0.2,125), "#171b22")
    _box(self, "EastRoad", Vector3(28,0.12,280), Vector3(180,-0.2,0), "#171b22")
    _box(self, "WestRoad", Vector3(28,0.12,280), Vector3(-180,-0.2,0), "#171b22")

    for x in range(-180,181,24):
        _box(self, "RoadMark", Vector3(9,0.04,0.35), Vector3(x,-0.12,-125), "#f4d36a")
        _box(self, "RoadMark", Vector3(9,0.04,0.35), Vector3(x,-0.12,125), "#f4d36a")
    for z in range(-120,121,24):
        _box(self, "RoadMark", Vector3(0.35,0.04,9), Vector3(180,-0.12,z), "#f4d36a")
        _box(self, "RoadMark", Vector3(0.35,0.04,9), Vector3(-180,-0.12,z), "#f4d36a")

    for i in range(24):
        var angle = TAU * float(i) / 24.0
        var barrier = _box(self, "SafetyBarrier", Vector3(14,2.4,1.2),
            Vector3(cos(angle)*102,1.2,sin(angle)*78), "#ff643d", 0.25)
        barrier.rotation.y = -angle

    for i in range(34):
        var bx = rng.randf_range(-310,310)
        var bz = rng.randf_range(-310,310)
        if abs(bx) < 225 and abs(bz) < 165:
            continue
        var h = rng.randf_range(14,48)
        var w = rng.randf_range(15,30)
        var shade = Color.from_hsv(rng.randf_range(0.56,0.68),0.25,rng.randf_range(0.17,0.32))
        var building = _box(self, "CityBuilding", Vector3(w,h,w), Vector3(bx,h/2.0-0.25,bz), shade)
        building.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
        for win in range(2):
            var wx = bx + (float(win)-0.5)*w*0.35
            _box(self, "WindowLight", Vector3(0.35,h*0.55,0.18), Vector3(wx,h*0.52,bz-w/2.0-0.12),
                "#00d9ff" if i % 4 == 0 else "#60758a")

    for px in [-92.0,92.0]:
        for pz in [-70.0,70.0]:
            _box(self, "FloodlightPole", Vector3(1,13,1), Vector3(px,6.5,pz), "#303b4b",0.6)
            _box(self, "NeonLamp", Vector3(5,0.35,1), Vector3(px,13.1,pz), "#38dfff")
            var lamp = OmniLight3D.new()
            lamp.position = Vector3(px,12.5,pz)
            lamp.light_color = Color("#38dfff")
            lamp.omni_range = 30
            lamp.light_energy = 1.4
            add_child(lamp)

    camera = Camera3D.new()
    camera.current = true
    camera.fov = 72
    add_child(camera)
    camera.global_position = Vector3(0,6,46)

func _car_data(car_name):
    for car in CARS:
        if car.name == car_name:
            return car
    return CARS[0]

func _spawn_car():
    if is_instance_valid(car_root):
        car_root.queue_free()
    car_root = Node3D.new()
    car_root.name = "PlayerCar"
    car_root.position = Vector3(0,0.5,35)
    add_child(car_root)

    var data = _car_data(selected_car)
    var paint = data.color
    _box(car_root,"Body",Vector3(2.15,0.72,4.3),Vector3(0,0.55,0),paint,0.72)
    _box(car_root,"Hood",Vector3(2.0,0.16,1.25),Vector3(0,0.97,-1.38),paint,0.72)
    _box(car_root,"Cabin",Vector3(1.65,0.75,1.85),Vector3(0,1.23,0.15),"#243747",0.45)
    _box(car_root,"FrontBumper",Vector3(2.18,0.22,0.25),Vector3(0,0.3,-2.16),"#11151c",0.4)
    _box(car_root,"RearBumper",Vector3(2.18,0.22,0.25),Vector3(0,0.3,2.16),"#11151c",0.4)
    for side in [-1.0,1.0]:
        for z in [-1.4,1.4]:
            var wheel = _box(car_root,"Tire",Vector3(0.42,0.88,0.88),Vector3(side*1.12,0.25,z),"#090b0f")
            wheel.rotation.z = PI/2
        _box(car_root,"Headlight",Vector3(0.55,0.18,0.08),Vector3(side*0.67,0.68,-2.18),"#c8f5ff")
        _box(car_root,"TailLight",Vector3(0.55,0.18,0.08),Vector3(side*0.67,0.68,2.18),"#ff334f")
    _box(car_root,"Spoiler",Vector3(2.25,0.12,0.35),Vector3(0,1.05,1.8),"#11151c",0.4)
    yaw = PI
    car_root.rotation.y = yaw
    velocity = Vector3.ZERO

func _physics_process(delta):
    if not is_instance_valid(car_root) or garage.visible:
        velocity = velocity.lerp(Vector3.ZERO,delta*2.0)
        return

    var throttle = float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
    var steer = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
    handbrake = Input.is_key_pressed(KEY_SPACE)

    var data = _car_data(selected_car)
    var engine_bonus = int(upgrades.ENGINE)*0.12 + int(upgrades.TURBO)*0.16
    var max_speed = 47.0 * float(data.power) * (1.0 + engine_bonus*0.35)
    var forward = Vector3(sin(yaw),0,cos(yaw))
    var right = Vector3(forward.z,0,-forward.x)
    var forward_speed = velocity.dot(forward)
    var side_speed = velocity.dot(right)

    forward_speed += throttle*(24.0+float(data.power)*5.0+int(upgrades.ENGINE)*2.2)*delta
    forward_speed = clamp(forward_speed,-max_speed*0.35,max_speed+int(upgrades.TURBO)*3.0)
    var grip = float(data.grip)+int(upgrades.SUSPENSION)*0.035
    var slide = 0.22 if handbrake else 1.0
    side_speed = lerp(side_speed,0.0,clamp(grip*slide*delta*3.2,0.0,1.0))
    if handbrake and abs(forward_speed)>5.0:
        side_speed += steer*abs(forward_speed)*0.42*delta*8.0
    velocity = (forward*forward_speed + right*side_speed) * (1.0-min(delta*(0.55 if throttle != 0 else 1.6),0.08))
    var turn_strength = clamp(abs(forward_speed)/18.0,0.0,1.0)
    yaw -= steer*turn_strength*(1.25 if handbrake else 0.82)*delta*sign(forward_speed if abs(forward_speed)>0.1 else 1.0)
    car_root.rotation.y = yaw
    car_root.position += velocity*delta
    car_root.position.y = 0.5 + sin(Time.get_ticks_msec()*0.008)*0.025*min(abs(forward_speed)/20.0,1.0)
    speed = abs(forward_speed)*3.6

    var drifting = abs(side_speed)>3.0 and abs(forward_speed)>8.0 and (handbrake or abs(steer)>0.35)
    if drifting:
        var points = (abs(side_speed)*2.1+abs(forward_speed)*0.35)*delta
        score += points
        lifetime_score += int(points)
        if int(score)>=100:
            var payout = int(score/100.0)*18
            cash += payout
            score = fmod(score,100.0)
            _toast("DRIFT BONUS  +$%d" % payout)
            _refresh_hud()
        _emit_smoke(delta)

    if abs(car_root.position.x)>330 or abs(car_root.position.z)>330:
        car_root.position = Vector3(0,0.5,35)
        velocity = Vector3.ZERO
        _toast("Back to the drift arena")
    _update_camera(delta)
    _refresh_hud()

func _emit_smoke(delta):
    smoke_clock += delta
    if smoke_clock < 0.09:
        return
    smoke_clock = 0.0
    var puff = MeshInstance3D.new()
    var mesh = SphereMesh.new()
    mesh.radius = 0.2
    mesh.height = 0.4
    puff.mesh = mesh
    var mat = StandardMaterial3D.new()
    mat.albedo_color = Color(0.68,0.72,0.78,0.36)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    puff.material_override = mat
    puff.position = car_root.position + Vector3(rng.randf_range(-1.3,1.3),0.35,rng.randf_range(-1.5,1.5))
    add_child(puff)
    var tween = create_tween()
    tween.tween_property(puff,"scale",Vector3(3,3,3),0.7)
    tween.parallel().tween_property(puff,"transparency",1.0,0.7)
    tween.tween_callback(puff.queue_free)

func _update_camera(delta):
    var forward = Vector3(sin(yaw),0,cos(yaw))
    var distance = 8.0 if camera_far else 4.5
    var height = 4.0 if camera_far else 2.5
    var target = car_root.position-forward*distance+Vector3.UP*height
    camera.global_position = camera.global_position.lerp(target,clamp(delta*5.0,0.0,1.0))
    camera.look_at(car_root.position+forward*2.0+Vector3.UP,Vector3.UP)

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
    return style

func _button(parent, text, callback, height = 42):
    var button = Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(0,height)
    button.add_theme_font_size_override("font_size",14)
    button.add_theme_stylebox_override("normal",_style_panel(Color("#152338")))
    button.add_theme_stylebox_override("hover",_style_panel(Color("#17475c")))
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _build_ui():
    var layer = CanvasLayer.new()
    add_child(layer)

    var hud = PanelContainer.new()
    hud.position = Vector2(20,18)
    hud.custom_minimum_size = Vector2(285,128)
    hud.add_theme_stylebox_override("panel",_style_panel(Color(0.025,0.04,0.075,0.9)))
    layer.add_child(hud)
    var stack = VBoxContainer.new()
    hud.add_child(stack)
    var title = Label.new()
    title.text = "DRIFT  /  LEGENDS"
    title.add_theme_font_size_override("font_size",22)
    title.add_theme_color_override("font_color",Color("#00dcff"))
    stack.add_child(title)
    cash_label = Label.new()
    cash_label.add_theme_font_size_override("font_size",19)
    cash_label.add_theme_color_override("font_color",Color("#85ffb1"))
    stack.add_child(cash_label)
    speed_label = Label.new()
    speed_label.add_theme_font_size_override("font_size",28)
    stack.add_child(speed_label)
    score_label = Label.new()
    score_label.add_theme_color_override("font_color",Color("#ffc76b"))
    stack.add_child(score_label)

    var bottom = HBoxContainer.new()
    bottom.position = Vector2(20,660)
    layer.add_child(bottom)
    _button(bottom,"GARAGE  [TAB]",_toggle_garage)
    _button(bottom,"RESPAWN",_spawn_car)
    _button(bottom,"CAMERA  [C]",func(): camera_far = not camera_far)

    toast_label = Label.new()
    toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    toast_label.position = Vector2(-240,-110)
    toast_label.size = Vector2(480,48)
    toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast_label.add_theme_font_size_override("font_size",22)
    toast_label.add_theme_color_override("font_color",Color("#ffe28a"))
    layer.add_child(toast_label)

    garage = PanelContainer.new()
    garage.position = Vector2(900,18)
    garage.size = Vector2(360,650)
    garage.add_theme_stylebox_override("panel",_style_panel(Color(0.025,0.04,0.075,0.97)))
    layer.add_child(garage)
    var outer = VBoxContainer.new()
    garage.add_child(outer)
    var header = HBoxContainer.new()
    outer.add_child(header)
    var heading = Label.new()
    heading.text = "GARAGE / TUNING"
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.add_theme_font_size_override("font_size",20)
    heading.add_theme_color_override("font_color",Color("#00dcff"))
    header.add_child(heading)
    _button(header,"CLOSE",func(): garage.visible = false,34)
    var tabs = HBoxContainer.new()
    outer.add_child(tabs)
    _button(tabs,"CARS",_show_cars,36)
    _button(tabs,"TUNING",_show_upgrades,36)
    _button(tabs,"CASES",_show_cases,36)
    var scroll = ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    outer.add_child(scroll)
    garage_list = VBoxContainer.new()
    garage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(garage_list)
    garage.visible = false
    _show_cars()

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
    _clear_garage()
    _section("YOUR CARS")
    for car in CARS:
        var line = car.name+"  •  "+car.rarity
        if selected_car == car.name:
            line += "  ✓ SELECTED"
        elif owned.has(car.name):
            line += "  • OWNED"
        else:
            line += "  • $"+str(car.price)
        _button(garage_list,line,func(): _buy_car(car.name),54)
    _section("CASH: $"+str(cash)+"   |   OWNED: "+str(owned.size())+"/5")

func _show_upgrades():
    _clear_garage()
    _section("PERFORMANCE UPGRADES")
    for key in ["ENGINE","TURBO","SUSPENSION","BRAKES"]:
        var level = int(upgrades[key])
        var price = int(UPGRADE_COST[key])*(level+1)
        _button(garage_list,"%s   LV.%d / 5    —    $%d" % [key,level,price],
            func(): _buy_upgrade(key),54)
    _section("CASH: $"+str(cash))

func _show_cases():
    _clear_garage()
    _section("MYSTERY CAR CASE")
    _button(garage_list,"OPEN CASE  —  $2,500",_open_case,56)
    var odds = Label.new()
    odds.text = "DROP CHANCES\n\nCOMMON       45%\nRARE               37%\nEPIC                 15%\nLEGENDARY     3%"
    odds.add_theme_font_size_override("font_size",16)
    garage_list.add_child(odds)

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
    _show_cases()

func _toggle_garage():
    garage.visible = not garage.visible
    if garage.visible:
        _show_cars()

func _refresh_hud():
    if not is_instance_valid(cash_label):
        return
    cash_label.text = "$ "+str(cash)
    speed_label.text = "%03d KM/H" % int(speed)
    score_label.text = "DRIFT  %d   •   BEST %d" % [lifetime_score,best_score]

func _toast(text):
    toast_label.text = text
    toast_time = 2.5

func _input(event):
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_TAB:
            _toggle_garage()
        elif event.keycode == KEY_C:
            camera_far = not camera_far
        elif event.keycode == KEY_ESCAPE and garage.visible:
            garage.visible = false

func _process(delta):
    if toast_time > 0.0:
        toast_time -= delta
        if toast_time <= 0.0:
            toast_label.text = ""

func _save_game():
    var data = {"cash":cash,"owned":owned,"selected":selected_car,"upgrades":upgrades,
        "best":best_score,"total":lifetime_score}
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
    owned = data.get("owned",owned)
    selected_car = str(data.get("selected",selected_car))
    upgrades = data.get("upgrades",upgrades)
    best_score = int(data.get("best",0))
    lifetime_score = int(data.get("total",0))
    if not owned.has(selected_car):
        selected_car = "Hachi-Roku"
