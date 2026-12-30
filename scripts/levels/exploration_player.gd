extends CharacterBody3D
## Ashfall exploration movement.
##
## Three ideas drive this controller: the body has weight, the world listens,
## and what you carry is felt in how you move.
##  - Ground and air motion use acceleration rather than instant speed. A loaded
##    pack slows starts, stops and jumps (mobility_scale is still the one input).
##  - Sprint, jump and hard landings spend stamina and make noise the threat can
##    hear. Footsteps stay owned by crossroads_audio.gd.
##  - Camera and flashlight are driven by the body: stride-locked bob, landing
##    dip, breathing when winded, and a hand-held light that lags the look.
##
## Public names read by the expedition, audio, threat and test code are kept:
## controls_locked, mobility_scale, sprint_cost_scale, look_scale, crouched,
## sprinting, stamina, exhausted, capsule, flashlight, spawn_position,
## set_arrival(), reset_arrival(), set_crouched(), toggle_flashlight(),
## field_input_active() and the arrival_reset signal.
signal arrival_reset
signal world_edge_reached
signal control_suspended
## Movement noise the threat should hear (jump landings). Footsteps are separate.
signal noise_made(at: Vector3, radius: float)
signal landed(impact: float)

const RULES := preload("res://scripts/levels/crossroads_run_rules.gd")
const BRAIN := preload("res://scripts/levels/crossroads_threat_brain.gd")

enum Stance { STAND, CROUCH, SPRINT }

# --- Body -------------------------------------------------------------------
const WALK_SPEED := 3.4
const SPRINT_SPEED := 5.6
const CROUCH_SPEED := 1.65
const STAND_HEIGHT := 1.78
const CROUCH_HEIGHT := 1.14
const STAND_EYE := 1.66
const CROUCH_EYE := 1.03
const STEP_HEIGHT := 0.29
const MAX_SLOPE := 0.9  # Original floor angle in radians. 52° passes with Godot's contact tolerance.
const MOUSE_SENSITIVITY := 0.0022
const GRAVITY := 18.0
const TERMINAL_SPEED := 40.0
const WORLD_LIMIT := Vector2(690.0,735.0)
const FALL_LIMIT := -20.0

# --- Ground and air handling -------------------------------------------------
const START_ACCEL := 18.0        # unloaded ground acceleration (m/s²)
const STOP_DECEL := 22.0
const TURN_BRAKE := 28.0        # brake before reversing direction
const SPRINT_ACCEL := 14.0      # build sprint momentum progressively
const GAIT_DECEL := 16.0        # settle from sprint to walk
const AIR_ACCEL := 3.0           # steering authority in the air
const AIR_DRAG := 0.6            # momentum bleed with no input in the air
const LOADED_ACCEL_SCALE := 0.65 # start/stop authority at a full pack
const WINDED_SPEED := 0.92       # speed multiplier while exhausted
const SPRINT_MIN_SPEED := 0.5    # must actually be moving to count as sprinting

# --- Stamina -----------------------------------------------------------------
const SPRINT_DRAIN := 18.0
const REGEN_MOVING := 12.0
const REGEN_RESTING := 18.0      # standing still or crouched
const REGEN_DELAY := 0.8         # pause before recovery after any spend
const EXHAUST_RECOVER := 25.0
const WINDED_BELOW := 35.0       # breathing grows audible under this

# --- Jump and landing --------------------------------------------------------
const JUMP_HEIGHT := 0.48
const LOADED_JUMP_SCALE := 0.75  # jump height at a full pack
const JUMP_COST := 9.0
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12
const SOFT_LANDING := 3.0        # impact speed (m/s) under which landings are silent
const HARD_LANDING := 11.0       # roughly a 3.4 m drop
const STAGGER_MIN := 0.12
const STAGGER_MAX := 0.60
const STAGGER_SPEED := 0.55
const LANDING_WIND_FROM := 5.0   # impact speed where landings start costing stamina (~0.7 m drop)
const HARD_LANDING_STAMINA := 15.0

