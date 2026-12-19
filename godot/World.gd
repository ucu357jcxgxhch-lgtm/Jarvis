extends Node3D

# JAMNAI MAGIC WORLD 3D — mobile endless runner
const LANE_WIDTH := 3.2
const RUN_SPEED := 17.0
const JUMP_FORCE := 9.0
const GRAVITY := 24.0
const SEGMENT_LENGTH := 48.0
const WORLD_LENGTH := 480.0

var player: CharacterBody3D
var player_visual: Node3D
var follow_camera: Camera3D
var world_root: Node3D
var hud: CanvasLayer
var score_label: Label
var coin_label: Label
var world_label: Label
var message_label: Label
var lane := 1
var vertical_speed := 0.0
var jump_height := 0.0
var slide_time := 0.0
var distance := 0.0
var score := 0
var coins := 0
var speed := RUN_SPEED
var alive := true
var next_spawn := 35.0
var next_segment := 0.0
var entities: Array[Node3D] = []
var segments: Array[Node3D] = []
var rng := RandomNumberGenerator.new()
var world_index := -1
var touch_start := Vector2.ZERO
var touch_active := false
var worlds := ["NEON CITY", "MYSTIC JUNGLE", "FROST KINGDOM", "MAGIC DESERT", "SKY ISLANDS", "LAVA KINGDOM", "ENCHANTED VILLAGE"]
var world_colors := [Color(0.12,0.22,0.36), Color(0.08,0.28,0.18), Color(0.42,0.62,0.82), Color(0.58,0.34,0.16), Color(0.30,0.48,0.78), Color(0.42,0.08,0.06), Color(0.18,0.38,0.20)]

func _ready() -> void:
    rng.randomize()
    _make_environment()
    world_root = Node3D.new()
    world_root.name = "GeneratedWorld"
    add_child(world_root)
    _make_player()
    _make_camera()
    _make_hud()
    _spawn_initial_world()

func _process(delta: float) -> void:
    if not alive:
        return
    distance += speed * delta
    score = int(distance * 2.0) + coins * 10
    _move_player(delta)
    _update_camera(delta)
    _update_world_theme()
    _maintain_world()
    _check_pickups_and_hits()
    _update_hud()

func _unhandled_input(event: InputEvent) -> void:
    if not alive:
        return
    if event is InputEventScreenTouch:
        if event.pressed:
            touch_start = event.position
            touch_active = true
        elif touch_active:
            _handle_swipe(event.position - touch_start)
            touch_active = false
    elif event is InputEventScreenDrag and touch_active:
        pass
    elif event.is_action_pressed("ui_left"):
        _change_lane(-1)
    elif event.is_action_pressed("ui_right"):
        _change_lane(1)
    elif event.is_action_pressed("ui_accept"):
        _jump()

func _handle_swipe(delta: Vector2) -> void:
    var threshold := 42.0
    if absf(delta.x) < threshold and absf(delta.y) < threshold:
        return
    if absf(delta.x) > absf(delta.y):
        _change_lane(1 if delta.x < 0.0 else -1)
    elif delta.y < 0.0:
        _jump()
    else:
        _slide()

func _make_environment() -> void:
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.10,0.22,0.42)
    sky_mat.sky_horizon_color = Color(0.65,0.78,0.88)
    sky_mat.ground_bottom_color = Color(0.12,0.16,0.20)
    sky_mat.ground_horizon_color = Color(0.42,0.52,0.58)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.72,0.78,0.88)
    env.ambient_light_energy = 0.85
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env_node.environment = env
    add_child(env_node)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48,-28,0)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)

func _material(color: Color, metallic := 0.0, roughness := 0.8) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = metallic
    m.roughness = roughness
    return m

func _mesh_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, mesh_name := "Box") -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.name = mesh_name
    var mesh := BoxMesh.new()
    mesh.size = size
    n.mesh = mesh
    n.material_override = _material(color)
    n.position = pos
    parent.add_child(n)
    return n

func _mesh_sphere(parent: Node3D, pos: Vector3, radius: float, color: Color, scale := Vector3.ONE) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    n.mesh = mesh
    n.material_override = _material(color)
    n.position = pos
    n.scale = scale
    parent.add_child(n)
    return n

