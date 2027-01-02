extends SceneTree
## Run with --headless --script res://tests/smoke_patrol_motion.gd
## Sample the visible joints, the soles and the input path of NPC model Walks.
var errors: Array[String] = []
var frames := 0
var hz := 60
var lab: Node3D

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, reason: String) -> void:
    var message := "%d Hz  %s" % [hz,reason]
    if not ok and not errors.has(message):
        errors.append(message)
        push_error(message)

func key(code: Key, down := true) -> void:
    var e := InputEventKey.new()
    e.keycode = code
    e.pressed = down
    lab._unhandled_key_input(e)

func pose(joint: String) -> Transform3D:
    return lab.patrol.rig.get_bone_global_pose(lab.patrol.joints[joint])

func advance(seconds: float) -> void:
    for i in roundi(seconds*hz):
        frames += 1
        lab._advance(1.0/hz)

func reset() -> void:
    key(KEY_R)
    if lab.mode==lab.Route.TURNS:
        key(KEY_R)
    key(KEY_1)

func looks() -> void:
    reset()
    var gaze = lab.patrol.gaze
    advance(.3)
    key(KEY_B)
    check(lab.view==3 and lab.detail.current,"face inspection")
    key(KEY_Q)
    advance(1.0/30.0)
    check(pose("EyeL").basis.get_euler().y>.14 and absf(pose("Head").basis.get_euler().y)<.05,
        "eyes move before the head")
    advance(.18)
    check(gaze.head.angle.x>.18 and absf(gaze.ribs.angle.x)<.11,"head leads the chest")
    advance(1.1)
    check(gaze.head.angle.x>.72 and gaze.ribs.angle.x>.17,"held side check")
    key(KEY_E)
    key(KEY_Q,false)
    advance(1.32)
    check(gaze.head.angle.x<-.73 and gaze.ribs.angle.x<-.17,"opposite key takes over")
    key(KEY_E,false)
    advance(.67)
    check(absf(gaze.head.angle.x)<.07,"release returns forward")
    key(KEY_Q)
    key(KEY_Q,false)
    advance(.64)
    check(gaze.head.angle.x>.72,"a tap completes its look")
    key(KEY_SPACE)
    var head := pose("Head")
    var eye := pose("EyeR")
    var chest := pose("Chest")
    var breath: float = lab.patrol.presence.breath
    for code: Key in [KEY_B,KEY_V,KEY_V,KEY_B,KEY_B]:
        key(code)
        lab._physics_process(.21)
    check(head.is_equal_approx(pose("Head")) and eye.is_equal_approx(pose("EyeR"))
        and chest.is_equal_approx(pose("Chest")) and breath==lab.patrol.presence.breath,
        "paused camera changes preserve gaze and breathing")
    key(KEY_SPACE)

func idle() -> void:
    reset()
    # Isolate quiet balance. smoke_patrol_idle checks deliberate footwork.
    lab.idle.automatic = false
    advance(.1)
    var left := pose("BootL")
    var right := pose("BootR")
    var max_load := -1.0
    var min_load := 1.0
    var closed := 0.0
    var looks_left := false
    var looks_right := false
    for i in hz*32:
        advance(1.0/hz)
        var load_x := pose("Pelvis").origin.x
        min_load = minf(min_load,load_x)
        max_load = maxf(max_load,load_x)
        closed = maxf(closed,lab.patrol.gaze.blink)
        looks_left = looks_left or lab.patrol.gaze.head.angle.x>.38
        looks_right = looks_right or lab.patrol.gaze.head.angle.x<-.38
        check(left.origin.distance_to(pose("BootL").origin)<.00005
            and right.origin.distance_to(pose("BootR").origin)<.00005,"standing foot lock")
    check(min_load<-.012 and max_load>.012 and max_load-min_load<.06,"alternate resting hips")
    check(looks_left and looks_right and closed>.94,"idle glances and blink")
    check(lab.patrol.presence.load_side>.4,"right side loaded before launch")
    lab.idle.automatic = true
    key(KEY_5)
    advance(1.0/hz)
    check(lab.actor.support_foot==1 and lab.steps.boots[1].planted,"start on the loaded boot")

