extends Node3D
## The field controller owns the camera, flashlight aim, input and battery.
## This grip follows its existing hand motion in Head space, including look lag.

const Torch = preload("res://scenes/equipment/flashlight.tscn")
const Glove = preload("res://assets/models/player/glove_flashlight.glb")
const Leather = preload("res://scripts/player/grip_leather.gdshader")
const SkinBuilder = preload("res://scripts/player/player_skin_builder.gd")
const ItemVisuals = preload("res://scripts/items/field_item_visuals.gd")
const FoodGrip = preload("res://scripts/player/field_food_grip.gd")
const FOOD_IDS := FoodGrip.FOOD_IDS
const ARM_LAYER := 1 << 19
const WRIST := Vector3(0.061, -0.042, 0.023)

@onready var _camera: Camera3D = $"../Camera3D"
@onready var _beam: SpotLight3D = $"../Flashlight"
@onready var _player: Node = $"../.."
@onready var _field = get_node_or_null("../../../FieldExpedition")
var held_id: String = ""
var inspecting := false
var stowed := false
var _food := FoodGrip.new()
var _model: Node3D
var _glove: Node3D
var _cuff: MeshInstance3D
var _sleeve_axis := Basis(Quaternion(Vector3.UP, Vector3(0.38, -0.50, 0.78).normalized()))
var _clearance := PhysicsShapeQueryParameters3D.new()
var _diode: StandardMaterial3D
var _restore_layer := false
var _carry := 1.0
var _raised := 0.0
var _tuck := 0.0

func _ready() -> void:
    _cuff = SkinBuilder.build_cuff()
    add_child(_cuff)
    build_sleeve(_cuff)
    # The field light originates behind the model. Keep it from illuminating
    # its own housing while retaining daylight and light from the environment.
    _restore_layer = (_beam.light_cull_mask & ARM_LAYER) != 0
    _beam.light_cull_mask &= ~ARM_LAYER
    _beam.visibility_changed.connect(_sync_diode)
    var probe := SphereShape3D.new()
    probe.radius = 0.12
    _clearance.shape = probe
    _clearance.collision_mask = 1
    set_held_item(held_id)

func _exit_tree() -> void:
    if _restore_layer and is_instance_valid(_beam):
        _beam.light_cull_mask |= ARM_LAYER

## Empty means the equipped flashlight. Pack ownership belongs to the host.
func set_held_item(id: String) -> bool:
    if not id.is_empty() and id not in FOOD_IDS:
        return false
    if id == held_id and _model != null:
        return true
    if _cuff == null:
        held_id = id
        return true
    var torch := id.is_empty()
    var scene: PackedScene = Torch if torch else load(ItemVisuals.scene_path(id)) as PackedScene
    if not scene:
        return false
    # Fit the complete replacement off-tree so no frame shows two hands or
    # an unfitted prop. The cuff and sleeve stay mounted through swaps.
    var prop := scene.instantiate() as Node3D
    var glove := make_glove(Glove if torch else FoodGrip.GLOVE)
    if torch:
        _fit_torch(prop, glove)
    else:
        _diode = null
        _food.fit(id, prop, glove)
        _cuff.position = FoodGrip.WRIST
    prepare_visual(prop)
    if _model != null:
        _model.free()
        _glove.free()
    _model = prop
    _glove = glove
    add_child(_model)
    add_child(_glove)
    held_id = id
    inspecting = false
    _raised = 0.0
    _carry = 0.0 if _beam.visible else 1.0
    _process(0.0)
    return true

func _fit_torch(torch: Node3D, glove: Node3D) -> void:
    # Strip world-only components before they enter the physics or light lists.
    torch.get_node("Emitter").free()
    torch.get_node("WorldCollision").free()
    torch.position.z = -(torch.get_node("Grip") as Marker3D).position.z
    torch.rotation.z = deg_to_rad(-34.0)
    glove.basis = Basis(Vector3.BACK, deg_to_rad(-66.0)) * Basis(Vector3.RIGHT, -PI / 2.0)
    _cuff.position = glove.basis * WRIST
    var bulb := torch.get_node("Geometry/Diode") as MeshInstance3D
    _diode = bulb.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
    _diode.emission = Color(1.0, 0.89, 0.65)
    _diode.emission_energy_multiplier = 3.5
    bulb.material_override = _diode
    _sync_diode()

func _sync_diode() -> void:
    if _diode:
        _diode.emission_enabled = _beam.visible

func toggle_inspect() -> void:
    if not stowed:
        inspecting = not inspecting

func set_stowed(value: bool) -> void:
    if stowed == value:
        return
    stowed = value
    if stowed:
        inspecting = false
        _raised = 0.0
    if is_node_ready():
        _process(0.0)

static func prepare_visual(node: Node3D) -> void:
    if node is MeshInstance3D:
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        node.layers = ARM_LAYER
    for child in node.get_children():
        if child is Node3D:
            prepare_visual(child)

static func make_glove(scene: PackedScene = Glove) -> Node3D:
    var glove := scene.instantiate() as Node3D
    glove.name = "Glove"
    var leather := ShaderMaterial.new()
    leather.shader = Leather
    for mesh in glove.find_children("*", "MeshInstance3D", true, false):
        mesh.material_override = leather
    prepare_visual(glove)
    return glove

