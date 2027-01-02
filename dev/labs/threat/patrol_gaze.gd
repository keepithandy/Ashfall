extends RefCounted
## A gaze target in the world survives a turn of the feet. The eyes seek it,
## the head follows, then the ribs share large turns. Angles are in radians.
enum Task { AHEAD, SCAN, GLANCE, SOUND, ROUTE, HANDS }
const EYE_LINE := Vector3(0,1.67,-.112)

class Follower:
    var angle := Vector2.ZERO
    var velocity := Vector2.ZERO

    # Exact critically damped response between target samples.
    func tick(goal: Vector2, rate: float, limit: float, dt: float) -> void:
        var miss := angle-goal
        var c := velocity+miss*rate
        var decay := exp(-rate*dt)
        var next := goal+(miss+c*dt)*decay
        velocity = ((velocity-c*rate*dt)*decay).limit_length(limit)
        angle = angle.move_toward(next,limit*dt)

var focus := Follower.new()
var head := Follower.new()
var ribs := Follower.new()
var task := Task.AHEAD
var target := Vector3.INF
var blink := 0.0
var _random := RandomNumberGenerator.new()
var _hold := 0.0
var _side := 1.0
var _changed := 0.0
var _head_delay := 0.0
var _head_start := Vector2.ZERO
var _ribs_start := Vector2.ZERO
var _next_blink := 0.0
var _lid := 1.0
var _detail := false
var _last_wide := false
var _last_noise := Vector3.INF
var _scan_until_speed := INF
var _route_lead := 0.0
var _manual := 0.0
var _requested := 0.0
var _manual_hold := false
var _drift := Vector2.ZERO
var _drift_time := 0.0
var _sectors: Array[Vector3] = []
var _post := Transform3D.IDENTITY
var _sector := -1
var _revisit := -1
var _linked := false
var _quiet := 0.0

func _init(seed_value := 0) -> void:
    reset(seed_value)

func reset(seed_value := 0) -> void:
    _random.seed = 152 ^ seed_value
    _sectors.clear()
    _linked = false
    _quiet = 0.0
    _sector = -1
    _revisit = -1
    focus = Follower.new()
    head = Follower.new()
    ribs = Follower.new()
    task = Task.AHEAD
    target = Vector3.INF
    _side = 1.0
    _hold = 1.32
    if seed_value!=0:
        _side = -1.0 if _random.randf()<.5 else 1.0
        _hold = _random.randf_range(.65,3.7)
    _changed = 1.0
    _next_blink = _random.randf_range(2.06,4.18)
    _lid = 1.0
    blink = 0.0
    _route_lead = 0.0
    _detail = false
    _last_wide = false
    _last_noise = Vector3.INF
    _scan_until_speed = INF
    _manual = 0.0
    _requested = 0.0
    _manual_hold = false
    _drift = Vector2.ZERO
    _drift_time = .42

# A tap gets a full check. Holding keeps the same point of interest.
func glance(side: float, pressed: bool) -> void:
    if pressed:
        _requested = side
        _manual_hold = true
    elif _requested==side or (_requested==0.0 and _manual==side):
        _manual_hold = false

func _change(next: Task, point: Vector3, dwell: float) -> void:
    var unwind := task==Task.ROUTE and next==Task.AHEAD
    task = next
    target = point
    _hold = dwell
    _changed = 0.0
    _head_start = head.angle
    _ribs_start = ribs.angle
    _head_delay = .041 if task==Task.SOUND else _random.randf_range(.054,.097)
    if unwind:
        _head_delay = 0.0
    _drift_time = .31
    _drift = Vector2.ZERO

func _ahead() -> void:
    _change(Task.AHEAD,Vector3.INF,_random.randf_range(1.26,4.25))
    _detail = false
    _manual = 0.0

func _point(body: Transform3D, yaw: float, height: float, distance: float) -> Vector3:
    return body*(Vector3.UP*height+Vector3.FORWARD.rotated(Vector3.UP,yaw)*distance)

