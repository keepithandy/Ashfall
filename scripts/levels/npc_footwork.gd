extends RefCounted
## Ground contacts in the body's moving frame. Holds on a treadmill and in
## the world use the same measured translation and yaw, never desired speed.
const Motor = preload("res://scripts/levels/npc_locomotion.gd")
const REST_WIDTH := 0.116
const SOLE_HEIGHT := 0.0675
const TOE := -0.178
const HEEL := 0.092

class Boot:
    # Anchor is the ankle's projection with the outsole flat. Rotating about
    # an edge changes the ankle position, never the edge touching the floor.
    var anchor := Vector3.ZERO
    var yaw := 0.0
    var lift := 0.0
    var pitch := 0.0
    var progress := 0.0
    var planted := true
    var previous_anchor := Vector3.ZERO
    var previous_yaw := 0.0
    var previous_lift := 0.0
    var push_off := 0.0

    func transport(turn: float, motion: Vector3) -> void:
        anchor = anchor.rotated(Vector3.UP,-turn)-motion
        yaw = wrapf(yaw-turn,-PI,PI)
        previous_anchor = anchor
        previous_yaw = yaw
        previous_lift = lift

    func hold_contact() -> void:
        # Don't retarget a heel that's already down between physics ticks.
        if lift<0.0006 and previous_lift<0.0006:
            anchor = previous_anchor
            yaw = previous_yaw

    func ankle(floor_basis: Basis) -> Vector3:
        var edge := HEEL if pitch>0.0 else TOE
        var pivot := Vector3(0.0,-SOLE_HEIGHT,edge)
        var roll := (pivot-Basis(Vector3.RIGHT,pitch)*pivot).rotated(Vector3.UP,yaw)
        return anchor+floor_basis*(roll+Vector3.UP*SOLE_HEIGHT)+Vector3.UP*lift

    func advance(target: Vector3, angle: float, fraction: float) -> void:
        # Incremental cubic interpolation follows a corrected landing target
        # without re-evaluating the start of a step when the aim changes.
        var last := smoothstep(0.0,1.0,progress)
        var next := smoothstep(0.0,1.0,fraction)
        var t := clampf((next-last)/maxf(0.000001,1.0-last),0.0,1.0)
        anchor = anchor.lerp(target,t)
        yaw = lerp_angle(yaw,angle,t)
        progress = fraction

var boots: Array[Boot] = [Boot.new(),Boot.new()]
var loading := 0.0
var surge := 0.0
var bend := 0.0
var turning := false
var stepping := -1
var landed := -1
var _timer := 0.0
var _duration := 0.0
var _start_lift := 0.0
var _start_pitch := 0.0
var _last_step := -1
var moving := false
var _launch := false
var _was_speed := 0.0
var _dt := 0.0
var _brake_time := 0.0
var _previous := -1
var _rate := 0.0
var _side_bias := 0.0
var parity := 0

func _rest(index: int) -> Vector3:
    return Vector3(-REST_WIDTH if index==0 else REST_WIDTH,0.0,0.02)

func reset() -> void:
    for i in 2:
        boots[i] = Boot.new()
        boots[i].anchor = _rest(i)
    loading = 0.0
    surge = 0.0
    bend = 0.0
    _rate = 0.0
    _brake_time = 0.0
    moving = false
    _launch = false
    _was_speed = 0.0
    _last_step = -1
    _previous = -1
    _side_bias = 0.0
    parity = 0
    stepping = -1
    landed = -1
    turning = false

