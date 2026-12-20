extends Node3D
## Isolated visual blockout. The production movement and flashlight are read-only.

const MOVEMENT = preload("res://scripts/levels/exploration_player.gd")

@onready var player: MOVEMENT = $Player
@onready var camera: Camera3D = $Player/Head/Camera3D
@onready var beam: SpotLight3D = $Player/Head/Flashlight
@onready var sun: DirectionalLight3D = $Fill
@onready var caption: Label = $Interface/Instructions

var wrist: Node3D
var torch_model: Node3D
var legs: Node3D
var boots: Array[Node3D] = []
var glance := 0.0
var stride := 0.0
var dim := false

func _ready() -> void:
    _build_course()
    _build_viewmodel()
    _build_lower_body()
    _update_caption()

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
        dim = not dim
        sun.light_energy = 0.14 if dim else 0.85
        _update_caption()

func _update_caption() -> void:
    caption.text = "PLAYER MODEL LAB  |  WASD / Shift / C / Space  |  F flashlight  |  Hold T watch  |  L light: %s  |  R reset" % ("dim" if dim else "bright")

func _process(delta: float) -> void:
    var inspecting := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_physical_key_pressed(KEY_T) and not player.sprinting
    _update_watch(inspecting, delta)
    # The flashlight mesh follows the live light, never drives it.
    torch_model.transform = camera.global_transform.affine_inverse() * beam.global_transform
    var speed := Vector2(player.velocity.x, player.velocity.z).length()
    if player.is_on_floor() and speed > 0.15:
        stride += delta * (5.0 + speed)
    var amplitude := minf(speed * 0.025, 0.14) if player.is_on_floor() else 0.0
    legs.scale.y = 0.72 if player.crouched else 1.0
    for i in boots.size():
        var boot := boots[i]
        boot.position.z = -0.12 + sin(stride + float(i) * PI) * amplitude
        boot.position.y = 0.07 + maxf(0.0, cos(stride + float(i) * PI)) * amplitude * 0.35

func _update_watch(inspecting: bool, delta: float) -> void:
    glance = move_toward(glance, 1.0 if inspecting else 0.0, delta * 4.5)
    var eased := smoothstep(0.0, 1.0, glance)
    wrist.position = Vector3(-0.36, -0.42, -0.35).lerp(Vector3(-0.16, -0.11, -0.43), eased)
    wrist.rotation_degrees = Vector3(-23.0, -22.0, -34.0).lerp(Vector3(-12.0, 7.0, -12.0), eased)

func _build_course() -> void:
    var concrete := Color("#4d5355")
    _solid("Floor", Vector3(0.0,-0.15,0.0), Vector3(12.0,0.3,22.0), concrete)
    _solid("BackWall", Vector3(0.0,1.4,10.5), Vector3(12.0,2.8,0.25), concrete)
    _solid("LeftWall", Vector3(-5.8,1.4,0.0), Vector3(0.25,2.8,22.0), concrete)
    _solid("RightWall", Vector3(5.8,1.4,0.0), Vector3(0.25,2.8,22.0), concrete)
    _solid("EndWall", Vector3(0.0,1.4,-10.5), Vector3(12.0,2.8,0.25), concrete)
    _solid("DoorLeft", Vector3(-0.91,1.1,1.0), Vector3(0.42,2.2,0.24), Color("#786653"))
    _solid("DoorRight", Vector3(0.91,1.1,1.0), Vector3(0.42,2.2,0.24), Color("#786653"))
    _solid("DoorHeader", Vector3(0.0,2.13,1.0), Vector3(1.45,0.22,0.24), Color("#786653"))
    _solid("Bench", Vector3(-3.1,0.46,-1.7), Vector3(1.7,0.92,0.72), Color("#635041"))
    for i in 4:
        var height := float(i + 1) * 0.16
        _solid("Stair%d" % i, Vector3(-2.9,height * 0.5,-4.0-float(i)*0.48), Vector3(1.7,height,0.48), Color("#786d5d"))
    var ramp := _solid("Ramp", Vector3(2.9,0.35,-4.8), Vector3(1.9,0.16,3.6), Color("#657268"))
    ramp.rotation_degrees.x = 13.0
    _solid("RampLanding", Vector3(2.9,0.42,-7.5), Vector3(1.9,0.84,2.0), concrete)

func _build_viewmodel() -> void:
    var cloth := Color("#4d5144")
    var glove := Color("#343937")
    wrist = Node3D.new()
    wrist.name = "LeftWrist"
    camera.add_child(wrist)
    var sleeve := CylinderMesh.new()
    sleeve.top_radius = 0.056
    sleeve.bottom_radius = 0.069
    sleeve.height = 0.27
    sleeve.radial_segments = 12
    sleeve.rings = 2
    _mesh(wrist, sleeve, cloth, Vector3(0.0,-0.145,0.007))
    _box(wrist, Vector3(0.105,0.122,0.062), glove, Vector3(0.0,0.047,0.0))
    _box(wrist, Vector3(0.126,0.037,0.075), Color("#282821"), Vector3(0.0,-0.02,0.01))

    var watch := Node3D.new()
    watch.name = "WatchSocket"
    wrist.add_child(watch)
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

    torch_model = Node3D.new()
    torch_model.name = "RightHandAndFlashlight"
    camera.add_child(torch_model)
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
    legs = Node3D.new()
    legs.name = "LowerBodyBlockout"
    player.add_child(legs)
    for i in 2:
        var side := -1.0 if i == 0 else 1.0
        _box(legs, Vector3(0.19,0.47,0.17), Color("#4d5144"), Vector3(side*0.12,0.34,0.018))
        boots.append(_box(legs, Vector3(0.18,0.14,0.31), Color("#292927"), Vector3(side*0.12,0.07,-0.12)))

func _solid(label: String, at: Vector3, dimensions: Vector3, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = label
    add_child(body)
    body.position = at
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = dimensions
    collision.shape = shape
    body.add_child(collision)
    _box(body,dimensions,color,Vector3.ZERO,true)
    return body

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
