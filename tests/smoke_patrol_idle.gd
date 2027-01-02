extends SceneTree
## Exercise the actual walking-scene controls, the fitted joints and the
## rendered prop transforms. No inventory or gameplay scene is loaded.
var lab: Node3D
var hz := 60
var failures: Array[String] = []
var frames := 0
var largest_slide := 0.0
var max_miss := 0.0

func _initialize() -> void:
    call_deferred("_run")

func key(code: Key,down := true) -> void:
    var event := InputEventKey.new()
    event.keycode = code
    event.pressed = down
    lab._unhandled_key_input(event)

func verify(ok: bool, message: String) -> void:
    var tag := "%d Hz  %s" % [hz,message]
    if not ok and not failures.has(tag):
        failures.append(tag)
        push_error(tag)

func pose(joint: String) -> Transform3D:
    var rig: Skeleton3D = lab.patrol.rig
    return rig.get_bone_global_pose(lab.patrol.joints[joint])

func ticks(count: int) -> void:
    for i in count:
        frames += 1
        lab._advance(1.0/hz)

func advance(duration: float) -> void:
    ticks(roundi(duration*hz))

func reset(slung: bool) -> void:
    key(KEY_R)
    if lab.mode==lab.Route.TURNS:
        key(KEY_R)
    key(KEY_1)
    lab.idle.automatic = false
    var motion = lab.patrol.kit.motion
    motion.slung = slung
    motion.time = 0.0 if slung else motion.DURATION
    advance(.43)

func replant() -> void:
    reset(false)
    var steps = lab.steps
    for pass_index in 4:
        var initial := [pose("BootL").origin,pose("BootR").origin]
        var height := 0.0
        var moved := -1
        key(KEY_I)
        for i in 2*hz:
            var last := [pose("BootL").origin,pose("BootR").origin]
            var fixed := [steps.boots[0].planted,steps.boots[1].planted]
            ticks(1)
            verify(pose("Pelvis").origin.y>.894,"maintain height while shifting")
            for j in 2:
                var boot = steps.boots[j]
                var at := pose("BootL" if j==0 else "BootR").origin
                if fixed[j] and boot.planted:
                    largest_slide = maxf(largest_slide,at.distance_to(last[j]))
                if not boot.planted:
                    if moved<0:
                        var side := 1.0 if j==0 else -1.0
                        verify(pose("Pelvis").origin.x*side>.041,"weight leads toe-off")
                    moved = j
                    height = maxf(height,boot.lift)
                    verify(steps.boots[1-j].planted,"one supporting foot")
        verify(moved>=0 and height>.027 and height<.044,"short deliberate step")
        if moved>=0:
            var end := pose("BootL" if moved==0 else "BootR").origin
            verify(end.distance_to(initial[moved])>.052,"new position held after landing")
    verify(largest_slide<.0001,"stationary boot while planted")

func kit_check(slung: bool) -> void:
    reset(slung)
    var kit = lab.patrol.kit
    var begin: Transform3D = kit.rifle.transform.affine_inverse()*pose("HandL")
    var movement := 0.0
    var bend := 0.0
    var front := 0.0
    var base: Vector3 = kit.strap_point
    key(KEY_K)
    for tick in hz*3:
        ticks(1)
        if slung and lab.idle.squeeze>.999 and lab.idle.reach>.999:
            var point: Vector3 = pose("HandR")*lab.patrol.hands.WEB
            verify(point.distance_to(kit.strap_point)<.0003,"fingers on moving webbing")
            var pivot: Vector3 = kit.strap_point
            movement = maxf(movement,base.distance_to(pivot))
            front = maxf(front,lab.idle.pull)
        elif not slung:
            var fixed: Transform3D = kit.grips.stock.target(kit.rifle.transform)
            var hand: Transform3D = kit.rifle.transform.affine_inverse()*pose("HandL")
            verify(fixed.origin.distance_to(pose("HandR").origin)<.0001,"stock hand remains attached")
            movement = maxf(movement,hand.origin.distance_to(begin.origin))
            var finger: Transform3D = pose("HandL").affine_inverse()*pose("middle_tip_l")
            if tick==0:
                base = finger.origin
            bend = maxf(bend,base.distance_to(finger.origin))
    if slung:
        verify(movement>.038 and front>.95,"sling pull")
    else:
        var end: Transform3D = kit.rifle.transform.affine_inverse()*pose("HandL")
        verify(movement>.043 and bend>.009,"open fingers and change support point")
        verify(end.origin.distance_to(begin.origin)<.0001,"close on wooden fore-end")

