extends SceneTree
## Track actual outsole edges in world space. Ankle displacement alone
## counts heel and toe roll as sliding, even when the pivot is stationary.
const Motor = preload("res://scripts/levels/npc_locomotion.gd")
const Lab = preload("res://dev/labs/threat/threat.tscn")
const SOLE := [Vector3(0,-0.0675,-0.178),Vector3(0,-0.0675,0.092)]
var failures: Array[String] = []
var contacts := 0
var max_slide := 0.0
var last: Array[Vector3] = []

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> void:
    if not ok and not failures.has(message):
        failures.append(message)

func measure(lab: Node3D, belt := 0.0) -> void:
    var points: Array[Vector3] = []
    for ankle: Node3D in lab.actor.ankles:
        for offset: Vector3 in SOLE:
            var at := ankle.to_global(offset)+Vector3.FORWARD*belt
            if last.size()==4:
                var before := last[points.size()]
                if absf(before.y)<0.0001 and absf(at.y)<0.0001:
                    contacts += 1
                    max_slide = maxf(max_slide,Vector2(at.x-before.x,at.z-before.z).length())
            points.append(at)
    last = points
    check(lab.actor.torso.position.y>0.75,"no collapse during braking or reversal")

func route_test(lab: Node3D, hz: int, pace: int, mode: int) -> void:
    lab.mode = mode
    lab.velocity = Vector3.ZERO
    lab.route = 0.0
    lab.pace = pace
    lab.phase = 0.0
    lab.contacts = 0
    lab.carrier.transform = Transform3D.IDENTITY
    lab.actor.reset_pose()
    last.clear()
    var dt := 1.0/hz
    var pivot_steps := 0
    var last_foot := -1
    var pivot_lift := 0.0
    var loading := 0.0
    var brake := 0.0
    var initiation := 0.0
    var peak := 0.0
    var last_y: float = lab.actor.torso.position.y
    var lowest := 1.0
    var cut_speed := INF
    var reverse_speed := INF
    for tick in 10*hz:
        lab._advance(dt)
        measure(lab)
        var y: float = lab.actor.torso.position.y
        lowest = minf(y,lowest)
        peak = maxf(peak,absf(y-last_y)/dt)
        last_y = y
        if mode!=lab.Route.TURNS:
            continue
        if pace>=3:
            if lab.route>2.20 and lab.route<3.69:
                cut_speed = minf(cut_speed,lab.velocity.length())
            if lab.route>7.20 and lab.route<9.19:
                reverse_speed = minf(reverse_speed,lab.velocity.length())
            continue
        if lab.route>0.60 and lab.route<0.74:
            initiation = maxf(initiation,absf(lab.actor.torso.position.x))
        if lab.route>3.7 and lab.route<4.2:
            brake = maxf(brake,-lab.actor.torso.position.z)
        if lab.route>4.8 and lab.route<5.91:
            var feet = lab.actor.feet
            if feet.landed>=0:
                check(feet.landed!=last_foot,"pivot steps alternate")
                last_foot = feet.landed
                pivot_steps += 1
            if feet.stepping>=0:
                var i: int = feet.stepping
                var lift: float = lab.actor.ankles[i].global_position.y-0.0675
                pivot_lift = maxf(pivot_lift,lift)
                if lift>0.04:
                    var side := 1.0 if i==0 else -1.0
                    loading = maxf(loading,side*lab.actor.torso.position.x)
                    check(feet.boots[1-i].planted,"support stays down on pivot")
    if mode==lab.Route.TURNS and pace>=3:
        check(reverse_speed>1.0 and reverse_speed<cut_speed and cut_speed<lab.SPEEDS[pace]*.85,
            "a moving cut costs speed and a reversal costs more")
        print("cuts ",hz," Hz pace ",pace," minimum ",cut_speed," / ",reverse_speed)
    elif mode==lab.Route.TURNS:
        check(loading>0.025 and pivot_lift>0.05 and pivot_steps>=2,"lift and shift across turn")
        check(initiation>0.02 and brake>0.015,"launch and brake weight response")
        print("turns ",hz," Hz pace ",pace," height ",lowest," hip speed ",peak," pivot steps ",pivot_steps)

