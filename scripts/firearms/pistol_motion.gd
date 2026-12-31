extends RefCounted
## One timeline for draw, high carry and aim. Each change has the same ease
## curve. Overlapping changes keep the wrist moving through an interruption.
const Feedback = preload("res://scripts/levels/stride_feedback.gd")
const Actor = preload("res://scripts/levels/natural_player.gd")
const RECOVERY := 0.24
const DURATION := 1.0 / Feedback.RAISE_SPEED

var _rest := Transform3D.IDENTITY
var _velocity := Vector2.ZERO
var _inertia := Vector2.ZERO
var _step_lag := Vector2.ZERO
var _stance := 0.0
var _air := 0.0
var _vertical := 0.0
var _impact := 0.0
var _land_time := 0.0
var _offset := Vector3.ZERO
var _roll := Vector3.ZERO
var _start := Vector3.ZERO
var _goal := Vector3.ZERO
var _time := 0.0
var _changes: Array[Vector4] = [] # draw, carry, aim, time requested

func bind_player(player: Actor) -> void:
    _rest = Feedback.carry_pose(Transform3D(Basis.IDENTITY, player._flash_base), 1.0).affine_inverse()
    player.landed.connect(land)

static func carry_weight(player: Actor, pace: float) -> float:
    if player.sprinting or pace > Actor.JOG + 0.4:
        return 1.0
    return 0.64 if player.jogging and pace > 1.45 else 0.0

func reset() -> void:
    _velocity = Vector2.ZERO
    _inertia = Vector2.ZERO
    _step_lag = Vector2.ZERO
    _stance = 0.0
    _air = 0.0
    _vertical = 0.0
    _impact = 0.0
    _land_time = 0.0
    _offset = Vector3.ZERO
    _roll = Vector3.ZERO
    _changes.clear()
    _start = Vector3.ZERO
    _goal = Vector3.ZERO
    _time = 0.0

func advance(dt: float, goal: Vector3) -> Vector3:
    # Keep the last physics interval for interpolated render samples.
    while not _changes.is_empty() and _time - _changes[0].w >= DURATION:
        var done: Vector4 = _changes.pop_front()
        _start = Vector3(done.x, done.y, done.z)
    if _changes.is_empty():
        _time = 0.0
    if _goal != goal:
        _goal = goal
        _changes.append(Vector4(goal.x, goal.y, goal.z, _time))
    _time += dt
    return sample()

func sample(behind := 0.0) -> Vector3:
    var weights := _start
    var previous := _start
    for change in _changes:
        var target := Vector3(change.x, change.y, change.z)
        var age := _time - change.w - behind
        if age >= DURATION:
            weights = target
        elif age > 0.0:
            weights += (target - previous) * smoothstep(0.0, DURATION, age)
        previous = target
    return weights.clampf(0.0, 1.0)

func land(speed: float) -> void:
    # Only contact events from the controller qualify. Curbs and stair
    # risers can have a large measured vertical speed without an impact.
    _impact = clampf(speed / 4.2, 0.0, 1.55)
    _land_time = 0.0

# Keep this separate from the stride. The wrist trails a sidestep, then
# catches up as the body brakes. A steady pace adds no repeating bounce.
func balance(dt: float, local: Vector2, stance: float, airborne: bool, vy: float,
        running: float, influence: float, landing: float) -> Transform3D:
    _velocity = _velocity.lerp(local, 1.0 - exp(-dt * 10.0))
    _inertia = (_velocity - local).limit_length(0.55)
    _step_lag = _step_lag.lerp(_inertia, 1.0 - exp(-dt * 22.0))
    _stance = lerpf(_stance, stance, 1.0 - exp(-dt * 11.0))
    var lower := stance - _stance
    var shift := Vector3(0.036 * _step_lag.x - 0.006 * _velocity.x,
        0.017 * lower, 0.029 * _step_lag.y + 0.009 * _stance)
    var twist := Vector3(-0.025 * _step_lag.y + 0.048 * lower,
        0.068 * _step_lag.x, 0.081 * _step_lag.x - 0.042 * _velocity.x - 0.026 * _stance)
    shift *= 1.0 - running
    twist *= 1.0 - running

    # Draw the arm in on takeoff. Let it compress once on landing, with
    # enough damping to settle as firing control returns.
    var follow := 1.0 - exp(-dt * 14.0)
    _air = lerpf(_air, float(airborne), follow)
    _vertical = lerpf(_vertical, clampf(vy / 4.2, -1.0, 1.0) if airborne else 0.0, follow)
    _land_time = minf(0.28, _land_time + dt)
    var sink := _impact * landing * (smoothstep(0.0, 0.075, _land_time) - smoothstep(0.075, 0.28, _land_time))
    shift += Vector3(-0.012 * _air, -0.005 * _vertical - 0.011 * sink, 0.012 * _air - 0.003 * sink)
    twist += Vector3(0.035 * _air - 0.025 * _vertical - 0.030 * sink, 0.045 * _air, -0.063 * _air + 0.024 * sink)
    var axis := Basis.from_euler(twist * influence)
    var pivot := Vector3(0.162, -0.132, -0.258)
    return Transform3D(axis, pivot - axis * pivot + shift * influence)

# The shoulder advances once per stride. Rotate around the forward part of
# the slide so the wrist gets more travel than the muzzle. No vertical bounce.
func running_pose(dt: float, phase: float, look: Vector2, influence: float) -> Transform3D:
    var stride := phase * PI - 0.48
    var cross := sin(stride)
    var reach := cos(stride)
    var offset := Vector3(0.0022 * cross, 0.0, -0.004 * reach)
    offset += Vector3(0.032 * _inertia.x - 0.10 * look.x, 0.053 * look.y, 0.038 * _inertia.y)
    var turn := Vector3(0.014 * reach + 0.10 * _inertia.y + 0.25 * look.y,
        -0.013 * reach + 0.48 * look.x, 0.034 * cross - 0.065 * _velocity.x + 0.33 * look.x)
    var response := 1.0 - exp(-dt * 17.0)
    _offset = _offset.lerp(offset, response)
    _roll = _roll.lerp(turn, response)
    var axis := Basis.from_euler(_roll * influence)
    var center := Vector3(0.145, 0.020, -0.34)
    return Transform3D(axis, center - axis * center + _offset * influence)

# Crossroads and Guns Lab use the same wrist path and camera-relative pivot.
func view_transform(player: Actor, dt: float, pose: Vector3, amount: float) -> Transform3D:
    var local := player.global_basis.inverse() * player.get_real_velocity()
    var running := smoothstep(0.0, 0.64, pose.y)
    var stance := inverse_lerp(Actor.STAND_EYE, Actor.CROUCH_EYE, player._eye)
    var offset := balance(dt, Vector2(local.x, local.z) / Actor.SPRINT_SPEED, stance,
        not player.is_on_floor(), player.velocity.y, running, amount, player.preferences.landing_dip)
    var run := running_pose(dt, player._bob_phase, player._look_lag, amount)
    # Remove translation only. The eye already applies recoil.
    var base := Transform3D(Basis.IDENTITY, -player.camera.position)
    var grip := base * Feedback.carry_pose(player.flashlight.transform, 1.0) * _rest
    var low := base * Feedback.carry_pose(player.flashlight.transform, 0.0) * _rest
    var moving := offset * grip.interpolate_with(run, running)
    var carry := moving.interpolate_with(Transform3D.IDENTITY, pose.z)
    return low.interpolate_with(carry, pose.x).scaled(Vector3.ONE * Feedback.VIEW_SCALE)
