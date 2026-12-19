extends Node3D
var origin: Vector3
var goal: Vector3
var timer := 0.0
var phase := randf() * 6.28
func _ready() -> void:
    origin = global_position
    _build_person()
    _pick_goal()
func _build_person() -> void:
    _piece(Vector3(0,1.0,0),Vector3(0.42,0.7,0.32),Color(0.62,0.28,0.18))
    _piece(Vector3(0,1.65,0),Vector3(0.38,0.38,0.38),Color(0.75,0.53,0.37),true)
    _piece(Vector3(-0.15,0.35,0),Vector3(0.15,0.65,0.18),Color(0.18,0.2,0.3))
    _piece(Vector3(0.15,0.35,0),Vector3(0.15,0.65,0.18),Color(0.18,0.2,0.3))
func _piece(pos: Vector3, scale_value: Vector3, color: Color, head := false) -> void:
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
func _pick_goal() -> void:
    goal = origin + Vector3(randf_range(-5,5),0,randf_range(-5,5))
    timer = randf_range(2.5,5.0)
func _process(delta: float) -> void:
    timer -= delta
    var d := goal - global_position
    if d.length() > 0.25:
        global_position += d.normalized() * 1.15 * delta
        look_at(global_position + d,Vector3.UP)
    elif timer <= 0:
        _pick_goal()