func _mesh_cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    n.mesh = mesh
    n.material_override = _material(color)
    n.position = pos
    parent.add_child(n)
    return n

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Runner"
    player.position = Vector3(0,0.05,0)
    add_child(player)
    var collider := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.48
    capsule.height = 1.9
    collider.shape = capsule
    collider.position.y = 0.95
    player.add_child(collider)
    player_visual = Node3D.new()
    player_visual.name = "RunnerCharacter"
    player.add_child(player_visual)
    _build_character(player_visual)

func _build_character(root: Node3D) -> void:
    var skin := _material(Color(0.86,0.57,0.38))
    var jacket := _material(Color(0.95,0.20,0.36))
    var pants := _material(Color(0.08,0.25,0.68))
    var dark := _material(Color(0.06,0.08,0.12))
    var body := MeshInstance3D.new()
    var bm := CapsuleMesh.new()
    bm.radius = 0.34
    bm.height = 0.92
    body.mesh = bm
    body.material_override = jacket
    body.position.y = 1.02
    root.add_child(body)
    var head := MeshInstance3D.new()
    var hm := SphereMesh.new()
    hm.radius = 0.27
    hm.height = 0.54
    head.mesh = hm
    head.material_override = skin
    head.position = Vector3(0,1.72,0)
    root.add_child(head)
    var hair := MeshInstance3D.new()
    var hairm := SphereMesh.new()
    hairm.radius = 0.28
    hairm.height = 0.30
    hair.mesh = hairm
    hair.material_override = dark
    hair.position = Vector3(0,1.88,0.02)
    root.add_child(hair)
    for side: float in [-1.0,1.0]:
        var leg := MeshInstance3D.new()
        var lm := CapsuleMesh.new()
        lm.radius = 0.14
        lm.height = 0.78
        leg.mesh = lm
        leg.material_override = pants
        leg.position = Vector3(side*0.19,0.48,0)
        root.add_child(leg)
        var shoe := MeshInstance3D.new()
        var sm := BoxMesh.new()
        sm.size = Vector3(0.32,0.16,0.46)
        shoe.mesh = sm
        shoe.material_override = dark
        shoe.position = Vector3(side*0.19,0.12,-0.08)
        root.add_child(shoe)
        var arm := MeshInstance3D.new()
        var am := CapsuleMesh.new()
        am.radius = 0.12
        am.height = 0.72
        arm.mesh = am
        arm.material_override = jacket
        arm.position = Vector3(side*0.43,1.02,0)
        arm.rotation.z = side * -0.18
        root.add_child(arm)

func _make_camera() -> void:
    follow_camera = Camera3D.new()
    follow_camera.name = "RunnerFollowCamera"
    follow_camera.position = Vector3(0,5.2,9.5)
    follow_camera.rotation_degrees = Vector3(-19,0,0)
    follow_camera.fov = 72
    follow_camera.current = true
    add_child(follow_camera)

func _update_camera(delta: float) -> void:
    var target := Vector3(player.position.x * 0.32, 5.0 + jump_height * 0.18, player.position.z + 9.5)
    follow_camera.position = follow_camera.position.lerp(target, minf(1.0,delta*5.0))
    follow_camera.look_at(Vector3(player.position.x*0.25,1.2,player.position.z-7.0),Vector3.UP)

func _move_player(delta: float) -> void:
    var target_x := float(lane - 1) * LANE_WIDTH
    player.position.x = move_toward(player.position.x,target_x,delta*13.0)
    player.position.z = -distance
    vertical_speed -= GRAVITY * delta
    jump_height += vertical_speed * delta
    if jump_height <= 0.0:
        jump_height = 0.0
        vertical_speed = 0.0
    player.position.y = 0.05 + jump_height
    if slide_time > 0.0:
        slide_time -= delta
        player_visual.scale.y = 0.55
    else:
        player_visual.scale.y = 1.0
    player_visual.position.y = 0.0
    player_visual.rotation.z = lerpf(player_visual.rotation.z,clampf((target_x-player.position.x)*-0.06,-0.16,0.16),delta*8.0)
    player_visual.rotation.x = sin(distance*0.55)*0.035 if jump_height == 0.0 else 0.0
    player.velocity = Vector3.ZERO
    player.move_and_slide()

