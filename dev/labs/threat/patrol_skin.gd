extends Node3D
## Walking-lab presentation. Map the solved boots and hips onto the human rig.
const GripArm = preload("res://scripts/equipment/grip_arm.gd")
const Grip = preload("res://scripts/equipment/hand_grip.gd")
const PatrolMesh: ArrayMesh = preload("res://dev/labs/threat/field_patrol.res")
const IdleFit: ArrayMesh = preload("res://dev/labs/threat/patrol_idle_fit.res")
const PatrolVest: ArrayMesh = preload("res://dev/labs/threat/patrol_vest.res")
const MotionRig = preload("res://scripts/levels/crossroads_threat_model.gd")
const Motor = preload("res://scripts/levels/npc_locomotion.gd")
const Equipment = preload("res://dev/labs/threat/patrol_kit.gd")
const Gaze = preload("res://dev/labs/threat/patrol_gaze.gd")
const Idle = preload("res://dev/labs/threat/patrol_idle.gd")
const Hands = preload("res://dev/labs/threat/patrol_hands.gd")
const Smoke = preload("res://dev/labs/threat/patrol_smoke.gd")
const Presence = preload("res://dev/labs/threat/patrol_presence.gd")
var rig: Skeleton3D
var kit: Equipment
var gaze := Gaze.new()
var turn := 0.0
var run := 0.0
var braced := 0.0
var presence := Presence.new()
var idle := Idle.new()
var hands := Hands.new()
var smoke: Smoke
var driver: MotionRig
var _uniform: MeshInstance3D
var _blink_index: int
var _draw_index: int
var _exhale_index: int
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
    # Keep the walking-only boot weights and facial shapes separate.
    # Reuse the original materials and binds on this geometry, and wear
    # the separately fitted vest on the same skeleton.
    _uniform.mesh = IdleFit
    for i in IdleFit.get_surface_count():
        var slot := PatrolMesh.surface_find_by_name(IdleFit.surface_get_name(i))
        _uniform.set_surface_override_material(i,PatrolMesh.surface_get_material(slot))
    _uniform.skin = PatrolMesh.get_meta("skin")
    _uniform.skeleton = NodePath("..")
    rig.add_child(_uniform)
    var vest := MeshInstance3D.new()
    vest.name = "PatrolVest"
    vest.mesh = PatrolVest
    vest.skin = _uniform.skin
    vest.skeleton = _uniform.skeleton
    rig.add_child(vest)
    _blink_index = _uniform.find_blend_shape_by_name("Blink")
    _draw_index = _uniform.find_blend_shape_by_name("Draw")
    _exhale_index = _uniform.find_blend_shape_by_name("Exhale")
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
    hands.bind(_left,_right)
    smoke = Smoke.new()
    add_child(smoke)
    smoke.build()
    driver.hide()

func _set_joint(key: String, basis_: Basis, at: Vector3) -> void:
    rig.set_bone_global_pose(joints[key],Transform3D(basis_,at))

