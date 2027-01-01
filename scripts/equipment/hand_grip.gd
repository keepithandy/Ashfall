extends RefCounted
## One binding per hand. A prop owns the contacts, a rig owns the bind axes.
## Works in the coordinate space of the supplied prop transform (metres).
const DIGITS := ["thumb","index","middle","ring","little"]

class Contact:
    var left: bool
    var wrist: Transform3D
    var points: PackedVector3Array
    var opening: PackedVector3Array

    # Twenty landmarks in prop space, base to tip, thumb through little.
    func _init(is_left: bool, socket: Transform3D, landmarks: PackedVector3Array, opening_axes := PackedVector3Array()) -> void:
        assert(landmarks.size()==20 and socket.is_finite())
        assert(opening_axes.size() in [0,5])
        opening = opening_axes
        left = is_left
        wrist = socket
        points = landmarks

    func target(prop: Transform3D) -> Transform3D:
        return prop*wrist

    # A rigid view hand can supply the wrist frame measured in its own mesh.
    func mount(prop: Transform3D, mesh_wrist: Transform3D) -> Transform3D:
        return target(prop)*mesh_wrist.affine_inverse()

class Pose:
    var binding: RefCounted
    var local: Array[Transform3D] = []
    var approach: Array[Transform3D] = []

var _rig: Skeleton3D
var _left: bool
var _bones := PackedInt32Array()
var _rest: Array[Transform3D] = []
var _vectors := PackedVector3Array()
var _loose: Pose
var _run: Pose
var _saved: Array[Transform3D] = []
var _binding: RefCounted
var _version := 0
var _wrist := -1
var _saved_rotation := Quaternion.IDENTITY
var _oriented := false

func is_bound() -> bool:
    return _binding!=null and is_instance_valid(_rig) and _rig.get_version()==_version

# Release control to the original animation layer. Some existing equipment
# only animates rotations, so also put each knuckle back at its old offset.
func unbind() -> void:
    if is_bound():
        if _oriented:
            _rig.set_bone_pose_rotation(_wrist,_saved_rotation)
        for n in _bones.size():
            _rig.set_bone_pose(_bones[n],_saved[n])
    _binding = null
    _oriented = false
    _wrist = -1
    _rig = null
    _loose = null
    _run = null
    _saved.clear()
    _bones.clear()
    _rest.clear()
    _vectors.clear()

# The player and human use the same digit names. A rig with different names
# may pass its fifteen indices in thumb-to-little, proximal-to-distal order.
func bind(rig: Skeleton3D, wrist: int, left: bool, indices := PackedInt32Array()) -> bool:
    unbind()
    if not is_instance_valid(rig):
        return false
    _rig = rig
    _left = left
    if wrist<0 or wrist>=rig.get_bone_count() or indices.size() not in [0,15]:
        return false
    var suffix := "_l" if left else "_r"
    var relative := rig.get_bone_global_rest(wrist).affine_inverse()
    for finger in 5:
        var parent := wrist
        for joint in 3:
            var key := "%s_%d%s" % [DIGITS[finger],joint+1,suffix]
            var bone := rig.find_bone(key) if indices.is_empty() else indices[3*finger+joint]
            if bone<0 or bone>=rig.get_bone_count() or bone in _bones or rig.get_bone_parent(bone)!=parent:
                return false
            var here := relative*rig.get_bone_global_rest(bone)
            if joint>0:
                _vectors.append(here.origin-_rest[-1].origin)
            _bones.append(bone)
            _rest.append(here)
            parent = bone
        var tip := rig.find_bone(DIGITS[finger]+"_tip"+suffix)
        if tip>=0 and rig.get_bone_parent(tip)==parent:
            _vectors.append(relative*rig.get_bone_global_rest(tip).origin-_rest[-1].origin)
        else:
            _vectors.append(_vectors[-1])
    for direction in _vectors:
        if direction.length_squared()<0.00000001:
            return false
    for bone in _bones:
        _saved.append(rig.get_bone_pose(bone))
    _wrist = wrist
    _version = rig.get_version()
    _binding = RefCounted.new()
    _loose = _free_pose(0.0)
    _run = _free_pose(1.0)
    return true

# A position-only IK solver such as the player's places the wrist first.
# Match the palm to its socket in skeleton space without extending the arm.
func orient_wrist(socket: Transform3D) -> void:
    if not is_bound():
        return
    if not _oriented:
        _saved_rotation = _rig.get_bone_pose_rotation(_wrist)
        _oriented = true
    var parent := _rig.get_bone_parent(_wrist)
    var basis := _rig.get_bone_global_pose(parent).basis if parent>=0 else Basis.IDENTITY
    var local := (basis.inverse()*socket.basis).orthonormalized()
    _rig.set_bone_pose_rotation(_wrist,local.get_rotation_quaternion())