func run_and_stop() -> void:
    if not lab.patrol.kit.motion.slung:
        key(KEY_C)
    advance(3.0)
    var near := INF
    var far := -INF
    var flight := 0
    var steps: int = lab.contacts
    var last_knee: float = lab.actor.shins[0].rotation.x
    for i in hz*3:
        advance(1.0/hz)
        var reach := pose("HandL").origin.z-pose("Pelvis").origin.z
        near = minf(near,reach)
        far = maxf(far,reach)
        var knee: float = lab.actor.shins[0].rotation.x
        check(absf(knee-last_knee)*hz<14.0,"running knee speed")
        last_knee = knee
        if not lab.steps.boots[0].planted and not lab.steps.boots[1].planted:
            flight += 1
    check(far-near>.15 and far-near<.29,"compact free arm swing")
    check(lab.contacts-steps in [9,10] and flight>hz/2,"run cadence and flight")
    var effort: float = lab.patrol.presence.effort
    key(KEY_1)
    for i in hz*2:
        var x := pose("Pelvis").origin.x
        advance(1.0/hz)
        check(absf(pose("Pelvis").origin.x-x)*hz<.5,"continuous braking load")
    check(effort>.88 and lab.patrol.presence.effort>.28 and lab.patrol.presence.effort<effort,
        "breathing slows after running")
    check(lab.steps.stepping<0 and lab.steps.boots[0].planted and lab.steps.boots[1].planted,
        "gather both feet after braking")

func turn_and_listen() -> void:
    reset()
    key(KEY_5)
    key(KEY_R)
    advance(2.13)
    check(absf(lab.carrier.rotation.y)<.01 and lab.patrol.gaze.head.angle.x<-.26,
        "look into corner before steering")
    advance(5.0)
    var lead: float = lab.patrol.gaze.head.angle.x
    advance(.22)
    check(absf(lead)>.29 and lead*lab.carrier.rotation.y>0.0,"look into reversal")
    key(KEY_Q)
    for i in hz*2:
        advance(1.0/hz)
        check(absf(lab.patrol.gaze.head.angle.x)<1.0,"neck travel through a held turn")
    key(KEY_Q,false)
    reset()
    advance(.4)
    key(KEY_E)
    advance(.4)
    key(KEY_H)
    var source: Vector3 = lab.cue.player.global_position
    advance(.49)
    check(lab.patrol.gaze.target==source and lab.patrol.gaze.focus.angle.x>.52,
        "noise interrupts intentional look")
    key(KEY_E,false)
    advance(.62)
    var eye: Transform3D = lab.patrol.global_transform*pose("EyeR")
    check((-eye.basis.z).angle_to(source-eye.origin)<.066,"fixation during a planted pivot")
    advance(2.5)
    var revisit := false
    for i in hz*5:
        advance(1.0/hz)
        revisit = revisit or (not lab.cue.active and lab.patrol.gaze.target==source)
    check(revisit and lab.patrol.kit.motion.slung,"recheck a remembered sound without drawing")

# A sidestep out of a corner used to reproject the boot to the other
# side in one frame. Test the visible ankle across both directions.
func corners() -> void:
    for mode in [lab.Route.TURNS,lab.Route.CIRCUIT]:
        for pace in [2,3,4,5]:
            reset()
            key(KEY_R if mode==lab.Route.TURNS else KEY_T)
            lab.pace = pace
            var last := Vector2(pose("BootL").origin.x,pose("BootR").origin.x)
            for i in hz*10:
                advance(1.0/hz)
                var feet := Vector2(pose("BootL").origin.x,pose("BootR").origin.x)
                var side := (feet-last).abs()*hz
                check(maxf(side.x,side.y)<4.3,"lateral boot speed on turns")
                check(pose("Pelvis").origin.y>.795,"hip support through hard turns")
                if lab.velocity.length()<1.72:
                    check(lab.steps.boots[0].planted or lab.steps.boots[1].planted,
                        "retain support at walking speed")
                last = feet

func opening(seed_value: int) -> Vector3:
    lab.motion_seed = seed_value
    reset()
    var result := Vector3(lab.patrol.presence.breath,0.0,0.0)
    for tick in 4*hz:
        advance(1.0/hz)
        if result.y==0.0 and lab.patrol.gaze.target.is_finite():
            result.y = (tick+1.0)/hz
        if result.z==0.0 and absf(lab.patrol.presence.load_side)>.04:
            result.z = (tick+1.0)/hz
    return result

func variations() -> void:
    var first := opening(19)
    var minimum := first
    var maximum := first
    for value in [1,2,3,4,203]:
        var sample := opening(value)
        minimum = minimum.min(sample)
        maximum = maximum.max(sample)
    check(first==opening(19),"repeatable seeded take")
    var spread := maximum-minimum
    check(spread.x>.75 and spread.y>1.0 and spread.z>.4,
        "varied breathing, first glance and weight shift across actors")
    lab.motion_seed = 0

func open_lab() -> void:
    lab = load("res://dev/labs/threat/threat.tscn").instantiate()
    root.add_child(lab)
    lab.set_physics_process(false)

func _run() -> void:
    for rate: int in [30,60,120]:
        hz = rate
        open_lab()
        looks()
        idle()
        run_and_stop()
        turn_and_listen()
        corners()
        variations()
        lab.free()
    print("Patrol motion / 30, 60, 120 Hz / %d frames / %d failures" % [frames,errors.size()])
    quit(0 if errors.is_empty() else 1)