# --- View: camera and light --------------------------------------------------
const BOB_Y := [0.018, 0.012, 0.034]  # indexed by Stance
const BOB_X := [0.011, 0.007, 0.020]
const BOB_ROLL := 0.004
const STRAFE_ROLL := 0.014
const FOV_SPRINT := 4.0
const EYE_FOLLOW_SPEED := 2.6    # m/s the eye may rise or fall relative to the body on steps
const DIP_STIFFNESS := 180.0
const DIP_DAMPING := 16.0
const LIGHT_LAG_GAIN := 0.9
const LIGHT_LAG_MAX := 0.12
const LIGHT_STIFFNESS := 70.0
const LIGHT_DAMPING := 11.0
const LIGHT_HAND_GAIN := 1.3

const OPTIONS = preload("res://scripts/levels/crossroads_options.gd")
const BINDINGS = preload("res://scripts/levels/ashfall_bindings.gd")

var preferences := OPTIONS.new()
var _walk_latched := false
var _sprint_latched := false
var _was_advancing := false
var _held_crouch := false
var _wait_for_jump_release := false

var controls_locked := false:
    set(value):
        controls_locked = value
        if value:
            _release_actions()
            control_suspended.emit()
        elif InputMap.has_action("ashfall_jump"):
            _wait_for_jump_release = Input.is_action_pressed("ashfall_jump")
var walk_speed := WALK_SPEED
# Upward clearance is independent of the lower capsule and edge snap limit.
var step_up_height := STEP_HEIGHT
var mobility_scale := 1.0
var sprint_cost_scale := 1.0
# Field condition affects recovery only, separate from the mass-derived gait.
var stamina_recovery_scale := 1.0
var look_scale := 1.0
var invert_mouse_y := false

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var collider: CollisionShape3D = $CollisionShape3D
@onready var flashlight: SpotLight3D = $Head/Flashlight
@onready var stamina_bar: ProgressBar = get_node_or_null("../Interface/Stamina")
@onready var stance_label: Label = get_node_or_null("../Interface/Stance")

# The field controller owns the charge. Standalone movement scenes supply
# no callback and keep their unmetered preview light.
var flashlight_supply: Callable
var capsule: CapsuleShape3D
var spawn_position := Vector3.ZERO
var spawn_yaw := 0.0
var pitch := 0.0
var stamina := 100.0
var crouched := false
var sprinting := false
var exhausted := false
var stance: Stance = Stance.STAND
var airborne := false
var stagger_time := 0.0
var last_impact := 0.0

var _stance_requested := false
var _full_load_mobility := RULES.mobility(RULES.PACK_GRAMS)
var _regen_delay := 0.0
var _coyote := 0.0
var _jump_buffer := 0.0
var _was_on_floor := false
var _grounded_once := false      # the spawn drop and teleports land silently
var _teleported := false         # is_on_floor() is stale for one tick after a teleport
var _last_grounded_position := Vector3.ZERO
var _at_world_edge := false
var _takeoff_speed := 0.0
var _pre_move_vy := 0.0
# View state
var _eye := STAND_EYE
var _follow_y := 0.0             # world height the eye follows; catches up smoothly over steps
var _step_follow_left := 0.0      # brief smoothing through transient loss of floor contact on a step
var _dip := 0.0
var _dip_vel := 0.0
var _bob_phase := 0.0            # one unit per footfall
var _bob_amp := 0.0
var _roll := 0.0
var _sprint_t := 0.0
var _breath_phase := 0.0
var _zoom_held := false
var zoom_amount := 0.0
var _base_fov := 78.0
var _applied_fov := 78.0
var _look_lag := Vector2.ZERO    # x: yaw, y: pitch, radians, light behind the look
var _look_lag_vel := Vector2.ZERO
var _flash_base := Vector3.ZERO

func _ready() -> void:
    floor_max_angle = MAX_SLOPE
    floor_constant_speed = true # Preserve gait speed along the surface, including descents.
    BINDINGS.install(preferences.bindings)
    capsule = collider.shape.duplicate() as CapsuleShape3D
    collider.shape = capsule
    spawn_position = position
    _last_grounded_position = position
    spawn_yaw = rotation.y
    _base_fov = camera.fov
    _applied_fov = camera.fov
    _flash_base = flashlight.position
    _follow_y = global_position.y
    if DisplayServer.get_name() != "headless":
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func apply_preferences(options: OPTIONS) -> void:
    _release_actions()
    preferences = options
    look_scale = options.sensitivity
    invert_mouse_y = options.invert_y
    _base_fov = options.fov
    _applied_fov = options.fov
    camera.fov = options.fov

func _release_actions() -> void:
    _zoom_held = false
    zoom_amount = 0.0
    _walk_latched = false
    _sprint_latched = false
    _was_advancing = false
    _stance_requested = false
    _jump_buffer = 0.0

