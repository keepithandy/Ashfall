extends RefCounted
## Palette and compact controls shared by the development screens.

const INK := Color("#101516")
const PANEL := Color("#111617f5")
const LINE := Color("#36403f")
const TEXT := Color("#efece1")
const SUBTLE := Color("#a9b4af")
const GOLD := Color("#e6b876")

static func surface(fill: Color, edge := Color.TRANSPARENT, x := 0, y := 0) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = edge
    style.set_border_width_all(1 if edge.a > 0.0 else 0)
    style.content_margin_left = x
    style.content_margin_right = x
    style.content_margin_top = y
    style.content_margin_bottom = y
    return style

static func label(value: String, size := 18, color := TEXT) -> Label:
    var node := Label.new()
    node.text = value
    node.add_theme_font_size_override("font_size", size)
    node.add_theme_color_override("font_color", color)
    node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return node

static func button(value: String, action: Callable, primary := false) -> Button:
    var node := Button.new()
    node.text = value
    node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    node.add_theme_font_size_override("font_size", 17)
    node.add_theme_color_override("font_color", INK if primary else TEXT)
    node.add_theme_color_override("font_hover_color", INK if primary else GOLD)
    node.add_theme_color_override("font_pressed_color", INK)
    node.add_theme_stylebox_override("normal", surface(GOLD if primary else Color("#1c2324"), GOLD if primary else LINE, 14, 5))
    node.add_theme_stylebox_override("hover", surface(Color("#f2cb90") if primary else Color("#2c3433"), GOLD, 14, 5))
    node.add_theme_stylebox_override("pressed", surface(GOLD, GOLD, 14, 5))
    node.pressed.connect(action)
    return node
