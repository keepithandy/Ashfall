extends Node3D
## Isolated test course and presentation adapter. Production movement is read-only.

const MOVEMENT = preload("res://scripts/levels/exploration_player.gd")
const HELD_FOOD = preload("res://scripts/prototypes/grid_inventory_food_hold.gd")
const EAT_CLIP = preload("res://scripts/prototypes/grid_inventory_consume_preview.gd")
const BEANS_SCENE := "res://scenes/food/canned_beans.tscn"

@onready var player: MOVEMENT = $Player
@onready var camera: Camera3D = $Player/Head/Camera3D
@onready var beam: SpotLight3D = $Player/Head/Flashlight
@onready var sun: DirectionalLight3D = $Fill
@onready var caption: Label = $Interface/Instructions

@onready var presentation = $Player/CharacterModel

var dim := false
var lighting_mode := 0
var inspection_camera: Camera3D
var inspection_screen: MeshInstance3D
var inspection_viewport: SubViewport
var diagnostics := false
var diagnostic_elapsed := 0.0
var lab_clock_seconds := 1427.0*60.0
var eat_prop: HELD_FOOD
var eat_clip: EAT_CLIP

func _ready() -> void:
    _build_course()
    _build_workshop()
    camera.cull_mask = camera.cull_mask & ~4
    presentation.equipment_changed.connect(_update_caption)
    player.arrival_reset.connect(presentation.reset_pose)
    player.arrival_reset.connect(_stop_eat_preview)
    presentation.reset_pose()
    _update_caption()

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.physical_keycode == KEY_Y:
            if _eating():
                _stop_eat_preview()
            else:
                _start_eat_preview()
            get_viewport().set_input_as_handled()
            return
        if _eating() and event.physical_keycode in [KEY_B,KEY_U,KEY_G,KEY_H,KEY_J,KEY_ESCAPE]:
            _stop_eat_preview()
        match event.physical_keycode:
            KEY_G: presentation.cycle_equipment()
            KEY_H: presentation.swap_equipment_hand()
            KEY_J: presentation.detach_equipment()
            KEY_M:
                inspection_screen.visible = not inspection_screen.visible
                inspection_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if inspection_screen.visible else SubViewport.UPDATE_DISABLED
            KEY_K: diagnostics = not diagnostics
        _update_caption()
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_U:
        presentation.set_unified_arms(not presentation.unified_arms)
        _update_caption()
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_B:
        presentation.set_body_visible(not presentation.body_visible)
        _update_caption()
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
        lighting_mode = (lighting_mode + 1) % 3
        dim = lighting_mode != 0
        sun.light_energy = [0.85, 0.14, 0.0][lighting_mode]
        $WorldEnvironment.environment.ambient_light_energy = [0.38,0.12,0.025][lighting_mode]
        _update_caption()

func _update_caption() -> void:
    var held: String = presentation.equipment.item().replace("_"," ").capitalize()
    var hand := "left" if presentation.equipment.left_primary else "right"
    caption.text = "%s  /  %s hand     G  Switch item     H  Swap hand     Hold V  Inspect     F  Beam     J  Detach" % [held, hand]
    caption.text += "\nWASD  Move    Shift  Sprint    C  Crouch    Space  Jump    T  Watch    R  Reset"
    caption.text += "\nL  %s light    B  Body %s    U  %s arms    M  Monitor    K  Diagnostics" % [
        ["Bright","Dim","Dark"][lighting_mode], "on" if presentation.body_visible else "off",
        "Rig" if presentation.unified_arms else "View"]
    caption.text += "\nY  Stop eating preview" if _eating() else "\nY  Preview eating (body + rig on)"

func _physics_process(delta: float) -> void:
    lab_clock_seconds = fmod(lab_clock_seconds+delta*60.0,86400.0)
    presentation.set_watch_minutes(floori(lab_clock_seconds/60.0))
    var inspecting := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_physical_key_pressed(KEY_T) and not player.sprinting
    presentation.inspect_item = Input.is_physical_key_pressed(KEY_V)
    var eating := _eating()
    presentation.update_pose(delta, camera, beam, player.velocity, player.is_on_floor(), player.crouched, inspecting and not eating, player.sprinting)
    if eating:
        if player.sprinting or not player.is_on_floor():
            _stop_eat_preview()
        else:
            _tick_eat_preview(delta)
    if diagnostics:
        diagnostic_elapsed += delta
        if diagnostic_elapsed >= 0.25:
            diagnostic_elapsed = 0.0
            _update_caption()
            caption.text += "\n"+presentation.diagnostic_summary()

func _eating() -> bool:
    return is_instance_valid(eat_clip) and eat_clip.active()

func _start_eat_preview() -> void:
    if not presentation.body_visible or not presentation.unified_arms:
        caption.text += "\nTurn Body and Rig arms on before previewing."
        return
    if not player.is_on_floor() or player.sprinting:
        return
    if not is_instance_valid(eat_clip):
        eat_prop = HELD_FOOD.new()
        eat_prop.name = "EatingProp"
        eat_prop.camera = camera
        camera.add_child(eat_prop)
        eat_clip = EAT_CLIP.new()
        eat_clip.name = "EatingMotion"
        eat_clip.held = eat_prop
        eat_clip.arm_rig = presentation.rig
        camera.add_child(eat_clip)
    eat_prop.show_item("canned_beans",BEANS_SCENE)
    eat_prop.cuff.get_child(0).hide()
    if eat_clip.start():
        _update_caption()