func _notification(what: int) -> void:
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        _release_actions()

func set_arrival(at: Vector3, yaw: float) -> void:
    spawn_position = at
    spawn_yaw = yaw
    reset_arrival()

func reset_arrival() -> void:
    _release_actions()
    position = spawn_position
    _last_grounded_position = spawn_position
    _at_world_edge = false
    rotation.y = spawn_yaw
    pitch = 0.0
    head.rotation.x = 0.0
    velocity = Vector3.ZERO
    crouched = false
    sprinting = false
    exhausted = false
    stamina = 100.0
    stance = Stance.STAND
    airborne = false
    stagger_time = 0.0
    _regen_delay = 0.0
    _coyote = 0.0
    _jump_buffer = 0.0
    _was_on_floor = false
    _grounded_once = false
    _teleported = true
    _takeoff_speed = 0.0
    _eye = STAND_EYE
    _follow_y = global_position.y
    _step_follow_left = 0.0
    _dip = 0.0
    _dip_vel = 0.0
    _look_lag = Vector2.ZERO
    _look_lag_vel = Vector2.ZERO
    _apply_stance()
    head.position.y = STAND_EYE
    _update_hud()
    arrival_reset.emit()

func reserve_light() -> bool:
    return not flashlight_supply.is_valid() or bool(flashlight_supply.call())

func toggle_flashlight() -> void:
    if flashlight.visible or reserve_light():
        flashlight.visible = not flashlight.visible

func set_crouched(value: bool) -> bool:
    if value == crouched:
        return true
    if not value:
        # The full standing capsule must fit above the current floor.
        var standing := CapsuleShape3D.new()
        standing.radius = capsule.radius
        standing.height = STAND_HEIGHT
        var query := PhysicsShapeQueryParameters3D.new()
        query.shape = standing
        query.transform = Transform3D(global_basis,to_global(Vector3(0,STAND_HEIGHT*0.5+0.045,0)))
        query.collision_mask = collision_mask
        query.exclude = [get_rid()]
        if not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty():
            return false
    crouched = value
    _apply_stance()
    return true

func _apply_stance() -> void:
    capsule.height = CROUCH_HEIGHT if crouched else STAND_HEIGHT
    collider.position.y = capsule.height * 0.5

func stride_length() -> float:
    # Metres per footfall. crossroads_audio.gd uses the same three numbers.
    return 0.64 if crouched else (1.22 if sprinting else 0.91)

func noise_radius() -> float:
    # What a footstep would currently sound like to the threat (outdoors).
    return BRAIN.hearing_radius(crouched,sprinting,false)

func _burden() -> float:
    # 0 with an empty pack, 1 at a full one, derived from mobility_scale.
    return clampf((1.0 - mobility_scale) / maxf(0.01,1.0 - _full_load_mobility),0.0,1.0)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_released("ashfall_zoom"):
        _zoom_held = false
    elif event.is_action_pressed("ashfall_zoom") and field_input_active():
        _zoom_held = true
    if controls_locked:
        return
    if (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) and event.is_pressed() and not event.is_echo():
        if event is InputEventKey and event.physical_keycode==KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        elif event.is_action_pressed("ashfall_arrival"):
            reset_arrival()
        elif field_input_active():
            if event.is_action_pressed("ashfall_crouch") and not preferences.hold_crouch:
                _stance_requested = true
            elif event.is_action_pressed("ashfall_flashlight"):
                toggle_flashlight()
        elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        var delta_pixels: Vector2 = event.screen_relative if preferences.screen_mouse else event.relative * get_window().content_scale_factor
        var turn := delta_pixels * MOUSE_SENSITIVITY * look_scale
        turn.x *= -1.0 if preferences.invert_x else 1.0
        turn.y *= preferences.vertical_scale * (-1.0 if invert_mouse_y else 1.0)
        _turn_view(turn)

func _turn_view(turn: Vector2) -> void:
    turn /= 1.0 + 3.0 * zoom_amount
    rotation.y -= turn.x
    pitch = clampf(pitch-turn.y,-1.42,1.42)
    head.rotation.x = pitch
    _look_lag = (_look_lag+turn*LIGHT_LAG_GAIN).limit_length(LIGHT_LAG_MAX)

