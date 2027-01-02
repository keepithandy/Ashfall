extends RefCounted
## One activity owns the hands at a time. All times are physics seconds.
## Each post has its own random stream, independent of the eyes and breathing.
const Steps = preload("res://dev/labs/threat/patrol_steps.gd")
const Transfer = preload("res://dev/labs/threat/patrol_transfer.gd")
enum Action { WATCH, STANCE, KIT, SLING, BREAK, RESUME }
const LIGHT := 2.32
const HOLD := 20.0
const RELEASE := LIGHT+HOLD
const STAMP_YAW := -.14
const STAMP_AT := Vector3(.159,0,-.146)
static var landing := STAMP_AT+Vector3(0,0,-.108).rotated(Vector3.UP,STAMP_YAW)
var action := Action.WATCH
var age := 0.0
var automatic := true
var slung := false
var release_at := RELEASE
var release_age: float:
    get: return age-release_at
var reach := 0.0
var squeeze := 0.0
var pull := 0.0
var slide := 0.0
var carry := 0.0
var attention := Vector2.INF
var returning := false
var cancel := false
var influence := 1.0
var _pending := Action.WATCH
var _resume_back := false
var _still := 0.0
var _first := Action.STANCE
var _wait := 0.0
var _smoke_due := 0.0
var _foot := 0
var _stamp_stage := 0
var _random := RandomNumberGenerator.new()

func reset(seed_value: int, motion: Transfer) -> void:
    if action in [Action.SLING,Action.BREAK,Action.RESUME]:
        motion.slung = _resume_back
    _random.seed = 8027 ^ seed_value
    _foot = _random.randi_range(0,1)
    _first = Action.STANCE if seed_value==0 or _random.randf()<.5 else Action.KIT
    _pending = Action.WATCH
    _still = 0.0
    _wait = _random.randf_range(4.8,7.2)
    _smoke_due = _random.randf_range(27.0,37.0)
    _change(Action.WATCH)
    _sample()

func _change(next: Action) -> void:
    action = next
    age = 0.0
    cancel = false
    returning = false
    influence = 1.0
    _stamp_stage = 0
    release_at = RELEASE

func request(next: Action) -> void:
    if next==Action.BREAK:
        if action==Action.BREAK:
            # Finish the current drag before an early discard.
            returning = true
            return
        if action==Action.SLING:
            cancel = true
            return
    _pending = next

func cancel_pending() -> void:
    _pending = Action.WATCH

func toggle_carry(motion: Transfer) -> void:
    if action in [Action.SLING,Action.BREAK,Action.RESUME]:
        _resume_back = not _resume_back
        cancel = true
    elif action==Action.KIT:
        cancel = true
        _resume_back = not motion.slung
    else:
        motion.slung = not motion.slung

func _start(next: Action, motion: Transfer, steps: Steps) -> void:
    _pending = Action.WATCH
    _wait = _random.randf_range(7.3,12.9)
    _resume_back = motion.slung
    slung = motion.slung
    if next==Action.BREAK:
        # Count twenty seconds from first ignition, after securing the rifle.
        motion.slung = true
        # Keep the discard clear of an already advanced right toe.
        if steps.boots[1].anchor.z<-.033:
            steps.replant(1,Vector3(.116,0,.02),0.0)
        _smoke_due = _random.randf_range(179.0,314.0)
        _change(Action.SLING)
    elif next==Action.KIT:
        _first = Action.STANCE
        _change(next)
    elif next==Action.STANCE:
        _first = Action.KIT
        var i := _foot
        var side := -1.0 if i==0 else 1.0
        var boot := steps.boots[i]
        var target := Vector3(side*_random.randf_range(.119,.152),0.0,.02)
        var yaw := side*_random.randf_range(-.204,-.081)
        if absf(boot.anchor.z-.02)>.046:
            target.x = side*.116
            yaw = 0.0
            _foot = 1-i
        else:
            var sign_z := -1.0 if _random.randf()<.7 else 1.0
            target.z += sign_z*_random.randf_range(.067,.119)
            if _random.randf()<.36:
                _foot = 1-i
        steps.replant(i,target,yaw)
        _change(next)

func _window(a: float,b: float,c: float,d: float) -> float:
    return smoothstep(a,b,age)*(1.0-smoothstep(c,d,age))