# Fit once when equipping. Parallel transport along each chain keeps the
# nail orientation stable even when a fingertip curls back toward the palm.
func prepare(contact: Contact) -> Pose:
    if not is_bound() or contact==null or contact.left!=_left:
        return null
    var inv := contact.wrist.affine_inverse()
    var pose := Pose.new()
    pose.binding = _binding
    for finger in 5:
        var parent := Transform3D.IDENTITY
        var rotation := Basis.IDENTITY
        var previous_link := Vector3.ZERO
        for joint in 3:
            var n := finger*3+joint
            var index := finger*4+joint
            var start := inv*contact.points[index]
            var direction := inv*contact.points[index+1]-start
            assert(direction.length_squared()>0.00000001)
            var previous := rotation*_vectors[n]
            rotation = Basis(Quaternion(previous.normalized(),direction.normalized()))*rotation
            var here := Transform3D(rotation*_rest[n].basis,start)
            pose.local.append(parent.affine_inverse()*here)
            var opened := pose.local[-1]
            if not contact.opening.is_empty():
                # Spread at the base, then soften both inner joints. Keep
                # enough curl to receive the object before the tips close.
                var axis := inv.basis*contact.opening[finger]
                if joint==0 and axis.length_squared()>0.000001:
                    opened.basis = Basis(axis.normalized(),axis.length())*opened.basis
                elif joint>0 and finger>0 and not axis.is_zero_approx():
                    var angle := direction.angle_to(previous_link)
                    if angle>0.22:
                        var unfold := Quaternion(direction.normalized(),previous_link.normalized())
                        var part := .58*(angle-.22)/angle
                        var lift := Basis(Quaternion.IDENTITY.slerp(unfold,part))
                        opened.basis = parent.basis.inverse()*lift*here.basis
            pose.approach.append(opened)
            previous_link = direction
            parent = here
    return pose

func _free_pose(clench: float) -> Pose:
    var landmarks := PackedVector3Array()
    var side := 1.0 if _left else -1.0
    for finger in 5:
        var p := _rest[finger*3].origin
        landmarks.append(p)
        for joint in 3:
            var direction: Vector3
            if finger==0:
                var open: Vector3 = [Vector3(.53,-.69,-.46),Vector3(.27,-.93,-.26),Vector3(.06,-.99,.13)][joint]
                var closed: Vector3 = [Vector3(.63,-.67,-.33),Vector3(.72,-.68,-.15),Vector3(.38,-.8,.43)][joint]
                direction = open.lerp(closed,clench)
                direction.x *= side
            else:
                var angle := deg_to_rad(float([26,56,79][joint])+4.5*(finger-1)+clench*float([28,59,78][joint]))
                direction = Vector3(side*sin(angle),-cos(angle),[.055,-.025,-.018,-.085][finger-1])
            p += direction.normalized()*_vectors[finger*3+joint].length()
            landmarks.append(p)
    return prepare(Contact.new(_left,Transform3D.IDENTITY,landmarks))

# Evaluate from absolute weights, never from last frame's pose. A release
# or a reversal therefore traces exactly the same finger arcs as a grasp.
func apply(pose: Pose, amount: float, clench := 0.0, align := 0.0) -> void:
    if not is_bound() or (pose!=null and pose.binding!=_binding):
        return
    # A held prop has a constant pose relative to the wrist.
    if pose!=null and amount>=1.0:
        for n in _bones.size():
            var fixed := pose.local[n]
            _rig.set_bone_pose_position(_bones[n],fixed.origin)
            _rig.set_bone_pose_rotation(_bones[n],fixed.basis.get_rotation_quaternion())
        return
    for finger in 5:
        var delay: float = [0.16,0.11,0.0,0.035,0.07][finger]
        for joint in 3:
            var n := finger*3+joint
            var free := _loose.local[n].interpolate_with(_run.local[n],clampf(clench,0.0,1.0))
            if pose!=null:
                if align>0.0:
                    free = free.interpolate_with(pose.approach[n],minf(align,1.0))
                var start := delay+joint*0.06
                free = free.interpolate_with(pose.local[n],smoothstep(start,0.72+start,amount))
            _rig.set_bone_pose_position(_bones[n],free.origin)
            _rig.set_bone_pose_rotation(_bones[n],free.basis.get_rotation_quaternion())
