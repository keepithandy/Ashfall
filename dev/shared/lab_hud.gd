extends CanvasLayer
## Add this last so the lab can use the same header, shortcut strip and readout
## whether launched from the directory or directly with Run Current Scene.
signal ui_toggled(shown: bool)

const Style = preload("res://dev/shared/lab_style.gd")
const HOME := "res://dev/labs.tscn"
const LAST_SCENE := &"ashfall_lab_selection"
const LOGO := preload("res://assets/ui/intro_ashfall_wordmark.png")

@onready var _controls := Style.label("", 17)
@onready var _readout := Style.label("", 17)
@onready var _meter := PanelContainer.new()
var _leaving := false

func setup(title: String, controls: String) -> void:
    name = "LabHUD"
    layer = 90
    process_mode = Node.PROCESS_MODE_ALWAYS
    var header := _strip(true)
    add_child(header)
    header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    var row := HBoxContainer.new()
    header.add_child(row)
    row.add_theme_constant_override("separation", 12)
    var logo := TextureRect.new()
    logo.texture = LOGO
    logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    logo.custom_minimum_size.x = 88
    row.add_child(logo)
    row.add_child(Style.label(" / ", 20, Style.LINE.lightened(0.4)))
    var heading := Style.label(title, 22)
    heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(heading)
    for button in [Style.button("F1    Hide UI", _toggle), Style.button("F4    Reset", _reset), Style.button("F9    Labs", _home, true)]:
        button.focus_mode = Control.FOCUS_NONE
        row.add_child(button)

    var lower := VBoxContainer.new()
    add_child(lower)
    lower.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    lower.grow_vertical = Control.GROW_DIRECTION_BEGIN
    lower.mouse_filter = Control.MOUSE_FILTER_IGNORE
    lower.add_theme_constant_override("separation", 16)
    var margin := MarginContainer.new()
    margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
    margin.add_theme_constant_override("margin_left", 20)
    margin.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    lower.add_child(margin)
    margin.add_child(_meter)
    _meter.custom_minimum_size.x = 307
    _meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var panel := Style.surface(Color("#101516e6"), Color.TRANSPARENT, 16, 11)
    panel.border_color = Style.GOLD
    panel.border_width_left = 3
    _meter.add_theme_stylebox_override("panel", panel)
    _meter.add_child(_readout)
    set_readout("")

    var footer := _strip(false)
    lower.add_child(footer)
    _controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _controls.add_theme_constant_override("line_spacing", 3)
    footer.add_child(_controls)
    set_controls(controls)

func _strip(top: bool) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var plate := Style.surface(Style.PANEL, Color.TRANSPARENT, 20, 10)
    plate.border_color = Style.LINE
    if top:
        plate.border_width_bottom = 1
    else:
        plate.border_width_top = 1
    panel.add_theme_stylebox_override("panel", plate)
    return panel

func set_controls(text: String) -> void:
    _controls.text = text

func set_readout(text: String) -> void:
    if _readout.text != text:
        _readout.text = text
    _meter.visible = not text.is_empty()

func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.ctrl_pressed or event.meta_pressed:
        return
    match event.physical_keycode if event.physical_keycode else event.keycode:
        KEY_F1: _toggle()
        KEY_F4: _reset()
        KEY_F9: _home()
        _: return
    get_viewport().set_input_as_handled()

func _toggle() -> void:
    visible = not visible
    ui_toggled.emit(visible)

func _home() -> void:
    if not _leaving:
        _leaving = true
        return_to_labs.call_deferred(get_tree())

static func return_to_labs(tree: SceneTree) -> void:
    if tree.current_scene:
        tree.set_meta(LAST_SCENE, tree.current_scene.scene_file_path)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    tree.paused = false
    tree.change_scene_to_file(HOME)

func _reset() -> void:
    if not _leaving:
        _leaving = true
        get_tree().reload_current_scene.call_deferred()
