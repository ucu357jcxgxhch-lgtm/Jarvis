extends Node3D
var target: Node3D
var health := 100.0
var speed := 2.6
var attack_timer := 0.0
var phase := randf() * 6.28
var body: MeshInstance3D
func _ready() -> void:
    add_to_group("enemies")
    body = _sphere(Vector3(0,1.0,0),Vector3(0.65,1.0,0.55),Color(0.24,0.58,0.18))
    _sphere(Vector3(0,1.85,0),Vector3(0.72,0.68,0.65),Color(0.31,0.68,0.23))
    _sphere(Vector3(-0.23,1.92,0.48),Vector3(0.11,0.12,0.1),Color(1,0.08,0.02))
    _sphere(Vector3(0.23,1.92,0.48),Vector3(0.11,0.12,0.1),Color(1,0.08,0.02))
    var label := Label3D.new()
    label.text = "GOBLIN"
    label.position.y = 2.6
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    add_child(label)
func _sphere(pos: Vector3, scale_value: Vector3, color: Color) -> MeshInstance3D:
    var m := MeshInstance3D.new()
    var s := SphereMesh.new()
    s.radius = 0.5
    s.height = 1.0
    m.mesh = s
    m.scale = scale_value
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    m.material_override = mat
    m.position = pos
    add_child(m)
    return m
func take_hit(amount: float) -> void:
    health -= amount
    body.scale = Vector3(0.8,0.8,0.8)
    if health <= 0:
        var world = get_parent()
        if world and world.has_method("on_enemy_defeated"): world.on_enemy_defeated(global_position)
        queue_free()
func _process(delta: float) -> void:
    phase += delta * 4.0
    if not is_instance_valid(target): return
    var d := target.global_position - global_position
    d.y = 0
    if d.length() > 2.1:
        global_position += d.normalized() * speed * delta
        look_at(global_position + d, Vector3.UP)
    elif d.length() < 2.4:
        attack_timer -= delta
        if attack_timer <= 0:
            attack_timer = 1.25
            var world = get_parent()
            if world and world.has_method("take_player_damage"): world.take_player_damage(8.0)
    body.position.y = 1.0 + sin(phase) * 0.045
