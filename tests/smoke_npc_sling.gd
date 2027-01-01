extends SceneTree
## Protect the walking-lab transfer, including reversal and a paused inspection.
var errors: Array[String] = []
var frames := 0
var max_offset := 0.0
var max_angle := 0.0
var max_stretch := 0.0
var max_hand_turn := 0.0
var max_weapon_turn := 0.0
var previous: Array[Transform3D] = []
var worst := ""

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> void:
    if not ok and not errors.has(message):
        errors.append(message)
        push_error(message)

func press(lab: Node3D,key: Key) -> void:
    var event := InputEventKey.new()
    event.pressed = true
    event.keycode = key
    lab._unhandled_key_input(event)

func toggle(lab: Node3D) -> void:
    var state: Transform3D = lab.patrol.kit.rifle.transform
    var t: float = lab.patrol.kit.motion.time
    var phase: float = lab.phase
    press(lab,KEY_C)
    check(state.is_equal_approx(lab.patrol.kit.rifle.transform),"rifle popped on input")
    check(lab.patrol.kit.motion.time==t and phase==lab.phase,"C changed clock")

func tick(lab: Node3D,dt: float) -> void:
    lab._advance(dt)
    frames += 1
    var kit = lab.patrol.kit
    var move = kit.motion
    var rig: Skeleton3D = lab.patrol.rig
    var prop: Transform3D = kit.rifle.transform
    check(prop.is_finite() and kit.buckle.transform.is_finite(),"invalid prop transform")
    check(kit.webbing.get_surface_count()==1,"missing sling")
    if move.time>.65 and move.time<move.DURATION:
        check(maxf(move.shoulder,move.support)>=.999,"unsupported transfer")
    var now: Array[Transform3D] = [prop]
    for i in 2:
        var side := "L" if i==0 else "R"
        var upper := rig.get_bone_global_pose(rig.find_bone("UpperArm"+side))
        var elbow := rig.get_bone_global_pose(rig.find_bone("Forearm"+side))
        var hand := rig.get_bone_global_pose(rig.find_bone("Hand"+side))
        now.append(hand)
        check(hand.is_finite() and elbow.is_finite(),"invalid arm transform")
        max_stretch = maxf(max_stretch,absf(upper.origin.distance_to(elbow.origin)-.275))
        max_stretch = maxf(max_stretch,absf(elbow.origin.distance_to(hand.origin)-.267))
        var strength: float = move.support if i==0 else maxf(move.shoulder,move.stock)
        if strength>=.99999:
            var contact = kit.grips.support if i==0 else (kit.grips.stock if move.stock>0.0 else kit.grips.shoulder)
            var goal: Transform3D = contact.target(prop)
            max_offset = maxf(max_offset,hand.origin.distance_to(goal.origin))
            max_angle = maxf(max_angle,goal.basis.get_rotation_quaternion().angle_to(hand.basis.get_rotation_quaternion()))
    if not previous.is_empty():
        for i in 3:
            var amount := previous[i].basis.get_rotation_quaternion().angle_to(now[i].basis.get_rotation_quaternion())/dt
            if i==0:
                max_weapon_turn = maxf(max_weapon_turn,amount)
            elif amount>max_hand_turn:
                worst = "pace %s time %.4f dt %.4f side %s" % [lab.pace,move.time,dt,i]
                max_hand_turn = amount
    previous=now

func _run() -> void:
    var lab = load("res://dev/labs/threat/threat.tscn").instantiate()
    root.add_child(lab)
    lab.set_physics_process(false)
    var motion = lab.patrol.kit.motion
    for hz in [30,60,120]:
        var dt := 1.0/float(hz)
        for pace in 5:
            lab.pace = pace
            previous.clear()
            for j in hz:
                tick(lab,dt)
            var start_phase: float = lab.phase
            for back in [true,false]:
                toggle(lab)
                for j in 3*hz:
                    tick(lab,dt)
                check(motion.time==(0.0 if back else motion.DURATION),"did not finish")
            if pace>0:
                check(lab.phase!=start_phase and lab.velocity.length()>.9,"interrupted stride")
    press(lab,KEY_SPACE)
    toggle(lab)
    lab._physics_process(.25)
    check(motion.time==motion.DURATION,"moved while paused")
    press(lab,KEY_N)
    check(motion.time<motion.DURATION,"step did not advance")
    for n in 3:
        press(lab,KEY_V)
        check(lab.view==(n+1)%3 and lab.get_viewport().get_camera_3d().global_transform.is_finite(),"inspection camera")
    press(lab,KEY_SPACE)
    previous.clear()
    for count in [20,12,56,8,39,24,49,11,21,160]:
        for j in count:
            tick(lab,1./60.)
        toggle(lab)
    check(max_stretch<.0001,"arm stretch")
    check(max_offset<.0001 and max_angle<.002,"lost grip")
    check(max_weapon_turn<10.0 and max_hand_turn<24.0,"rotation discontinuity")
    print("Sling frames ",frames," wrist mm ",max_offset*1000.0," / angle ",max_angle,
        " / stretch mm ",max_stretch*1000.0," / rad/s ",max_weapon_turn," ",max_hand_turn," ",worst," / errors ",errors)
    lab.free()
    quit(int(not errors.is_empty()))