static func build_sleeve(cuff: Node3D, left := false) -> void:
    # Reuse the authored sleeve profile and fabric in a fixed wrist-local pose.
    # The three rest points run up the cuff's +Y axis toward the elbow.
    var rig := Skeleton3D.new()
    rig.name = "Sleeve"
    cuff.add_child(rig)
    var suffix := "_l" if left else "_r"
    var bones := ["upper_arm" + suffix, "forearm" + suffix, "hand" + suffix]
    const OFFSETS := [0.56, -0.30, -0.26]
    for i in bones.size():
        rig.add_bone(bones[i])
        rig.set_bone_parent(i, i - 1)
        rig.set_bone_rest(i, Transform3D(Basis.IDENTITY, Vector3.UP * OFFSETS[i]))
    rig.reset_bone_poses()
    SkinBuilder.build_limb(rig, bones[0], bones[1], bones[2], Vector3(0.078, 0.054, 0.031), Color("#55594b"))
    prepare_visual(cuff)

func _active() -> bool:
    return not stowed and _camera.current and not _player.get("controls_locked")

func _framing() -> float:
    # Compensate for the options slider without scaling the actual meshes.
    return tan(deg_to_rad(_camera.fov * 0.5)) / tan(deg_to_rad(39.0))

func _lit_depth(framing: float) -> float:
    # The emitter is 12 cm ahead of the eye. Move the hand along the same
    # optical axis when changing the lens, inspecting or passing a jamb.
    return clampf(0.35 / framing - 0.12, 0.19, 0.31)

func _physics_process(delta: float) -> void:
    if not _active():
        return
    # Always test the extended reach. Measuring the retracted grip would cause
    # it to oscillate at a door frame. The player capsule lives on layer 2.
    _clearance.transform = Transform3D(Basis.IDENTITY, _camera.global_position)
    var space := get_world_3d().direct_space_state
    _clearance.motion = Vector3.ZERO
    # A sweep alone ignores a shape already overlapping its start point.
    if not space.intersect_shape(_clearance, 1).is_empty():
        _tuck = 1.0
        return
    var framing := _framing()
    var reach := Vector3(0.05, -0.03, -0.335) + Vector3(0.17, -0.12, 0) * (framing - 1.0)
    if held_id.is_empty() and _beam.visible:
        reach = Vector3.FORWARD * (_lit_depth(framing) + 0.075)
    _clearance.motion = _beam.to_global(reach) - _camera.global_position
    var safe := space.cast_motion(_clearance)
    var blocked := smoothstep(0.0, 0.32, 1.0 - safe[0]) if not safe.is_empty() else 0.0
    _tuck = maxf(blocked, move_toward(_tuck, 0.0, delta * 5.0))

func _process(delta: float) -> void:
    visible = _active() and _tuck < 0.999
    if not visible:
        return
    var still: bool = _field != null and _field.options.reduced_motion
    _carry = move_toward(_carry, 0.0 if _beam.visible else 1.0, 1.0 if still else delta * 4.8)
    _raised = move_toward(_raised, 1.0 if inspecting else 0.0, 1.0 if still else delta * 5.0)
    var review := smoothstep(0.0, 1.0, _raised)
    var framing := _framing()
    var pose: Transform3D
    if held_id.is_empty():
        pose = _torch_pose(framing, review)
    else:
        var at := Vector3(0.147 * framing, -0.113 * framing, -0.315).lerp(Vector3(0.07, -0.046, -0.285), review)
        var angle := Vector3(-0.10, 0.30, -0.10).lerp(Vector3(-0.12, 1.12, 0.05), review)
        pose = _camera.transform * Transform3D(Basis.from_euler(angle), at)
        if held_id == "smoked_sprats":
            pose.basis = _camera.basis * Basis(Vector3.BACK, -1.37 * review) * Basis.from_euler(angle)
    if not held_id.is_empty() or not _beam.visible:
        pose.origin += Vector3(0, -0.35, 0.12) * _tuck
        pose.basis *= Basis(Vector3.RIGHT, -0.55 * _tuck)
    transform = pose
    # The forearm continues out of frame as the wrist rolls to inspect a label.
    _cuff.basis = basis.inverse() * _camera.basis * _sleeve_axis

func _torch_pose(framing: float, review: float) -> Transform3D:
    var low := smoothstep(0.0, 1.0, _carry)
    var depth := maxf(0.105, _lit_depth(framing) - 0.055 * review - 0.14 * _tuck)
    var lit := _beam.transform * Transform3D(Basis(Vector3.BACK, 0.65 * review), Vector3.FORWARD * depth)
    if low <= 0.0:
        return lit
    # Only the unlit flashlight can turn sideways to show the switch.
    var offset := Vector3(0.026, -0.016, -0.23) + Vector3(0.17, -0.12, 0) * (framing - 1.0)
    var grip := _beam.transform * Transform3D(Basis.from_euler(Vector3(-0.18, 0.12, -0.06)), offset)
    var unlit := _camera.transform * Transform3D(Basis.from_euler(Vector3(0.18, 1.05, -0.12)), Vector3(0.07, -0.046, -0.285))
    return lit.interpolate_with(grip.interpolate_with(unlit, review), low)
