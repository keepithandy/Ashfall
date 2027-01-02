extends "res://scripts/levels/npc_footwork.gd"
## Foot placement for the walking lab. The shared planner still owns support
## transport, the first push, stopping and in-place turns.
# A full same-foot stride spans two step phases. Values from 0.6 to 2.0
# describe forward offset from the hip, lowest tread height and boot pitch.
# Fitted to CMU 16_35 and 16_45, scaled for 44 cm links and rigid soles.
const RECOVERY := [
    Vector3(-0.466,0.000,-1.00), Vector3(-0.530,0.048,-1.23),
    Vector3(-0.583,0.113,-1.36), Vector3(-0.590,0.178,-1.44),
    Vector3(-0.555,0.229,-1.49), Vector3(-0.470,0.249,-1.45),
    Vector3(-0.365,0.231,-1.31), Vector3(-0.243,0.193,-1.08),
    Vector3(-0.119,0.126,-0.79), Vector3(0.006,0.073,-0.51),
    Vector3(0.129,0.054,-0.24), Vector3(0.232,0.055,-0.026),
    Vector3(0.282,0.047,0.092), Vector3(0.274,0.026,0.110),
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
# Equal 44 cm thigh and shin links on the walking rig. A change of
# pace can otherwise fold an extended knee much faster than either gait.
const LEG_SPAN := .88
const KNEE_RATE := 12.42
var running := 0.0
var bracing := 0.0
var _step := 0.0
var _mix := 0.0
var _accel := 0.0
var _moving_foot := [false,false]
var _release := [0.6,0.6]
var _style := [0.0,0.0]
var _start := [Vector3.ZERO,Vector3.ZERO]
var _height := 0.945
var _motor_height := .945
var _shift := 0.0
var _rest_load := 0.0
var _flex := 0.0
var _knee := Vector2.ZERO
var _closing_step := false
# Keep a deliberate stagger until another step or a turn replaces it.
# The regular gather must not silently walk the boot back to neutral.
var stationed := false
var replanting := -1
var _plant_target := Vector3.ZERO
var _plant_yaw := 0.0
var _stamp := false
var _elapsed := 0.0
var _balance := 0.0
var _foot_midpoint := 0.0
var _pass := Vector2.ZERO
var _open := 0.0

func replant(index: int, at: Vector3, angle: float, press := false) -> void:
    assert(not moving and stepping<0 and replanting<0 and index in [0,1])
    stationed = true
    replanting = index
    _elapsed = 0.0
    _plant_target = at
    _plant_yaw = angle
    _stamp = press
    boots[index].progress = 0.0

func _leave_post() -> void:
    if replanting>=0:
        # A turn during a foot adjustment hands its current ankle position
        # and clearance to the moving planner, including an unfinished swing.
        stepping = -1
    stationed = false
    replanting = -1
    _balance = 0.0

func _adjust_stance(dt: float, blend: float) -> void:
    turning = false
    _side_bias = lerpf(_side_bias,0.0,blend)
    loading = _side_bias
    if replanting<0:
        return
    var i := replanting
    var boot := boots[i]
    var before := .36 if _stamp else .43
    var swing := .39 if _stamp else .34
    var after := .54
    var start := _elapsed
    _elapsed += dt
    var u := clampf((_elapsed-before)/swing,0.0,1.0)
    # Load the opposite leg before breaking contact, then accept weight
    # only after touchdown. A stamping step lifts higher and descends faster.
    _balance = smoothstep(0.0,before+.056,_elapsed)*(1.0-smoothstep(
        before+swing-.066,before+swing+after,_elapsed))
    if u>0.0 and start<before+swing:
        stepping = i
        var travel := clampf((u-.055)/.89,0.0,1.0)
        boot.advance(_plant_target,_plant_yaw,travel)
        var arc := sin(PI*u)
        var height := .033*arc*arc
        if _stamp:
            height = .085*smoothstep(0.0,.54,u)*(1.0-smoothstep(.65,1.0,u))
        boot.lift = height
        boot.pitch = (-.117*sin(TAU*u) if not _stamp else .092*arc)*arc
        boot.planted = u>=1.0
        if boot.planted:
            _previous = i
            landed = i
            boot.lift = 0.0
            boot.pitch = 0.0
            stepping = -1
    if _elapsed>=before+swing+after:
        replanting = -1
        _balance = 0.0

func reset() -> void:
    super.reset()
    _leave_post()
    _foot_midpoint = 0.0
    _pass = Vector2.ZERO
    _open = 0.0
    _moving_foot.fill(false)
    _style.fill(0.0)
    _mix = 0.0
    running = 0.0
    bracing = 0.0
    _height = 0.945
    _motor_height = .945
    _shift = 0.0
    _rest_load = 0.0
    _flex = 0.0
    _knee = Vector2.ZERO

static func step_size(speed: float, rate: float) -> float:
    if speed<=1.72:
        return Motor.stride_length(speed,rate)
    var length := lerpf(Motor.spacing(1.72),0.85,smoothstep(1.72,2.17,speed))
    length += clampf(speed-2.17,0.0,2.03)*.267+maxf(speed-4.2,0.0)*.093
    return length*lerpf(1.0,0.71,smoothstep(0.45,3.8,absf(rate)))

func advance_phase(phase: float, speed: float, turn: float, dt: float, braking := false) -> float:
    if not moving and speed>0.025:
        phase = Motor.CONTACT_SPACING*0.5
    var rate := speed/step_size(speed,turn/dt)
    var cut := absf(turn)>.6*dt
    if moving and speed>.025 and not _launch and (braking or speed<_was_speed-dt*.65 or cut):
        # Finish a swing through braking. Once the stance is reaching,
        # the next heel needs to come down before the old toe lets go.
        var span := 0.0
        for i in 2:
            if boots[i].planted:
                span = maxf(span,boots[i].anchor.distance_to(_rest(i)))
        var extended := smoothstep(.33,.54,span)
        var braking_weight := smoothstep(.65,3.0,(_was_speed-speed)/dt)
        var cadence := lerpf(1.58,3.36,smoothstep(.27,2.87,speed))
        var finish := 1.0 if braking or cut else .913*(1.0-smoothstep(2.19,2.83,speed))
        rate = maxf(rate,maxf(braking_weight*cadence,extended*3.62)*finish)
    return phase+Motor.CONTACT_SPACING*rate*dt

func begin_tick(dt: float,motion: Vector3,turn: float,speed: float,contacts: int,phase: float,braking: bool) -> void:
    _accel = clampf((speed-_was_speed)/maxf(dt,0.00001),-6.0,4.55)
    var starting := not moving and speed>.025
    if stationed and (speed>.025 or absf(turn)>.002*dt):
        _leave_post()
    super.begin_tick(dt,motion,turn,speed,contacts,phase,braking)
    # When both soles are down the idle pose can already be carrying
    # weight. Keep that foot under him through the first push.
    if starting and _launch and absf(_rest_load)>.012 and absf(turn)<.5*dt:
        parity = (1 if _rest_load>0.0 else 0)^(contacts%2)
        _side_bias = _rest_load
        loading = _side_bias
    var braking_step := not moving and stepping>=0 and not stationed
    var change := 1.0 if braking_step else smoothstep(.48,3.9,absf(_accel))
    _flex = move_toward(_flex,change,dt*(10.0 if change>_flex else 4.0))
    _step = step_size(speed,turn/maxf(dt,0.00001))
    _mix = smoothstep(1.72,2.72,speed)
    running = lerpf(running,_mix,1.0-exp(-dt*12.0))
    if not moving or _launch:
        _moving_foot.fill(false)
        _style.fill(0.0)

func _gather(dt: float,rate: float,blend: float) -> void:
    if stationed:
        _adjust_stance(dt,blend)
        return
    var new_step := stepping<0
    super._gather(dt,rate,blend)
    if new_step:
        _closing_step = not turning
    if not _closing_step:
        return
    # A short closing step grazes the floor. Carry over the incoming
    # airborne height without adding a full high step on top of it.
    if stepping>=0:
        var boot := boots[stepping]
        var descent := _start_lift*(1.0-smoothstep(0.0,1.0,boot.progress))
        boot.lift = lerpf(descent,boot.lift,.54)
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
    var prior := boot.ankle(Basis.IDENTITY)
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
    var sprint := smoothstep(4.2,5.55,speed)
    # Land a little wider when another push is required across the old
    # course. The width only applies to swing targets and future contacts.
    var width := lerpf(0.081,0.068,_mix)+.024*bracing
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
        # A landing made at a run may become a walk before toe off.
        # In that case keep a support until the opposite heel arrives.
        var gait := maxf(_mix,_style[i])
        var off := lerpf(lerpf(1.192,1.103,smoothstep(1.42,1.86,speed)),lerpf(0.676,0.506,speed_ratio)-.033*sprint,gait)
        var time_left := clampf((1.0-cycle)*_step/maxf(speed,.94),0.0,.21)
        var arrival := speed+minf(0.0,_accel)*time_left
        var departure := maxf(off,1.04-.54*smoothstep(1.90,2.64,arrival))
        var reach := boot.anchor.distance_to(foot_at_rest)
        var early_toe := smoothstep(0.365,0.576,reach)
        var roll_amount := lerpf(1.0,0.79,smoothstep(0.95,3.1,absf(_rate)))
        var release := maxf(early_toe,roll_amount*smoothstep(off-0.38,off+0.045,cycle))
        var heel := lerpf(0.22,0.075,gait)
        var goal_pitch := heel*(1.0-smoothstep(0.0,0.15,cycle))-lerpf(0.86,1.01,gait)*release
        boot.pitch = move_toward(boot.pitch,goal_pitch,_dt*lerpf(6.2,11.2,gait))
        boot.lift = 0.0
        boot.planted = true
        var walking_landing := arrival<1.94 and cycle<1.0 and reach<.65
        if (cycle<departure and reach<.552) or walking_landing:
            return
        _moving_foot[i] = true
        _style[i] = gait
        # Braking into a cut can shorten the predicted support interval
        # after this boot has already rolled onto its toe. Do not start a
        # swing part-way through its recovery on that first airborne tick.
        var elapsed := minf(.041,_dt*speed/_step)
        _release[i] = maxf(cycle-elapsed,minf(cycle,departure))
        _start[i] = Vector3(0.02-boot.ankle(Basis.IDENTITY).z+maxf(0.0,cycle-_release[i])*_step,boot.lift,boot.pitch)
    var f := clampf((cycle-_release[i])/(2.0-_release[i]),0.0,1.0)
    var style := lerpf(_style[i],_mix,smoothstep(0.06,0.84,f))
    var pose := _sample(RECOVERY,f)
    var power := lerpf(0.77,1.0,speed_ratio)
    pose.x *= lerpf(power,1.0,smoothstep(0.58,1.0,f))
    pose.y *= lerpf(0.64,1.0,speed_ratio)+.099*sprint
    pose.z *= lerpf(0.87,1.0,speed_ratio)
    var walk := _sample(WALK_RECOVERY,f)
    walk.x *= _step
    pose = walk.lerp(pose,style)
    var easing := smoothstep(0.0,lerpf(.28,.212,style),f)
    var from: Vector3 = _start[i]
    var original: Vector3 = RECOVERY[0]
    pose.x += (from.x-lerpf(-0.530*_step,original.x*power,style))*(1.0-easing)
    pose.z += (from.z-lerpf(-0.86,original.z*lerpf(0.87,1.0,speed_ratio),style))*(1.0-easing)
    var pitch_angle := move_toward(boot.pitch,pose.z,_dt*11.42)
    # Preserve the toe or heel pivot while following the ankle path.
    var pivot := Vector3(0.0,-SOLE_HEIGHT,HEEL if pitch_angle>0.0 else TOE)
    var roll := pivot-Basis(Vector3.RIGHT,pitch_angle)*pivot
    # When an airborne boot passes through level, a hard minimum between
    # the toe and heel heights creates a corner in the ankle path. Round
    # that corner inside swing and leave both contact edges exact on land.
    var separation := absf((HEEL-TOE)*sin(pitch_angle))
    var soft := .032*smoothstep(.48,.67,f)*(1.0-smoothstep(.79,.99,f))
    pose.y += style*.5*(sqrt(separation*separation+soft*soft)-separation)
    # Keep travelling back with the ground on departure. Lift comes
    # from the rolling sole first and then from the folding knee.
    var trail := maxf(0.0,1.0-f/.236)
    pose.x -= style*power*.65*f*trail*trail
    pose.y *= 1.0-style*.62*(1.0-smoothstep(0.0,.141,f))
    # Start shortening a step before landing if the walk is turning
    # into a run. Keep the same endpoint when changing pace mid-swing.
    var remaining := (2.0-cycle)*_step
    var expected := speed+_accel*minf(0.16,remaining/maxf(speed,1.0))
    var expected_run := smoothstep(1.72,2.72,expected)
    var fore := lerpf(minf(0.46*_step,0.352),lerpf(0.16,0.175,speed_ratio),expected_run)
    # Match ground velocity at touchdown. Ease out the reaching foot
    # over the last part of flight instead of abruptly dragging it back.
    var cap := lerpf(.011,.101,expected_run)
    var reach_phase := minf(1.0,remaining/(2.0*cap))
    fore += cap*reach_phase*(2.0-reach_phase)
    var approach := lerpf(pose.x+roll.z,fore,smoothstep(0.77,0.985,f))
    var anchor := foot_at_rest+aim*approach
    anchor.x = side*maxf(0.055,side*anchor.x)
    var angle := lead+clampf(_rate*0.17*(1.0-f),-0.3,0.3)
    var weight := smoothstep(0.0,lerpf(.043,.021,style),f)
    # On a sharp cut the old toe can be on the far side of the new
    # direction. Arc the ankle out of the actual contact instead of
    # projecting it onto the new lane in the first airborne frame.
    boot.yaw = rotate_toward(boot.yaw,lerp_angle(boot.yaw,angle,weight),_dt*7.2)
    var offset := roll.rotated(Vector3.UP,boot.yaw)
    var next := boot.anchor.lerp(anchor,weight)+offset
    var sideways := lerpf(1.02,3.2,smoothstep(.0,.17,f))
    var forward := lerpf(.84,4.2+speed*1.65,smoothstep(.0,.13,f))
    var backward := lerpf(.55,2.72,smoothstep(.04,.21,f))
    next.x = move_toward(prior.x,next.x,_dt*sideways)
    next.z = clampf(next.z,prior.z-_dt*forward,prior.z+_dt*backward)
    boot.anchor = next-offset
    boot.pitch = pitch_angle
    boot.lift = maxf(0.0,pose.y)
    boot.progress = f
    boot.planted = boot.lift<=.00001

# The motor limits its rise relative to the previous left hip. Give it
# its own last sample. Feeding the final tilted hip back here accumulates
# the postural offset on every high-frequency tick of a weight shift.
func prepare_pose(actor: Node3D) -> void:
    actor.legs[0].position.y = _motor_height

func adjust_height(actor: Node3D,phase: float,dt: float,balance := Vector3.ZERO) -> void:
    _motor_height = actor.legs[0].position.y
    var y := _motor_height
    var mid := (boots[0].anchor.z+boots[1].anchor.z-.04)*.34 if stationed else 0.0
    _foot_midpoint = move_toward(_foot_midpoint,mid,dt*.117)
    balance.z += _foot_midpoint
    if replanting>=0:
        var side := 1.0 if replanting==0 else -1.0
        balance.x = lerpf(balance.x,.071*side,_balance)
        balance.y -= .009*_balance
        balance.z = lerpf(balance.z,(boots[1-replanting].anchor.z-.02)*.59,_balance)
    _rest_load = balance.x if not moving and not turning and stepping<0 else 0.0
    # The new stance can swap sides in one tick. Transfer the pelvis
    # continuously across the planted feet, including the start from idle.
    var desired: float = actor.torso.position.x
    if not moving or not _launch:
        desired += balance.x
    _shift = move_toward(_shift,desired,dt*.46)
    var lateral: float = _shift-actor.torso.position.x
    # A loaded runner compresses during stance, then extends through
    # push-off. At rest a lateral shift lifts the carrying hip slightly.
    var stride := smoothstep(2.60,4.20,_was_speed)
    var height := .902+.007*stride-(.034+.003*stride)*cos(TAU*(phase-.235))
    y = lerpf(y,height-bend*.46,running)+balance.y
    # Take the load on a bent knee, deepest just after the boot lands.
    y -= bracing*(.023+.007*cos(TAU*(phase-.18)))
    y = clampf(y,_height-1.25*dt,_height+1.02*dt)
    for i in 2:
        var side := -1.0 if i==0 else 1.0
        actor.legs[i].position.x += lateral
        actor.legs[i].position.z += balance.z
        var rotation := .008*cos(actor.gait-.23)+.0025*sin(2.*actor.gait)
        actor.legs[i].position.z += side*running*(rotation-.014*cos(actor.gait))
    # While changing pace the heel roll and the hip curve can arrive
    # out of phase. Find the height interval both knees can reach in
    # this tick, then honour the planted boot if the intervals conflict.
    _clear_treads(actor,dt)
    var lower_bound := Vector2.ZERO
    var low := _height-1.05*dt
    var high := _height+.93*dt
    for i in 2:
        var ankle: Vector3 = actor._targets[i]
        var top: Vector3 = actor.legs[i].position
        var span := Vector2(ankle.x-top.x,ankle.z-top.z)
        if boots[i].lift>0.001:
            # Once unloaded the heel comes forward instead of forcing a
            # second dip of the hips. Leave a little flex in the swing knee.
            var link := lerpf(0.879,0.874,smoothstep(0.0,0.06,boots[i].lift))
            span = span.limit_length(sqrt(maxf(0.0,link*link-(y-ankle.y)*(y-ankle.y))))
            actor._targets[i].x = top.x+span.x
            actor._targets[i].z = top.z+span.y
        # Leave some bend available for the change of pace. The
        # inverse knee angle becomes very sensitive near full extension.
        var length := lerpf(lerpf(.879,.874,running),.869,_flex)
        var tilt := balance.x*(.14 if i==1 else -.14)
        var floor_y := ankle.y-tilt
        var horizontal := span.length_squared()
        high = minf(high,floor_y+sqrt(maxf(.01,length*length-horizontal)))
        if _knee[i]>0.0:
            var max_bend := KNEE_RATE*dt
            var reach := LEG_SPAN*cos(.5*maxf(0.0,_knee[i]-max_bend))
            var compress := LEG_SPAN*cos(.5*minf(PI,_knee[i]+max_bend))
            lower_bound[i] = floor_y+sqrt(maxf(0.0,compress*compress-horizontal))
            low = maxf(low,lower_bound[i])
            high = minf(high,floor_y+sqrt(maxf(.0,reach*reach-horizontal)))
    y = minf(maxf(y,low),high)
    _height = y
    actor.torso.position += Vector3(lateral,0,balance.z)
    actor.torso.position.y = y+0.02
    for i in 2:
        var tilt := balance.x*(.14 if i==1 else -.14)
        # During the flight of a slowing stride both legs can be near
        # extension. Take any small remaining correction out of heel lift.
        if lower_bound[i]>y and not boots[i].planted:
            var trim := minf(lower_bound[i]-y,minf(.029+.011*running,.815*boots[i].lift))
            actor._targets[i].y -= trim
            boots[i].lift -= trim
        actor._pose_leg(i,y+tilt,actor._targets[i],actor._soles[i])
        _knee[i] = -actor.shins[i].rotation.x
    _clear_knees(actor,dt)

# A very tight cut carries the planted leg across the old travel line.
# Only guide a free boot, and blend out before it accepts weight.
func _clear_treads(actor: Node3D,dt: float) -> void:
    var centre := Vector3(0,-.035,-.048)
    var gap: Vector3 = actor._targets[1]+actor._soles[1]*centre-actor._targets[0]-actor._soles[0]*centre
    var beside := (1.0-smoothstep(.098,.381,absf(gap.z)))*(1.0-smoothstep(.084,.229,absf(gap.y)))
    var correction := clampf(.153-gap.x,0.0,.128)*beside
    for i in 2:
        var boot := boots[i]
        var free := smoothstep(.001,.03,boot.lift)*(1.0-smoothstep(.78,.985,boot.progress))
        var share := .5 if boots[1-i].lift>.018 else 1.0
        _pass[i] = move_toward(_pass[i],correction*share,dt*1.331) if free>0.0 else 0.0
        actor._targets[i].x += (-1.0 if i==0 else 1.0)*_pass[i]*free

# Swivel around the hip-to-ankle axis to leave space between the knees.
# This changes neither leg length, knee flexion nor either sole transform.
func _clear_knees(actor: Node3D,dt: float) -> void:
    var gap: Vector3 = (actor.legs[1].transform*actor.shins[1].position
        -actor.legs[0].transform*actor.shins[0].position)
    var proximity := 1.0-smoothstep(.049,.269,Vector2(gap.y,gap.z).length())
    var need := smoothstep(.194,.051,gap.x)*proximity
    _open = move_toward(_open,.396*need,dt*4.45)
    if _open<.00001:
        return
    for i in 2:
        var hip: Node3D = actor.legs[i]
        var axis: Vector3 = (actor._targets[i]-hip.position).normalized()
        hip.basis = Basis(axis,-_open if i==0 else _open)*hip.basis
        actor.ankles[i].basis = (hip.basis*actor.shins[i].basis).transposed()*actor._soles[i]