func _change_lane(direction: int) -> void:
    lane = clampi(lane + direction,0,2)

func _jump() -> void:
    if jump_height <= 0.02 and slide_time <= 0.0:
        vertical_speed = JUMP_FORCE

func _slide() -> void:
    if jump_height <= 0.05:
        slide_time = 0.85

func _make_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := ColorRect.new()
    panel.color = Color(0.02,0.04,0.08,0.58)
    panel.anchor_left = 0.0
    panel.anchor_right = 1.0
    panel.offset_bottom = 92
    hud.add_child(panel)
    score_label = _label("SCORE  0",28,Color.WHITE)
    score_label.position = Vector2(22,14)
    hud.add_child(score_label)
    coin_label = _label("◆ 0",24,Color(1.0,0.83,0.18))
    coin_label.position = Vector2(22,53)
    hud.add_child(coin_label)
    world_label = _label("JAMNAI WORLD",22,Color(0.55,0.92,1.0))
    world_label.anchor_left = 1.0
    world_label.anchor_right = 1.0
    world_label.offset_left = -280
    world_label.offset_right = -18
    world_label.position.y = 18
    world_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    hud.add_child(world_label)
    message_label = _label("RUN • COLLECT • SURVIVE",20,Color.WHITE)
    message_label.anchor_left = 0.5
    message_label.anchor_right = 0.5
    message_label.offset_left = -220
    message_label.offset_right = 220
    message_label.position.y = 104
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hud.add_child(message_label)
    message_label.text = "SWIPE ← → MOVE  •  SWIPE ↑ JUMP  •  SWIPE ↓ SLIDE"

func _label(value: String, font_size: int, color: Color) -> Label:
    var l := Label.new()
    l.text = value
    l.add_theme_font_size_override("font_size",font_size)
    l.add_theme_color_override("font_color",color)
    l.add_theme_color_override("font_shadow_color",Color(0,0,0,0.8))
    l.add_theme_constant_override("shadow_offset_x",2)
    l.add_theme_constant_override("shadow_offset_y",2)
    return l

func _make_button(text_value: String, offset: Vector2, size: Vector2, anchor_x: Vector2, anchor_y: Vector2, callback: Callable) -> void:
    var b := Button.new()
    b.text = text_value
    b.anchor_left = anchor_x.x
    b.anchor_right = anchor_x.y
    b.anchor_top = anchor_y.x
    b.anchor_bottom = anchor_y.y
    b.offset_left = offset.x
    b.offset_top = offset.y
    b.offset_right = offset.x + size.x
    b.offset_bottom = offset.y + size.y
    b.add_theme_font_size_override("font_size",22)
    b.add_theme_color_override("font_color",Color.WHITE)
    b.add_theme_stylebox_override("normal",_button_style(Color(0.05,0.18,0.34,0.88)))
    b.add_theme_stylebox_override("pressed",_button_style(Color(0.08,0.48,0.72,0.95)))
    b.pressed.connect(callback)
    hud.add_child(b)

