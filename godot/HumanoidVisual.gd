extends Node3D

var limbs: Array[MeshInstance3D] = []
var time := 0.0
var moving := false

func _ready() -> void:
    # A readable adventurer silhouette with tunic, leather armor and face details.
    _part(Vector3(0, 1.05, 0), Vector3(0.62, 0.82, 0.38), Color(0.10, 0.24, 0.58))
    _part(Vector3(0, 1.72, 0), Vector3(0.42, 0.42, 0.42), Color(0.72, 0.49, 0.32), true)
    _part(Vector3(0, 1.98, -0.04), Vector3(0.46, 0.16, 0.44), Color(0.12, 0.07, 0.035))
    _part(Vector3(0, 1.69, 0.205), Vector3(0.23, 0.13, 0.08), Color(0.78, 0.58, 0.42))
    _part(Vector3(-0.105, 1.79, 0.19), Vector3(0.055, 0.07, 0.045), Color(0.035, 0.025, 0.02))
    _part(Vector3(0.105, 1.79, 0.19), Vector3(0.055, 0.07, 0.045), Color(0.035, 0.025, 0.02))
    _part(Vector3(0, 1.27, 0.205), Vector3(0.64, 0.16, 0.12), Color(0.42, 0.23, 0.09))
    _part(Vector3(0, 1.27, 0.275), Vector3(0.15, 0.16, 0.055), Color(0.86, 0.67, 0.22))
    _part(Vector3(-0.38, 1.12, 0), Vector3(0.19, 0.72, 0.2), Color(0.72, 0.49, 0.34), false, true)
    _part(Vector3(0.38, 1.12, 0), Vector3(0.19, 0.72, 0.2), Color(0.72, 0.49, 0.34), false, true)
    _part(Vector3(-0.17, 0.38, 0), Vector3(0.22, 0.76, 0.25), Color(0.12, 0.13, 0.17), false, true)
    _part(Vector3(0.17, 0.38, 0), Vector3(0.22, 0.76, 0.25), Color(0.12, 0.13, 0.17), false, true)
    _part(Vector3(-0.17, 0.08, 0.10), Vector3(0.27, 0.16, 0.38), Color(0.08, 0.055, 0.035))
    _part(Vector3(0.17, 0.08, 0.10), Vector3(0.27, 0.16, 0.38), Color(0.08, 0.055, 0.035))
    _part(Vector3(-0.39, 1.48, 0), Vector3(0.27, 0.25, 0.27), Color(0.55, 0.43, 0.22), true)
    _part(Vector3(0.39, 1.48, 0), Vector3(0.27, 0.25, 0.27), Color(0.55, 0.43, 0.22), true)

func _part(pos: Vector3, size: Vector3, color: Color, is_head := false, animate := false) -> void:
    var mesh_instance := MeshInstance3D.new()
    var mesh: Mesh = SphereMesh.new() if is_head else BoxMesh.new()
    if mesh is BoxMesh:
        mesh.size = size
    else:
        mesh.radius = size.x * 0.5
        mesh.height = size.y
    mesh_instance.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.72
    mesh_instance.material_override = material
    mesh_instance.position = pos
    add_child(mesh_instance)
    if animate:
        limbs.append(mesh_instance)

func set_moving(value: bool) -> void:
    moving = value

func _process(delta: float) -> void:
    time += delta
    var swing: float = sin(time * 9.0) * (0.55 if moving else 0.035)
    for i in range(limbs.size()):
        limbs[i].rotation.x = swing * (1.0 if i % 2 == 0 else -1.0)
