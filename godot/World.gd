extends Node3D

const SPEED := 7.0
var player: CharacterBody3D
var camera: Camera3D
var hud: CanvasLayer
var xp := 0
var level := 1
var spell_index := 0
var spells := ["FIREBALL", "ICE BLAST", "LIGHTNING", "HEAL"]
var move_vector := Vector2.ZERO
var touch_start := Vector2.ZERO
var camera_yaw := 0.0
var camera_pitch := -0.22
var spell_cooldown := 0.0
var xp_label: Label
var message_label: Label
var magic_orb: MeshInstance3D
var player_health := 100.0
var gold := 150
var house_count := 5
var player_visual: Node3D
var enemy_script = preload("res://GoblinAI.gd")
var villager_script = preload("res://VillagerAI.gd")
var humanoid_script = preload("res://HumanoidVisual.gd")

func _ready() -> void:
    _make_environment()
    _make_world()
    _make_player()
    _make_hud()
    _update_xp()

func _process(delta: float) -> void:
    spell_cooldown = maxf(0.0, spell_cooldown - delta)
    _move_player(delta)
    _follow_camera(delta)
    if magic_orb:
        magic_orb.rotate_y(delta * 1.5)
        magic_orb.position.y = 2.0 + sin(Time.get_ticks_msec() * 0.002) * 0.18

func _make_environment() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.10, 0.25, 0.42)
    sky_mat.sky_horizon_color = Color(0.72, 0.78, 0.72)
    sky_mat.ground_bottom_color = Color(0.12, 0.18, 0.14)
    sky_mat.ground_horizon_color = Color(0.48, 0.58, 0.46)
    sky.sky_material = sky_mat
    e.sky = sky
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.62, 0.70, 0.78)
    e.ambient_light_energy = 0.7
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.environment = e
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.4
    sun.shadow_enabled = true
    add_child(sun)

func _mat(color: Color, roughness := 0.9) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, name := "Mesh") -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.name = name
    var mesh := BoxMesh.new()
    mesh.size = size
    n.mesh = mesh
    n.material_override = _mat(color)
    n.position = pos
    parent.add_child(n)
    return n

func _sphere(parent: Node3D, pos: Vector3, radius: float, color: Color, scale := Vector3.ONE) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    n.mesh = mesh
    n.material_override = _mat(color)
    n.position = pos
    n.scale = scale
    parent.add_child(n)
    return n

func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    n.mesh = mesh
    n.material_override = _mat(color)
    n.position = pos
    parent.add_child(n)
    return n

func _make_world() -> void:
    var ground := StaticBody3D.new()
    ground.position.y = -0.35
    var gm := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(240, 240)
    gm.mesh = plane
    gm.material_override = _mat(Color(0.19, 0.39, 0.22))
    ground.add_child(gm)
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(240, 0.5, 240)
    cs.shape = shape
    ground.add_child(cs)
    add_child(ground)
    # Layered mountain skyline and distant wooded ridges.
    for i in range(13):
        var peak_x: float = -112.0 + float(i) * 18.5
        var peak_z: float = -82.0 - float(i % 3) * 9.0
        var peak_height: float = 22.0 + float((i * 7) % 5) * 5.0
        _make_mountain(Vector3(peak_x, 0, peak_z), 13.0 + float(i % 4) * 3.0, peak_height, Color(0.20, 0.29, 0.30))
        _make_mountain(Vector3(peak_x + 5.0, 0, peak_z + 8.0), 8.0, peak_height * 0.72, Color(0.25, 0.34, 0.32))
    # Main village road, branching lanes, river and a stone bridge.
    _box(self, Vector3(0, 0.015, 5), Vector3(42, 0.05, 13), Color(0.48, 0.39, 0.27), "Village dirt road")
    _box(self, Vector3(0, 0.02, -13), Vector3(7, 0.06, 35), Color(0.48, 0.39, 0.27), "North road")
    _box(self, Vector3(27, 0.02, -5), Vector3(34, 0.06, 6), Color(0.48, 0.39, 0.27), "East road")
    _make_river_and_bridge()
    _make_village_fence()
    _make_farm_plots()
    for i in range(5):
        _make_house(Vector3(-17 + i * 8.5, 0, -5))
    # trees, rocks and lamp posts around the world
    for i in range(58):
        var x: float = sin(float(i) * 12.7) * 47.0
        var z: float = cos(float(i) * 8.3) * 43.0
        if absf(x) < 24.0 and z > -17.0 and z < 15.0:
            continue
        if x > 45.0 and absf(z) < 8.0:
            continue
        _make_tree(Vector3(x, 0, z))
    for i in range(9):
        _make_rock(Vector3(-34 + i * 8, 0, 17 + sin(i * 2.0) * 4))
    _make_portal(Vector3(0, 0, -19))
    _make_animal(Vector3(-12, 0, 12), Color(0.91, 0.53, 0.12), "TIGER", true)
    _make_animal(Vector3(13, 0, 12), Color(0.76, 0.58, 0.28), "LION", false)
    _make_goblin_camp(Vector3(25, 0, -27))
    _make_city_gate(Vector3(-30, 0, -30))
    _spawn_goblins()
    _spawn_villagers()

