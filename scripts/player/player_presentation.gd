extends Node3D
## Presentation only: movement, collision and input remain owned by the host.
@onready var body: Node3D = $Body
@onready var wrist: Node3D = $Viewmodel/LeftWrist
@onready var torch_model: Node3D = $Viewmodel/RightHandGrip
@onready var legs: Node3D = $Body/LowerBody
const RIG = preload("res://scripts/player/player_rig.gd")
const SKIN_BUILDER = preload("res://scripts/player/player_skin_builder.gd")
@onready var rig: RIG = $Body/Skeleton3D
var glance := 0.0
var stride := 0.0
var body_visible := true
var equipment_clearance := 1.0
var clearance_shape := SphereShape3D.new()

func _ready() -> void:
    clearance_shape.radius = 0.09
    rig.build()
    _build_viewmodel()
    _build_lower_body()
    rig.attachment("hand_l", "LeftHandSocket")
    rig.attachment("hand_r", "RightHandSocket")
    rig.attachment("forearm_l", "LeftWristSocket")
    _update_watch(false, 0.0)

func update_pose(delta: float, camera: Camera3D, beam: SpotLight3D, velocity: Vector3, grounded: bool, crouched: bool, inspecting: bool) -> void:
    $Viewmodel.global_transform = camera.global_transform
    _update_watch(inspecting, delta)
    torch_model.transform = camera.global_transform.affine_inverse() * beam.global_transform
    _update_camera_clearance(delta, camera)
    var speed := Vector2(velocity.x, velocity.z).length()
    if grounded and speed > 0.15:
        stride += delta * (5.0 + speed)
    var amplitude := minf(speed * 0.025, 0.14) if grounded else 0.0
    _pose_body(amplitude, crouched)
    rig.pose_upper_body(stride, amplitude, crouched, inspecting)
    var grip_blend := 1.0-exp(-delta*12.0)
    rig.apply_grip(true, "watch" if inspecting else "relaxed", grip_blend)
    rig.apply_grip(false, "flashlight", grip_blend)
    if inspecting:
        var shoulder := rig.to_global(rig.get_bone_global_pose(rig.find_bone("upper_arm_l")).origin)
        rig.solve_hand(true, wrist.global_position, shoulder - global_transform.basis.x * 0.3 - global_transform.basis.y * 0.2)

func _pose_body(amplitude: float, crouched: bool) -> void:
    rig.pose_lower_body(stride, amplitude, crouched)

func reset_pose() -> void:
    glance = 0.0
    stride = 0.0
    equipment_clearance = 1.0
    _update_watch(false, 0.0)
    _pose_body(0.0, false)
    rig.pose_upper_body(0.0, 0.0, false, false)
    rig.apply_grip(true, "relaxed")
    rig.apply_grip(false, "flashlight")

func _update_watch(inspecting: bool, delta: float) -> void:
    glance = move_toward(glance, 1.0 if inspecting else 0.0, delta * 4.5)
    var eased := smoothstep(0.0, 1.0, glance)
    wrist.position = Vector3(-0.36, -0.42, -0.35).lerp(Vector3(-0.16, -0.11, -0.43), eased)
    wrist.rotation_degrees = Vector3(-23.0, -22.0, -34.0).lerp(Vector3(-12.0, 7.0, -12.0), eased)

func _build_viewmodel() -> void:
    var cloth := Color("#4d5144")
    var glove := Color("#343937")
    _segment(wrist, Vector3(0,-0.29,0.015), Vector3(0,-0.035,0), 0.066, 0.046, cloth)
    _gloved_hand(wrist, Vector3(0,0.015,0), glove, false)
    _ellipsoid(wrist, Vector3(0.11,0.038,0.09), Color("#282821"), Vector3(0,-0.02,0))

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
    _gloved_hand(torch_model, Vector3(0.021,-0.096,-0.10), glove, true)
    _segment(torch_model, Vector3(0.06,-0.16,0.18), Vector3(0.021,-0.096,-0.06), 0.065, 0.045, cloth)

