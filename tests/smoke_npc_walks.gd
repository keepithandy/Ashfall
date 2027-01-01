extends SceneTree
## Exercise the same motor, pose and lab controls used by the playable preview.
const Motor = preload("res://scripts/levels/npc_locomotion.gd")
const Lab = preload("res://dev/labs/threat/threat.tscn")
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, description: String) -> void:
    if not ok:
        failures.append(description)

func press(lab: Node, key: Key) -> void:
    var event := InputEventKey.new()
    event.keycode = key
    event.pressed = true
    lab._unhandled_key_input(event)

func check_posture(actor: Node3D, hz: int) -> void:
    var dt := 1.0/hz
    actor.reset_pose()
    var stance_peak := 0.0
    var swing_peak := 0.0
    var toe_gap := INF
    var max_lean := 0.0
    var stride := Motor.spacing(Motor.RELAXED)
    var double_support := 0
    var samples := 0
    for i in hz*4:
        var steps := i*dt*Motor.RELAXED/stride
        var phase := fposmod(steps,2.0)
        actor.animate(dt,Motor.RELAXED,false,false,floori(steps),
            fposmod(steps,1.0)*Motor.CONTACT_SPACING,false,-1.0,0.0,0.0,Vector3.FORWARD*Motor.RELAXED*dt)
        if i<hz:
            continue
        samples += 1
        var lean: float = actor.head.global_position.z-actor.torso.global_position.z
        max_lean = maxf(max_lean,absf(lean))
        var knee := -rad_to_deg(actor.shins[0].rotation.x)
        if phase<0.6:
            stance_peak = maxf(stance_peak,knee)
        elif phase>1.21:
            swing_peak = maxf(swing_peak,knee)
        var grounded := 0
        for i_foot in 2:
            var ankle: Node3D = actor.ankles[i_foot]
            var toe := ankle.to_global(Vector3(0,-0.0675,-0.178)).y
            var heel := ankle.to_global(Vector3(0,-0.0675,0.092)).y
            check(minf(toe,heel)>-0.001,"boot clear of floor")
            if minf(toe,heel)<0.0005:
                grounded += 1
            if i_foot==0 and phase>=1.56 and phase<=1.68:
                toe_gap = minf(toe_gap,toe)
        if grounded==2:
            double_support += 1
        check(grounded>0,"walk has no flight phase")
    var overlap := float(double_support)/samples
    print("%d Hz | load %.1f deg | swing %.1f deg | toe %.1f mm | double support %.1f%% | neck offset %.1f mm" % [
        hz,stance_peak,swing_peak,toe_gap*1000.0,overlap*100.0,max_lean*1000.0])
    check(max_lean<0.015,"upright walk")
    check(stance_peak>12.0 and stance_peak<25.0,"load response")
    check(swing_peak>53.0 and swing_peak<67.0,"swing flexion")
    check(toe_gap>0.010 and toe_gap<0.032,"toe passes low in swing")
    check(overlap>0.14 and overlap<0.29,"weight transfer overlap")
    actor.reset_pose()
    check(absf(actor.head.global_position.z-actor.torso.global_position.z)<0.012,"upright idle")
    check(absf(rad_to_deg(actor.shins[0].rotation.x))<9.0,"soft standing knee")