func _make_mountain(pos: Vector3, radius: float, height: float, color: Color) -> void:
    var peak := MeshInstance3D.new()
    var cone := CylinderMesh.new()
    cone.top_radius = 0.0
    cone.bottom_radius = radius
    cone.height = height
    cone.radial_segments = 7
    peak.mesh = cone
    peak.material_override = _mat(color)
    peak.position = pos + Vector3(0, height * 0.5 - 1.0, 0)
    add_child(peak)
    var snow_cap := MeshInstance3D.new()
    var cap := CylinderMesh.new()
    cap.top_radius = 0.0
    cap.bottom_radius = radius * 0.30
    cap.height = height * 0.23
    cap.radial_segments = 7
    snow_cap.mesh = cap
    snow_cap.material_override = _mat(Color(0.72, 0.79, 0.78))
    snow_cap.position = pos + Vector3(0, height * 0.88, 0)
    add_child(snow_cap)

func _make_river_and_bridge() -> void:
    var water := MeshInstance3D.new()
    var water_mesh := PlaneMesh.new()
    water_mesh.size = Vector2(13, 190)
    water.mesh = water_mesh
    var water_mat := _mat(Color(0.08, 0.34, 0.48), 0.18)
    water_mat.metallic = 0.18
    water_mat.roughness = 0.16
    water.material_override = water_mat
    water.position = Vector3(55, 0.035, -8)
    add_child(water)
    for side in [-1.0, 1.0]:
        _box(self, Vector3(55 + side * 7.2, 0.12, -8), Vector3(1.1, 0.35, 190), Color(0.35, 0.39, 0.31), "River bank")
    _box(self, Vector3(55, 0.45, 4), Vector3(17, 0.55, 8), Color(0.48, 0.47, 0.42), "Stone bridge deck")
    for side in [-1.0, 1.0]:
        _box(self, Vector3(55 + side * 7.7, 1.05, 4), Vector3(0.45, 1.2, 8), Color(0.39, 0.40, 0.37), "Bridge rail")

func _make_village_fence() -> void:
    for side in [-1.0, 1.0]:
        for i in range(15):
            var z: float = -13.0 + float(i) * 2.0
            _box(self, Vector3(side * 25.0, 0.75, z), Vector3(0.18, 1.5, 0.18), Color(0.30, 0.19, 0.10), "Fence post")
        for row in range(2):
            _box(self, Vector3(side * 25.0, 0.45 + float(row) * 0.55, 1.0), Vector3(0.18, 0.14, 28), Color(0.38, 0.25, 0.13), "Fence rail")

func _make_farm_plots() -> void:
    for plot in range(3):
        var z: float = 20.0 + float(plot) * 8.0
        _box(self, Vector3(-27, 0.025, z), Vector3(13, 0.05, 5), Color(0.27, 0.20, 0.12), "Ploughed field")
        for row in range(5):
            var crop_z: float = z - 1.8 + float(row) * 0.9
            for col in range(10):
                var crop_x: float = -32.5 + float(col) * 1.2
                _cylinder(self, Vector3(crop_x, 0.32, crop_z), 0.055, 0.62, Color(0.30, 0.52, 0.19))

