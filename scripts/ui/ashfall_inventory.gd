extends RefCounted
## Presentation shared by field containers, the player pack and recovery storage.
## All quantities and actions stay with the expedition.

const PAPER := Color("#ebe3cc")
const MUTED := Color("#aaa699")
const LINE := Color("#393732")
const ACCENT := Color("#c6b489")
const BACKGROUND := Color("#121210")
const MARK = preload("res://assets/ui/intro_ashfall_wordmark.png")

class Section extends VBoxContainer:
    var header := HBoxContainer.new()
    var title := Label.new()
    var info := Label.new()
    var rule := ColorRect.new()
    var fill := ColorRect.new()

    func _init() -> void:
        size_flags_horizontal = SIZE_EXPAND_FILL
        size_flags_vertical = SIZE_EXPAND_FILL
        add_theme_constant_override("separation", 8)
        add_child(header)
        title.size_flags_horizontal = SIZE_EXPAND_FILL
        title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        title.clip_text = true
        title.add_theme_color_override("font_color", PAPER)
        header.add_child(title)
        info.add_theme_color_override("font_color", MUTED)
        info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        header.add_child(info)
        rule.custom_minimum_size.y = 2
        rule.color = LINE
        add_child(rule)
        rule.add_child(fill)
        fill.anchor_bottom = 1
        fill.color = ACCENT

    func configure(show_title: bool, compact: bool) -> void:
        title.add_theme_font_size_override("font_size", 20 if compact else 26)
        info.add_theme_font_size_override("font_size", 14 if compact else 16)
        header.visible = show_title
        rule.visible = show_title

    func caption(label: String, detail: String, fraction := 0.0, warning := false) -> void:
        title.text = label
        title.tooltip_text = label
        info.text = detail
        fill.anchor_right = clampf(fraction, 0.0, 1.0)
        fill.color = Color("#e38e76") if warning else ACCENT

static func surface(color: Color, horizontal := 0, vertical := 0) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.content_margin_left = horizontal
    style.content_margin_right = horizontal
    style.content_margin_top = vertical
    style.content_margin_bottom = vertical
    return style

static func panel_surface() -> StyleBoxFlat:
    var style := surface(Color(0.052,0.052,0.046,0.95),14,12)
    style.border_color = LINE
    style.set_border_width_all(1)
    style.shadow_color = Color(0,0,0,0.4)
    style.shadow_size = 8
    return style

static func theme() -> Theme:
    var skin := Theme.new()
    var blank := surface(Color.TRANSPARENT, 8, 4)
    var focus := surface(Color.TRANSPARENT)
    focus.border_color = ACCENT
    focus.border_width_left = 2
    focus.border_width_right = 2
    var input := surface(BACKGROUND, 10, 5)
    input.border_color = LINE
    input.border_width_bottom = 1
    var hover := surface(Color("#21201c"), 8, 4)
    for type in [&"Button", &"OptionButton"]:
        skin.set_stylebox("normal", type, input if type == &"OptionButton" else blank)
        skin.set_stylebox("disabled", type, blank)
        skin.set_stylebox("hover", type, hover)
        skin.set_stylebox("pressed", type, hover)
        skin.set_stylebox("focus", type, focus)
        skin.set_color("font_color", type, Color("#c9c5b9"))
        skin.set_color("font_hover_color", type, Color("#fff2d4"))
        skin.set_color("font_focus_color", type, Color("#fff2d4"))
        skin.set_color("font_disabled_color", type, Color("#77746d"))
        skin.set_font_size("font_size", type, 17)
    skin.set_stylebox("normal", "LineEdit", input)
    skin.set_stylebox("focus", "LineEdit", focus)
    skin.set_stylebox("panel", "PanelContainer", surface(BACKGROUND, 10, 7))
    skin.set_color("font_color", "LineEdit", PAPER)
    skin.set_color("font_placeholder_color", "LineEdit", MUTED)
    skin.set_color("caret_color", "LineEdit", PAPER)
    skin.set_font_size("font_size", "LineEdit", 16)
    skin.set_stylebox("scroll", "VScrollBar", surface(Color("#141413"), 3))
    for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
        skin.set_stylebox(state, "VScrollBar", surface(Color("#656156") if state=="grabber" else ACCENT, 3, 8))
    return skin

static func wordmark() -> TextureRect:
    var logo := TextureRect.new()
    logo.texture = MARK
    logo.custom_minimum_size = Vector2(158, 38)
    logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return logo

static func action(parent: Control, title: String, callback: Callable, enabled := true, hint := "") -> Button:
    var button := Button.new()
    button.text = "[ " + title + " ]"
    button.disabled = not enabled
    button.tooltip_text = hint
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
    button.pressed.connect(callback)
    parent.add_child(button)
    return button
