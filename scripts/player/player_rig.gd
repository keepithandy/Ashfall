extends Skeleton3D
## Meter-scale, Y-up, -Z forward. Rigid proxy attachments until a skinned asset is imported.
var indices: Dictionary = {}

func build() -> void:
    if get_bone_count() > 0:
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
    socket.bone_name = label
    add_child(socket)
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