func begin_tick(dt: float, motion: Vector3, turn: float, speed: float, contacts: int, phase: float, braking: bool) -> void:
    landed = -1
    for boot in boots:
        boot.transport(turn,motion)
    var blend := 1.0-exp(-16.0*dt)
    var rate := turn/maxf(dt,0.0001)
    _rate = lerpf(_rate,rate,blend)
    var acceleration := clampf((speed-_was_speed)/maxf(dt,0.0001),-14.0,9.0)
    _was_speed = speed
    var advancing := speed>0.025
    if advancing and not moving:
        _launch = phase>=0.45
        if _launch:
            # Depart on the loaded foot. An interrupted pivot can leave
            # the other boot raised or turned across the intended path.
            var costs := Vector2.ZERO
            for i in 2:
                var foot := boots[i]
                costs[i] = foot.anchor.distance_to(_rest(i))+absf(foot.yaw)*0.09+foot.lift*6.0
            var support := contacts%2
            if absf(costs.x-costs.y)>0.03:
                support = 0 if costs.x<costs.y else 1
            elif absf(rate)>0.5:
                support = 1 if rate>0.0 else 0
            parity = support^(contacts%2)
        _previous = -1
        _last_step = contacts if _launch else -1
        stepping = -1
        for boot in boots:
            if not _launch:
                boot.previous_lift = INF
            boot.progress = 0.0
            boot.push_off = 0.0
    if contacts!=_last_step:
        _launch = false
    _dt = dt
    _brake_time = _brake_time+dt if braking else 0.0
    var stop_load := clampf(-acceleration/11.0,0.0,1.0) if braking else 0.0
    var push := clampf(acceleration/8.0,0.0,1.0)
    surge = lerpf(surge,push*0.033-stop_load*0.049,blend)
    bend = lerpf(bend,stop_load*0.046+push*0.019,blend)
    if advancing:
        var sign_side := -1.0 if ((contacts%2)^parity)==0 else 1.0
        var bias := sign_side*0.048 if _launch else 0.0
        if braking:
            bias = sign_side*0.04
        _side_bias = lerpf(_side_bias,bias,blend)
        loading = _side_bias
        turning = false
    else:
        _gather(dt,rate,blend)
    moving = advancing

func _gather(dt: float, rate: float, blend: float) -> void:
    turning = absf(rate)>0.12
    if stepping<0:
        var score := 0.0
        for i in 2:
            var boot := boots[i]
            var error := boot.anchor.distance_to(_rest(i))+absf(boot.yaw)*0.12
            if absf(boot.pitch)>0.3:
                error += 0.6
            if not boot.planted:
                error += 2.0+boot.lift
            elif not moving and turning and _previous<0 and i==(0 if rate>0.0 else 1):
                error += 0.10
            elif turning and i==_previous:
                error *= 0.3
            if error>score and (error>0.012 or not boot.planted):
                score = error
                stepping = i
        if stepping>=0:
            var boot := boots[stepping]
            _timer = 0.0
            _duration = clampf(0.32-absf(rate)*0.033,0.155,0.3) if turning else 0.26
            _start_lift = boot.lift
            _start_pitch = boot.pitch
            boot.progress = 0.0
            # Finish a swing already in progress before lifting the other foot.
            if not boot.planted:
                _duration = 0.18
    var bias := 0.0
    for i in 2:
        var boot := boots[i]
        if i!=stepping:
            if boot.anchor.length()<0.41:
                boot.pitch = move_toward(boot.pitch,0.0,dt*5.0)
            boot.lift = move_toward(boot.lift,0.0,dt*1.8)
            boot.planted = boot.lift<=0.00001
            continue
        bias = 0.052 if i==0 else -0.052
        _timer += dt
        var delay := 0.0 if _start_lift>0.0 else 0.18
        var u := clampf((_timer/_duration-delay)/(1.0-delay),0.0,1.0)
        var angle := clampf(rate*(maxf(_duration-_timer,0.0)+0.075),-0.84,0.84)
        var target := _rest(i).rotated(Vector3.UP,angle)
        boot.advance(target,angle,u)
        var arc := sin(u*PI)
        boot.pitch = _start_pitch*(1.0-smoothstep(0.0,0.77,u))-arc*0.13
        boot.lift = _start_lift*(1.0-smoothstep(0.0,1.0,u))+arc*arc*0.064
        boot.planted = u<=0.0 or u>=1.0
        if u>=1.0:
            boot.anchor = target
            boot.yaw = angle
            boot.pitch = 0.0
            boot.lift = 0.0
            _previous = i
            landed = i
            stepping = -1
    if stepping<0 and not turning and landed<0:
        _previous = -1
    _side_bias = lerpf(_side_bias,bias,blend)
    loading = _side_bias

