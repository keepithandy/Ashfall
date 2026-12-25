extends Camera3D
## Inspection camera with KEEP_HEIGHT. Distances and targets use world coordinates.
## The lab owns its framing presets. Tracking a joint preserves pan, angle and zoom.

var target := Vector3.ZERO
var distance := 1.0
var right_inset := 0.0:
    set(value):
        right_inset = value
        if is_inside_tree():
            _update_view()

var _frame_distance := 1.0
var _yaw := 0.0
var _pitch := 0.0
var _pan := Vector3.ZERO
var _drag := MOUSE_BUTTON_NONE

func _ready() -> void:
    get_viewport().size_changed.connect(_update_view)

func frame(center: Vector3, distance_m: float, yaw_degrees := 30.0, pitch_degrees := 9.0) -> void:
    projection = PROJECTION_PERSPECTIVE
    target = center
    distance = maxf(distance_m, near * 2.0)
    _frame_distance = distance
    _yaw = deg_to_rad(yaw_degrees)
    _pitch = deg_to_rad(clampf(pitch_degrees, -85.0, 85.0))
    _pan = Vector3.ZERO
    _update_view()

## A flat elevation allows left/right or front/back comparisons without perspective distortion.
func axis_view(yaw_degrees: float, pitch_degrees := 0.0) -> void:
    projection = PROJECTION_ORTHOGONAL
    _yaw = deg_to_rad(yaw_degrees)
    _pitch = deg_to_rad(pitch_degrees)
    _pan = Vector3.ZERO
    _update_view()

func follow(center: Vector3) -> void:
    if not center.is_equal_approx(target):
        target = center
        _update_view()

func _span() -> float:
    return 2.0 * distance * tan(deg_to_rad(fov) * 0.5)

func _metres_per_pixel() -> float:
    return _span() / maxf(get_viewport().get_visible_rect().size.y, 1.0)

func _update_view() -> void:
    var view := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, -_pitch)
    # Keep the subject centered in the usable area when a model browser is open.
    var offset := view.x * (right_inset * 0.5 * _metres_per_pixel())
    var depth := distance
    if projection == PROJECTION_ORTHOGONAL:
        size = _span()
        depth = _frame_distance
    global_transform = Transform3D(view, target + _pan + offset + view.z * depth)

func _input(event: InputEvent) -> void:
    # A drag can end over a panel that consumes the release.
    if event is InputEventMouseButton and not event.pressed and event.button_index == _drag:
        _drag = MOUSE_BUTTON_NONE

func _unhandled_input(event: InputEvent) -> void:
    if not current:
        return
    if event is InputEventMouseButton and event.pressed:
        match event.button_index:
            MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
                _drag = event.button_index
            MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
                var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
                var nearest := maxf(near * 2.0, _frame_distance * 0.06)
                var steps: float = event.factor if event.factor > 0.0 else 1.0
                distance = clampf(distance * pow(0.86, direction * steps), nearest, _frame_distance * 8.0)
            _:
                return
    elif event is InputEventMouseMotion and _drag != MOUSE_BUTTON_NONE:
        if _drag == MOUSE_BUTTON_LEFT:
            _yaw -= event.relative.x * 0.008
            _pitch = clampf(_pitch + event.relative.y * 0.008, deg_to_rad(-85.0), deg_to_rad(85.0))
        else:
            _pan += (global_basis.y * event.relative.y - global_basis.x * event.relative.x) * _metres_per_pixel()
    else:
        return
    _update_view()
    get_viewport().set_input_as_handled()
