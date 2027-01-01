extends Node3D
## Walking-lab presentation. Map the solved boots and hips onto the human rig.
const GripArm = preload("res://scripts/equipment/grip_arm.gd")
const Grip = preload("res://scripts/equipment/hand_grip.gd")
const PatrolMesh: ArrayMesh = preload("res://dev/labs/threat/field_patrol.res")
const MotionRig = preload("res://scripts/levels/crossroads_threat_model.gd")
const Motor = preload("res://scripts/levels/npc_locomotion.gd")
const Equipment = preload("res://dev/labs/threat/patrol_kit.gd")
const BLINK_TIMES := [2.56,6.82,9.95,15.17]
var rig: Skeleton3D
var kit: Equipment
var attention := 0.0
var turn := 0.0
var run := 0.0
var listening := 0.0
var driver: MotionRig
var _uniform: MeshInstance3D
var _blink_index: int
var _arms: Array[GripArm] = [GripArm.new(),GripArm.new()]
var _left := Grip.new()
var _right := Grip.new()
var _support: Grip.Pose
var _stock: Grip.Pose
var _shoulder: Grip.Pose
var joints := {}
var rest := {}
var _pelvis: Vector3

func bind(model: MotionRig) -> void:
    driver = model
    name = "FieldPatrol"
    rig = Skeleton3D.new()
    rig.name = "PatrolSkeleton"
    add_child(rig)
    var names: PackedStringArray = PatrolMesh.get_meta("bone_names")
    var parents: PackedInt32Array = PatrolMesh.get_meta("bone_parents")
    var rests: Array = PatrolMesh.get_meta("bone_rests")
    for i in names.size():
        rig.add_bone(names[i])
        rig.set_bone_parent(i,parents[i])
        rig.set_bone_rest(i,rests[i])
    rig.reset_bone_poses()
    _uniform = MeshInstance3D.new()
    _uniform.name = "Uniform"
    _uniform.mesh = PatrolMesh
    _uniform.skin = PatrolMesh.get_meta("skin")
    _uniform.skeleton = NodePath("..")
    rig.add_child(_uniform)
    _blink_index = _uniform.find_blend_shape_by_name("Blink")
    for i in rig.get_bone_count():
        var key := rig.get_bone_name(i)
        joints[key] = i
        rest[key] = rig.get_bone_global_rest(i).origin
    _pelvis = rest["Pelvis"]
    kit = Equipment.new()
    add_child(kit)
    kit.build()
    if not _left.bind(rig,joints.HandL,true) or not _right.bind(rig,joints.HandR,false):
        push_error("Missing field patrol finger joints")
        return
    _support = _left.prepare(kit.grips.support)
    _stock = _right.prepare(kit.grips.stock)
    _shoulder = _right.prepare(kit.grips.shoulder)
    driver.hide()

func _set_joint(key: String, basis_: Basis, at: Vector3) -> void:
    rig.set_bone_global_pose(joints[key],Transform3D(basis_,at))

# Read the motion clock so pose comparisons and single stepping are exact.
func _blink(time: float) -> float:
    var cycle := fposmod(time,17.9)
    for onset: float in BLINK_TIMES:
        var t := cycle-onset
        if t>=0.0 and t<0.205:
            return smoothstep(0.0,0.073,t)*(1.0-smoothstep(0.092,0.205,t))
    return 0.0

