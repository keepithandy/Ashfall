extends Node3D
## Presentation only: movement, collision and input remain owned by the host.
@onready var body: Node3D = $Body
@onready var wrist: Node3D = $Viewmodel/LeftWrist
@onready var torch_model: Node3D = $Viewmodel/RightHandGrip
@onready var legs: Node3D = $Body/LowerBody
var boots: Array[Node3D] = []
var glance := 0.0
var stride := 0.0

func _ready() -> void:
    _build_viewmodel()
    _build_lower_body()

func update_pose(delta: float, camera: Camera3D, beam: SpotLight3D, velocity: Vector3, grounded: bool, crouched: bool, inspecting: bool) -> void:
    $Viewmodel.global_transform = camera.global_transform
    _update_watch(inspecting, delta)
    torch_model.transform = camera.global_transform.affine_inverse() * beam.global_transform
    var speed := Vector2(velocity.x, velocity.z).length()
    if grounded and speed > 0.15:
        stride += delta * (5.0 + speed)
    var amplitude := minf(speed * 0.025, 0.14) if grounded else 0.0
    legs.scale.y = 0.72 if crouched else 1.0
    for i in boots.size():
        var boot := boots[i]
        boot.position.z = -0.12 + sin(stride + float(i) * PI) * amplitude
        boot.position.y = 0.07 + maxf(0.0, cos(stride + float(i) * PI)) * amplitude * 0.35

func reset_pose() -> void:
    glance = 0.0
    stride = 0.0
    _update_watch(false, 0.0)
    legs.scale.y = 1.0
    for boot in boots:
        boot.position.z = -0.12
        boot.position.y = 0.07

func _update_watch(inspecting: bool, delta: float) -> void:
    glance = move_toward(glance, 1.0 if inspecting else 0.0, delta * 4.5)
    var eased := smoothstep(0.0, 1.0, glance)
    wrist.position = Vector3(-0.36, -0.42, -0.35).lerp(Vector3(-0.16, -0.11, -0.43), eased)
    wrist.rotation_degrees = Vector3(-23.0, -22.0, -34.0).lerp(Vector3(-12.0, 7.0, -12.0), eased)

func _build_viewmodel() -> void:
    var cloth := Color("#4d5144")
    var glove := Color("#343937")
    var sleeve := CylinderMesh.new()
    sleeve.top_radius = 0.056
    sleeve.bottom_radius = 0.069
    sleeve.height = 0.27
    sleeve.radial_segments = 12
    sleeve.rings = 2
    _mesh(wrist, sleeve, cloth, Vector3(0.0,-0.145,0.007))
    _box(wrist, Vector3(0.105,0.122,0.062), glove, Vector3(0.0,0.047,0.0))
    _box(wrist, Vector3(0.126,0.037,0.075), Color("#282821"), Vector3(0.0,-0.02,0.01))

    var watch: Node3D = $Viewmodel/LeftWrist/WatchSocket
    watch.position = Vector3(0.0,-0.019,0.046)
    _box(watch, Vector3(0.095,0.066,0.026), Color("#242522"), Vector3.ZERO)
    var display := _box(watch, Vector3(0.077,0.045,0.003), Color("#453622"), Vector3(0.0,0.0,0.014))
    var face := display.material_override as StandardMaterial3D
    face.emission_enabled = true
    face.emission = Color("#553d22")
    var digits := Label3D.new()
    digits.text = "23:47"
    digits.font_size = 80
    digits.pixel_size = 0.00023
    digits.modulate = Color("#ffd18a")
    digits.outline_size = 0
    digits.position.z = 0.017
    watch.add_child(digits)

    var torch := CylinderMesh.new()
    torch.top_radius = 0.028
    torch.bottom_radius = 0.028
    torch.height = 0.19
    torch.radial_segments = 12
    var barrel := _mesh(torch_model, torch, Color("#323734"), Vector3(0.02,-0.065,-0.13))
    barrel.rotation_degrees.x = 90.0
    _box(torch_model, Vector3(0.078,0.065,0.10), glove, Vector3(0.021,-0.096,-0.10))
    _box(torch_model, Vector3(0.106,0.096,0.22), cloth, Vector3(0.038,-0.125,0.032))

func _build_lower_body() -> void:
    for i in 2:
        var side := -1.0 if i == 0 else 1.0
        _box(legs, Vector3(0.19,0.47,0.17), Color("#4d5144"), Vector3(side*0.12,0.34,0.018))
        boots.append(_box(legs, Vector3(0.18,0.14,0.31), Color("#292927"), Vector3(side*0.12,0.07,-0.12)))

func _box(parent: Node3D, size: Vector3, color: Color, at: Vector3, shadows: bool = false) -> MeshInstance3D:
    var box := BoxMesh.new()
    box.size = size
    return _mesh(parent,box,color,at,shadows)

func _mesh(parent: Node3D, geometry: Mesh, color: Color, at: Vector3, shadows: bool = false) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.mesh = geometry
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.86
    instance.material_override = material
    if not shadows:
        instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(instance)
    instance.position = at
    return instance
