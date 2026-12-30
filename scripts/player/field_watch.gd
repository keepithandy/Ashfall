extends Node3D
## A left wrist in camera space. The level's sky is the only clock.
const Arms = preload("res://scripts/player/crossroads_arms.gd")
const Player = preload("res://scripts/levels/exploration_player.gd")
const ARMS_THROW = preload("res://scripts/levels/crossroads_stone.gd")
const Watch = preload("res://scripts/equipment/wristwatch.gd")
const WATCH_SCENE = preload("res://scenes/equipment/wristwatch.tscn")

@onready var watch := WATCH_SCENE.instantiate() as Watch
@onready var _camera: Camera3D = $"../Camera3D"
@onready var _arms: Arms = $"../Arms"
@onready var _player: Player = $"../.."
@onready var _world := _player.get_parent()
@onready var _field = $"../../../FieldExpedition"
var glance := 0.0
var _held := false
var _room := 0.0
var _pose := Transform3D.IDENTITY
var _probe := PhysicsShapeQueryParameters3D.new()

func _ready() -> void:
    _rest()
    add_child(watch)
    var digits := watch.get_node("Digits") as Label3D
    digits.layers = Arms.ARM_LAYER
    digits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

    # The strap encircles local X, with the wrist extending past the dial.
    Arms.GRIP.watch_arm(self)
    Arms.prepare_visual(self)

    # Cover the visible forearm and watch. Layer 2 is the player.
    var envelope := BoxShape3D.new()
    envelope.size = Vector3(0.54, 0.18, 0.18)
    _probe.shape = envelope
    _probe.collision_mask = 1
    _player.arrival_reset.connect(_rest)
    _player.control_suspended.connect(_rest)

func _available() -> bool:
    return _field.distraction_wait <= 1.0-ARMS_THROW.HAND_TIME and _camera.current and _player.zoom_amount==0.0 and not _player.controls_locked and not _player.sprinting \
        and _field.open_view.is_empty() and _world.get_meta("play_ready", false)

func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) or event.is_echo():
        return
    if not event.is_action("ashfall_watch"):
        return
    if event.pressed:
        if event is InputEventWithModifiers and (event.alt_pressed or event.meta_pressed):
            return
        if not _player.field_input_active() or not _available():
            return
    elif not _held or _field.options.toggle_watch:
        return
    set_glancing(not _held if _field.options.toggle_watch else event.pressed)
    get_viewport().set_input_as_handled()

func set_glancing(enabled: bool) -> void:
    _held = enabled and _available()
    if _held:
        set_process(true)
        set_physics_process(true)

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and _held:
        _rest()

func _rest() -> void:
    _held = false
    glance = 0.0
    hide()
    if watch.backlight:
        watch.backlight = false
    set_process(false)
    set_physics_process(false)

func _physics_process(delta: float) -> void:
    if not _available():
        _rest()
        return
    var target := 1.0 if _held else 0.0
    var room := 1.0 if _arms.inspecting else 0.0
    if _field.options.reduced_motion:
        glance = target
        _room = room
    else:
        glance = move_toward(glance, target, delta * (3.5 if _held else 5.0))
        _room = move_toward(_room, room, delta * 5.0)
    if glance <= 0.0:
        _rest()
        return
    var raised := smoothstep(0.0, 1.0, glance)
    # Keep the physical dial size and compensate for lens changes with reach.
    # Leave extra room for an object raised in the other hand.
    var depth := 0.053 + 0.175 * tan(deg_to_rad(39.0)) / tan(deg_to_rad(_camera.fov * 0.5))
    var x := lerpf(-0.084, -0.175, smoothstep(0.0, 1.0, _room))
    var read_at := Vector3(x, -0.046, -maxf(depth, 0.19))
    _pose.origin = Vector3(-0.25, -0.42, -0.205).lerp(read_at, raised)
    _pose.basis = Basis.from_euler(Vector3(-0.84, 0.2, 0.46).lerp(Vector3(-0.16, 0.24, 0.16), raised))
    _probe.transform = (_camera.global_transform * _pose).translated_local(Vector3(-0.105, 0.0, -0.015))
    visible = get_world_3d().direct_space_state.intersect_shape(_probe, 1).is_empty()

func _process(_delta: float) -> void:
    if not _available():
        _rest()
        return
    if not visible:
        return
    # The controller updates the eye each render frame, including crouch and pitch.
    transform = _camera.transform * _pose
    var minutes := posmod(floori(float(_world.get("sky_hour")) * 60.0), 1440)
    if watch.minutes_of_day != minutes:
        watch.minutes_of_day = minutes
    var lit := _held and glance > 0.60
    if watch.backlight != lit:
        watch.backlight = lit
