extends Node3D
## Presentation only. Movement, collision and input remain owned by the host.
signal equipment_changed
@onready var body: Node3D = $Body
@onready var wrist: Node3D = $Viewmodel/LeftWrist
@onready var torch_model: Node3D = $Viewmodel/RightHandGrip
@onready var legs: Node3D = $Body/LowerBody
const LOCOMOTION = preload("res://scripts/player/player_locomotion.gd")
var locomotion := LOCOMOTION.new()
const RIG = preload("res://scripts/player/player_rig.gd")
const SKIN_BUILDER = preload("res://scripts/player/player_skin_builder.gd")
@onready var rig: RIG = $Body/Skeleton3D
var glance := 0.0
var stride := 0.0
var body_visible := true
var equipment_clearance := 1.0
var clearance_shape := SphereShape3D.new()
var unified_arms := true
var arm_parts: Array[Node3D] = []
var inspect_blend := 0.0
var inspect_item := false
var cuff: Node3D
var view_sleeve: MeshInstance3D
var left_clearance := 1.0
var right_clearance := 1.0
const EQUIPMENT = preload("res://scripts/player/player_equipment.gd")
var equipment := EQUIPMENT.new()
var equipment_prop: Node3D

var held_flashlight: Node3D

const WATCH = preload("res://scenes/equipment/wristwatch.tscn")
var watch_asset: Node3D
var watch_mount: Node3D
var watch_minutes := 1427
var last_watch_minutes := -1
var last_backlight := false

func _ready() -> void:
    clearance_shape.radius = 0.13
    rig.build()
    _build_viewmodel()
    _build_lower_body()
    set_unified_arms(true)
    watch_mount = rig.attachment("hand_l", "LeftWristSocket")
    _update_watch(false, 0.0)
    equipment_prop = Node3D.new()
    equipment_prop.name = "EquipmentProp"
    $Viewmodel.add_child(equipment_prop)
    _rebuild_equipment()

func update_pose(delta: float, camera: Camera3D, beam: SpotLight3D, velocity: Vector3, grounded: bool, crouched: bool, inspecting: bool, sprinting: bool = false) -> void:
    $Viewmodel.global_transform = camera.global_transform
    if equipment.update(delta):
        _rebuild_equipment()
        equipment_changed.emit()
    var watch_allowed := inspecting and not sprinting and not equipment.uses_left()
    _update_watch(watch_allowed, delta)
    locomotion.update(delta,global_transform.basis.inverse()*velocity,grounded,crouched,sprinting)
    stride = locomotion.phase
    var review: bool = inspect_item and not sprinting and not watch_allowed and equipment.attached
    inspect_blend = move_toward(inspect_blend, 1.0 if review else 0.0, delta*3.6)
    torch_model.position = Vector3(0.36,-0.42,-0.35)
    if equipment.attached:
        var hand := wrist if equipment.left_primary else torch_model
        var local_beam := camera.global_basis.inverse()*beam.global_basis
        hand.transform = equipment.target(local_beam, locomotion, smoothstep(0.0,1.0,inspect_blend))
    _update_camera_clearance(delta, camera)
    _align_body(camera, delta, crouched)
    locomotion.apply(rig,sprinting)
    rig.pose_upper_body(stride, locomotion.strength*0.14, crouched, watch_allowed)
    locomotion.apply_upper(rig,watch_allowed)
    locomotion.place_feet(rig,grounded)
    var grip_blend := 1.0-exp(-delta*12.0)
    rig.apply_grip(true, "watch" if watch_allowed else "relaxed", grip_blend)
    rig.apply_grip(false, "relaxed", grip_blend)
    if unified_arms and body_visible:
        if equipment.uses_left() or glance > 0.001:
            _align_hand(true, wrist, equipment.uses_left())
        if equipment.uses_right():
            _align_hand(false, torch_model, true)
    _apply_arm_visibility()
    _update_equipment_prop()
    _sync_flashlight(beam)
    _sync_watch(watch_allowed)