func _tick_eat_preview(delta: float) -> void:
    # Use the actual locomotion phase/stance already calculated by the lab player.
    eat_prop.transform = eat_prop.equipment.target(Basis.IDENTITY,presentation.locomotion,0.0)
    eat_clip.advance(delta)
    if not eat_clip.active():
        _stop_eat_preview()
        return
    presentation.equipment_prop.hide()
    presentation.get_node("Viewmodel").hide()
    for part in presentation.arm_parts:
        # Retain the continuous skinned sleeves; hide the stock hand proxies.
        part.visible = part is MeshInstance3D

func _stop_eat_preview() -> void:
    if not is_instance_valid(eat_clip) or eat_prop.item_id.is_empty():
        return
    eat_clip.cancel()
    eat_prop.show_item("","")
    presentation.get_node("Viewmodel").show()
    presentation._apply_arm_visibility()
    presentation._update_equipment_prop()
    presentation._sync_flashlight(beam)
    _update_caption()

func _build_course() -> void:
    var concrete := Color("#4d5355")
    var station := _solid("EquipmentStation",Vector3(3.8,0.45,-1.4),Vector3(1.5,0.9,0.65),Color("#635041"))
    var sign := Label3D.new()
    sign.text = "EQUIPMENT LAB\nG: Light / Beans  H: Swap hand"
    sign.font_size = 48
    sign.pixel_size = 0.003
    station.add_child(sign)
    sign.position = Vector3(0,0.8,0.34)
    var display_flashlight := preload("res://scenes/equipment/flashlight.tscn").instantiate() as Node3D
    station.add_child(display_flashlight)
    display_flashlight.position = Vector3(0,0.49,0)
    display_flashlight.rotation_degrees.y = 25.0
    var tin := preload("res://scenes/food/canned_beans.tscn").instantiate() as Node3D
    station.add_child(tin)
    tin.position = Vector3(0.25,0.507,0)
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

func _build_workshop() -> void:
    var yellow := Color("#b9a36a")
    var steel := Color("#343d40")
    _station_label("01 / EQUIPMENT",Vector3(3.8,2.1,-1.8))
    _station_label("02 / STAIRS",Vector3(-2.9,2.2,-6.2))
    _station_label("03 / RAMP",Vector3(2.9,2.2,-8.7))
    _station_label("04 / CROUCH CLEARANCE",Vector3(3.2,1.95,3.0))
    _station_label("05 / BODY INSPECTION",Vector3(0,2.4,-10.2))
    _station_label("06 / WATCH AND BEAM",Vector3(-3.1,2.0,-1.9))
    for i in 9:
        _box(self,Vector3(0.9,0.008,0.035),yellow,Vector3(0,0.008,8.0-float(i)*2.0))
    for i in 3:
        _solid("DisplayShelf%d"%i,Vector3(5.35,0.45+float(i)*0.48,-1.5),Vector3(0.65,0.06,1.5),steel)
    _solid("ShelfBack",Vector3(5.65,0.95,-1.5),Vector3(0.08,1.9,1.5),steel)
    for i in 3:
        _solid("StepObstacle%d"%i,Vector3(-4.2+float(i)*0.75,0.08+float(i)*0.04,7.0),Vector3(0.55,0.16+float(i)*0.08,0.55),steel)
    _box(self,Vector3(2.4,0.01,2.0),Color("#656b59"),Vector3(0,0.012,-8.0))
    for i in 5:
        _box(self,Vector3(0.8,0.035,0.012),yellow,Vector3(-3.1,0.4+float(i)*0.35,-2.12))
    # Live third-person inspection monitor, not a planar optical reflection.
    var viewport := SubViewport.new()
    viewport.name = "InspectionViewport"
    inspection_viewport = viewport
    viewport.size = Vector2i(512,768)
    viewport.own_world_3d = false
    viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
    add_child(viewport)
    inspection_camera = Camera3D.new()
    viewport.add_child(inspection_camera)
    inspection_camera.position = Vector3(0,1.3,-9.8)
    inspection_camera.rotation_degrees.y = 180.0
    inspection_camera.fov = 65.0
    inspection_camera.cull_mask = 1 | 4
    inspection_camera.current = true
    var panel := QuadMesh.new()
    panel.size = Vector2(1.3,1.95)
    inspection_screen = MeshInstance3D.new()
    inspection_screen.name = "BodyInspectionMonitor"
    inspection_screen.mesh = panel
    inspection_screen.layers = 8
    camera.cull_mask = camera.cull_mask | 8
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.albedo_texture = viewport.get_texture()
    inspection_screen.material_override = material
    add_child(inspection_screen)
    inspection_screen.position = Vector3(0,1.3,-10.3)
    inspection_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Camera faces away from the panel to avoid recursive rendering.

func _station_label(value: String, at: Vector3) -> void:
    var label := Label3D.new()
    label.text = value
    label.font_size = 48
    label.pixel_size = 0.003
    label.modulate = Color("#e4d8b6")
    add_child(label)
    label.position = at