# This only samples state. Camera changes and paused redraws must never
# advance a blink, an idle shift, a footfall or the transfer clock.
func sync_pose(speed: float) -> void:
    var downward := maxf(0.0,gaze.head.angle.y-gaze.focus.angle.y)
    var squint := .029+.040*run+.58*minf(.20,downward)
    var pelvis: Vector3 = (driver.legs[0].position+driver.legs[1].position)*.5
    var line: Vector3 = driver.legs[1].position-driver.legs[0].position
    var hips := Basis(Vector3.UP,atan2(-line.z,line.x))*Basis(Vector3.BACK,atan2(line.y,line.x))
    var weight := driver.locomotion_weight
    var gait := driver.gait
    var breath := presence.breath
    var t := kit.motion.time
    var lift := smoothstep(.04,.56,t)*(1.0-smoothstep(.83,1.52,t))
    var pass_left := smoothstep(.91,1.43,t)*(1.0-smoothstep(1.52,2.29,t))
    var busy := maxf(lift,pass_left)
    var loaded := smoothstep(.62,1.46,t)
    var lean := presence.bank*(1.0+.26*braced)
    # Correct the proxy collar, then separate stride rotation from steering.
    # The arms can counterbalance each other when the rifle is on the back.
    var base := driver.torso.basis*Basis(Vector3.RIGHT,-atan2(.055,.69))
    var angles := base.get_euler()
    var pace := smoothstep(2.55,4.2,speed)
    angles.x = angles.x*(.78-.47*run)-.019-.027*weight-(.046+.018*pace)*run
    var sprint := smoothstep(4.2,5.55,speed)
    angles.x -= .061*sprint+.059*braced
    angles.x += -.074*presence.drive+.008*breath+gaze.ribs.angle.y
    var walk_yaw := angles.y*lerpf(.7,.4,loaded)
    var run_yaw := (.118*cos(gait)-.085*sin(gait))*(.85+.15*pace+.22*loaded)
    angles.y = lerpf(walk_yaw,run_yaw+.021*turn,run)+gaze.ribs.angle.x*(1.0-.64*busy)
    angles.y += lift*.105-pass_left*.109+presence.load_side*.034
    angles.z = lerpf(angles.z*.60,.024*sin(gait+.56),run)+lean
    angles.z += lift*.051-pass_left*.025+.032*presence.load_side+.10*gaze.ribs.angle.x
    var chest := Basis.from_euler(angles)
    var rise := Vector3(0,.0036*breath+.003*run*cos(2.*gait-1.13),-.0023*breath)
    var spine := hips.slerp(chest,.53)
    var pitch := gaze.head.angle.y-.01+.004*breath+.008*run*cos(2.*gait-1.34)
    var yaw := gaze.head.angle.x+.08*angles.y
    var roll := .14*angles.z+.016*gaze.head.angle.x+.14*lean
    # Raise the right shoulder under the ear as the elbow comes up.
    var overhead := smoothstep(.205,.55,t)*(1.0-smoothstep(.714,.96,t))
    roll += .071*overhead
    var head := Basis.from_euler(Vector3(pitch,yaw,roll))
    var neck := chest.slerp(head,.51)
    kit.pose(pelvis+rise,chest,gait,weight,run,turn,breath,idle)
    var motion := kit.motion
    var curl := .14+.69*run+presence.settle*(.041*breath-.057)
    var ease_grip := idle.squeeze if not idle.slung else 0.0
    _left.apply(_support,motion.support-.66*ease_grip,curl*(1.0-motion.weights[0]),smoothstep(1.04,1.307,t))
    var opening := smoothstep(.429,.541,t)*(1.0-smoothstep(1.672,1.812,t))+smoothstep(1.833,1.991,t)
    _right.apply(_shoulder if t<1.82 else _stock,maxf(motion.shoulder,motion.stock),
        lerpf(curl,.34,motion.weights[1])*(1.0-smoothstep(.402,.53,t)),opening)
    _set_joint("Pelvis",hips,pelvis)
    _set_joint("Spine",spine,pelvis+spine*(rest["Spine"]-_pelvis))
    _set_joint("Chest",chest,pelvis+rise+chest*(rest["Chest"]-_pelvis))
    var neck_at: Vector3 = pelvis+rise+chest*(rest["Neck"]-_pelvis)
    _set_joint("Neck",neck,neck_at)
    var head_at: Vector3 = neck_at+neck*(rest["Head"]-rest["Neck"])
    _set_joint("Head",head,head_at)
    _eyes(head_at,head)
    var body := Transform3D(chest,pelvis+rise-chest*_pelvis)
    hands.sample(idle,kit,body,Transform3D(head,head_at))
    _uniform.set_blend_shape_value(_blink_index,lerpf(squint+.064*hands.inhale+.028*hands.exhale,1.0,gaze.blink))
    _uniform.set_blend_shape_value(_draw_index,hands.inhale)
    _uniform.set_blend_shape_value(_exhale_index,hands.exhale)
    for i in 2:
        var suffix := "L" if i==0 else "R"
        var thigh: Transform3D = driver.legs[i].transform
        var shin: Transform3D = thigh*driver.shins[i].transform
        var ankle: Transform3D = shin*driver.ankles[i].transform
        _set_joint("Thigh"+suffix,thigh.basis,thigh.origin)
        _set_joint("Shin"+suffix,shin.basis,shin.origin)
        _set_joint("Boot"+suffix,ankle.basis,ankle.origin)
        var shoulder: Vector3 = pelvis+rise+chest*(rest["UpperArm"+suffix]-_pelvis)
        if i==1:
            shoulder += chest*Vector3(-.012,.037,.025)*overhead
        _arm(i,suffix,shoulder,chest,gait,weight,breath,pace+.50*sprint)
    smoke.pose(idle,hands,_arms[0].wrist,_arms[1].wrist)

