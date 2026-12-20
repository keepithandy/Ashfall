extends Node3D
## Isolated test course and presentation adapter. Production movement is read-only.

const MOVEMENT = preload("res://scripts/levels/exploration_player.gd")

@onready var player: MOVEMENT = $Player
@onready var camera: Camera3D = $Player/Head/Camera3D
@onready var beam: SpotLight3D = $Player/Head/Flashlight
@onready var sun: DirectionalLight3D = $Fill
@onready var caption: Label = $Interface/Instructions

@onready var presentation = $Player/CharacterModel

var dim := false
var lab_clock_seconds := 1427.0*60.0

func _ready() -> void:
    _build_course()
    player.arrival_reset.connect(presentation.reset_pose)
    presentation.reset_pose()
    _update_caption()

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.physical_keycode:
            KEY_G: presentation.cycle_equipment()
            KEY_H: presentation.swap_equipment_hand()
            KEY_J: presentation.detach_equipment()
        _update_caption()
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_U:
        presentation.set_unified_arms(not presentation.unified_arms)
        _update_caption()
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_B:
        presentation.set_body_visible(not presentation.body_visible)
        _update_caption()
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
        dim = not dim
        sun.light_energy = 0.14 if dim else 0.85
        _update_caption()

func _update_caption() -> void:
    caption.text = "PLAYER MODEL LAB  |  WASD / Shift / C / Space  |  F flashlight  |  Hold T watch  |  L light: %s  |  B body: %s  |  U arms: %s  |  R reset" % ["dim" if dim else "bright", "on" if presentation.body_visible else "off", "rig" if presentation.unified_arms else "legacy"]

    caption.text += "  |  G item: %s  |  H hand: %s  |  J detach" % [presentation.equipment.item(), "left" if presentation.equipment.left_primary else "right"]

func _physics_process(delta: float) -> void:
    lab_clock_seconds = fmod(lab_clock_seconds+delta*60.0,86400.0)
    presentation.set_watch_minutes(floori(lab_clock_seconds/60.0))
    var inspecting := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_physical_key_pressed(KEY_T) and not player.sprinting
    presentation.update_pose(delta, camera, beam, player.velocity, player.is_on_floor(), player.crouched, inspecting, player.sprinting)

func _build_course() -> void:
    var concrete := Color("#4d5355")
    var station := _solid("EquipmentStation",Vector3(3.8,0.45,-1.4),Vector3(1.5,0.9,0.65),Color("#635041"))
    var sign := Label3D.new()
    sign.text = "EQUIPMENT LAB\nG: Cycle  H: Swap  J: Detach"
    sign.font_size = 48
    sign.pixel_size = 0.003
    station.add_child(sign)
    sign.position = Vector3(0,0.8,0.34)
    var display_flashlight := preload("res://scenes/equipment/flashlight.tscn").instantiate() as Node3D
    station.add_child(display_flashlight)
    display_flashlight.position = Vector3(0,0.49,0)
    display_flashlight.rotation_degrees.y = 25.0
    var display_watch := preload("res://scenes/equipment/wristwatch.tscn").instantiate() as Node3D
    station.add_child(display_watch)
    display_watch.position = Vector3(0.25,0.50,0)
    display_watch.rotation_degrees.x = -90.0
    _solid("LowCeiling",Vector3(3.2,1.55,3.0),Vector3(2.0,0.18,2.0),concrete)
    _solid("CloseWall",Vector3(-3.0,1.2,3.0),Vector3(1.6,2.4,0.2),concrete)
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