func _make_house(pos: Vector3) -> void:
    var h := Node3D.new()
    h.position = pos
    add_child(h)
    _box(h, Vector3(0, 1.5, 0), Vector3(5.2, 3, 4.2), Color(0.79, 0.63, 0.39), "Stone and plaster walls")
    _box(h, Vector3(0, 0.95, 2.13), Vector3(0.9, 1.9, 0.12), Color(0.19, 0.10, 0.07), "Wooden door")
    _box(h, Vector3(-1.55, 1.9, 2.16), Vector3(0.9, 0.8, 0.12), Color(0.18, 0.43, 0.52), "Window glass")
    _box(h, Vector3(-1.55, 1.9, 2.23), Vector3(1.08, 0.10, 0.10), Color(0.28, 0.17, 0.09), "Window lintel")
    _box(h, Vector3(-1.55, 1.9, 2.23), Vector3(0.10, 0.92, 0.10), Color(0.28, 0.17, 0.09), "Window frame")
    _box(h, Vector3(1.55, 1.9, 2.16), Vector3(0.9, 0.8, 0.12), Color(0.18, 0.43, 0.52), "Second window")
    _box(h, Vector3(0.37, 0.98, 2.23), Vector3(0.08, 0.08, 0.08), Color(0.86, 0.65, 0.20), "Door handle")
    var roof := MeshInstance3D.new()
    var prism := PrismMesh.new()
    prism.size = Vector3(6.1, 2.0, 5.0)
    roof.mesh = prism
    roof.material_override = _mat(Color(0.42, 0.16, 0.11))
    roof.position = Vector3(0, 3.8, 0)
    h.add_child(roof)
    _box(h, Vector3(1.7, 4.3, -1.3), Vector3(0.6, 1.2, 0.6), Color(0.35, 0.31, 0.27), "Chimney")

func _make_tree(pos: Vector3) -> void:
    var seed_value: float = absf(sin(pos.x * 13.7 + pos.z * 4.9))
    var trunk_height: float = 2.6 + seed_value * 1.5
    var crown_scale: float = 0.85 + seed_value * 0.55
    _cylinder(self, pos + Vector3(0, trunk_height * 0.5, 0), 0.24 + seed_value * 0.12, trunk_height, Color(0.25, 0.13, 0.07))
    _sphere(self, pos + Vector3(0, trunk_height + 0.55, 0), 1.45, Color(0.10, 0.31 + seed_value * 0.08, 0.14), Vector3(crown_scale, 1.18, crown_scale))
    _sphere(self, pos + Vector3(0.72, trunk_height + 0.25, 0.20), 0.92, Color(0.13, 0.37, 0.16), Vector3(crown_scale, 1.0, crown_scale))
    _sphere(self, pos + Vector3(-0.62, trunk_height + 0.38, -0.18), 0.88, Color(0.16, 0.40, 0.18), Vector3(crown_scale, 1.0, crown_scale))

func _make_rock(pos: Vector3) -> void:
    var r := _sphere(self, pos + Vector3(0, 0.55, 0), 1.0, Color(0.35, 0.38, 0.34), Vector3(1.4, 0.75, 1.0))
    r.rotate_y(pos.x)

func _make_portal(pos: Vector3) -> void:
    var ring := MeshInstance3D.new()
    var torus := TorusMesh.new()
    torus.inner_radius = 1.65
    torus.outer_radius = 1.95
    ring.mesh = torus
    var glow := _mat(Color(0.05, 0.82, 1.0), 0.25)
    glow.emission_enabled = true
    glow.emission = Color(0.02, 0.65, 1.0)
    glow.emission_energy_multiplier = 2.5
    ring.material_override = glow
    ring.position = pos + Vector3(0, 2.2, 0)
    ring.rotation.x = deg_to_rad(90)
    add_child(ring)
    _box(self, pos + Vector3(0, 0.15, 0), Vector3(5, 0.3, 1.2), Color(0.27, 0.31, 0.35))