# Compensate the movement of the neck during a fixation. Both eyes look
# toward the same point, each from its own spherical pivot.
func _eyes(origin: Vector3, head: Basis) -> void:
    var aim := gaze.focus.angle
    var forward := Basis.from_euler(Vector3(aim.y,aim.x,0.0))*Vector3.FORWARD
    var center: Vector3 = origin+head*((rest.EyeL+rest.EyeR)*.5-rest.Head)
    var spot := center+forward*10.0
    if gaze.target.is_finite():
        var span := clampf(to_local(gaze.target).distance_to(Gaze.EYE_LINE),1.5,24.0)
        spot = Gaze.EYE_LINE+forward*span
    for key in ["EyeL","EyeR"]:
        var pivot: Vector3 = origin+head*(rest[key]-rest.Head)
        var axis := head.transposed()*(spot-pivot)
        var azimuth := clampf(atan2(-axis.x,-axis.z),-.339,.339)
        var elevation := clampf(atan2(axis.y,Vector2(axis.x,axis.z).length()),-.194,.166)
        _set_joint(key,head*Basis.from_euler(Vector3(elevation,azimuth,0)),pivot)

func _arm(i: int,suffix: String,shoulder: Vector3,chest: Basis,gait: float,weight: float,breath: float,fast: float) -> void:
    var side := -1.0 if i==0 else 1.0
    var phase := gait+float(i)*PI
    var swing := cos(phase-.39)*weight
    var ease := presence.settle*(.018*side-.024*presence.load_side)
    var reach := -.066-.05*weight-swing*.238+.008*breath+ease
    var flex := .27+.13*weight-swing*.086-.02*breath
    # Let the elbows travel outside the side pouches, with wrists relaxing
    # back toward the hips. Ease the upper arms in as they swing behind the kit.
    var flare := .374 - .068*smoothstep(.1,.36,-reach)
    var arm := chest*Basis.from_euler(Vector3(reach,side*.048,side*flare))
    var forearm := chest*Basis.from_euler(Vector3(reach+flex,side*.085,-side*.098))
    if run>.001:
        # First two stride harmonics fitted to CMU 16_35 and 16_45.
        # The elbow folds on the drive and opens at the trailing hip.
        var c := cos(phase)
        var s := sin(phase)
        var pump := -.492-.181*c+.295*s-.031*cos(2.*phase)+.034*sin(2.*phase)
        var bend_angle := 1.77-.093*c+.173*s-.135*sin(2.*phase)
        pump = lerpf(-.517-.124*c+.234*s,pump,fast)
        bend_angle = lerpf(1.694+.044*c+.093*s-.045*sin(2.*phase),bend_angle,fast)
        pump += maxf(0.0,fast-1.0)*(.18*s-.077*c)
        var spine := chest.get_euler()
        var plane := Basis(Vector3.UP,spine.y*.59)*Basis(Vector3.BACK,spine.z*.68)
        var drive := plane*Basis.from_euler(Vector3(pump,side*.06,side*(.38-.09*smoothstep(.38,.76,-pump))))
        var sweep := plane*Basis.from_euler(Vector3(pump+bend_angle,side*(.103-.085*c+.118*s),side*.026))
        arm = arm.slerp(drive,run)
        forearm = forearm.slerp(sweep,run)
    var free_elbow: Vector3 = shoulder+arm*(rest["Forearm"+suffix]-rest["UpperArm"+suffix])
    var wrist: Vector3 = free_elbow+forearm*(rest["Hand"+suffix]-rest["Forearm"+suffix])
    var hand := Transform3D(forearm*Basis(Vector3.RIGHT,-0.06*weight*sin(gait+i*PI)),wrist)
    var ik := _arms[i]
    if hands.influence[i]>.0001:
        ik.solve(shoulder,free_elbow,hand,hands.targets[i],hands.poles[i],hands.influence[i])
    else:
        # A small outward bias on the support elbow in low carry keeps the
        # sleeve clear of the strap without moving either grip target.
        var pole: Vector3 = kit.motion.poles[i]
        if i == 0:
            pole.x -= .085*smoothstep(2.12,2.4,kit.motion.time)*(1.0-run)
        ik.solve(shoulder,free_elbow,hand,kit.wrists[i],chest*pole,kit.motion.weights[i])
    var upper_axis := (ik.elbow-shoulder).normalized()
    var lower_axis := (ik.wrist.origin-ik.elbow).normalized()
    if hands.influence[i]>.001:
        # Relax the wrist between contacts. Keep the cigarette filter,
        # lighter and sling sockets fixed while they are being used.
        var locked := hands.drag if i==1 else smoothstep(1.40,1.95,idle.age)*(1.0-smoothstep(2.84,3.55,idle.age))
        locked = maxf(locked,hands.pickup[i])
        if idle.action==Idle.Action.KIT:
            locked = idle.squeeze
        var axis := ik.wrist.basis*Vector3.DOWN
        var excess := maxf(0.0,axis.angle_to(lower_axis)-.455)
        if excess>.0001:
            var hinge := axis.cross(lower_axis).normalized()
            ik.wrist.basis = Basis(hinge,excess*(1.0-locked))*ik.wrist.basis
    # Use the palm roll for skin at the wrist. The sweater follows the
    # hinge separately, so the hem keeps its volume as the wrist turns.
    var shoulder_turn := Quaternion(chest*Vector3.DOWN,upper_axis)
    var bend := Quaternion(upper_axis,lower_axis)
    var cap_lift := 0.0
    if i==1 and hands.influence[i]<=.0001:
        # As the humerus points up, shortest-arc rotation from rest
        # spins the sleeve. Swing out to the side before lifting it.
        var t := kit.motion.time
        var raised := smoothstep(.125,.367,t)*(1.0-smoothstep(.815,1.101,t))
        if raised>0.0:
            var out := Quaternion(-chest.y,chest.x)
            var lift := Quaternion(chest.x,upper_axis)*out
            shoulder_turn = shoulder_turn.slerp(lift,raised)
            cap_lift = .18*smoothstep(.23,.49,t)*(1.0-smoothstep(.76,.969,t))
            # The free hand follows the bend plane until the fingers
            # reach the wood. Then the grip sets the wrist orientation.
            var free := smoothstep(.125,.248,t)*(1.0-smoothstep(.406,.624,t))
            if free>0.0 and absf(upper_axis.dot(lower_axis))<.9999:
                var hinge := upper_axis.cross(lower_axis).normalized()
                var roll := lerpf(.34,1.05,smoothstep(.185,.514,t))
                var palm := Basis(hinge,-lower_axis,hinge.cross(-lower_axis))
                var flexion := .155*smoothstep(.244,.416,t)
                palm = Basis(hinge,flexion)*Basis(lower_axis,roll)*palm
                ik.wrist.basis = ik.wrist.basis.slerp(palm,free)
    arm = Basis(shoulder_turn)*chest
    forearm = Basis(Quaternion(ik.wrist.basis*Vector3.DOWN,lower_axis))*ik.wrist.basis
    _set_joint("UpperArm"+suffix,arm,shoulder)
    _set_joint("Forearm"+suffix,forearm,ik.elbow)
    _set_joint("Hand"+suffix,ik.wrist.basis,ik.wrist.origin)
    # Carry the knit over the elbow independently of wrist pronation.
    var cap := Basis(Quaternion.IDENTITY.slerp(shoulder_turn,.52+cap_lift))*chest
    var crease := Basis(Quaternion.IDENTITY.slerp(bend,.5))*arm
    _set_joint("Shoulder"+suffix,cap,shoulder)
    _set_joint("Elbow"+suffix,crease,ik.elbow)
    _set_joint("Sleeve"+suffix,Basis(bend)*arm,ik.elbow)
