extends RefCounted
## Balance and breathing have different clocks. A weight shift only starts
## once the foot planner has finished gathering the stance.
var offset := Vector3.ZERO
var load_side := 0.0
var settle := 0.0
var breath := 0.0
var effort := 0.0
var drive := 0.0
var bank := 0.0
var _random := RandomNumberGenerator.new()
var _phase := 0.0
var _time := 0.0
var _rest := 0.0
var _settle_delay := .46
var _from := 0.0
var _to := 0.0
var _next := 0.0
var _duration := 0.0
var _age := 0.0
var _depth := 0.0
var _depth_from := 0.0
var _depth_to := 0.0
var _depth_age := 0.0
var _depth_duration := 0.0
var _depth_wait := 0.0
var _attention := 0.0
var _last_speed := 0.0

func _init(seed_value := 0) -> void:
    reset(seed_value)

func reset(seed_value := 0) -> void:
    _random.seed = 417 ^ seed_value
    _phase = 0.0
    _time = 0.0
    _settle_delay = .46
    if seed_value!=0:
        _time = _random.randf_range(0.0,12.0)
        _phase = _random.randf_range(0.0,TAU)
        _settle_delay = _random.randf_range(.42,1.49)
    _rest = 0.0
    _last_speed = 0.0
    offset = Vector3.ZERO
    load_side = 0.0
    settle = 0.0
    breath = .91*sin(_phase)+.09*sin(2.0*_phase)
    effort = 0.0
    drive = 0.0
    bank = 0.0
    _to = 0.0
    _next = 0.0
    _from = 0.0
    _age = 0.0
    _duration = 0.0
    _depth = 0.0
    _depth_from = 0.0
    _depth_to = 0.0
    _depth_age = 0.0
    _depth_duration = 0.0
    _depth_wait = 0.0
    _attention = 0.0

func _choose(side: float) -> void:
    _from = load_side
    _to = side*_random.randf_range(.64,1.0)
    _age = 0.0
    _duration = _random.randf_range(1.03,1.72)+absf(_from-_to)*.30
    _next = _duration+_random.randf_range(8.6,18.4)

# Ankle sway has its own timing. It should never advertise the next
# weight transfer or repeat a large rock with every shoulder check.
func _ankle_sway(dt: float) -> void:
    _depth_wait -= dt
    if _depth_wait<=0.0:
        _depth_from = _depth
        _depth_to = _random.randf_range(-.0145,.0145)
        _depth_age = 0.0
        _depth_duration = _random.randf_range(1.83,4.71)
        _depth_wait = _depth_duration+_random.randf_range(.36,2.43)
    _depth_age += dt
    _depth = lerpf(_depth_from,_depth_to,smoothstep(0.0,_depth_duration,_depth_age))

func advance(dt: float, speed: float, yaw_rate: float, settled: bool, alert: bool, last_support: int, attention := 0.0) -> void:
    _time += dt
    var run := smoothstep(1.55,4.2,speed)
    var effort_target := .26*smoothstep(0.0,1.65,speed)+run*.74
    var response := .98 if effort_target>effort else .24
    effort = lerpf(effort,effort_target,1.0-exp(-dt*response))
    _phase = fposmod(_phase+TAU*dt*(.228+.285*effort+.018*sin(_time*.73)),TAU)
    breath = (.91*sin(_phase)+.09*sin(2.0*_phase))*(1.0+.54*effort)
    var accel := (speed-_last_speed)/maxf(.0001,dt)
    _last_speed = speed
    drive = lerpf(drive,clampf(accel*.17,-1.0,1.0),1.0-exp(-dt*9.0))
    # A tight running corner banks the trunk into the change of heading.
    bank = lerpf(bank,clampf(speed*yaw_rate*.024,-.155,.155),1.0-exp(-dt*7.8))

    var relax := settled and not alert
    _attention = lerpf(_attention,clampf(attention*3.2,-1,1) if relax else 0.0,1.0-exp(-dt*3.7))
    if relax:
        _ankle_sway(dt)
        _rest += dt
        _next -= dt
        if _rest>_settle_delay and _next<=0.0:
            var side := -1.0 if last_support==0 else 1.0
            if absf(_to)>.1:
                side = 0.0 if _random.randf()<.28 else -signf(_to)
            _choose(side)
        _age += dt
        if _duration>0.0:
            load_side = lerpf(_from,_to,smoothstep(0.0,_duration,_age))
        settle = smoothstep(.21,1.27,_rest)
    else:
        _depth_wait = 0.0
        _depth = move_toward(_depth,0.0,dt*.043)
        _rest = 0.0
        _next = 0.0
        _to = 0.0
        _from = load_side
        _duration = 0.0
        settle = move_toward(settle,0.0,dt*3.36)
        load_side = move_toward(load_side,0.0,dt*3.46)
    var side_drift := .00123*sin(_time*1.48)+.0021*sin(_time*.53)-.0026*_attention
    var fore := _depth+.0067*sin(_time*.64)+.0017*sin(_time*1.62)+.0016*breath
    offset = Vector3(.021*load_side+settle*side_drift,
        -.0038*settle-.0042*absf(load_side),settle*fore)