func pause_inspection() -> void:
    var props = lab.patrol.smoke
    var hand := pose("HandR")
    var tip: Vector3 = props.tip
    var n: int = props._particles.visible_instance_count
    var age: float = lab.idle.age
    key(KEY_SPACE)
    for code: Key in [KEY_Z,KEY_B,KEY_V,KEY_V,KEY_Z,KEY_Z]:
        key(code)
        lab._physics_process(.167)
    verify(hand.is_equal_approx(pose("HandR")) and tip.is_equal_approx(props.tip)
        and lab.idle.age==age and n==props._particles.visible_instance_count,"pause and inspection cameras")
    key(KEY_SPACE)

func clean(props: Node3D) -> bool:
    return not props.cigarette.visible and not props.lighter.visible and not props.lit and not props.dropped \
        and not props._lamp.visible and not props._flame.visible and props._particles.visible_instance_count==0

func full_break(from_back: bool) -> void:
    reset(from_back)
    var motion = lab.patrol.kit.motion
    var steps = lab.steps
    var props = lab.patrol.smoke
    var first := -1
    var release := -1
    var out := -1
    var visited := false
    var flame := false
    var looked_down := false
    var puffs := 0
    var closed := false
    var max_smoke := 0
    var arc := false
    var still_lit := false
    var checked := false
    key(KEY_X)
    for i in 33*hz:
        ticks(1)
        var hands = lab.patrol.hands
        verify(pose("Pelvis").origin.y>.865,"pelvis height through stamp")
        if props.lit and first<0:
            first = i
        if props.dropped and release<0:
            release = i
        if out>=0 or props.crushed:
            verify(clean(props),"no cigarette or glow from the instant the boot lands")
        if props.crushed and out<0:
            out = i
            verify(steps.boots[1].planted and steps.boots[0].planted and not props.lit,"stamp contact")
            var local: Vector3 = pose("BootR").affine_inverse()*lab.carrier.to_local(props.tip)
            verify(absf(local.x)<.044 and local.z<-.023 and local.z>-.17,"ember beneath tread")
        if props.cigarette.visible and not props.dropped:
            verify(motion.time==0.0 and motion.slung,"hands clear of rifle")
            var pinch: Vector3 = pose("HandR")*hands.PINCH
            verify(pinch.distance_to(props.cigarette.transform*(Vector3.RIGHT*.026))<.0001,"filter stays in the hand")
            if hands.drag>.99999:
                max_miss = maxf(max_miss,hands.mouth.distance_to(props.cigarette.position))
                if not closed:
                    puffs += 1
                closed = true
            else:
                closed = false
        if props._flame.visible and props.lit:
            var delta: Vector3 = props.tip-props.lighter.global_position
            verify(absf(delta.y-.024)<.004 and Vector2(delta.x,delta.z).length()<.005,"flame touches tip")
            flame = true
        if props.lit and not checked and lab.idle.age>2.58:
            pause_inspection()
            checked = true
        max_smoke = maxi(max_smoke,props._particles.visible_instance_count)
        if props.lit and lab.patrol.gaze.task==lab.patrol.gaze.Task.SCAN:
            visited = true
        if props.dropped:
            looked_down = looked_down or lab.patrol.gaze.head.angle.y<-.51
            arc = arc or (props.tip.y>.18 and props.tip.y<.55)
            still_lit = still_lit or (props.tip.y<.011 and props.lit and steps.boots[1].lift>.04)
    verify(first>0 and absf(float(release-first)/hz-20.0)<1.1/hz,"twenty lit seconds")
    verify(out>release and float(out-release)/hz<1.16 and arc and still_lit,"throw, bounce, then stamp")
    verify(visited and looked_down and puffs==3,"keep watch, three draws, look before stamp")
    verify(flame and max_smoke>30 and max_miss<.0005,"flame, smoke and lip contacts")
    verify(motion.slung==from_back and motion.time==(0.0 if from_back else motion.DURATION),"restore prior carry")
    verify(clean(props),"finish cleanly")
    print(hz," Hz  lit ",float(release-first)/hz," s  stamp ",float(out-release)/hz," s  draws ",puffs,"  returned to ",motion.label())