func _make_animal(pos: Vector3, coat: Color, title: String, striped: bool) -> void:
    var animal := Node3D.new()
    animal.position = pos
    add_child(animal)
    _sphere(animal, Vector3(0, 1.15, 0), 0.8, coat, Vector3(1.55, 0.78, 0.72))
    _sphere(animal, Vector3(1.0, 1.5, 0), 0.48, coat, Vector3(1.0, 0.95, 0.9))
    for side in [-1.0, 1.0]:
        _sphere(animal, Vector3(1.2, 1.95, side * 0.28), 0.16, Color(0.9, 0.78, 0.55))
        _sphere(animal, Vector3(1.38, 1.55, side * 0.27), 0.09, Color(0.04, 0.03, 0.02))
        _cylinder(animal, Vector3(-0.55, 0.48, side * 0.42), 0.16, 0.85, coat)
    if striped:
        for i in range(4):
            var stripe := _box(animal, Vector3(-0.65 + i * 0.42, 1.28, 0.67), Vector3(0.13, 0.85, 0.06), Color(0.12, 0.08, 0.04))
            stripe.rotation.z = -0.25
    else:
        _sphere(animal, Vector3(1.15, 2.1, 0), 0.18, Color(0.58, 0.35, 0.12), Vector3(1.5, 1.0, 1.0))
    var label := Label3D.new()
    label.text = title
    label.position = Vector3(0, 3.0, 0)
    label.font_size = 48
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    animal.add_child(label)

func _make_goblin_camp(pos: Vector3) -> void:
    for i in range(3):
        var g := Node3D.new()
        g.position = pos + Vector3(i * 2.4, 0, (i % 2) * 2.0)
        add_child(g)
        _sphere(g, Vector3(0, 1.45, 0), 0.55, Color(0.24, 0.56, 0.19), Vector3(0.8, 1.0, 0.7))
        _sphere(g, Vector3(0, 2.15, 0), 0.48, Color(0.28, 0.65, 0.22))
        _sphere(g, Vector3(-0.18, 2.2, 0.4), 0.08, Color(1.0, 0.1, 0.04))
        _sphere(g, Vector3(0.18, 2.2, 0.4), 0.08, Color(1.0, 0.1, 0.04))
        _cylinder(g, Vector3(0, 0.75, 0), 0.14, 0.8, Color(0.25, 0.25, 0.22))
    _box(self, pos + Vector3(2, 0.5, -2), Vector3(7, 1, 5), Color(0.32, 0.22, 0.15), "Goblin camp")

func _make_city_gate(pos: Vector3) -> void:
    for side in [-1.0, 1.0]:
        _box(self, pos + Vector3(side * 5, 4, 0), Vector3(3, 8, 3), Color(0.47, 0.48, 0.44), "City gate tower")
    _box(self, pos + Vector3(0, 7, 0), Vector3(13, 2, 3), Color(0.38, 0.39, 0.36), "City arch")
    var sign := Label3D.new()
    sign.text = "KINGDOM CITY"
    sign.position = pos + Vector3(0, 9, 1.8)
    sign.font_size = 64
    sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(sign)

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.position = Vector3(0, 1.2, 17)
    add_child(player)
    player_visual = Node3D.new()
    player_visual.name = "AnimatedHero"
    player_visual.set_script(humanoid_script)
    player.add_child(player_visual)
    var col := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.42
    shape.height = 1.8
    col.shape = shape
    col.position.y = 0.9
    player.add_child(col)
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 72
    add_child(camera)
    camera.position = Vector3(0, 5, 25)
    camera.look_at(player.global_position, Vector3.UP)

func _move_player(delta: float) -> void:
    var v := Vector2.ZERO
    v.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
    v.y = Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
    v += move_vector
    v = v.limit_length(1.0)
    var forward := Vector3(sin(camera_yaw), 0, cos(camera_yaw))
    var right := Vector3(forward.z, 0, -forward.x)
    var direction := right * v.x + forward * v.y
    player.velocity.x = direction.x * SPEED
    player.velocity.z = direction.z * SPEED
    if not player.is_on_floor():
        player.velocity.y -= 20.0 * delta
    else:
        player.velocity.y = -0.1
    if direction.length() > 0.1:
        player.rotation.y = lerp_angle(player.rotation.y, atan2(direction.x, direction.z), delta * 9.0)
    player.move_and_slide()
    if player_visual: player_visual.set_moving(direction.length() > 0.1)