func _run() -> void:
    for hz in [30,60,120]:
        var dt := 1.0/float(hz)
        var yaw := 0.0
        var v := Vector3.ZERO
        var distance := 0.0
        for i in hz*2:
            var last := yaw
            yaw = Motor.facing(yaw,Vector3.BACK,dt)
            check(absf(angle_difference(last,yaw))<=5.301*dt,"turn rate bound")
            v = Motor.drive(v,Vector3.BACK,yaw,Motor.RUN,dt)
            if i==0:
                check(v.is_zero_approx(),"brake before reversal")
            distance += v.length()*dt
        check(absf(v.length()-Motor.RUN)<0.001,"reach full pace")
        print("turn + sprint at ",hz," Hz = ",distance," m")
    var lab = Lab.instantiate()
    root.add_child(lab)
    lab.set_physics_process(false)
    for hz in [30,60,120]:
        check_posture(lab.actor,hz)
    var dt := 1.0/60.0
    for i in 120:
        lab._advance(dt)
    check(lab.contacts>=3,"default walk contacts")
    press(lab,KEY_SPACE)
    var prior: float = lab.actor.pose_clock
    lab._physics_process(dt)
    check(lab.actor.pose_clock==prior,"pause")
    press(lab,KEY_N)
    check(lab.actor.pose_clock>prior and not lab.playing,"single step")
    press(lab,KEY_S)
    press(lab,KEY_SPACE)
    prior = lab.actor.pose_clock
    lab._physics_process(dt)
    check(is_equal_approx(lab.actor.pose_clock-prior,dt*0.25),"quarter speed")
    press(lab,KEY_T)
    for key in [KEY_2,KEY_3,KEY_4,KEY_5]:
        press(lab,key)
        var extent := Vector3.ZERO
        var max_slip := 0.0
        var max_bob := 0.0
        var previous_y: float = lab.actor.torso.position.y
        for i in 900:
            var index: int = lab.actor.support_foot
            var foot: Vector3 = lab.actor.ankles[index].global_position
            lab._advance(dt)
            extent = extent.max(lab.carrier.position.abs())
            var y: float = lab.actor.torso.position.y
            max_bob = maxf(max_bob,absf(y-previous_y))
            previous_y = y
            if index==lab.actor.support_foot and lab.phase<(0.38 if key==KEY_5 else 0.6):
                var drift: Vector3 = lab.actor.ankles[index].global_position-foot
                max_slip = maxf(max_slip,Vector2(drift.x,drift.z).length())
        print("pace ",lab.pace," extent ",extent," max hip change ",max_bob," midstance drift ",max_slip)
        check(extent.x>3.0 and extent.x<5.0 and extent.z>1.5 and extent.z<3.0,"figure eight bounds")
        check(max_bob<0.055,"smooth vertical motion")
        check(max_slip<0.035,"support holds through turn")
    press(lab,KEY_P)
    for i in 60:
        lab._advance(dt)
    check(lab.velocity.is_zero_approx() and lab.actor.pose_state=="idle","settle at rest")
    press(lab,KEY_T)
    check(lab.mode==lab.Route.STEER,"manual route")
    press(lab,KEY_2)
    lab._advance(dt)
    check(lab.velocity.is_zero_approx(),"free walk waits for input")
    var arrow := InputEventKey.new()
    arrow.keycode = KEY_RIGHT
    arrow.pressed = true
    Input.parse_input_event(arrow)
    Input.flush_buffered_events()
    for i in 120:
        lab._advance(dt)
    var right: Vector3 = lab.get_node("Orbit").global_basis.x
    check(lab.carrier.position.dot(right)>2.4,"free walk follows camera right")
    arrow = arrow.duplicate()
    arrow.pressed = false
    Input.parse_input_event(arrow)
    Input.flush_buffered_events()
    for i in 60:
        lab._advance(dt)
    check(lab.velocity.is_zero_approx(),"free walk brakes after release")
    press(lab,KEY_T)
    check(lab.mode==lab.Route.TREADMILL,"return to treadmill")
    press(lab,KEY_R)
    check(lab.mode==lab.Route.TURNS,"turn practice")
    press(lab,KEY_R)
    check(lab.mode==lab.Route.TREADMILL,"exit turn practice")
    var normal := Vector3(0.2,1.0,-0.12).normalized()
    for i in 60:
        lab.actor.animate(dt,0.0,false,false,0,0.0,false,-1.0,0.0,0.0,Vector3.ZERO,normal)
    for ankle in lab.actor.ankles:
        var local: Transform3D = lab.actor.global_transform.affine_inverse()*ankle.global_transform
        check(local.basis.y.dot(normal)>0.999,"slope alignment")
        check(absf(normal.dot(local.origin)-0.0675)<0.005,"slope height")
    lab.actor.reset_pose()
    lab.actor.floor_sample = func(foot: Vector3,_fallback: float) -> float:
        return 0.18 if foot.x>0.0 else 0.0
    for i in 30:
        lab.actor.animate(dt,0.0,false,false)
    var rise: float = lab.actor.ankles[1].global_position.y-lab.actor.ankles[0].global_position.y
    check(absf(rise-0.18)<0.003,"one boot on a raised tread")
    lab.actor.floor_sample = Callable()
    lab.actor.reset_pose()
    check(absf(lab.actor.ankles[0].global_position.y-lab.actor.ankles[1].global_position.y)<0.001,"restart clears uneven stance")
    var start_height: float = lab.actor.torso.position.y
    lab.actor.absorb_step(0.17)
    lab.actor.animate(dt,0.0,false,false)
    var lift: float = lab.actor.torso.position.y+0.17-start_height
    check(lift>=0.0 and lift<0.04,"curb does not pop the torso")
    for i in 30:
        lab.actor.animate(dt,0.0,false,false)
    check(absf(lab.actor.torso.position.y-start_height)<0.01,"pelvis settles on landing")
    lab.free()
    print("NPC WALKS ", "PASS" if failures.is_empty() else str(failures.slice(0,10)))
    quit(0 if failures.is_empty() else 1)