# Explicit headless acceptance input only; ordinary runtime still requires
# captured mouse and respects modal movement locks.
func field_input_active() -> bool:
    return not controls_locked and (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or (DisplayServer.get_name()=="headless" and OS.get_environment("ASHFALL_HEADLESS_ACCEPTANCE")=="1"))

func _pad_look(delta: float) -> void:
    var stick := Input.get_vector("ashfall_view_left","ashfall_view_right","ashfall_view_up","ashfall_view_down",preferences.look_deadzone)
    if stick.is_zero_approx():
        return
    var exponent := float([1.0,1.5,2.0][preferences.pad_curve])
    var turn := stick.normalized()*pow(stick.length(),exponent)*deg_to_rad(preferences.pad_speed)*delta
    turn.x *= -1.0 if preferences.pad_invert_x else 1.0
    turn.y *= preferences.pad_vertical*(-1.0 if preferences.pad_invert_y else 1.0)
    _turn_view(turn)

# Safety recovery must never emit arrival_reset, which forfeits an active run.
func _recover_position() -> void:
    _release_actions()
    position = _last_grounded_position
    velocity = Vector3.ZERO
    _teleported = true
    _was_on_floor = false
    _grounded_once = false
    _takeoff_speed = 0.0
    _coyote = 0.0
    _step_follow_left = 0.0
    _follow_y = global_position.y

func _physics_process(delta: float) -> void:
    # Recover external displacement or a fall through the terrain.
    if position.y < FALL_LIMIT or absf(position.x)>WORLD_LIMIT.x or absf(position.z)>WORLD_LIMIT.y:
        _recover_position()
    if _stance_requested:
        set_crouched(not crouched)
        _stance_requested = false
    var motion := Vector2.ZERO
    var want_sprint := false
    if field_input_active():
        motion = Input.get_vector("ashfall_left","ashfall_right","ashfall_forward","ashfall_back")
        if preferences.gamepad:
            var stick := Input.get_vector("ashfall_move_left","ashfall_move_right","ashfall_move_up","ashfall_move_down",preferences.move_deadzone)
            motion = (motion+stick).limit_length(1.0)
            _pad_look(delta)
        if preferences.key_look:
            var aim := Input.get_vector("ashfall_look_left","ashfall_look_right","ashfall_look_up","ashfall_look_down")
            _turn_view(aim*deg_to_rad(preferences.key_speed)*delta)
        if preferences.auto_walk and Input.is_action_just_pressed("ashfall_walk"):
            _walk_latched = not _walk_latched
        if not motion.is_zero_approx():
            _walk_latched = false
        if _walk_latched:
            motion = Vector2.UP
        if preferences.hold_crouch and Input.is_action_pressed("ashfall_crouch"):
            set_crouched(true)
            _held_crouch = true
        elif _held_crouch:
            # Retain the request under a low ceiling until the capsule fits.
            _held_crouch = not set_crouched(false)
        if preferences.toggle_sprint:
            if Input.is_action_just_pressed("ashfall_sprint"):
                _sprint_latched = not _sprint_latched
            if (_was_advancing and motion.y>=-0.1) or crouched or exhausted:
                _sprint_latched = false
            _was_advancing = motion.y< -0.1
            want_sprint = _sprint_latched
        else:
            want_sprint = Input.is_action_pressed("ashfall_sprint")
        if _wait_for_jump_release:
            _wait_for_jump_release = Input.is_action_pressed("ashfall_jump")
        elif Input.is_action_just_pressed("ashfall_jump"):
            _jump_buffer = JUMP_BUFFER
    else:
        _release_actions()
    var on_floor := is_on_floor() and not _teleported
    _teleported = false
    var actual := get_real_velocity()
    var actual_speed := Vector2(actual.x,actual.z).length()
    _track_ground(on_floor,actual_speed,delta)
    _update_gait(motion,want_sprint,on_floor,actual_speed,delta)
    # Horizontal: accelerate toward the wish velocity. A loaded pack weakens
    # both starting and stopping; in the air only steering and drag apply.
    var direction := transform.basis * Vector3(motion.x,0,motion.y)
    var base_speed := CROUCH_SPEED if crouched else (SPRINT_SPEED if sprinting else walk_speed)
    var speed := base_speed * mobility_scale
    if exhausted:
        speed *= WINDED_SPEED
    if stagger_time > 0.0:
        speed *= STAGGER_SPEED
    if not on_floor:
        speed = maxf(speed,_takeoff_speed)  # airborne momentum carries
    var flat := Vector3(velocity.x,0.0,velocity.z)
    var wish := direction * speed
    if on_floor:
        flat = _ground_velocity(flat,wish,delta)
    else:
        var rate := AIR_ACCEL if motion != Vector2.ZERO else AIR_DRAG
        flat = flat.move_toward(wish,rate * delta)
    # Stop only the outward component so the player can slide along the edge.
    velocity.x = clampf(flat.x,(-WORLD_LIMIT.x-position.x)/delta,(WORLD_LIMIT.x-position.x)/delta)
    velocity.z = clampf(flat.z,(-WORLD_LIMIT.y-position.z)/delta,(WORLD_LIMIT.y-position.z)/delta)
    # Vertical. The grounded reset must come before the jump or it would erase it.
    if on_floor:
        velocity.y = -0.1
    else:
        velocity.y = maxf(velocity.y - GRAVITY * delta,-TERMINAL_SPEED)
    _try_jump(on_floor)
    _step_follow_left = maxf(0.0,_step_follow_left - delta)
    if velocity.y > 0.0:
        _step_follow_left = 0.0 # real jump: follow the body immediately
    _jump_buffer = maxf(0.0,_jump_buffer - delta)
    if on_floor and velocity.y <= 0.0:
        _try_step(Vector3(velocity.x,0,velocity.z) * delta,wish)
    _pre_move_vy = velocity.y
    # Let floor_stop_on_slope hold a stationary body on the edge confirmed
    # by _snap_tread. Keep the standard slope limit whenever moving.
    var limit := floor_max_angle
    if on_floor and flat.is_zero_approx() and _pre_move_vy <= 0.0 and get_floor_angle() > limit:
        floor_max_angle = _lip_angle()
        velocity.y = 0.0
    move_and_slide()
    floor_max_angle = limit
    if on_floor and _pre_move_vy <= 0.0 and not is_on_floor():
        _snap_tread()
    if is_on_floor() and not on_floor and _grounded_once:
        _land(maxf(0.0,-_pre_move_vy))
    # Sliding on a slope can redirect the requested motion across a limit.
    var at := Vector2(position.x,position.z)
    var bounded := at.clamp(-WORLD_LIMIT,WORLD_LIMIT)
    if bounded!=at:
        position = Vector3(bounded.x,position.y,bounded.y)
    if is_on_floor() and position.y>=FALL_LIMIT:
        _last_grounded_position = position
    var margin := WORLD_LIMIT-bounded.abs()
    var distance_to_edge := minf(margin.x,margin.y)
    if not _at_world_edge and distance_to_edge<=0.001:
        _at_world_edge = true
        world_edge_reached.emit()
    elif distance_to_edge>1.0:
        _at_world_edge = false
    _update_head_follow(delta)
    _update_hud()

