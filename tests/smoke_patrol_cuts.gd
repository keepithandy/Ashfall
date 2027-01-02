extends SceneTree
## Check camera-relative steering as well as the repeated running drill.
## The target can get past this patrol while he commits to a hard cut.
var lab: Node3D
var failures: Array[String] = []
var hz := 60
var direction := 0
var frames := 0
var largest_slide := 0.0
var peak_hip := 0.0
var minimum_hip := 1.0
var peak_knee := 0.0
var last: Array[Vector3] = []
var previous_knee := Vector2.ZERO
var previous_hip := .94
var knee_gap := INF
var boot_gap := INF

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> void:
    var tag := "%d Hz  %s" % [hz,message]
    if not ok and not failures.has(tag):
        failures.append(tag)
        push_error(tag)

func key(code: Key,down := true) -> InputEventKey:
    var e := InputEventKey.new()
    e.keycode = code
    e.physical_keycode = code
    e.pressed = down
    return e

func steer(value: int) -> void:
    var arrows := [KEY_UP,KEY_RIGHT,KEY_DOWN,KEY_LEFT]
    for i in 4:
        var bit := 1<<i
        if bool(direction&bit)!=bool(value&bit):
            Input.parse_input_event(key(arrows[i],bool(value&bit)))
    Input.flush_buffered_events()
    direction = value

func tick() -> void:
    var step := 1.0/hz
    lab._advance(step)
    frames += 1
    var sole: Array[Vector3] = []
    var knee := Vector2(lab.actor.shins[0].rotation.x,lab.actor.shins[1].rotation.x)
    var y: float = (lab.actor.legs[0].position.y+lab.actor.legs[1].position.y)*.5
    minimum_hip = minf(minimum_hip,y)
    if not last.is_empty():
        var delta := (knee-previous_knee).abs()
        peak_knee = maxf(peak_knee,maxf(delta.x,delta.y)*hz)
        peak_hip = maxf(peak_hip,absf(y-previous_hip)*hz)
    previous_knee = knee
    previous_hip = y
    var left: Vector3 = lab.actor.shins[0].global_position
    var right: Vector3 = lab.actor.shins[1].global_position
    knee_gap = minf(knee_gap,left.distance_to(right))
    left = lab.actor.ankles[0].global_position
    right = lab.actor.ankles[1].global_position
    boot_gap = minf(boot_gap,left.distance_to(right))
    for ankle: Node3D in lab.actor.ankles:
        for z: float in [-.178,.092]:
            var point := ankle.to_global(Vector3(0,-.0675,z))
            if not last.is_empty():
                var prior := last[sole.size()]
                if absf(prior.y)<.0001 and absf(point.y)<.0001:
                    largest_slide = maxf(largest_slide,prior.distance_to(point))
            sole.append(point)
    last = sole
    check(lab.carrier.transform.is_finite() and lab.velocity.is_finite(),"valid turn")
    var kit = lab.patrol.kit
    if not kit.motion.slung:
        for j in 2:
            var wrist: Transform3D = lab.patrol._arms[j].wrist
            check(wrist.origin.distance_to(kit.wrists[j].origin)<.0005,"rifle grip through turn")