# A post has a few lasting lines of sight. Sometimes check an adjacent
# point, sometimes return to one already seen after checking elsewhere.
func _watch(body: Transform3D, follow := false) -> void:
    if _sectors.is_empty() or _post.origin.distance_to(body.origin)>.41 or _post.basis.z.dot(body.basis.z)<.98:
        _sectors.clear()
        _post = body
        for side: float in [1.0,-1.0]:
            _sectors.append(_point(body,side*_random.randf_range(.86,1.13),_random.randf_range(1.28,2.92),_random.randf_range(7.8,15.0)))
            _sectors.append(_point(body,side*_random.randf_range(.44,.68),_random.randf_range(.86,1.79),_random.randf_range(4.8,8.2)))
            _sectors.append(_point(body,side*_random.randf_range(.13,.34),_random.randf_range(.33,1.17),_random.randf_range(3.6,6.5)))
        _sector = -1
        _revisit = -1
    var other := 3 if _side<0.0 else 0
    var index := other
    if follow and _sector>=0:
        index = 3*floori(_sector/3.0)+(1 if _sector%3!=1 else 2)
    elif _revisit>=0 and _revisit!=_sector and _random.randf()<.31:
        index = _revisit
    elif _sector>=0:
        var roll := _random.randf()
        index += 0 if roll<.47 else (1 if roll<.84 else 2)
        if index==_sector:
            index = (index+3)%6
    _revisit = _sector
    _sector = index
    _side = -1.0 if index<3 else 1.0
    var dwell := _random.randf_range(1.43,2.81) if index%3==0 else _random.randf_range(.79,1.65)
    _change(Task.SCAN,_sectors[index],dwell)
    _linked = not follow and _random.randf()<.57
    _detail = index%3==0 and _random.randf()<.69

func _scan(body: Transform3D, speed: float) -> void:
    # A voluntary idle check should not linger all the way into a run.
    _scan_until_speed = .32 if speed<.15 else (2.52 if speed<2.4 else INF)
    # Revisit a recent sound once, only while still at the same post.
    # A new manual target, motion or a route change discards this memory.
    _linked = false
    if _last_noise.is_finite():
        var point := _last_noise
        _last_noise = Vector3.INF
        if (body.affine_inverse()*point).z<-.3:
            _change(Task.SCAN,point,_random.randf_range(.79,1.28))
            _detail = false
            _last_wide = true
            return
    if _quiet>.82:
        _watch(body)
        return
    var run := smoothstep(1.68,4.2,speed)
    var rest := 1.0-smoothstep(.05,1.35,speed)
    var angle := _random.randf_range(.54,.82)+.21*rest
    var high := _random.randf_range(.54,2.48)
    var range_m := _random.randf_range(5.5,9.0)+speed*2.2
    var dwell := _random.randf_range(.94,1.57)+rest*.34-run*.43
    # Short inspections near the path need very little head movement.
    # Break up repeated full left-right sweeps with a closer look.
    var narrow := _last_wide and _random.randf()<.58
    if narrow:
        angle = _random.randf_range(.154,.39)
        dwell *= .58
        high = _random.randf_range(.3,1.51)
    _last_wide = not narrow
    _change(Task.SCAN,_point(body,_side*angle*(1.0-.57*run),high,range_m),dwell)
    _detail = not narrow and speed<1.75 and _random.randf()<.68
    _side = -_side if _random.randf()<.86 else _side

func _blinks(dt: float) -> void:
    _lid += dt
    _next_blink -= dt
    # Prefer the release of a look. Leave a new sound visible.
    if _next_blink<0.0 or (_next_blink<.85 and task==Task.AHEAD and _changed<.067):
        if task!=Task.SOUND or _changed>.65:
            _lid = 0.0
            _next_blink = _random.randf_range(2.55,5.64)
    blink = smoothstep(0.0,.065,_lid)*(1.0-smoothstep(.086,.199,_lid))