# Ground momentum uses separate braking and acceleration phases on reversal.
func _ground_velocity(flat: Vector3,wish: Vector3,delta: float) -> Vector3:
    var load_scale := lerpf(1.0,LOADED_ACCEL_SCALE,_burden())
    if wish.is_zero_approx():
        return flat.move_toward(Vector3.ZERO,STOP_DECEL * load_scale * delta)
    if flat.dot(wish) < 0.0:
        return flat.move_toward(Vector3.ZERO,TURN_BRAKE * load_scale * delta)
    var rate := SPRINT_ACCEL if sprinting else START_ACCEL
    if flat.length_squared() > wish.length_squared():
        rate = GAIT_DECEL
    return flat.move_toward(wish,rate * load_scale * delta)

func _track_ground(on_floor: bool,actual_speed: float,delta: float) -> void:
    if on_floor:
        _coyote = COYOTE_TIME
        _grounded_once = true
    else:
        _coyote = maxf(0.0,_coyote - delta)
        if _was_on_floor:
            _takeoff_speed = actual_speed  # stepped or jumped off: keep momentum
    _was_on_floor = on_floor
    airborne = not on_floor
    stagger_time = maxf(0.0,stagger_time - delta)

func _update_gait(motion: Vector2,want_sprint: bool,on_floor: bool,actual_speed: float,delta: float) -> void:
    # Sprint needs forward intent, real movement and solid footing, so leaning
    # on a wall or running backwards never burns stamina or counts as sprinting.
    sprinting = want_sprint and motion.y < -0.1 and on_floor and not crouched \
        and not exhausted and stagger_time <= 0.0 and actual_speed > SPRINT_MIN_SPEED
    if sprinting:
        stamina = maxf(0.0,stamina - SPRINT_DRAIN * delta * sprint_cost_scale)
        _regen_delay = REGEN_DELAY
    else:
        _regen_delay = maxf(0.0,_regen_delay - delta)
        if _regen_delay <= 0.0:
            var resting := crouched or motion == Vector2.ZERO
            stamina = minf(100.0,stamina + (REGEN_RESTING if resting else REGEN_MOVING) * delta * clampf(stamina_recovery_scale,RULES.MIN_STAMINA_RECOVERY,1.0))
    if stamina <= 0.0:
        exhausted = true
        sprinting = false
    elif exhausted and stamina >= EXHAUST_RECOVER:
        exhausted = false
    stance = Stance.SPRINT if sprinting else (Stance.CROUCH if crouched else Stance.STAND)