func _pose_body(amplitude: float, crouched: bool) -> void:
    rig.pose_lower_body(stride, amplitude, crouched)

func reset_pose() -> void:
    locomotion.reset()
    inspect_blend = 0.0
    equipment.blend = 1.0
    equipment.pending_cycle = false
    equipment.pending_swap = false
    glance = 0.0
    stride = 0.0
    equipment_clearance = 1.0
    left_clearance = 1.0
    right_clearance = 1.0
    body.position = Vector3.ZERO
    _update_watch(false, 0.0)
    _pose_body(0.0, false)
    rig.pose_upper_body(0.0, 0.0, false, false)
    rig.apply_grip(true, "relaxed")
    rig.apply_grip(false, "relaxed")

func _update_watch(inspecting: bool, delta: float) -> void:
    glance = move_toward(glance, 1.0 if inspecting else 0.0, delta * (3.2 if inspecting else 4.8))
    var eased := smoothstep(0.0, 1.0, glance)
    wrist.position = Vector3(-0.36, -0.42, -0.35).lerp(Vector3(-0.13, -0.12, -0.36), eased)
    wrist.rotation_degrees = Vector3(-23.0, -22.0, -34.0).lerp(Vector3(-8.0, 4.0, -10.0), eased)

func _build_viewmodel() -> void:
    var cloth := Color("#4d5144")
    var glove := Color("#343937")
    _segment(wrist, Vector3(0,-0.29,0.015), Vector3(0,-0.035,0), 0.066, 0.046, cloth)
    _gloved_hand(wrist, Vector3(0,0.015,0), glove, false)
    var watch: Node3D = $Viewmodel/LeftWrist/WatchSocket
    watch.position = Vector3(0,-0.045,0)
    watch_asset = WATCH.instantiate() as Node3D
    watch.add_child(watch_asset)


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
    head_proxy.visible = true
    _set_mesh_layers(head_proxy, 4)
    var neck := rig.attachment("neck","NeckGeometry")
    _segment(neck, Vector3.ZERO, Vector3(0,0.13,0), 0.062,0.052,jacket)
    neck.visible = true
    _set_mesh_layers(neck, 4)
    for i in 2:
        var side := -1.0 if i == 0 else 1.0
        var suffix := "_l" if i == 0 else "_r"
        var arm := SKIN_BUILDER.build_limb(rig,"upper_arm"+suffix,"forearm"+suffix,"hand"+suffix,Vector3(0.078,0.054,0.031),jacket)
        arm_parts.append(arm)
        arm.visible = false
        var hand := rig.attachment("hand"+suffix,"HandGeometry"+suffix)
        _ellipsoid(hand, Vector3(0.083,0.095,0.045), boot_color, Vector3(0,-0.015,0))
        arm_parts.append(hand)
        hand.visible = false
        for digit in ["thumb","index","middle","ring","little"]:
            for joint in 3:
                var label := "%s_%d%s" % [digit,joint+1,suffix]
                var finger := rig.attachment(label,"Geometry_"+label)
                _segment(finger,Vector3.ZERO,Vector3(0,-0.022,0),0.009,0.007,boot_color)
                arm_parts.append(finger)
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
    _apply_arm_visibility()

func _update_camera_clearance(delta: float, camera: Camera3D) -> void:
    left_clearance = _clearance(camera,wrist,left_clearance,delta)
    right_clearance = _clearance(camera,torch_model,right_clearance,delta)
    equipment_clearance = minf(left_clearance,right_clearance)
    _lower_equipment(wrist,left_clearance)
    _lower_equipment(torch_model,right_clearance)

func _clearance(camera: Camera3D, item: Node3D, previous: float, delta: float) -> float:
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = clearance_shape
    query.transform = Transform3D(Basis.IDENTITY,camera.global_position)
    query.motion = item.global_position-camera.global_position
    query.collision_mask = 1
    query.collide_with_areas = false
    var space := camera.get_world_3d().direct_space_state
    var fractions := space.cast_motion(query)
    var safe := fractions[0] if fractions.size() >= 2 else 1.0
    query.transform.origin = item.global_position
    query.motion = Vector3.ZERO
    if not space.intersect_shape(query,1).is_empty():
        safe = minf(safe,0.15)
    return minf(safe,lerpf(previous,safe,1.0-exp(-delta*10.0)))