func _follow_camera(delta: float) -> void:
    var target := player.global_position + Vector3(0, 4.2, 8.5).rotated(Vector3.UP, camera_yaw)
    camera.global_position = camera.global_position.lerp(target, delta * 5.0)
    camera.look_at(player.global_position + Vector3(0, 1.1, 0), Vector3.UP)

func _make_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var panel := ColorRect.new()
    panel.color = Color(0.025, 0.06, 0.07, 0.82)
    panel.position = Vector2(0, 0)
    panel.size = Vector2(1280, 64)
    panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    hud.add_child(panel)
    var title := Label.new()
    title.text = "JAMNAI  •  MAGIC WORLD 3D"
    title.position = Vector2(24, 12)
    title.add_theme_font_size_override("font_size", 28)
    panel.add_child(title)
    xp_label = Label.new()
    xp_label.position = Vector2(930, 12)
    xp_label.add_theme_font_size_override("font_size", 26)
    panel.add_child(xp_label)
    message_label = Label.new()
    message_label.text = "Explore the village • Find the portal • Beware the goblins"
    message_label.position = Vector2(390, 76)
    message_label.add_theme_font_size_override("font_size", 22)
    hud.add_child(message_label)
    _make_button("↑", Vector2(92, 500), Vector2(76, 64), func(): move_vector = Vector2(0, -1))
    _make_button("↓", Vector2(92, 630), Vector2(76, 64), func(): move_vector = Vector2(0, 1))
    _make_button("←", Vector2(12, 565), Vector2(76, 64), func(): move_vector = Vector2(-1, 0))
    _make_button("→", Vector2(172, 565), Vector2(76, 64), func(): move_vector = Vector2(1, 0))
    _make_button("STOP", Vector2(92, 565), Vector2(76, 64), func(): move_vector = Vector2.ZERO)
    _make_button("CAST MAGIC", Vector2(1040, 555), Vector2(210, 76), _cast_spell)
    _make_button("SWORD", Vector2(900, 465), Vector2(150, 64), _sword_attack)
    _make_button("BUILD HOUSE", Vector2(15, 80), Vector2(180, 56), _build_house)
    _make_button("JUMP", Vector2(1080, 465), Vector2(140, 64), _jump)
    _make_button("LOOK LEFT", Vector2(920, 645), Vector2(145, 58), func(): camera_yaw -= 0.18)
    _make_button("LOOK RIGHT", Vector2(1080, 645), Vector2(165, 58), func(): camera_yaw += 0.18)

func _make_button(text_value: String, pos: Vector2, size_value: Vector2, action: Callable) -> void:
    var b := Button.new()
    b.text = text_value
    b.position = pos
    b.size = size_value
    b.add_theme_font_size_override("font_size", 20)
    b.add_theme_color_override("font_color", Color.WHITE)
    b.add_theme_stylebox_override("normal", _button_style(Color(0.06, 0.22, 0.27, 0.88)))
    b.add_theme_stylebox_override("hover", _button_style(Color(0.08, 0.42, 0.48, 0.95)))
    b.pressed.connect(action)
    hud.add_child(b)