func _build_lower_body() -> void:
    var cloth := Color("#4d5144")
    var jacket := Color("#55594b")
    var boot_color := Color("#292927")
    var pelvis := rig.attachment("pelvis","PelvisGeometry")
    _ellipsoid(pelvis, Vector3(0.34,0.24,0.23), cloth, Vector3(0,0.03,0))
    _ellipsoid(pelvis, Vector3(0.35,0.055,0.245), boot_color, Vector3(0,0.11,0))
    var spine := rig.attachment("spine","SpineGeometry")
    _ellipsoid(spine, Vector3(0.38,0.43,0.24), jacket, Vector3(0,0.13,0))
    var chest := rig.attachment("chest","ChestGeometry")
    _ellipsoid(chest, Vector3(0.43,0.22,0.23), jacket, Vector3(0,0.03,0.01))
    var head_proxy := rig.attachment("head","HeadGeometry")
    _ellipsoid(head_proxy, Vector3(0.16,0.23,0.19), Color("#a88b73"), Vector3.ZERO)
    head_proxy.visible = false
    var neck := rig.attachment("neck","NeckGeometry")
    _segment(neck, Vector3.ZERO, Vector3(0,0.13,0), 0.062,0.052,jacket)
    neck.visible = false
    for i in 2:
        var side := -1.0 if i == 0 else 1.0
        var suffix := "_l" if i == 0 else "_r"
        var arm := SKIN_BUILDER.build_limb(rig,"upper_arm"+suffix,"forearm"+suffix,"hand"+suffix,Vector3(0.085,0.057,0.043),jacket)
        arm.visible = false
        var hand := rig.attachment("hand"+suffix,"HandGeometry"+suffix)
        _ellipsoid(hand, Vector3(0.083,0.095,0.045), boot_color, Vector3(0,-0.015,0))
        hand.visible = false
        for digit in ["thumb","index","middle","ring","little"]:
            for joint in 3:
                var label := "%s_%d%s" % [digit,joint+1,suffix]
                var finger := rig.attachment(label,"Geometry_"+label)
                _segment(finger,Vector3.ZERO,Vector3(0,-0.022,0),0.009,0.007,boot_color)
                finger.visible = false
        SKIN_BUILDER.build_limb(rig,"thigh"+suffix,"shin"+suffix,"foot"+suffix,Vector3(0.105,0.075,0.055),cloth)
        var boot := rig.attachment("foot"+suffix,"Boot"+suffix)
        _ellipsoid(boot, Vector3(0.15,0.18,0.18), boot_color, Vector3(0,0.015,0))
        _ellipsoid(boot, Vector3(0.155,0.115,0.285), boot_color, Vector3(0,-0.045,-0.055))
        _box(boot, Vector3(0.145,0.025,0.25), Color("#1d201e"), Vector3(0,-0.105,-0.055))

func _gloved_hand(parent: Node3D, at: Vector3, color: Color, curled: bool) -> void:
    _ellipsoid(parent, Vector3(0.083,0.095,0.045), color, at)
    for i in 4:
        var x := (float(i)-1.5)*0.019
        var length := 0.061 - absf(float(i)-1.4)*0.008
        var base := at + Vector3(x,0.034,0)
        var tip := base + Vector3(0,length*(0.55 if curled else 1.0),-0.032 if curled else 0.0)
        _segment(parent, base, tip, 0.010,0.008,color)
    _segment(parent, at+Vector3(-0.032,-0.01,0), at+Vector3(-0.052,0.027,-0.012),0.015,0.011,color)

func _ellipsoid(parent: Node3D, dimensions: Vector3, color: Color, at: Vector3) -> MeshInstance3D:
    var shape := SphereMesh.new()
    shape.radius = 0.5
    shape.height = 1.0
    shape.radial_segments = 16
    shape.rings = 8
    var instance := _mesh(parent, shape, color, at)
    instance.scale = dimensions
    return instance

func _segment(parent: Node3D, start: Vector3, finish: Vector3, start_radius: float, end_radius: float, color: Color) -> MeshInstance3D:
    var direction := finish-start
    var shape := CylinderMesh.new()
    shape.height = direction.length()
    shape.bottom_radius = start_radius
    shape.top_radius = end_radius
    shape.radial_segments = 16
    shape.rings = 2
    var instance := _mesh(parent, shape, color, (start+finish)*0.5)
    instance.quaternion = Quaternion(Vector3.UP, direction.normalized())
    return instance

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

## Keep the head and duplicate body arms hidden; allow the lab to compare
## body visibility without changing the camera or movement collision.
func set_body_visible(enabled: bool) -> void:
    body_visible = enabled
    body.visible = enabled

func _update_camera_clearance(delta: float, camera: Camera3D) -> void:
    # Move equipment downward near solid scenery, not through the near plane.
    # Layer 1 is the lab's static environment; player collision is layer 2.
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = clearance_shape
    query.transform = Transform3D(Basis.IDENTITY,camera.global_position)
    query.motion = -camera.global_transform.basis.z * 0.65
    query.collision_mask = 1
    query.collide_with_areas = false
    var fractions := camera.get_world_3d().direct_space_state.cast_motion(query)
    var safe := fractions[0] if fractions.size() >= 2 else 1.0
    var target := clampf(safe,0.0,1.0)
    equipment_clearance = minf(target,lerpf(equipment_clearance,target,1.0-exp(-delta*10.0)))
    var lowered := 1.0-equipment_clearance
    wrist.position.y -= lowered*0.38
    torch_model.position.y -= lowered*0.38
    wrist.rotation.x -= lowered*0.45
    torch_model.rotation.x -= lowered*0.45
    # At very short clearance, hide equipment rather than intersect scenery.
    wrist.visible = equipment_clearance > 0.20
    torch_model.visible = equipment_clearance > 0.20
