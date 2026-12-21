extends Skeleton3D
## Meter-scale, Y-up, -Z forward. Rigid proxy attachments until a skinned asset is imported.
var indices: Dictionary = {}
const GRIPS = preload("res://scripts/player/player_grip_poses.gd")

func build() -> void:
    if get_bone_count() > 0:
        for i in get_bone_count():
            indices[get_bone_name(i)] = i
        return
    _bone("root", "", Vector3.ZERO)
    _bone("pelvis", "root", Vector3(0,0.88,0.025))
    _bone("spine", "pelvis", Vector3(0,0.18,0))
    _bone("chest", "spine", Vector3(0,0.28,0))
    _bone("neck", "chest", Vector3(0,0.13,-0.025))
    _bone("head", "neck", Vector3(0,0.185,0))
    for i in 2:
        var side := -1.0 if i == 0 else 1.0
        var suffix := "_l" if i == 0 else "_r"
        _bone("thigh"+suffix,"pelvis",Vector3(side*0.105,0,0))
        _bone("shin"+suffix,"thigh"+suffix,Vector3(0,-0.40,0))
        _bone("foot"+suffix,"shin"+suffix,Vector3(0,-0.36,0))
        _bone("toe"+suffix,"foot"+suffix,Vector3(0,-0.07,-0.14))
        _bone("clavicle"+suffix,"chest",Vector3(side*0.10,0.05,-0.025))
        _bone("upper_arm"+suffix,"clavicle"+suffix,Vector3(side*0.105,0,0))
        _bone("forearm"+suffix,"upper_arm"+suffix,Vector3(side*0.055,-0.30,0))
        _bone("hand"+suffix,"forearm"+suffix,Vector3(0,-0.26,0))
        for digit in ["thumb","index","middle","ring","little"]:
            var digit_index := ["thumb","index","middle","ring","little"].find(digit)
            var parent_label := "hand"+suffix
            for joint in 3:
                var label := "%s_%d%s" % [digit,joint+1,suffix]
                var offset := Vector3((float(digit_index)-2.0)*0.018*side,-0.035,0) if joint == 0 else Vector3(0,-0.022,0)
                _bone(label,parent_label,offset)
                parent_label = label
    reset_bone_poses()

func _bone(label: String, parent_label: String, offset: Vector3) -> void:
    add_bone(label)
    var index := get_bone_count()-1
    indices[label] = index
    if not parent_label.is_empty():
        set_bone_parent(index, int(indices[parent_label]))
    set_bone_rest(index, Transform3D(Basis.IDENTITY, offset))

func attachment(label: String, node_label: String) -> BoneAttachment3D:
    var socket := BoneAttachment3D.new()
    socket.name = node_label
    add_child(socket)
    socket.bone_name = label
    socket.bone_idx = int(indices[label])
    return socket

func pose_lower_body(stride: float, amplitude: float, crouched: bool) -> void:
    var bend := 0.62 if crouched else 0.0
    var pelvis := int(indices["pelvis"])
    set_bone_pose_position(pelvis, get_bone_rest(pelvis).origin + Vector3(0,-0.16 if crouched else 0.0,0))
    for i in 2:
        var suffix := "_l" if i == 0 else "_r"
        var swing := sin(stride + float(i)*PI)*amplitude*3.0
        var hip := clampf(-bend+swing,-1.5,0.8)
        var knee := clampf(bend*1.8+maxf(0.0,-swing),0.0,2.2)
        _rotate("thigh"+suffix,hip)
        _rotate("shin"+suffix,knee)
        _rotate("foot"+suffix,clampf(-hip-knee,-0.9,0.9))

func _rotate(label: String, radians: float) -> void:
    set_bone_pose_rotation(int(indices[label]),Quaternion(Vector3.RIGHT,radians))

func pose_upper_body(stride: float, amplitude: float, crouched: bool, inspecting: bool) -> void:
    _rotate("spine", -0.12 if crouched else 0.0)
    _rotate("chest", -0.06 if crouched else 0.0)
    _rotate("neck", 0.18 if crouched else 0.0)
    for i in 2:
        var suffix := "_l" if i == 0 else "_r"
        var swing := sin(stride+float(i)*PI)*amplitude*2.0
        var inspecting_left := inspecting and i == 0
        _rotate("upper_arm"+suffix, clampf(-1.0 if inspecting_left else -swing,-1.8,0.8))
        _rotate("forearm"+suffix, clampf(-1.35 if inspecting_left else -0.18, -2.4,0.0))
        _rotate("hand"+suffix, -0.15 if inspecting_left else 0.0)

