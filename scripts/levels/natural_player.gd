extends "res://scripts/levels/exploration_player.gd"
## Natural travel. The field and Movement Lab share the same physics and view.
const EMPTY_WALK := 2.35
const FULL_PACK_WALK := 1.80
const CURB_HEIGHT := 0.35
const JOG := WALK_SPEED
const WALK_HZ := 2.0
const JOG_HZ := 2.75
const SPRINT_HZ := 3.25

# Any cargo retains the original field curve, including fractional kilograms.
# The base controller applies the mobility multiplier once.
var _loaded_walk_base := FULL_PACK_WALK / _full_load_mobility
var _free_stride := false
var _view_scale := 1.0
var _torch_swing := 0.0
var natural := true
var jog_requested := false
var pistol_equipped := false
var sight_weight := 0.0
var sight_fov := 49.0
var sight_kick := Vector3.ZERO
var jogging: bool:
    get: return natural and jog_requested and not crouched and not sprinting

var gait_phase := 0.0
var _previous_phase := 0.0
var _previous_feet := Vector3.ZERO
var _surface_speed := 0.0
var _effort := 0.0


func _update_hud() -> void:
    super._update_hud()
    if jogging and stance_label != null:
        stance_label.text = "JOG" + ("   /   WINDED" if exhausted else "") + ("   /   LIGHT" if flashlight.visible else "")

func _walk_base() -> float:
    if not natural:
        return WALK_SPEED
    return EMPTY_WALK if mobility_scale == 1.0 else _loaded_walk_base

func walk_target() -> float:
    return _walk_base() * mobility_scale

func gait_name() -> String:
    if crouched or sprinting:
        return "Crouch" if crouched else "Sprint"
    return "Jog" if jogging else "Walk"

func _ready() -> void:
    super._ready()
    arrival_reset.connect(_reset_motion)
    _reset_motion()

func _reset_motion() -> void:
    step_up_height = CURB_HEIGHT if natural else STEP_HEIGHT
    _previous_feet = global_position
    # Start with feet together, half a step before the first contact.
    gait_phase = 0.5
    _previous_phase = gait_phase
    _surface_speed = 0.0
    _free_stride = false
    _view_scale = 1.0
    _torch_swing = 0.0
    flashlight.position = _flash_base
    flashlight.rotation = Vector3.ZERO
    _effort = 0.0
    _bob_phase = 0.0
    _bob_amp = 0.0
    _breath_phase = 0.0
    _roll = 0.0
    _sprint_t = 0.0
    head.position = Vector3.UP * STAND_EYE
    camera.position = Vector3.ZERO
    camera.rotation = Vector3.ZERO
    _applied_fov = _base_fov
    camera.fov = _applied_fov

func _update_gait(motion: Vector2, want_sprint: bool, on_floor: bool, actual_speed: float, delta: float) -> void:
    super._update_gait(motion, want_sprint, on_floor, actual_speed, delta)
    walk_speed = JOG if jog_requested else _walk_base()
    # Sprint starts with a few walking ticks before it earns sprint speed.
    _free_stride = natural and mobility_scale == 1.0 and not (crouched or jog_requested or want_sprint)

func _physics_process(delta: float) -> void:
    var start := global_position
    _previous_feet = Vector3(start.x, _follow_y, start.z)
    _previous_phase = gait_phase
    super._physics_process(delta)
    if not natural:
        return
    var travel := global_position - start
    if _teleported or travel.length_squared() > 1.0:
        _reset_motion()
        return
    # Follow the grade on ramps. A discrete lift over a riser isn't a stride.
    _surface_speed = 0.0
    var planar := Vector2(travel.x, travel.z).length()
    if is_on_floor() and planar > 0.0001:
        var distance := planar
        # Include the contact tolerance at the walkable 52° boundary.
        if absf(travel.y) <= planar * tan(MAX_SLOPE + 0.01) + 0.001:
            distance = travel.length()
        _surface_speed = distance / delta
        gait_phase += _cadence(_surface_speed) * delta

# Hz varies continuously with achieved speed. Switching Shift or J never
# changes phase or shortens the current stride while the body is slowing.
func _cadence(speed: float) -> float:
    if speed <= FULL_PACK_WALK:
        return WALK_HZ * speed / FULL_PACK_WALK
    if speed <= JOG:
        return lerpf(WALK_HZ, JOG_HZ, inverse_lerp(FULL_PACK_WALK, JOG, speed))
    return lerpf(JOG_HZ, SPRINT_HZ, clampf(inverse_lerp(JOG, SPRINT_SPEED, speed), 0.0, 1.0))