func free_cut(pace: int,back: bool,side: int) -> void:
    lab._unhandled_key_input(key(KEY_R))
    if lab.mode==lab.Route.TURNS:
        lab._unhandled_key_input(key(KEY_R))
    lab.get_node("Orbit").frame(Vector3.UP*.9,4.55,0.0,6.0)
    lab.mode = lab.Route.STEER
    lab._unhandled_key_input(key(KEY_6 if pace==5 else KEY_5))
    var motion = lab.patrol.kit.motion
    motion.slung = back
    motion.time = 0.0 if back else motion.DURATION
    last.clear()
    steer(1)
    for i in hz*2:
        tick()
    var cruise: float = lab.SPEEDS[pace]
    var sign_x := 1.0 if side==2 else -1.0
    check(absf(lab.velocity.length()-cruise)<.01,"reach selected pace")
    var from: Vector3 = lab.carrier.position
    steer(side)
    var slowest := INF
    var outbound := 0.0
    var time_to_corner := INF
    for i in hz*2:
        tick()
        slowest = minf(slowest,lab.velocity.length())
        outbound = maxf(outbound,from.z-lab.carrier.position.z)
        if lab.velocity.normalized().x*sign_x>.95:
            time_to_corner = minf(time_to_corner,(i+1.0)/hz)
    check(outbound>.64 and outbound<2.95 and time_to_corner>=.35 and time_to_corner<1.16,
        "corner allows overshoot and recovery")
    check(absf(lab.trail.overshoot-outbound)<.002,"corner marker measures actual carrier")
    check(slowest>cruise*.39 and slowest<cruise*.81,"moving corner costs speed")
    from = lab.carrier.position
    steer(8 if side==2 else 2)
    var minimum := INF
    var overrun := 0.0
    var time_to_reverse := INF
    var rebuilt := INF
    var opposite := false
    for i in hz*3:
        tick()
        minimum = minf(minimum,lab.velocity.length())
        overrun = maxf(overrun,sign_x*(lab.carrier.position.x-from.x))
        if lab.velocity.length()<2.4:
            check(lab.patrol.run>.61,"arms stay engaged through the braking step")
        if lab.velocity.normalized().x*sign_x<-.95:
            opposite = true
            time_to_reverse = minf(time_to_reverse,(i+1.0)/hz)
            if lab.velocity.length()>.93*cruise:
                rebuilt = minf(rebuilt,(i+1.0)/hz)
    check(absf(lab.trail.overshoot-overrun)<.002,"reversal marker measures actual carrier")
    check(opposite and minimum>=1.0 and minimum<slowest,"run through a full reversal")
    check(overrun>.68 and overrun<3.2 and time_to_reverse>.61 and time_to_reverse<1.55,
        "limited reversing agility")
    check(rebuilt>time_to_reverse+.26 and rebuilt<2.8,"recovery takes time")
    if hz==60 and side==2:
        print("pace %.2f / slung %s / corner %.2f m/s, %.2f m past / reversal %.2f m/s, %.2f m past, %.2f s to turn, %.2f s to recover" % [
            cruise,back,slowest,outbound,minimum,overrun,time_to_reverse,rebuilt])
    # Several direction changes in quick succession should not produce
    # an instant about-face, stop the run or stall the next true stop.
    for bits: int in [1,2,8,2,1,4,1,3,4,8,12,6,2]:
        steer(bits)
        for i in roundi(.219*hz):
            tick()
            check(lab.velocity.length()>1.0,"continuous pursuit on a feint")
    steer(0)
    for i in hz*2:
        tick()
    check(not lab.trail.marked and lab.trail.mesh.get_surface_count()==0,"guide clears at rest")
    check(lab.velocity.is_zero_approx() and lab.steps.stepping<0 and lab.steps.boots[0].planted and lab.steps.boots[1].planted,
        "release still brakes and plants")

func _run() -> void:
    lab = load("res://dev/labs/threat/threat.tscn").instantiate()
    root.add_child(lab)
    lab.set_physics_process(false)
    lab.idle.automatic = false
    for rate: int in [30,60,120]:
        hz = rate
        for pace in [4,5]:
            for back in [false,true]:
                for side in [2,8]:
                    free_cut(pace,back,side)
    steer(0)
    check(largest_slide<.0005,"planted points on running cuts")
    check(minimum_hip>.768 and peak_hip<1.98,"hip height during rapid changes")
    check(peak_knee<19.0,"knee bend rate")
    check(knee_gap>.122 and boot_gap>.105,"knee and ankle separation through switchbacks")
    print("Cut frames ",frames," / slip mm ",largest_slide*1000.0," / minimum hip ",minimum_hip," / peak vertical speed ",peak_hip," / knee ",peak_knee," / failures ",failures)
    lab.free()
    quit(0 if failures.is_empty() else 1)
