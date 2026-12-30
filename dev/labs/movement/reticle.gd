extends Control
## The four inner edges are projections of the actual cone used by the ray.
const Style = preload("res://dev/shared/lab_style.gd")
var radius := 0.0
var blocked := false
var _opacity := 1.0
var hint := Style.label("", 17, Style.GOLD)

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hint.add_theme_stylebox_override("normal", Style.surface(Color("101516e6"), Style.LINE, 12, 6))
    add_child(hint)
    hint.hide()

func prompt(camera: Camera3D, at: Vector3, held: bool) -> void:
    hint.text = "E    Return 1911" if held else "E    Pick up 1911"
    hint.reset_size()
    var point := camera.unproject_position(at)
    hint.position = (point - Vector2(hint.size.x * 0.5, hint.size.y + 22)).round()
    hint.visible = Rect2(Vector2.ZERO, size).encloses(hint.get_rect())

func update_aim(half_angle: float, fov: float, locked: bool, opacity: float) -> void:
    _opacity = opacity
    blocked = locked
    radius = tan(half_angle) * size.y * 0.5 / tan(deg_to_rad(fov * 0.5))
    queue_redraw()

func _draw() -> void:
    if radius <= 0.0:
        return
    var color := Style.GOLD if blocked else Style.TEXT
    color.a *= _opacity
    var outline := Color(Style.INK, 0.73 * _opacity)
    var center := (size * 0.5).round()
    for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
        var inner: Vector2 = center + direction * radius
        var outer: Vector2 = inner + direction * 8.0
        draw_line(inner, outer, outline, 4.0)
        draw_line(inner, outer, color, 2.0)
