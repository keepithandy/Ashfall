extends "res://scripts/levels/npc_footwork.gd"
## Foot placement for the walking lab. The shared planner still owns support
## transport, the first push, stopping and in-place turns.
# A full same-foot stride spans two step phases. Values from 0.6 to 2.0
# describe forward offset from the hip, lowest tread height and boot pitch.
# Fitted to CMU 16_35 and 16_45, scaled for 44 cm links and rigid soles.
const RECOVERY := [
    Vector3(-0.466,0.000,-1.00), Vector3(-0.530,0.048,-1.23),
    Vector3(-0.570,0.108,-1.40), Vector3(-0.573,0.164,-1.49),
    Vector3(-0.539,0.203,-1.51), Vector3(-0.466,0.222,-1.46),
    Vector3(-0.371,0.200,-1.31), Vector3(-0.263,0.156,-1.09),
    Vector3(-0.144,0.101,-0.81), Vector3(-0.021,0.062,-0.52),
    Vector3(0.103,0.051,-0.23), Vector3(0.210,0.054,0.01),
    Vector3(0.269,0.043,0.10), Vector3(0.266,0.023,0.115),
    Vector3(0.175,0.000,0.075)
]
# Same phase convention for the walking pass (CMU 16_15). Horizontal
# offsets are in step lengths so a short step stays under the body.
const WALK_RECOVERY := [
    Vector3(-0.530,0.000,-0.86), Vector3(-0.525,0.014,-0.95),
    Vector3(-0.490,0.026,-1.00), Vector3(-0.427,0.038,-0.95),
    Vector3(-0.347,0.041,-0.867),Vector3(-0.268,0.032,-0.679),
    Vector3(-0.173,0.023,-0.54), Vector3(-0.066,0.019,-0.383),
    Vector3(0.045,0.017,-0.191), Vector3(0.146,0.020,-0.052),
    Vector3(0.238,0.025,0.045),  Vector3(0.329,0.026,0.151),
    Vector3(0.403,0.019,0.227),  Vector3(0.453,0.009,0.247),
    Vector3(0.460,0.000,0.220)
]
var running := 0.0
var _step := 0.0
var _mix := 0.0
var _accel := 0.0
var _moving_foot := [false,false]
var _release := [0.6,0.6]
var _style := [0.0,0.0]
var _start := [Vector3.ZERO,Vector3.ZERO]
var _height := 0.945

func reset() -> void:
    super.reset()
    _moving_foot.fill(false)
    _style.fill(0.0)
    _mix = 0.0
    running = 0.0
    _height = 0.945

static func step_size(speed: float, rate: float) -> float:
    if speed<=1.72:
        return Motor.stride_length(speed,rate)
    var length := lerpf(Motor.spacing(1.72),0.85,smoothstep(1.72,2.17,speed))
    length += maxf(speed-2.17,0.0)*0.267
    return length*lerpf(1.0,0.71,smoothstep(0.45,3.8,absf(rate)))

func advance_phase(phase: float, speed: float, turn: float, dt: float) -> float:
    if not moving and speed>0.025:
        phase = Motor.CONTACT_SPACING*0.5
    return phase+Motor.CONTACT_SPACING*speed*dt/step_size(speed,turn/dt)

func begin_tick(dt: float,motion: Vector3,turn: float,speed: float,contacts: int,phase: float,braking: bool) -> void:
    _accel = clampf((speed-_was_speed)/maxf(dt,0.00001),-6.0,4.55)
    super.begin_tick(dt,motion,turn,speed,contacts,phase,braking)
    _step = step_size(speed,turn/maxf(dt,0.00001))
    _mix = smoothstep(1.72,2.72,speed)
    running = lerpf(running,_mix,1.0-exp(-dt*12.0))
    if not moving or _launch:
        _moving_foot.fill(false)
        _style.fill(0.0)

func _gather(dt: float,rate: float,blend: float) -> void:
    super._gather(dt,rate,blend)
    if turning:
        return
    # Start returning weight to centre on the last step, while the
    # trailing foot is descending. Never recenter over a foot still out.
    var last := stepping if stepping>=0 else landed
    if last<0:
        return
    var other := boots[1-last]
    if other.planted and other.anchor.distance_to(_rest(1-last))+absf(other.yaw)*0.12<0.012:
        loading *= 1.0-smoothstep(0.48,1.0,_timer/_duration)
        if landed>=0:
            _side_bias = 0.0

func _sample(path: Array,t: float) -> Vector3:
    var frame := clampf(t,0.0,1.0)*(path.size()-1)
    var k := mini(floori(frame),path.size()-2)
    return path[k].cubic_interpolate(path[k+1],path[maxi(0,k-1)],
        path[mini(k+2,path.size()-1)],frame-k)