func _try_jump(on_floor: bool) -> void:
    if _jump_buffer <= 0.0 or stagger_time > 0.0:
        return
    if not (on_floor or _coyote > 0.0):
        return
    if crouched:
        # Space while crouched stands you up instead of launching you.
        _jump_buffer = 0.0
        set_crouched(false)
        return
    var cost := JUMP_COST * sprint_cost_scale
    if exhausted or stamina < cost:
        return
    var height := JUMP_HEIGHT * lerpf(1.0,LOADED_JUMP_SCALE,_burden())
    velocity.y = sqrt(2.0 * GRAVITY * height)
    stamina -= cost
    _regen_delay = maxf(_regen_delay,REGEN_DELAY)
    _jump_buffer = 0.0
    _coyote = 0.0

func _land(impact: float) -> void:
    last_impact = impact
    if impact < SOFT_LANDING:
        return
    var hardness := clampf((impact - SOFT_LANDING) / (HARD_LANDING - SOFT_LANDING),0.0,1.0)
    stagger_time = lerpf(STAGGER_MIN,STAGGER_MAX,hardness)
    var wind := clampf((impact - LANDING_WIND_FROM) / (HARD_LANDING - LANDING_WIND_FROM),0.0,1.0)
    stamina = maxf(0.0,stamina - wind * HARD_LANDING_STAMINA * sprint_cost_scale)
    _regen_delay = maxf(_regen_delay,REGEN_DELAY)
    _dip_vel += minf(impact * 0.32 * (1.0 + 0.35 * _burden()),4.2)
    # A landing is at least as loud as a walking step and a hard one rivals a
    # sprint; crouching through it halves the sound.
    var radius := lerpf(BRAIN.WALK_HEARING,BRAIN.SPRINT_HEARING * 1.15,hardness)
    if crouched:
        radius *= 0.45
    landed.emit(impact)
    noise_made.emit(global_position,radius)

func _try_step(motion: Vector3,wish: Vector3) -> void:
    if wish.is_zero_approx() or motion.length_squared() < 0.000001:
        return
    var wall := KinematicCollision3D.new()
    if not test_move(global_transform,motion,wall,safe_margin,false,4):
        return
    for i in wall.get_collision_count():
        var normal := wall.get_normal(i)
        if normal.y >= cos(floor_max_angle) or normal.y < -0.01:
            continue
        var obstacle := wall.get_collider(i)
        if not obstacle is StaticBody3D or obstacle is AnimatableBody3D:
            continue
        var inward := Vector3(-normal.x,0,-normal.z).normalized()
        # A slide removes forward velocity even when input still points up the stairs.
        if inward.dot(motion) <= 0.0 or inward.dot(wish.normalized()) < 0.2:
            continue
        # A full capsule-radius sweep can catch the *next* riser. Sample the
        # actual lip and require tread depth on that same collision shape.
        var rise := _tread_rise(wall,i,inward)
        if rise <= 0.02 or rise > step_up_height + safe_margin:
            continue
        var up := Vector3.UP * minf(rise + safe_margin,step_up_height)
        var raised := global_transform.translated(up)
        if test_move(global_transform,up) or test_move(raised,motion):
            continue
        # A taller curb needs clearance all the way onto its top. Keep the
        # short sweep on ordinary stairs so the next riser can't block them.
        if rise > STEP_HEIGHT + safe_margin and test_move(raised,inward * capsule.radius):
            continue
        # Only lift. move_and_slide still owns this tick's horizontal travel.
        global_transform = raised
        _step_follow_left = (STEP_HEIGHT + 0.05) / EYE_FOLLOW_SPEED
        return

