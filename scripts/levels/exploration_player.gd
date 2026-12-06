extends CharacterBody3D
## Exploration movement, stance, stamina and light.
signal arrival_reset
var controls_locked := false
var mobility_scale := 1.0
var sprint_cost_scale := 1.0
var look_scale := 1.0
const WALK_SPEED := 3.4
const SPRINT_SPEED := 5.6
const CROUCH_SPEED := 1.65
const STAND_HEIGHT := 1.78
const CROUCH_HEIGHT := 1.14
const STAND_EYE := 1.66
const CROUCH_EYE := 1.03
const STEP_HEIGHT := 0.29
const MOUSE_SENSITIVITY := 0.0022
const GRAVITY := 18.0
const DEFAULT_KEYS := {
    "ashfall_forward": KEY_W, "ashfall_back": KEY_S,
    "ashfall_left": KEY_A, "ashfall_right": KEY_D,
    "ashfall_sprint": KEY_SHIFT, "ashfall_crouch": KEY_C,
    "ashfall_flashlight": KEY_F, "ashfall_arrival": KEY_R
}
@onready var head: Node3D = $Head
@onready var collider: CollisionShape3D = $CollisionShape3D
@onready var flashlight: SpotLight3D = $Head/Flashlight
@onready var stamina_bar: ProgressBar = get_node_or_null("../Interface/Stamina")
@onready var stance_label: Label = get_node_or_null("../Interface/Stance")
var capsule: CapsuleShape3D
var spawn_position := Vector3.ZERO
var spawn_yaw := 0.0
var pitch := 0.0
var stamina := 100.0
var crouched := false
var sprinting := false
var exhausted := false

func _ready() -> void:
    for action in DEFAULT_KEYS:
        if not InputMap.has_action(action):
            InputMap.add_action(action)
            var key := InputEventKey.new()
            key.physical_keycode = DEFAULT_KEYS[action]
            InputMap.action_add_event(action,key)
    capsule = collider.shape.duplicate() as CapsuleShape3D
    collider.shape = capsule
    spawn_position = position
    spawn_yaw = rotation.y
    if DisplayServer.get_name() != "headless":
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func set_arrival(at: Vector3, yaw: float) -> void:
    spawn_position = at
    spawn_yaw = yaw
    reset_arrival()

func reset_arrival() -> void:
    position = spawn_position
    rotation.y = spawn_yaw
    pitch = 0.0
    head.rotation.x = 0.0
    velocity = Vector3.ZERO
    crouched = false
    sprinting = false
    exhausted = false
    stamina = 100.0
    _apply_stance()
    head.position.y = STAND_EYE
    _update_hud()
    arrival_reset.emit()

func toggle_flashlight() -> void:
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

func _unhandled_input(event: InputEvent) -> void:
    if controls_locked:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.physical_keycode == KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        elif event.is_action_pressed("ashfall_arrival"):
            reset_arrival()
        elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            if event.is_action_pressed("ashfall_crouch"):
                # Physics queries run during the next physics tick, not inside input.
                _stance_requested = true
            elif event.is_action_pressed("ashfall_flashlight"):
                toggle_flashlight()
    if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotation.y -= event.relative.x * MOUSE_SENSITIVITY * look_scale
        pitch = clampf(pitch - event.relative.y * MOUSE_SENSITIVITY * look_scale,-1.42,1.42)
        head.rotation.x = pitch

var _stance_requested := false

# Explicit headless acceptance input only; ordinary runtime still requires
# captured mouse and respects modal movement locks.
func field_input_active() -> bool:
    return not controls_locked and (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED or (DisplayServer.get_name()=="headless" and OS.get_environment("ASHFALL_HEADLESS_ACCEPTANCE")=="1"))

func _physics_process(delta: float) -> void:
    if _stance_requested:
        set_crouched(not crouched)
        _stance_requested = false
    var motion := Vector2.ZERO
    if field_input_active():
        motion = Input.get_vector("ashfall_left","ashfall_right","ashfall_forward","ashfall_back")
    var direction := transform.basis * Vector3(motion.x,0,motion.y)
    if exhausted and stamina >= 25.0:
        exhausted = false
    sprinting = not crouched and not exhausted and motion.length_squared() > 0.01 and Input.is_action_pressed("ashfall_sprint") and is_on_floor()
    if sprinting:
        stamina = maxf(0.0,stamina - 18.0 * delta * sprint_cost_scale)
        if stamina <= 0.0:
            exhausted = true
            sprinting = false
    else:
        stamina = minf(100.0,stamina + 12.0 * delta)
    var speed := (CROUCH_SPEED if crouched else (SPRINT_SPEED if sprinting else WALK_SPEED))*mobility_scale
    velocity.x = move_toward(velocity.x,direction.x * speed,delta * 22.0)
    velocity.z = move_toward(velocity.z,direction.z * speed,delta * 22.0)
    var on_floor := is_on_floor()
    if not on_floor:
        velocity.y -= GRAVITY * delta
    else:
        velocity.y = -0.1
        _try_step(Vector3(velocity.x,0,velocity.z) * delta)
    move_and_slide()
    head.position.y = lerpf(head.position.y,CROUCH_EYE if crouched else STAND_EYE,minf(1.0,delta*12.0))
    if position.y < -20.0 or absf(position.x) > 690.0 or absf(position.z) > 735.0:
        reset_arrival()
    _update_hud()

func _try_step(motion: Vector3) -> void:
    if motion.length_squared() < 0.00001:
        return
    var wall := KinematicCollision3D.new()
    if not test_move(global_transform,motion,wall):
        return
    if wall.get_normal().y > cos(floor_max_angle):
        return
    if test_move(global_transform,Vector3.UP*STEP_HEIGHT):
        return
    var raised := global_transform
    raised.origin.y += STEP_HEIGHT
    if test_move(raised,motion):
        return
    raised.origin += motion
    var landing := KinematicCollision3D.new()
    if not test_move(raised,Vector3.DOWN*(STEP_HEIGHT+0.05),landing):
        return
    var lift := STEP_HEIGHT + landing.get_travel().y + 0.015
    if landing.get_normal().y >= cos(floor_max_angle) and lift > 0.035 and lift <= STEP_HEIGHT:
        global_position.y += lift

func _update_hud() -> void:
    if stamina_bar != null:
        stamina_bar.value = stamina
        stamina_bar.visible = stamina < 99.5
    if stance_label != null:
        var stance := "CROUCH" if crouched else ("SPRINT" if sprinting else "WALK")
        stance_label.text = stance + ("   /   LIGHT" if flashlight.visible else "")