func _lower_equipment(item: Node3D, clearance: float) -> void:
    item.position.y -= (1.0-clearance)*0.30
    item.position.z *= lerpf(0.55,1.0,clearance)
    item.rotation.x -= (1.0-clearance)*0.45

func _align_body(camera: Camera3D, delta: float, crouched: bool) -> void:
    # Preserve controller eye position; shift presentation behind the eye.
    var local_eye := to_local(camera.global_position)
    var target := Vector3(local_eye.x,0.0,local_eye.z+0.12)
    if crouched:
        target.y = clampf(local_eye.y-1.35,-0.25,0.0)
    body.position = body.position.lerp(target,1.0-exp(-delta*14.0))

func set_unified_arms(enabled: bool) -> void:
    unified_arms = enabled
    _apply_arm_visibility()

func _align_hand(left: bool, target: Node3D, holding: bool) -> void:
    var suffix := "_l" if left else "_r"
    var shoulder := rig.to_global(rig.get_bone_global_pose(rig.find_bone("upper_arm"+suffix)).origin)
    var side := -1.0 if left else 1.0
    var offset := target.global_basis * equipment.wrist_offset() if holding else Vector3.ZERO
    var pole := shoulder+global_basis.x*side*0.17-global_basis.y*0.42+global_basis.z*0.12
    rig.solve_hand(left,target.global_position+offset,pole)
    var index := rig.find_bone("hand"+suffix)
    var parent_basis := rig.get_bone_global_pose(rig.get_bone_parent(index)).basis
    var desired := rig.global_transform.basis.inverse()*target.global_transform.basis*Basis(Vector3.RIGHT,PI)
    rig.set_bone_pose_rotation(index,(parent_basis.inverse()*desired).orthonormalized().get_rotation_quaternion())
    # Attach the item to the solved hand, preserving its original viewmodel orientation.
    var pose := rig.get_bone_global_pose(index)
    target.global_position = rig.to_global(pose.origin) - offset

func _apply_arm_visibility() -> void:
    var unified := unified_arms and body_visible
    for part in arm_parts:
        var left := part.name.ends_with("_l")
        var gripping := equipment.uses_left() if left else equipment.uses_right()
        part.visible = unified and (not gripping or part is MeshInstance3D)
    for item in [wrist,torch_model]:
        var clearance := left_clearance if item == wrist else right_clearance
        item.visible = clearance > 0.20
        for child in item.get_children():
            if child is MeshInstance3D:
                child.visible = not unified and item == wrist and glance > 0.001 and not equipment.uses_left()

func cycle_equipment() -> void:
    var reattach := not equipment.attached
    equipment.cycle()
    if reattach:
        _rebuild_equipment()

func swap_equipment_hand() -> void:
    equipment.swap_hand()

func detach_equipment() -> void:
    equipment.detach()
    _rebuild_equipment()