func _sample() -> void:
    reach = 0.0
    squeeze = 0.0
    pull = 0.0
    slide = 0.0
    carry = 0.0
    attention = Vector2.INF
    if action==Action.KIT:
        if slung:
            reach = _window(.12,.81,1.69,2.37)*influence
            squeeze = _window(.68,.91,1.55,1.81)*influence
            pull = _window(.86,1.21,1.25,1.63)*influence
        else:
            carry = _window(.16,.67,1.42,1.92)*influence
            squeeze = _window(.35,.54,.83,1.01)+_window(1.18,1.32,1.51,1.76)
            squeeze *= influence
            slide = _window(.49,.83,1.27,1.58)*influence
    elif action==Action.BREAK and not cancel:
        if age<.94:
            attention = Vector2(-.30,-.68)
        elif age<3.05:
            attention = Vector2(.085,-.487)
        elif release_age>-.44 and release_age<1.76:
            attention = Vector2(-.258,-1.05)
        elif release_age<-.44 and ((age>7.66 and age<10.71) or (age>14.87 and age<17.97)):
            attention = Vector2(-.08 if age<12.0 else .19,-.077)

func _break_tick(steps: Steps) -> void:
    if returning and ((age>4.74 and age<7.45) or (age>11.72 and age<14.63) or age>19.0):
        release_at = minf(release_at,age+1.04)
        returning = false
    if steps.replanting<0 and steps.stepping<0 and not steps.turning:
        if _stamp_stage==0 and release_age>=.244:
            steps.replant(1,STAMP_AT,STAMP_YAW,true)
            _stamp_stage = 1
        elif _stamp_stage==1 and release_age>=1.65:
            steps.replant(1,Vector3(.116,0,.02),0.0)
            _stamp_stage = 2
        elif _stamp_stage==2 and release_age>=3.02:
            _change(Action.RESUME)

func advance(dt: float, steps: Steps, motion: Transfer, parked: bool, alert: bool) -> void:
    var settled := parked and not alert and not steps.moving and not steps.turning
    var transfer := motion.time>0.0 and motion.time<Transfer.DURATION
    if not parked or alert:
        _still = 0.0
        if alert:
            _pending = Action.WATCH
        if action!=Action.WATCH and action!=Action.RESUME:
            cancel = true
    if cancel:
        influence = move_toward(influence,0.0,dt*2.77)
        if influence<=0.0 or action in [Action.STANCE,Action.SLING,Action.RESUME]:
            _change(Action.WATCH if action==Action.STANCE else Action.RESUME)
    else:
        age += dt
        match action:
            Action.WATCH:
                if settled and not transfer and steps.stepping<0 and steps.replanting<0:
                    _still += dt
                    if _pending!=Action.WATCH and _still>=.17:
                        _start(_pending,motion,steps)
                    elif automatic and _still>1.27:
                        _wait -= dt
                        _smoke_due -= dt
                        if _smoke_due<=0.0:
                            _start(Action.BREAK,motion,steps)
                        elif _wait<=0.0:
                            _start(_first,motion,steps)
            Action.STANCE:
                if steps.replanting<0:
                    _change(Action.WATCH)
            Action.KIT:
                if age>2.45:
                    _change(Action.WATCH)
            Action.SLING:
                if motion.time==0.0 and age>.20 and steps.replanting<0:
                    _change(Action.BREAK)
            Action.BREAK:
                _break_tick(steps)
            Action.RESUME:
                if not alert:
                    motion.slung = _resume_back
                    if (motion.slung and motion.time==0.0) or (not motion.slung and motion.time==Transfer.DURATION):
                        _change(Action.WATCH)
    _sample()

func label() -> String:
    match action:
        Action.STANCE: return "Changing stance"
        Action.KIT: return "Adjusting sling" if slung else "Resetting grip"
        Action.SLING: return "Securing rifle"
        Action.RESUME: return "Resuming watch"
        Action.BREAK:
            if age<1.49: return "Reaching for cigarette"
            if age<2.88: return "Lighting up"
            if release_age<-.41: return "On watch  ·  %d s" % ceili(-release_age)
            if release_age<.55: return "Discarding"
            if release_age<1.7: return "Putting it out"
            return "Stepping back"
    return ""
