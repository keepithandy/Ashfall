extends CharacterBody3D
## Minimal exploration controller, not a combat or survival system.
const WALK_SPEED := 3.4
const SPRINT_SPEED := 5.6
const MOUSE_SENSITIVITY := 0.0022
const GRAVITY := 18.0
@onready var head: Node3D = $Head
var spawn_position := Vector3.ZERO
var spawn_yaw := 0.0
var pitch := 0.0

func _ready() -> void:
    spawn_position = position
    spawn_yaw = rotation.y
    if not DisplayServer.get_name() == "headless":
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

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.physical_keycode == KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        elif event.physical_keycode == KEY_R:
            reset_arrival()
    if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotation.y -= event.relative.x * MOUSE_SENSITIVITY
        pitch = clampf(pitch - event.relative.y * MOUSE_SENSITIVITY, -1.42, 1.42)
        head.rotation.x = pitch

func _physics_process(delta: float) -> void:
    var motion := Vector2.ZERO
    if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        motion.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
        motion.y = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
    if motion.length_squared() > 1.0:
        motion = motion.normalized()
    var direction := transform.basis * Vector3(motion.x, 0, motion.y)
    var speed := SPRINT_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else WALK_SPEED
    velocity.x = move_toward(velocity.x, direction.x * speed, delta * 22.0)
    velocity.z = move_toward(velocity.z, direction.z * speed, delta * 22.0)
    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    else:
        velocity.y = -0.1
    move_and_slide()
    if position.y < -20.0 or absf(position.x) > 690.0 or absf(position.z) > 735.0:
        reset_arrival()