# A finite external target overrides voluntary checks. Route direction
# anticipates a corner and can be zero when the actor is standing still.
func advance(dt: float, body: Transform3D, speed: float, turn: float, route: Vector3,
        external: Vector3, busy: bool, hand_aim := Vector2.INF) -> void:
    _quiet = _quiet+dt if speed<.03 and absf(turn)<.00001 and not busy else 0.0
    _changed += dt
    _hold -= dt
    var steer := 0.0
    if route.length_squared()>.001:
        # Match the motor's handling of the exact half-turn. A local
        # atan2 can choose the opposite sign at the wrap to +/- pi.
        steer = angle_difference(body.basis.get_euler().y,atan2(-route.x,-route.z))
    # Begin unwinding as the body catches the new heading.
    if turn*steer>0.0:
        steer -= signf(steer)*minf(absf(steer)*.86,absf(turn)*.126/maxf(dt,.0001))
    _route_lead = lerpf(_route_lead,clampf(steer,-.89,.89),1.0-exp(-dt*22.0))
    if speed>.12 or _requested!=0.0:
        _last_noise = Vector3.INF
    if external.is_finite():
        if task!=Task.SOUND and speed<=.12:
            _last_noise = external
        if task!=Task.SOUND or external.distance_squared_to(target)>1.0:
            _change(Task.SOUND,external,0.0)
        target = external
        _requested = 0.0
        _manual = 0.0
        _manual_hold = false
    elif task==Task.SOUND:
        _ahead()
    elif hand_aim.is_finite() and _requested==0.0 and not _manual_hold:
        if task!=Task.HANDS:
            _change(Task.HANDS,Vector3.INF,0.0)
    elif _requested!=0.0:
        _manual = _requested
        _requested = 0.0
        _change(Task.GLANCE,_point(body,_manual*1.04,1.41,11.0+speed*2.0),1.08)
    elif task==Task.HANDS:
        _ahead()
        _hold = _random.randf_range(.62,1.21)
    elif target.is_finite() and (body.affine_inverse()*target-EYE_LINE).z>.0:
        # The path has taken the point behind us. Let the neck unwind.
        _manual_hold = false
        _ahead()
    elif task==Task.GLANCE:
        if _hold<=0.0 and not _manual_hold:
            _ahead()
    elif absf(_route_lead)>.31 or (task==Task.ROUTE and absf(_route_lead)>.08):
        if task!=Task.ROUTE:
            _change(Task.ROUTE,Vector3.INF,0.0)
    elif task==Task.ROUTE or (task==Task.SCAN and (busy or speed>=_scan_until_speed)):
        _ahead()
    elif task==Task.SCAN:
        if _detail and _hold<.57:
            _detail = false
            target += body.basis*Vector3(_random.randf_range(-.74,.74),-.48,0.0)
        if _hold<=0.0:
            if _linked and _quiet>.82:
                _watch(body,true)
            else:
                _ahead()
    elif _hold<=0.0 and not busy:
        _scan(body,speed)
    _blinks(dt)
    _drift_time -= dt
    if _drift_time<=0.0:
        _drift_time = _random.randf_range(.35,1.04)
        _drift = Vector2(_random.randf_range(-.019,.019),_random.randf_range(-.012,.012))

    var goal := Vector2(_route_lead,-.049-.038*smoothstep(1.4,4.2,speed))
    if target.is_finite():
        var delta := body.affine_inverse()*target-EYE_LINE
        goal = Vector2(atan2(-delta.x,-delta.z),atan2(delta.y,Vector2(delta.x,delta.z).length()))
        # Carry a fixation through the turn, even during a planted pivot.
        focus.angle.x -= turn
        var outward := maxf(-signf(turn)*head.angle.x,0.0)
        head.angle.x -= turn*.88*(1.0-smoothstep(.52,.95,outward))
    goal.x = clampf(goal.x,-1.24,1.24)
    goal.y = clampf(goal.y,-.32,.24)
    var share := .33+.48*smoothstep(.15,.89,absf(goal.x))
    if task==Task.SOUND:
        share = .87
    var guide := Vector2(clampf(goal.x*share,-.968,.968),goal.y*.66)
    var chest := Vector2(guide.x*.30*smoothstep(.08,.68,absf(guide.x)),guide.y*.19)
    if task==Task.HANDS:
        goal = hand_aim
        guide = goal*Vector2(.70,.77)
        chest = guide*Vector2(.27,.24)
    focus.tick(goal+_drift,54.0,8.9,dt)
    head.tick(_head_start if _changed<_head_delay else guide,15.8 if task==Task.SOUND else 13.0,3.29,dt)
    head.angle.x = clampf(head.angle.x,-.99,.99)
    ribs.tick(_ribs_start if _changed<_head_delay+.09 else chest,8.9,1.12,dt)