func _button_style(color: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.corner_radius_top_left = 14
    s.corner_radius_top_right = 14
    s.corner_radius_bottom_left = 14
    s.corner_radius_bottom_right = 14
    s.border_width_left = 2
    s.border_width_right = 2
    s.border_width_top = 2
    s.border_width_bottom = 2
    s.border_color = Color(0.2, 0.8, 0.9, 0.9)
    return s

func _cast_spell() -> void:
    if spell_cooldown > 0.0:
        return
    spell_cooldown = 0.6
    var colors := [Color(1.0, 0.24, 0.04), Color(0.2, 0.75, 1.0), Color(0.9, 0.85, 0.1), Color(0.2, 1.0, 0.55)]
    var orb := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    orb.mesh = mesh
    var mat := _mat(colors[spell_index], 0.2)
    mat.emission_enabled = true
    mat.emission = colors[spell_index]
    mat.emission_energy_multiplier = 2.8
    orb.material_override = mat
    orb.position = player.global_position + Vector3(0, 1.8, -2.0).rotated(Vector3.UP, player.rotation.y)
    add_child(orb)
    var tween := create_tween()
    var forward := -player.global_transform.basis.z
    var hit_target: Node3D = null
    var best_distance := 18.0
    for enemy in get_tree().get_nodes_in_group("enemies"):
        if not is_instance_valid(enemy):
            continue
        var offset: Vector3 = enemy.global_position - player.global_position
        var distance := offset.length()
        if distance < best_distance and distance > 0.1 and forward.dot(offset.normalized()) > 0.45:
            best_distance = distance
            hit_target = enemy
    if hit_target and hit_target.has_method("take_hit"):
        hit_target.take_hit(45.0)
        message_label.text = spells[spell_index] + " HIT!  ENEMY DAMAGED"
    tween.tween_property(orb, "position", orb.position + forward * 12.0, 0.55)
    tween.tween_callback(orb.queue_free)
    xp += 25
    if xp >= 100:
        xp -= 100
        level += 1
    message_label.text = spells[spell_index] + " CAST!  +25 XP"
    spell_index = (spell_index + 1) % spells.size()
    _update_xp()

func _jump() -> void:
    if player.is_on_floor():
        player.velocity.y = 8.0

func _update_xp() -> void:
    xp_label.text = "LEVEL %d   •   XP %d/100   •   HP %d   •   GOLD %d" % [level, xp, int(player_health), gold]

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            touch_start = event.position
        else:
            move_vector = Vector2.ZERO
    elif event is InputEventScreenDrag:
        if event.position.x < 330 and event.position.y > 430:
            move_vector = (event.position - Vector2(130, 595)).normalized()
        elif event.position.x > 850:
            camera_yaw -= event.relative.x * 0.004
            camera_pitch = clampf(camera_pitch - event.relative.y * 0.002, -0.6, 0.1)

func _spawn_goblins() -> void:
    for i in range(5):
        var enemy = Node3D.new()
        enemy.set_script(enemy_script)
        enemy.position = Vector3(22.0 + i * 2.5, 0, -24.0 - (i % 2) * 3.0)
        enemy.target = player
        add_child(enemy)

func _spawn_villagers() -> void:
    for i in range(6):
        var person = Node3D.new()
        person.set_script(villager_script)
        person.position = Vector3(-13.0 + (i % 3) * 12.0, 0, -1.0 + (i / 3) * 5.0)
        add_child(person)

func take_player_damage(amount: float) -> void:
    player_health = maxf(0.0, player_health - amount)
    message_label.text = "UNDER ATTACK!  HP %d" % int(player_health)
    _update_xp()
    if player_health <= 0:
        player_health = 100.0
        player.global_position = Vector3(0, 1.2, 17)
        message_label.text = "You were rescued at the village shrine."

func on_enemy_defeated(where: Vector3) -> void:
    xp += 35
    gold += 20
    if xp >= 100:
        xp -= 100
        level += 1
        message_label.text = "LEVEL UP! New magic unlocked."
    else:
        message_label.text = "Goblin defeated! +35 XP  +20 GOLD"
    _update_xp()

func _nearest_enemy(max_distance: float) -> Node3D:
    var nearest: Node3D = null
    var best := max_distance
    for e in get_tree().get_nodes_in_group("enemies"):
        if not is_instance_valid(e): continue
        var d := player.global_position.distance_to(e.global_position)
        if d < best:
            best = d
            nearest = e
    return nearest

func _sword_attack() -> void:
    var enemy := _nearest_enemy(4.2)
    if enemy:
        enemy.take_hit(55.0)
        message_label.text = "MAGIC SWORD STRIKE!"
    else:
        message_label.text = "No enemy in sword range."

func _build_house() -> void:
    if gold < 100:
        message_label.text = "Need 100 gold to build a house."
        return
    gold -= 100
    var pos := Vector3(-20 + (house_count % 4) * 7.0, 0, 13 + (house_count / 4) * 7.0)
    _make_house(pos)
    house_count += 1
    message_label.text = "New house built! Village is growing."
    _update_xp()