func automatic() -> void:
    reset(false)
    lab.idle.automatic = true
    var stance := false
    var grip := false
    var lit := false
    var post := {}
    var repeat := false
    var last := Vector3.INF
    var gaze = lab.patrol.gaze
    for i in hz*53:
        ticks(1)
        stance = stance or lab.steps.replanting>=0
        grip = grip or lab.idle.slide>.9
        lit = lit or lab.patrol.smoke.lit
        if gaze.task==gaze.Task.SCAN and last!=gaze.target:
            last = gaze.target
            repeat = repeat or post.has(last)
            post[last] = true
    verify(stance and grip and lit and repeat and post.size()>=3,"unprompted idle and return looks")

func interrupt() -> void:
    reset(true)
    key(KEY_X)
    advance(2.91)
    key(KEY_H)
    ticks(1)
    verify(clean(lab.patrol.smoke),"clear lighter and cigarette on the noise tick")
    advance(.46)
    verify(lab.cue.active and lab.patrol.gaze.task==lab.patrol.gaze.Task.SOUND,"sound takes precedence")
    advance(3.9)
    verify(not lab.patrol.smoke.lit and lab.patrol.kit.motion.slung,"no stranded ember or automatic draw")
    key(KEY_X)
    advance(5.68)
    key(KEY_X)
    advance(3.62)
    verify(lab.patrol.smoke.crushed and clean(lab.patrol.smoke),"requested early discard")
    key(KEY_X)
    advance(4.5)
    key(KEY_6)
    ticks(1)
    verify(clean(lab.patrol.smoke),"clear cigarette on first tick of sprint")
    advance(2.0)
    verify(not lab.patrol.smoke.lit and lab.velocity.length()>5.0,"sprint breaks idle")
    key(KEY_X)
    advance(.46)
    key(KEY_5)
    advance(1.5)
    key(KEY_1)
    advance(2.5)
    verify(lab.idle.action==lab.idle.Action.WATCH,"discard obsolete commands during braking")
    key(KEY_K)
    advance(.98)
    key(KEY_C)
    advance(3.67)
    verify(not lab.patrol.kit.motion.slung and lab.patrol.kit.motion.time==lab.patrol.kit.motion.DURATION,
        "a carry command takes over a sling check")

func interrupt_throw() -> void:
    reset(true)
    key(KEY_X)
    advance(5.51)
    key(KEY_X)
    advance(1.24)
    var props = lab.patrol.smoke
    verify(props.dropped and props.cigarette.visible and props.lit,"visible during throw")
    key(KEY_5)
    ticks(1)
    verify(clean(props),"no dropped prop after interrupted throw")
    advance(2.0)
    verify(clean(props),"no cigarette returning after interruption")

func _run() -> void:
    lab = load("res://dev/labs/threat/threat.tscn").instantiate()
    root.add_child(lab)
    lab.set_physics_process(false)
    for rate: int in [30,60,120]:
        hz = rate
        replant()
        kit_check(false)
        kit_check(true)
        full_break(false)
        full_break(true)
        interrupt()
        interrupt_throw()
    hz = 60
    automatic()
    lab.free()
    print("Idle frames ",frames," / planted movement mm ",largest_slide*1000," / filter miss mm ",max_miss*1000," / failures ",failures)
    quit(0 if failures.is_empty() else 1)