func stride(i: int, contacts: int, cycle: float, swing: float, lift: float, pitch: float,
        direction: Vector3, speed: float, landing: float, braking: bool) -> void:
    var boot := boots[i]
    var side := -1.0 if i==0 else 1.0
    var support := i==((contacts%2)^parity)
    var length := Motor.stride_length(speed,_rate)
    var advance := (landing-cycle)*length
    var fraction := swing
    if _last_step<0 and not support:
        boot.anchor = Vector3(side*0.081,0,0.02)+direction*advance
    if _launch:
        if support:
            boot.pitch = move_toward(boot.pitch,-0.46*smoothstep(0.23,0.46,boot.anchor.z),_dt*3.6)
            boot.lift = 0.0
            boot.planted = true
            return
        fraction = clampf((cycle-1.53)/0.47,0.0,1.0)
        lift = 0.085*pow(sin(PI*fraction),2)
        pitch = -0.18*sin(TAU*fraction)+0.12*smoothstep(0.77,1.0,fraction)
    if support and contacts!=_last_step:
        # At heel strike account for the fraction of the step already spent
        # in stance this frame, then hold that flat sole reference.
        var lead := clampf(_rate*0.12,-0.48,0.48)
        var d := direction.rotated(Vector3.UP,lead*0.5)
        if braking:
            advance = lerpf(advance,minf(advance,speed*speed/(2.0*Motor.BRAKE)+0.09),smoothstep(0.0,0.16,_brake_time))
        boot.anchor = Vector3(side*0.081,0.0,0.02)+d*advance
        boot.anchor.x = side*maxf(0.072,side*boot.anchor.x)
        boot.yaw = lead
        boot.progress = 0.0
        boot.push_off = 0.0
        _last_step = contacts
    # During a hard stop the step clock slows with the body. Release the
    # trailing toe on reach rather than waiting for another full stride.
    if braking and boot.anchor.z>0.41:
        boot.push_off = maxf(boot.push_off,minf(boot.push_off+_dt*9.5,smoothstep(0.41,0.70,boot.anchor.z)))
    if boot.push_off>0.0:
        pitch = minf(pitch,-0.81*boot.push_off)
        lift = maxf(lift,0.055*smoothstep(0.25,1.0,boot.push_off))
        fraction = maxf(fraction,0.24*smoothstep(0.25,1.0,boot.push_off))
    if fraction>0.0:
        var remain := (2.0-cycle)*length
        var lead := clampf(_rate*0.12,-0.48,0.48)
        var reach := minf(landing*length,0.328) if _launch else landing*length
        var goal := Vector3(side*0.081,0.0,0.02)+direction.rotated(Vector3.UP,lead*0.5)*reach
        goal.x = side*maxf(0.072,side*goal.x)
        var angle := clampf(_rate*remain/maxf(speed,0.45),-0.85,0.85)
        goal = goal.rotated(Vector3.UP,angle)+direction.rotated(Vector3.UP,angle*0.5)*remain
        if braking:
            var settle := smoothstep(0.0,0.16,_brake_time)
            var stop := minf(0.38,speed*speed/(2.0*Motor.BRAKE)+0.045)
            goal = goal.lerp(_rest(i)+direction*stop,settle)
            lead *= 1.0-settle
            angle *= 1.0-settle
        var progression := fraction+0.065*sin(TAU*fraction)
        boot.advance(goal,lead+angle,progression)
    boot.pitch = pitch
    boot.lift = lift
    boot.planted = fraction<=0.0
