extends RefCounted
## A running cut has a cost even though the centre of mass keeps moving.
## Steer the course in polar coordinates so reversing a direction never
## interpolates the velocity vector straight through zero.
var facing := 0.0
var effort := 0.0
# The upper body stays ready to drive out of a reversal while the
# measured speed briefly falls below the normal running threshold.
var brace: float:
    get: return maxf(effort,smoothstep(0.0,.26,_exit))
var _plant := 0.0
var _age := 0.0
var _side := 0.0
var _exit := 0.0
var _brake := 0.0
var _hard := false
var _yaw_rate := 0.0

func reset() -> void:
    _age = 0.0
    _yaw_rate = 0.0
    _plant = 0.0
    _side = 0.0
    _exit = 0.0
    _brake = 0.0
    effort = 0.0
    _hard = false

func drive(velocity: Vector3, heading: Vector3, yaw: float, pace: float,
        phase: float, dt: float) -> Vector3:
    var speed := velocity.length()
    var course := atan2(-velocity.x,-velocity.z)
    var goal := atan2(-heading.x,-heading.z)
    var error := angle_difference(course,goal)
    var arc := absf(error)
    var sprint := smoothstep(4.2,5.55,pace)
    var severity := smoothstep(.55,2.97,arc)
    if not _hard and arc>.94 and speed>.78:
        _hard = true
        _side = signf(error)
        _age = 0.0
        # Wait for the load-bearing part of a stride. A sprint has more
        # forward momentum and needs a longer preparation.
        _plant = .083+.067*(1.0-phase)+sprint*.056
        _brake = severity
    if _hard:
        _age += dt
        _brake = maxf(_brake,severity)
        if arc<.23 or (_age>_plant+.145 and error*_side<0.0 and arc<2.95):
            _hard = false
            _exit = .21+.29*_brake
        elif error*_side<0.0 and arc>2.95:
            error = _side*(TAU-arc)
    var prepare := 1.0
    if _hard:
        prepare = smoothstep(_plant*.72,_plant+.096,_age)
        # Once the foot has started accepting load it cannot instantly
        # redirect a second time. A feint can waste a plant.
        if error*_side<0.0:
            prepare = 0.0
    else:
        _exit = maxf(0.0,_exit-dt)
    var load := _brake if _hard else severity
    var recovery := smoothstep(0.0,.42,_exit)
    var corner := smoothstep(.16,1.05,arc)
    var retained := lerpf(.68,.36,load)
    var limit := maxf(1.36,pace*retained)
    var target := lerpf(pace,limit,maxf(corner,float(_hard)))
    target = minf(target,pace*(1.0-.32*recovery))
    var accel := lerpf(4.55,2.05,smoothstep(0.0,.21,_exit))
    speed = move_toward(speed,target,dt*(accel if target>speed else 6.45+sprint*.65))
    var support := .91+.16*cos(TAU*(phase-.17))
    var rate := lerpf(4.24,2.28,smoothstep(2.0,5.46,speed))*support
    var delta := clampf(error*(1.0-exp(-dt*10.0)),-rate*dt,rate*dt)
    course += delta*lerpf(.055,1.0,prepare)
    # The shoulders anticipate the new route a little. Keep the feet
    # facing near the measured travel direction during the braking step.
    var lead := clampf(error*.39,-.244,.244)
    if _hard:
        lead = _side*minf(.26,arc*.41)
    # Changing the target cannot reverse the hips in a single tick.
    var demand := clampf(angle_difference(yaw,course+lead)*15.0,-4.35,4.35)
    _yaw_rate = move_toward(_yaw_rate,demand,32.0*dt)
    facing = yaw+_yaw_rate*dt
    effort = move_toward(effort,maxf(corner,load)*(.6+.4*prepare),dt*4.08)
    return Vector3.FORWARD.rotated(Vector3.UP,course)*speed
