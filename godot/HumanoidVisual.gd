extends Node3D
var limbs: Array[MeshInstance3D] = []
var time := 0.0
var moving := false
func _ready() -> void:
    _part(Vector3(0,1.05,0),Vector3(0.62,0.82,0.38),Color(0.12,0.28,0.72))
    _part(Vector3(0,1.72,0),Vector3(0.42,0.42,0.42),Color(0.72,0.49,0.32),true)
    _part(Vector3(-0.38,1.12,0),Vector3(0.19,0.72,0.2),Color(0.78,0.54,0.36),false,true)
    _part(Vector3(0.38,1.12,0),Vector3(0.19,0.72,0.2),Color(0.78,0.54,0.36),false,true)
    _part(Vector3(-0.17,0.38,0),Vector3(0.22,0.76,0.25),Color(0.12,0.13,0.2),false,true)
    _part(Vector3(0.17,0.38,0),Vector3(0.22,0.76,0.25),Color(0.12,0.13,0.2),false,true)
    _part(Vector3(0,1.99,-0.04),Vector3(0.42,0.1,0.42),Color(0.12,0.08,0.05))
func _part(pos: Vector3, size: Vector3, color: Color, is_head := false, animate := false) -> void:
    var m := MeshInstance3D.new()
    var mesh: Mesh = SphereMesh.new() if is_head else BoxMesh.new()
    if mesh is BoxMesh: mesh.size = size
    else: mesh.radius = size.x * 0.5; mesh.height = size.y
    m.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.75
    m.material_override = mat
    m.position = pos
    add_child(m)
    if animate: limbs.append(m)
func set_moving(value: bool) -> void:
    moving = value
func _process(delta: float) -> void:
    time += delta
    var swing := sin(time * 9.0) * (0.55 if moving else 0.035)
    for i in range(limbs.size()):
        limbs[i].rotation.x = swing * (1.0 if i % 2 == 0 else -1.0)