func _rebuild_equipment() -> void:
    for child in equipment_prop.get_children():
        equipment_prop.remove_child(child)
        child.queue_free()
    held_flashlight = null
    if not equipment.attached:
        return
    var prop := equipment.PROPS[equipment.index].instantiate() as Node3D
    equipment_prop.add_child(prop)
    if equipment.item() == "flashlight":
        held_flashlight = prop
        prop.rotation.z = deg_to_rad(34.0 if equipment.left_primary else -34.0)
        var diode := held_flashlight.get_node("Geometry/Diode") as MeshInstance3D
        diode.material_override = diode.mesh.surface_get_material(0).duplicate()
        diode.material_override.emission = Color(1.0,0.89,0.65)
        diode.material_override.emission_energy_multiplier = 3.5
        prop.position.z = -prop.get_node("Grip").position.z
        var collision := prop.get_node("WorldCollision") as StaticBody3D
        collision.collision_layer = 0
        collision.collision_mask = 0
    var glove := equipment.GLOVES[equipment.index].instantiate() as Node3D
    equipment_prop.add_child(glove)
    glove.basis = equipment.glove_basis()
    var leather := ShaderMaterial.new()
    leather.shader = preload("res://scripts/player/grip_leather.gdshader")
    for mesh in glove.find_children("*","MeshInstance3D",true,false):
        mesh.material_override = leather
    if equipment.item() == "canned_beans":
        prop.rotation.y = 0.95 if equipment.left_primary else -0.95
    cuff = SKIN_BUILDER.build_cuff()
    equipment_prop.add_child(cuff)
    cuff.position = equipment.wrist_offset()
    view_sleeve = _segment(cuff,Vector3(0,0.023,0),Vector3(0,0.37,0),0.032,0.066,Color("#55594b"))
    _disable_shadows(equipment_prop)

func _disable_shadows(node: Node) -> void:
    if node is MeshInstance3D:
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for child in node.get_children():
        _disable_shadows(child)

func _update_equipment_prop() -> void:
    var primary := wrist if equipment.left_primary else torch_model
    equipment_prop.visible = equipment.attached and primary.visible
    if not equipment_prop.visible:
        return
    equipment_prop.global_transform = primary.global_transform
    var suffix := "_l" if equipment.left_primary else "_r"
    var elbow := rig.to_global(rig.get_bone_global_pose(rig.find_bone("forearm"+suffix)).origin)
    var axis := (elbow-cuff.global_position).normalized()
    view_sleeve.visible = not (unified_arms and body_visible)
    if view_sleeve.visible:
        var side := -1.0 if equipment.left_primary else 1.0
        axis = $Viewmodel.global_basis * Vector3(side*0.46,-0.65,0.65).normalized()
    cuff.global_basis = Basis(Quaternion(Vector3.UP,axis))

func _sync_flashlight(controller_beam: SpotLight3D) -> void:
    # Preserve the controller's F toggle and motion; suppress only its emitted energy.
    controller_beam.light_energy = 0.0
    if not is_instance_valid(held_flashlight):
        return
    var emitter := held_flashlight.get_node("Emitter") as SpotLight3D
    emitter.visible = controller_beam.visible and equipment_prop.visible
    held_flashlight.get_node("Geometry/Diode").material_override.emission_enabled = emitter.visible
    emitter.spot_range = controller_beam.spot_range
    emitter.spot_angle = controller_beam.spot_angle

func set_watch_minutes(value: int) -> void:
    watch_minutes = posmod(value,1440)

func _sync_watch(inspecting: bool) -> void:
    var socket := $Viewmodel/LeftWrist/WatchSocket as Node3D
    # Follow the solved wrist in rig mode, retaining the inspection-facing orientation.
    if unified_arms and body_visible:
        socket.global_position = watch_mount.global_position + wrist.global_transform.basis*Vector3(0,-0.045,0)
    else:
        socket.position = Vector3(0,-0.045,0)
    socket.visible = left_clearance > 0.20 and not equipment.uses_left() and glance > 0.001
    if last_watch_minutes != watch_minutes:
        watch_asset.set("minutes_of_day",watch_minutes)
        last_watch_minutes = watch_minutes
    var lit := inspecting and glance > 0.65
    if lit != last_backlight:
        watch_asset.set("backlight",lit)
        last_backlight = lit

func _set_mesh_layers(root: Node, mask: int) -> void:
    if root is MeshInstance3D:
        root.layers = mask
    for child in root.get_children():
        _set_mesh_layers(child,mask)

func diagnostic_summary() -> String:
    var invalid := 0
    for i in rig.get_bone_count():
        if not rig.get_bone_global_pose(i).is_finite():
            invalid += 1
    return "Bones: %d | Invalid poses: %d | Clearance L/R: %.2f / %.2f | Watch: %.2f" % [rig.get_bone_count(),invalid,left_clearance,right_clearance,glance]