func _button_style(color: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.corner_radius_top_left = 18
    s.corner_radius_top_right = 18
    s.corner_radius_bottom_left = 18
    s.corner_radius_bottom_right = 18
    s.border_width_left = 2
    s.border_width_right = 2
    s.border_width_top = 2
    s.border_width_bottom = 2
    s.border_color = Color(0.42,0.82,1.0,0.9)
    return s

func _spawn_initial_world() -> void:
    for i in range(5):
        _create_segment(-float(i)*SEGMENT_LENGTH)
    next_segment = 5.0*SEGMENT_LENGTH
    for i in range(9):
        _spawn_pattern(28.0 + float(i)*24.0)

func _create_segment(z_position: float) -> void:
    var segment := Node3D.new()
    segment.position.z = z_position
    world_root.add_child(segment)
    var biome := int(floor(absf(z_position)/WORLD_LENGTH)) % worlds.size()
    var ground_color: Color = [Color(0.16,0.18,0.23),Color(0.12,0.24,0.16),Color(0.68,0.78,0.86),Color(0.55,0.36,0.20),Color(0.30,0.48,0.62),Color(0.24,0.08,0.07),Color(0.20,0.34,0.15)][biome]
    _mesh_box(segment,Vector3(0,-0.48,-SEGMENT_LENGTH*0.5),Vector3(12,0.8,SEGMENT_LENGTH),ground_color,"TrackBase")
    _mesh_box(segment,Vector3(0,-0.04,-SEGMENT_LENGTH*0.5),Vector3(9.4,0.12,SEGMENT_LENGTH),Color(0.12,0.13,0.17),"RunningRoad")
    for x: float in [-LANE_WIDTH*0.5,LANE_WIDTH*0.5]:
        _mesh_box(segment,Vector3(x,0.035,-SEGMENT_LENGTH*0.5),Vector3(0.055,0.035,SEGMENT_LENGTH),Color(0.78,0.83,0.86),"LaneMark")
    for side in [-1.0,1.0]:
        _mesh_box(segment,Vector3(side*4.9,0.22,-SEGMENT_LENGTH*0.5),Vector3(0.28,0.5,SEGMENT_LENGTH),Color(0.28,0.32,0.38),"TrackBarrier")
    _decorate_segment(segment,biome,z_position)
    _add_rolling_terrain(segment,biome)
    for side in [-1.0,1.0]:
        _add_side_house(segment,side*(10.0+rng.randf_range(0.0,2.0)),-12.0,biome)
    if absf(z_position) > 1.0 and fposmod(absf(z_position),WORLD_LENGTH) < SEGMENT_LENGTH:
        var portal_color: Color = [Color(0.1,0.9,1.0),Color(0.4,1.0,0.45),Color(0.65,0.86,1.0),Color(1.0,0.56,0.18)][biome]
        _mesh_box(segment,Vector3(-2.0,2.0,-4.0),Vector3(0.32,4.0,0.4),portal_color,"DimensionPortalLeft")
        _mesh_box(segment,Vector3(2.0,2.0,-4.0),Vector3(0.32,4.0,0.4),portal_color,"DimensionPortalRight")
        _mesh_box(segment,Vector3(0.0,4.0,-4.0),Vector3(4.3,0.32,0.4),portal_color,"DimensionPortalTop")
    segments.append(segment)

func _decorate_segment(parent: Node3D, biome: int, z_position: float) -> void:
    for side in [-1.0,1.0]:
        for i in range(3):
            var z: float = -5.0 - float(i)*14.0
            var x: float = side * (8.0 + rng.randf_range(0.0,5.0))
            if biome == 0:
                _mesh_box(parent,Vector3(x,2.0,z),Vector3(3.0,4.0+rng.randf()*5.0,3.0),Color(0.12,0.25,0.38).lerp(Color(0.3,0.42,0.55),rng.randf()),"CityTower")
                _mesh_box(parent,Vector3(x,4.0,z-1.56),Vector3(2.2,0.12,0.08),Color(0.1,0.8,1.0),"NeonWindow")
            elif biome == 1:
                _mesh_cylinder(parent,Vector3(x,1.8,z),0.34,3.6,Color(0.28,0.16,0.08))
                _mesh_sphere(parent,Vector3(x,4.0,z),1.7,Color(0.08,0.38,0.17),Vector3(1.0,1.2,1.0))
                _mesh_sphere(parent,Vector3(x+0.6,3.6,z),0.9,Color(0.12,0.52,0.22))
            elif biome == 2:
                _mesh_cylinder(parent,Vector3(x,1.1,z),0.28,2.2,Color(0.34,0.43,0.52))
                _mesh_sphere(parent,Vector3(x,2.7,z),1.4,Color(0.85,0.92,1.0),Vector3(1.0,1.3,1.0))
            else:
                _mesh_cylinder(parent,Vector3(x,1.1,z),0.3,2.2,Color(0.35,0.22,0.12))
                _mesh_sphere(parent,Vector3(x,2.4,z),1.5,Color(0.72,0.43,0.18),Vector3(1.0,0.8,1.0))

func _add_rolling_terrain(parent: Node3D, biome: int) -> void:
    var terrain_colors := [Color(0.12,0.25,0.30),Color(0.10,0.32,0.12),Color(0.72,0.82,0.90),Color(0.62,0.39,0.17),Color(0.28,0.52,0.72),Color(0.30,0.07,0.05),Color(0.20,0.42,0.16)]
    for side in [-1.0, 1.0]:
        for i in range(3):
            var hill := _mesh_sphere(parent,Vector3(side*(12.0+float(i)*5.0),-0.8-rng.randf_range(0.0,1.2),-float(i)*15.0-5.0),3.8,terrain_colors[biome],Vector3(2.2,0.65,2.8))
            hill.name = "RollingTerrain"

func _add_side_house(parent: Node3D, x: float, z: float, biome: int) -> void:
    var palettes := [Color(0.22,0.42,0.62),Color(0.48,0.30,0.16),Color(0.68,0.78,0.88),Color(0.72,0.48,0.24),Color(0.42,0.55,0.78),Color(0.34,0.12,0.10),Color(0.76,0.58,0.32)]
    var house := Node3D.new()
    house.position = Vector3(x,0,z)
    parent.add_child(house)
    _mesh_box(house,Vector3.ZERO,Vector3(3.0,2.6,2.8),palettes[biome],"DimensionHouse")
    var roof := _mesh_box(house,Vector3(0,1.65,0),Vector3(3.5,0.45,3.2),Color(0.22,0.10,0.12) if biome != 5 else Color(0.12,0.04,0.03),"HouseRoof")
    roof.rotation.z = 0.0
    _mesh_box(house,Vector3(0,0.65,-1.43),Vector3(0.65,1.25,0.08),Color(0.12,0.08,0.05),"FrontDoor")
    for wx in [-0.85,0.85]:
        _mesh_box(house,Vector3(wx,1.15,-1.46),Vector3(0.48,0.48,0.08),Color(0.55,0.88,1.0),"Window")

func _spawn_pattern(at_distance: float) -> void:
    var pattern := rng.randi_range(0,4)
    if pattern == 0:
        _spawn_obstacle(rng.randi_range(0,2),at_distance,"crate")
        _spawn_coin_line((lane+1)%3,at_distance+5.0,5)
    elif pattern == 1:
        var safe_lane := rng.randi_range(0,2)
        for l in range(3):
            if l != safe_lane:
                _spawn_obstacle(l,at_distance,"barrier")
        _spawn_coin_line(safe_lane,at_distance,6)
    elif pattern == 2:
        _spawn_coin_line(rng.randi_range(0,2),at_distance,8)
        _spawn_obstacle(rng.randi_range(0,2),at_distance+18.0,"arch")
    elif pattern == 3:
        var l := rng.randi_range(0,2)
        _spawn_obstacle(l,at_distance,"arch")
        _spawn_coin_line(l,at_distance+5.0,5)
    else:
        _spawn_coin_line(0,at_distance,4)
        _spawn_coin_line(1,at_distance+5.0,4)
        _spawn_coin_line(2,at_distance+10.0,4)

func _spawn_obstacle(lane_index: int, at_distance: float, kind: String) -> void:
    var node := Node3D.new()
    node.name = "Obstacle_" + kind
    node.position = Vector3(float(lane_index-1)*LANE_WIDTH,0.0,-at_distance)
    world_root.add_child(node)
    if kind == "crate":
        _mesh_box(node,Vector3(0,0.8,0),Vector3(1.5,1.6,1.2),Color(0.62,0.30,0.12),"WoodCrate")
        _mesh_box(node,Vector3(0,0.8,-0.62),Vector3(1.1,0.12,0.06),Color(0.9,0.68,0.25),"CrateStripe")
    elif kind == "barrier":
        _mesh_box(node,Vector3(0,0.7,0),Vector3(2.1,1.4,0.45),Color(0.9,0.16,0.08),"RoadBarrier")
        _mesh_box(node,Vector3(0,0.9,-0.25),Vector3(1.8,0.18,0.08),Color(1.0,0.82,0.12),"WarningStripe")
    else:
        _mesh_box(node,Vector3(0,1.0,0),Vector3(2.5,0.22,0.35),Color(0.16,0.7,0.88),"SlideUnderBar")
        for side in [-1.0,1.0]:
            _mesh_box(node,Vector3(side*1.05,0.5,0),Vector3(0.18,1.0,0.2),Color(0.16,0.7,0.88),"ArchPost")
    node.set_meta("kind",kind)
    node.set_meta("at_distance",at_distance)
    entities.append(node)

func _spawn_coin_line(lane_index: int, at_distance: float, count: int) -> void:
    for i in range(count):
        var coin := Node3D.new()
        coin.name = "GoldCoin"
        coin.position = Vector3(float(lane_index-1)*LANE_WIDTH,1.25,-(at_distance+float(i)*2.4))
        world_root.add_child(coin)
        var mesh := MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = 0.48
        cm.bottom_radius = 0.48
        cm.height = 0.12
        mesh.mesh = cm
        mesh.material_override = _material(Color(1.0,0.72,0.08),0.72,0.22)
        mesh.rotation.x = PI*0.5
        coin.add_child(mesh)
        coin.set_meta("kind","coin")
        coin.set_meta("at_distance",at_distance+float(i)*2.4)
        entities.append(coin)

func _maintain_world() -> void:
    while next_segment < distance + 230.0:
        _create_segment(-next_segment)
        next_segment += SEGMENT_LENGTH
    while next_spawn < distance + 230.0:
        _spawn_pattern(next_spawn)
        next_spawn += rng.randf_range(22.0,30.0)
    for s in segments:
        if is_instance_valid(s) and -s.position.z < distance - 100.0:
            s.queue_free()
    segments = segments.filter(func(s): return is_instance_valid(s))
    for e in entities:
        if is_instance_valid(e) and float(e.get_meta("at_distance",0.0)) < distance - 18.0:
            e.queue_free()
    entities = entities.filter(func(e): return is_instance_valid(e))

func _check_pickups_and_hits() -> void:
    for e in entities:
        if not is_instance_valid(e):
            continue
        var at_d := float(e.get_meta("at_distance",0.0))
        if absf(distance-at_d) > 1.35:
            continue
        var e_lane := int(round(e.position.x/LANE_WIDTH))+1
        if e_lane != lane:
            continue
        var kind := str(e.get_meta("kind",""))
        if kind == "coin":
            coins += 1
            e.queue_free()
        elif kind == "crate" or kind == "barrier":
            if jump_height < 1.15:
                _game_over()
                return
        elif kind == "arch":
            if slide_time <= 0.0:
                _game_over()
                return

func _update_world_theme() -> void:
    var new_index := int(floor(distance/WORLD_LENGTH)) % worlds.size()
    if new_index != world_index:
        world_index = new_index
        world_label.text = worlds[world_index]
        message_label.text = "NEW DIMENSION: " + worlds[world_index]
        var env_node := get_node_or_null("WorldEnvironment") as WorldEnvironment
        if env_node and env_node.environment and env_node.environment.sky:
            var sky_mat := env_node.environment.sky.sky_material as ProceduralSkyMaterial
            if sky_mat:
                sky_mat.sky_top_color = world_colors[world_index]
                sky_mat.sky_horizon_color = world_colors[world_index].lightened(0.42)
                sky_mat.ground_bottom_color = world_colors[world_index].darkened(0.35)
                sky_mat.ground_horizon_color = world_colors[world_index].darkened(0.08)

func _update_hud() -> void:
    score_label.text = "SCORE  " + str(score)
    coin_label.text = "◆  " + str(coins)

func _game_over() -> void:
    alive = false
    message_label.text = "GAME OVER  •  SCORE " + str(score)
    var retry := Button.new()
    retry.text = "PLAY AGAIN"
    retry.anchor_left = 0.5
    retry.anchor_right = 0.5
    retry.anchor_top = 0.5
    retry.anchor_bottom = 0.5
    retry.offset_left = -115
    retry.offset_right = 115
    retry.offset_top = -32
    retry.offset_bottom = 32
    retry.add_theme_font_size_override("font_size",24)
    retry.pressed.connect(_restart)
    hud.add_child(retry)

func _restart() -> void:
    get_tree().reload_current_scene()