func sync_pose(speed: float) -> void:
    _uniform.set_blend_shape_value(_blink_index,_blink(driver.pose_clock))
    var pelvis: Vector3 = (driver.legs[0].position+driver.legs[1].position)*0.5
    var line: Vector3 = driver.legs[1].position-driver.legs[0].position
    var hips := Basis(Vector3.UP,atan2(-line.z,line.x))
    # The proxy's collar is cut on a slant. The human bind pose is vertical.
    var chest: Basis = driver.torso.basis*Basis(Vector3.RIGHT,-atan2(0.055,0.69))
    var weight := driver.locomotion_weight
    var gait := driver.gait
    # Counterbalance the load through the ribs. The shoulder line stays
    # steadier than the pelvis, especially with the rifle in hand.
    var clock := driver.pose_clock
    var breath := sin(clock*2.6)
    var look := lerpf(_scan(clock)*(1.0-0.89*smoothstep(1.68,Motor.RUN,speed)),attention,listening)
    var angles := chest.get_euler()
    angles.x = angles.x*0.78-0.025-0.029*weight-0.024*run
    var t := kit.motion.time
    var lift := smoothstep(0.04,0.56,t)*(1.0-smoothstep(.83,1.52,t))
    var pass_left := smoothstep(.91,1.43,t)*(1.0-smoothstep(1.52,2.29,t))
    angles.y = angles.y*lerpf(.72,.39,smoothstep(.62,1.46,t))+look*.24
    angles.y += lift*.105-pass_left*.109
    angles.z += lift*.085-pass_left*.042
    angles.z *= 0.60
    chest = Basis.from_euler(angles)
    var rise := Vector3.UP*(0.0025*breath)
    var spine := hips.slerp(chest,0.55)
    var head: Basis = driver.torso.basis*driver.head.basis
    head = Basis(Vector3.UP,look)*head*Basis(Vector3.RIGHT,-0.026-0.015*weight)
    var neck := chest.slerp(head,0.45)
    kit.pose(pelvis+rise,chest,gait,weight,run,turn,breath)
    var motion := kit.motion
    var curl := 0.14+0.77*run
    _left.apply(_support,motion.support,curl*(1.0-motion.weights[0]),smoothstep(1.04,1.307,t))
    var opening := smoothstep(.35,.504,t)*(1.0-smoothstep(1.672,1.812,t))+smoothstep(1.833,1.991,t)
    _right.apply(_shoulder if t<1.82 else _stock,maxf(motion.shoulder,motion.stock),
        curl*(1.0-motion.weights[1]),opening)
    _set_joint("Pelvis",hips,pelvis)
    _set_joint("Spine",spine,pelvis+spine*(rest["Spine"]-_pelvis))
    _set_joint("Chest",chest,pelvis+rise+chest*(rest["Chest"]-_pelvis))
    var neck_at: Vector3 = pelvis+rise+chest*(rest["Neck"]-_pelvis)
    _set_joint("Neck",neck,neck_at)
    _set_joint("Head",head,neck_at+neck*(rest["Head"]-rest["Neck"]))
    for i in 2:
        var suffix := "L" if i==0 else "R"
        var thigh: Transform3D = driver.legs[i].transform
        var shin: Transform3D = thigh*driver.shins[i].transform
        var ankle: Transform3D = shin*driver.ankles[i].transform
        _set_joint("Thigh"+suffix,thigh.basis,thigh.origin)
        _set_joint("Shin"+suffix,shin.basis,shin.origin)
        _set_joint("Boot"+suffix,ankle.basis,ankle.origin)
        var shoulder: Vector3 = pelvis+rise+chest*(rest["UpperArm"+suffix]-_pelvis)
        _arm(i,suffix,shoulder,chest,gait,weight,breath)

func _scan(time: float) -> float:
    var t := fposmod(time,13.8)
    var left := smoothstep(1.7,2.27,t)-smoothstep(3.23,3.98,t)
    var right := smoothstep(6.1,6.66,t)-smoothstep(7.54,8.16,t)
    var glance := smoothstep(10.03,10.5,t)-smoothstep(10.89,11.54,t)
    return 0.38*left-0.49*right+0.27*glance+0.018*sin(1.41*time)

func _arm(i: int,suffix: String,shoulder: Vector3,chest: Basis,gait: float,weight: float,breath: float) -> void:
    var side := -1.0 if i==0 else 1.0
    var swing := cos(gait+i*PI-0.39)*weight
    var reach := -0.066-0.05*weight-0.33*run-swing*lerpf(0.254,0.492,run)+0.008*breath
    var flex := 0.27+0.13*weight+0.92*run-swing*(0.086+0.102*run)
    var arm := chest*Basis.from_euler(Vector3(reach,side*(0.048+0.13*run),side*(0.116+0.05*run)))
    var free_elbow: Vector3 = shoulder+arm*(rest["Forearm"+suffix]-rest["UpperArm"+suffix])
    var forearm := arm*Basis(Vector3.RIGHT,flex)
    var wrist: Vector3 = free_elbow+forearm*(rest["Hand"+suffix]-rest["Forearm"+suffix])
    var hand := Transform3D(forearm*Basis(Vector3.RIGHT,-0.06*weight*sin(gait+i*PI)),wrist)
    var ik := _arms[i]
    ik.solve(shoulder,free_elbow,hand,kit.wrists[i],chest*kit.motion.poles[i],kit.motion.weights[i])
    var upper_axis := (ik.elbow-shoulder).normalized()
    var lower_axis := (ik.wrist.origin-ik.elbow).normalized()
    # Use the palm roll for skin at the wrist. The sweater follows the
    # hinge separately, so the hem keeps its volume as the wrist turns.
    var shoulder_turn := Quaternion(chest*Vector3.DOWN,upper_axis)
    var bend := Quaternion(upper_axis,lower_axis)
    arm = Basis(shoulder_turn)*chest
    forearm = Basis(Quaternion(ik.wrist.basis*Vector3.DOWN,lower_axis))*ik.wrist.basis
    _set_joint("UpperArm"+suffix,arm,shoulder)
    _set_joint("Forearm"+suffix,forearm,ik.elbow)
    _set_joint("Hand"+suffix,ik.wrist.basis,ik.wrist.origin)
    # Carry the knit over the elbow independently of wrist pronation.
    var cap := Basis(Quaternion.IDENTITY.slerp(shoulder_turn,.52))*chest
    var crease := Basis(Quaternion.IDENTITY.slerp(bend,.5))*arm
    _set_joint("Shoulder"+suffix,cap,shoulder)
    _set_joint("Elbow"+suffix,crease,ik.elbow)
    _set_joint("Sleeve"+suffix,Basis(bend)*arm,ik.elbow)