## Analytic two-link solve in skeleton space. Targets are clamped to the
## reachable annulus and the supplied pole selects the bend plane.
## Returns endpoint error in meters; negative means invalid input.
func solve_limb(first: String, middle: String, end: String, target: Vector3, pole: Vector3, max_bend: float = 2.4) -> float:
    if not indices.has(first) or not indices.has(middle) or not indices.has(end):
        return -1.0
    var a := int(indices[first])
    var b := int(indices[middle])
    var c := int(indices[end])
    if get_bone_parent(b) != a or get_bone_parent(c) != b:
        return -1.0
    var root := get_bone_global_pose(a).origin
    var upper := get_bone_rest(b).origin.length()
    var lower := get_bone_rest(c).origin.length()
    if minf(upper,lower) < 0.0001:
        return -1.0
    var ray := target-root
    var axis := ray.normalized() if ray.length_squared() > 0.000001 else Vector3.DOWN
    var bend := clampf(max_bend,0.05,PI-0.01)
    var minimum := sqrt(maxf(0.0,upper*upper+lower*lower+2.0*upper*lower*cos(bend)))
    var distance := clampf(ray.length(),maxf(minimum,absf(upper-lower)+0.0001),upper+lower-0.0001)
    var bend_axis := pole-root
    bend_axis -= axis*bend_axis.dot(axis)
    if bend_axis.length_squared() < 0.000001:
        bend_axis = Vector3.FORWARD-axis*Vector3.FORWARD.dot(axis)
    if bend_axis.length_squared() < 0.000001:
        bend_axis = Vector3.RIGHT-axis*Vector3.RIGHT.dot(axis)
    bend_axis = bend_axis.normalized()
    var along := (upper*upper-lower*lower+distance*distance)/(2.0*distance)
    var height := sqrt(maxf(0.0,upper*upper-along*along))
    var joint := root+axis*along+bend_axis*height
    var endpoint := root+axis*distance
    var end_basis := get_bone_global_pose(c).basis
    _aim_bone(a,get_bone_rest(b).origin,joint-root)
    _aim_bone(b,get_bone_rest(c).origin,endpoint-joint)
    var parent_basis := get_bone_global_pose(b).basis
    set_bone_pose_rotation(c,(parent_basis.inverse()*end_basis).orthonormalized().get_rotation_quaternion())
    return get_bone_global_pose(c).origin.distance_to(target)

func _aim_bone(index: int, local_axis: Vector3, desired: Vector3) -> void:
    var current := get_bone_global_pose(index).basis.orthonormalized()
    var rotation := Quaternion((current*local_axis).normalized(),desired.normalized())
    var desired_basis := Basis(rotation)*current
    var parent := get_bone_parent(index)
    var parent_basis := get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
    set_bone_pose_rotation(index,(parent_basis.inverse()*desired_basis).orthonormalized().get_rotation_quaternion())

func solve_hand(left: bool, world_target: Vector3, world_pole: Vector3) -> float:
    var suffix := "_l" if left else "_r"
    return solve_limb("upper_arm"+suffix,"forearm"+suffix,"hand"+suffix,to_local(world_target),to_local(world_pole),2.4)

func solve_foot(left: bool, world_target: Vector3, world_pole: Vector3) -> float:
    var suffix := "_l" if left else "_r"
    return solve_limb("thigh"+suffix,"shin"+suffix,"foot"+suffix,to_local(world_target),to_local(world_pole),2.2)

func apply_grip(left: bool, pose: String, blend: float = 1.0) -> void:
    var suffix := "_l" if left else "_r"
    for digit in GRIPS.DIGITS.size():
        for joint in 3:
            var label := "%s_%d%s" % [GRIPS.DIGITS[digit],joint+1,suffix]
            var index := int(indices[label])
            var target := GRIPS.rotation(pose,digit,joint,left)
            set_bone_pose_rotation(index,get_bone_pose_rotation(index).slerp(target,clampf(blend,0.0,1.0)))