func _tread_rise(wall: KinematicCollision3D,index: int,inward: Vector3) -> float:
    var lip := wall.get_position(index)
    var query := PhysicsRayQueryParameters3D.new()
    # Reject a probe starting inside a cap above the allowed step height.
    query.hit_from_inside = true
    query.collision_mask = collision_mask
    query.exclude = [get_rid()]
    var height := 0.0
    for depth in [0.03,0.13]:
        var point := lip + inward * float(depth)
        point.y = global_position.y
        query.from = point + Vector3.UP * (step_up_height + 2.0 * safe_margin)
        query.to = point
        var hit := get_world_3d().direct_space_state.intersect_ray(query)
        if hit.is_empty() or hit.rid != wall.get_collider_rid(index) or hit.shape != wall.get_collider_shape_index(index):
            return 0.0
        if hit.normal.y < cos(floor_max_angle):
            return 0.0
        height = maxf(height,hit.position.y - point.y)
    return height

# At maximum step height the bottom sphere's centre is radius - STEP_HEIGHT
# above the lip. Divide by the radius to get the contact normal's Y component.
func _lip_angle() -> float:
    return acos(clampf(1.0 - STEP_HEIGHT / capsule.radius,0.0,1.0))

# At a tread edge the round foot can meet the corner at a steeper angle
# than the floor limit. Only bridge that contact when a walkable surface
# under the capsule is within one step of the lip. Never attach to a cliff.
func _snap_tread() -> void:
    var edge := KinematicCollision3D.new()
    if not test_move(global_transform,Vector3.DOWN * floor_snap_length,edge,safe_margin,true):
        return
    var obstacle := edge.get_collider()
    if not obstacle is StaticBody3D or obstacle is AnimatableBody3D or edge.get_normal().y <= 0.0:
        return
    var from := global_position + Vector3.UP * safe_margin
    # During a verified lift the lower support can still be under the
    # capsule centre. Keep the normal drop limit when walking off a ledge.
    var support_depth := step_up_height if _step_follow_left > 0.0 else STEP_HEIGHT
    var to := Vector3(from.x,edge.get_position().y - support_depth - 2.0 * safe_margin,from.z)
    var query := PhysicsRayQueryParameters3D.create(from,to,collision_mask,[get_rid()])
    var floor_hit := get_world_3d().direct_space_state.intersect_ray(query)
    if floor_hit.is_empty() or floor_hit.normal.y < cos(floor_max_angle):
        return
    if not floor_hit.collider is StaticBody3D or floor_hit.collider is AnimatableBody3D:
        return
    if absf(edge.get_position().y - floor_hit.position.y) > support_depth + safe_margin:
        return
    var limit := floor_max_angle
    # Only the downward snap can follow a rounded contact. A verified
    # lift above the foot radius may barely touch the top corner at first.
    floor_max_angle = _lip_angle()
    if support_depth > STEP_HEIGHT:
        floor_max_angle = maxf(floor_max_angle,acos(clampf(edge.get_normal().y,0.01,1.0)))
    apply_floor_snap()
    floor_max_angle = limit
    if is_on_floor():
        velocity.y = 0.0

# Resolve the local head offset in the same physics tick as the body moves.
# Updating only in _process leaves a full step-height pop between physics ticks
# when render and physics callbacks do not run in lockstep.
func _update_head_follow(delta: float) -> void:
    var body_y := global_position.y
    var step_contact := _step_follow_left > 0.0 and _pre_move_vy <= 0.0 and _pre_move_vy > -SOFT_LANDING
    if is_on_floor() or step_contact:
        # Steps ease in at walking speed. On long grades keep up with the
        # slope instead of snapping to the body when the accumulated lag grows.
        var rate := clampf(absf(body_y - _follow_y) * 14.0,EYE_FOLLOW_SPEED,4.7)
        _follow_y = move_toward(_follow_y,body_y,rate * delta)
    else:
        _follow_y = body_y
    _apply_head_height()

func _apply_head_height() -> void:
    head.position.y = _eye + (_follow_y - global_position.y) - _dip * preferences.landing_dip

func _process(delta: float) -> void:
    _update_view(delta)
    _update_light(delta)