func stop_tests(lab: Node3D, pace: int) -> void:
    lab.mode = lab.Route.TREADMILL
    lab.carrier.transform = Transform3D.IDENTITY
    var dt := 1.0/60.0
    for trial in 36:
        lab.pace = pace
        lab.contacts = 0
        lab.phase = 0.0
        lab.velocity = Vector3.ZERO
        lab.actor.reset_pose()
        last.clear()
        var belt := 0.0
        # Start every stop from cruise. Sprint needs the extra travel time
        # implied by the same 7.8 m/s² braking limit as all other paces.
        var sprint := maxf(0.0,lab.SPEEDS[pace]-Motor.RUN)
        var cutoff := 60+trial+ceili(sprint/4.55/dt)
        for tick in cutoff+60+ceili(sprint/7.8/dt):
            if tick==cutoff:
                lab.pace = 0
            lab._advance(dt)
            belt += lab.velocity.length()*dt
            measure(lab,belt)
        for i in 2:
            var rest := Vector3(-0.116 if i==0 else 0.116,0.0675,0.02)
            check(lab.actor.ankles[i].global_position.distance_to(rest)<0.014,"return to balanced stance")
        check(absf(lab.actor.torso.position.x)<0.006,"weight centered after stop")

func slope_test(lab: Node3D) -> void:
    # Walk a continuous curve across a plane that rises along both axes.
    var normal := Vector3(0.11,1.0,-0.08).normalized()
    var speed := Motor.RELAXED
    var turn := 0.62/60.0
    var phase := 0.0
    var count := 0
    var held := 0
    var drift := 0.0
    lab.carrier.transform = Transform3D.IDENTITY
    lab.actor.reset_pose()
    for tick in 360:
        lab.carrier.rotation.y += turn
        var motion := Vector3.FORWARD*speed/60.0
        var p: Vector3 = lab.carrier.position+lab.carrier.basis*motion
        p.y = -(p.x*normal.x+p.z*normal.z)/normal.y
        lab.carrier.position = p
        phase = Motor.advance_phase(phase,motion.length(),speed,turn*60.0,tick==0)
        count += floori(phase/Motor.CONTACT_SPACING)
        phase = fmod(phase,Motor.CONTACT_SPACING)
        lab.actor.animate(1.0/60.0,speed,false,false,count,phase,false,-1.0,0.0,turn,
            motion,lab.carrier.basis.transposed()*normal)
        var points: Array[Vector3] = []
        for ankle: Node3D in lab.actor.ankles:
            for offset: Vector3 in SOLE:
                var point := ankle.to_global(offset)
                if tick>60:
                    var before := last[points.size()]
                    if absf(normal.dot(point))<0.0001 and absf(normal.dot(before))<0.0001:
                        held += 1
                        drift = maxf(drift,point.distance_to(before))
                points.append(point)
        last = points
    print("Slope contacts ",held," max displacement mm ",drift*1000.0)
    check(held>150 and drift<0.0005,"planted edge on incline")


func _run() -> void:
    var lab = Lab.instantiate()
    root.add_child(lab)
    lab.set_physics_process(false)
    for pace in range(1,lab.SPEEDS.size()):
        for hz in [30,60,120]:
            route_test(lab,hz,pace,lab.Route.CIRCUIT)
            route_test(lab,hz,pace,lab.Route.TURNS)
        stop_tests(lab,pace)
    slope_test(lab)
    lab.free()
    check(contacts>20000 and max_slide<0.0005,"contact drift below half a millimetre")
    print("Consecutive heel/toe contacts ",contacts," max horizontal slip mm ",max_slide*1000.0)
    print("NPC CONTACTS ", "PASS" if failures.is_empty() else str(failures))
    quit(0 if failures.is_empty() else 1)