func stride(i: int,contacts: int,cycle: float,swing: float,lift: float,pitch: float,
        direction: Vector3,speed: float,landing: float,braking: bool) -> void:
    var boot := boots[i]
    var contact := i==((contacts%2)^parity) and contacts!=_last_step
    if contact:
        _moving_foot[i] = false
        _style[i] = _mix
    if _launch:
        super.stride(i,contacts,cycle,swing,lift,pitch,direction,speed,landing,braking)
        return
    var side := -1.0 if i==0 else 1.0
    var lead := clampf(_rate*0.115,-0.42,0.42)
    var aim := direction.rotated(Vector3.UP,lead*0.5)
    var speed_ratio := smoothstep(2.48,4.2,speed)
    var width := lerpf(0.081,0.068,_mix)
    var foot_at_rest := Vector3(side*width,0.0,0.02)
    var lead_distance := lerpf(minf(0.46*_step,0.352),lerpf(0.16,0.175,speed_ratio),_mix)
    if contact:
        var plant := foot_at_rest+aim*(lead_distance-cycle*_step)
        if boot.progress>0.78:
            # The destination can change during the last airborne tick.
            # Limit correction relative to the foot transported in world space.
            boot.anchor = boot.anchor.move_toward(plant,0.85*_dt)
        else:
            boot.anchor = plant
        boot.anchor.x = side*maxf(0.055,side*boot.anchor.x)
        boot.yaw = lead
        boot.progress = 0.0
        boot.push_off = 0.0
        _last_step = contacts
    if not _moving_foot[i]:
        var gait := maxf(_mix,_style[i])
        var off := lerpf(lerpf(1.192,1.103,smoothstep(1.42,1.86,speed)),lerpf(0.68,0.560,speed_ratio),gait)
        var reach := absf(boot.anchor.z-0.02)
        var early_toe := smoothstep(0.365,0.576,reach)
        var roll_amount := lerpf(1.0,0.79,smoothstep(0.95,3.1,absf(_rate)))
        var release := maxf(early_toe,roll_amount*smoothstep(off-0.38,off+0.045,cycle))
        var heel := lerpf(0.22,0.075,gait)
        var goal_pitch := heel*(1.0-smoothstep(0.0,0.15,cycle))-lerpf(0.86,1.01,gait)*release
        boot.pitch = move_toward(boot.pitch,goal_pitch,_dt*lerpf(6.2,11.2,gait))
        boot.lift = 0.0
        boot.planted = true
        if cycle<off and reach<0.556:
            return
        _moving_foot[i] = true
        _style[i] = gait
        _release[i] = minf(cycle,off)
        _start[i] = Vector3(0.02-boot.ankle(Basis.IDENTITY).z+maxf(0.0,cycle-off)*_step,boot.lift,boot.pitch)
    var f := clampf((cycle-_release[i])/(2.0-_release[i]),0.0,1.0)
    var style := lerpf(_style[i],_mix,smoothstep(0.06,0.84,f))
    var pose := _sample(RECOVERY,f)
    var power := lerpf(0.77,1.0,speed_ratio)
    pose.x *= lerpf(power,1.0,smoothstep(0.58,1.0,f))
    pose.y *= lerpf(0.64,1.0,speed_ratio)
    pose.z *= lerpf(0.87,1.0,speed_ratio)
    var walk := _sample(WALK_RECOVERY,f)
    walk.x *= _step
    pose = walk.lerp(pose,style)
    var easing := smoothstep(0.0,0.28,f)
    var from: Vector3 = _start[i]
    var original: Vector3 = RECOVERY[0]
    pose.x += (from.x-lerpf(-0.530*_step,original.x*power,style))*(1.0-easing)
    pose.z += (from.z-lerpf(-0.86,original.z*lerpf(0.87,1.0,speed_ratio),style))*(1.0-easing)
    var pitch_angle := pose.z
    # Preserve the toe or heel pivot while following the ankle path.
    var pivot := Vector3(0.0,-SOLE_HEIGHT,HEEL if pitch_angle>0.0 else TOE)
    var roll := pivot-Basis(Vector3.RIGHT,pitch_angle)*pivot
    # Start shortening a step before landing if the walk is turning
    # into a run. Keep the same endpoint when changing pace mid-swing.
    var remaining := (2.0-cycle)*_step
    var expected := speed+_accel*minf(0.16,remaining/maxf(speed,1.0))
    var expected_run := smoothstep(1.72,2.72,expected)
    var fore := lerpf(minf(0.46*_step,0.352),lerpf(0.16,0.175,speed_ratio),expected_run)
    fore += minf(remaining,lerpf(0.011,0.083,expected_run))
    var approach := lerpf(pose.x+roll.z,fore,smoothstep(0.77,0.985,f))
    var anchor := foot_at_rest+aim*approach
    anchor.x = side*maxf(0.055,side*anchor.x)
    var angle := lead+clampf(_rate*0.17*(1.0-f),-0.3,0.3)
    var weight := smoothstep(0.0,0.043,f)
    boot.anchor = boot.anchor.lerp(anchor,weight)
    boot.yaw = lerp_angle(boot.yaw,angle,weight)
    boot.pitch = pitch_angle
    boot.lift = maxf(0.0,pose.y)
    boot.progress = f
    boot.planted = false

func adjust_height(actor: Node3D,phase: float,dt: float) -> void:
    var y: float = actor.legs[0].position.y
    if running<0.001:
        _height = y
        return
    var height := 0.895-0.033*cos(TAU*(phase-0.238))
    y = lerpf(y,height-bend*0.46,running)
    y = clampf(y,_height-1.25*dt,_height+1.02*dt)
    for i in 2:
        var ankle: Vector3 = actor._targets[i]
        var top: Vector3 = actor.legs[i].position
        var span := Vector2(ankle.x-top.x,ankle.z-top.z)
        if boots[i].lift>0.001:
            # Once unloaded the heel comes forward instead of forcing a
            # second dip of the hips. Leave a little flex in the swing knee.
            var link := lerpf(0.879,0.868,smoothstep(0.0,0.06,boots[i].lift))
            span = span.limit_length(sqrt(maxf(0.0,link*link-(y-ankle.y)*(y-ankle.y))))
            actor._targets[i].x = top.x+span.x
            actor._targets[i].z = top.z+span.y
        var length := lerpf(0.879,0.869,running)
        y = minf(y,ankle.y+sqrt(maxf(0.01,length*length-span.length_squared())))
    _height = y
    actor.torso.position.y = y+0.02
    for i in 2:
        actor._pose_leg(i,y,actor._targets[i],actor._soles[i])