func _update_view(delta: float) -> void:
    var dt := minf(delta,0.05)
    # Render-rate stance and landing effects; body-height follow is physics-rate.
    _eye = lerpf(_eye,CROUCH_EYE if crouched else STAND_EYE,1.0 - exp(-delta * 12.0))
    _dip_vel += (-DIP_STIFFNESS * _dip - DIP_DAMPING * _dip_vel) * dt
    _dip += _dip_vel * dt
    _apply_head_height()
    # Keep stance, impacts and zoom common to every camera style.
    if not is_equal_approx(camera.fov,_applied_fov):
        _base_fov = camera.fov
    _update_camera_motion(delta)
    if not field_input_active():
        _zoom_held = false
    zoom_amount = move_toward(zoom_amount,1.0 if _zoom_held else 0.0,dt*5.5)
    if zoom_amount>0.0:
        var half_angle := deg_to_rad(_applied_fov*0.5)
        _applied_fov = rad_to_deg(2.0*atan(tan(half_angle)/(1.0+3.0*zoom_amount)))
    camera.fov = _applied_fov

func _update_camera_motion(delta: float) -> void:
    var real := get_real_velocity()
    var flat := Vector2(real.x,real.z)
    var speed := flat.length()
    var grounded := is_on_floor()
    # Camera: stride-locked bob, strafe roll, breathing and sprint FOV.
    var moving := grounded and speed > 0.15
    if moving:
        _bob_phase += speed * delta / stride_length()
    _bob_amp = lerpf(_bob_amp,clampf(speed / WALK_SPEED,0.0,1.6) if moving else 0.0,1.0 - exp(-delta * 9.0))
    var bob_x := sin(_bob_phase * PI) * float(BOB_X[stance]) * _bob_amp
    var bob_y := -cos(_bob_phase * TAU) * float(BOB_Y[stance]) * 0.5 * _bob_amp
    var bob_roll := cos(_bob_phase * PI) * BOB_ROLL * _bob_amp
    var winded := clampf((WINDED_BELOW - stamina) / WINDED_BELOW,0.0,1.0)
    if exhausted:
        winded = maxf(winded,0.7)
    _breath_phase += TAU * lerpf(0.28,0.75,winded) * delta
    var breath := sin(_breath_phase) * preferences.breathing
    var local_vx := (global_basis.inverse() * real).x
    _roll = lerpf(_roll,-local_vx / SPRINT_SPEED * STRAFE_ROLL,1.0 - exp(-delta * 8.0))
    camera.position = Vector3(bob_x * preferences.head_bob,bob_y * preferences.head_bob + breath * lerpf(0.0014,0.0065,winded),0.0)
    camera.rotation = Vector3(breath * lerpf(0.0006,0.0035,winded) - _dip * 0.6 * preferences.landing_dip,0.0,(_roll + bob_roll) * preferences.camera_roll)
    _sprint_t = lerpf(_sprint_t,1.0 if sprinting else 0.0,1.0 - exp(-delta * 5.0))
    _applied_fov = _base_fov + _sprint_t * FOV_SPRINT * preferences.sprint_fov + winded * breath * 0.6

func _update_light(delta: float) -> void:
    # The light is held, not bolted on: it trails the look on a spring and
    # follows the walk a little harder than the camera does.
    var dt := minf(delta,0.05)
    _look_lag_vel += (-LIGHT_STIFFNESS * _look_lag - LIGHT_DAMPING * _look_lag_vel) * dt
    _look_lag = (_look_lag + _look_lag_vel * dt).limit_length(LIGHT_LAG_MAX)
    var wobble := sin(_bob_phase * PI) * 0.012 * _bob_amp
    flashlight.position = _flash_base + camera.position * LIGHT_HAND_GAIN * preferences.light_sway
    flashlight.rotation = Vector3(_look_lag.y - _sprint_t * 0.05 + absf(wobble) * 0.5,_look_lag.x + wobble,0.0) * preferences.light_sway

func _update_hud() -> void:
    if stamina_bar != null:
        stamina_bar.value = stamina
        stamina_bar.visible = stamina < 99.5
    if stance_label != null:
        var text := "CROUCH" if crouched else ("SPRINT" if sprinting else "WALK")
        if exhausted:
            text += "   /   WINDED"
        stance_label.text = text + ("   /   LIGHT" if flashlight.visible else "")