func _ground_velocity(flat: Vector3, wish: Vector3, delta: float) -> Vector3:
    if not natural:
        return super._ground_velocity(flat, wish, delta)
    var dt := delta * lerpf(1.0, LOADED_ACCEL_SCALE, _burden())
    var pace := smoothstep(FULL_PACK_WALK, SPRINT_SPEED, flat.length() / mobility_scale)
    # Come to rest promptly at a walk. A runner needs more room to stop.
    if wish.is_zero_approx():
        return flat.move_toward(Vector3.ZERO, lerpf(13.0, 21.0, pace) * dt)
    # A true about-face plants a foot. On a diagonal, steer immediately
    # while shedding forward speed instead of locking both axes.
    var alignment := flat.normalized().dot(wish.normalized())
    if alignment < -0.999:
        return flat.move_toward(Vector3.ZERO, lerpf(18.0, 22.0, pace) * dt)
    var difference := wish - flat
    var accelerating := flat.dot(difference) >= 0.0
    var rate := lerpf(12.0, 9.0, pace) if accelerating else lerpf(17.0, 14.0, pace)
    if _free_stride and flat.length() <= EMPTY_WALK:
        # A gentle first step builds to full pace in the same time as before.
        # Blend the steering rate through a turn instead of switching at 90°.
        var steering := lerpf(15.0, 17.0, smoothstep(0.0, 1.0, 1.0 - alignment))
        rate = lerpf(8.5, steering, smoothstep(0.0, 0.65, flat.length()))
    # Ease the last part of the acceleration without a long drifting tail.
    rate = minf(rate, 1.0 + difference.length() * 16.0)
    return flat.move_toward(wish, rate * dt)

func _update_camera_motion(delta: float) -> void:
    if not natural:
        super._update_camera_motion(delta)
        return
    # Interpolate positions only. Pitch and yaw still come straight from
    # the mouse. The underlying capsule never moves on a render callback.
    var t := Engine.get_physics_interpolation_fraction()
    var feet := Vector3(global_position.x, _follow_y, global_position.z)
    var eye := _eye - _dip * preferences.landing_dip
    head.global_position = _previous_feet.lerp(feet, t) + Vector3.UP * eye
    _bob_phase = lerpf(_previous_phase, gait_phase, t)
    var target := minf(_surface_speed / FULL_PACK_WALK, 1.0)
    target += smoothstep(FULL_PACK_WALK, JOG, _surface_speed)
    target += smoothstep(JOG, SPRINT_SPEED, _surface_speed)
    _effort = lerpf(_effort, target, 1.0 - exp(-delta * 12.0))
    # Keep the eye level through gait changes. The flashlight has its own swing.
    _bob_amp = _effort * 0.5
    _sprint_t = maxf(_effort - 2.0, 0.0)
    var sway := sin(_bob_phase * PI) * 0.0016
    var lift := -cos(_bob_phase * TAU) * 0.002
    # Let the view settle independently of the beam, boots and equipment.
    _view_scale = lerpf(_view_scale, 0.72 if _free_stride else 1.0, 1.0 - exp(-delta * 12.0))
    camera.position = Vector3(sway, lift, 0.0) * _effort * preferences.head_bob * _view_scale
    # Keep one current camera for sights, the interaction ray and audio.
    camera.rotation = sight_kick
    _applied_fov = lerpf(_base_fov, sight_fov, sight_weight)

func _update_light(delta: float) -> void:
    # Rebuild the normal aim and look lag first. The glove follows this
    # transform later in the same frame, so the wrist and beam stay together.
    super._update_light(delta)
    if not natural:
        return
    var target := 0.0
    if flashlight.visible and (jogging or sprinting):
        var pace := _surface_speed / mobility_scale
        target = smoothstep(EMPTY_WALK, JOG, pace) + 0.55 * smoothstep(JOG, SPRINT_SPEED, pace)
    _torch_swing = lerpf(_torch_swing, target, 1.0 - exp(-12.0 * delta))
    var amount := _torch_swing * preferences.light_sway
    if amount < 0.001:
        return
    # The right arm reaches forward and inward with the left foot. Drop the
    # wrist a little on each landing, then lift it as the elbow comes through.
    var stride := (_bob_phase - 1.0) * PI
    var reach := cos(stride - 0.16)
    var lift := sin(stride)
    var impact := cos(2.0 * stride - 0.65)
    flashlight.position += Vector3(
        -0.017 * reach - 0.004 * lift,
        -0.012 + 0.012 * reach - 0.009 * lift - 0.006 * impact,
        -0.021 * reach) * amount
    flashlight.rotation += Vector3(
        0.016 * reach - 0.010 * impact,
        0.019 * reach,
        -0.060 * reach + 0.018 * lift) * amount
