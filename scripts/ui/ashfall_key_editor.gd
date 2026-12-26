extends VBoxContainer
## Capture only while this section is visible. The InputMap is updated on Apply.
const BINDINGS = preload("res://scripts/levels/ashfall_bindings.gd")
const UI = preload("res://scripts/ui/ashfall_inventory.gd")
signal edited
signal feedback(text: String)
var keys: Dictionary
var pad: bool
var controls := {}
var capture := ""
var pending_swap := ""
var grid := GridContainer.new()

func _init(controller:=false) -> void:
    pad = controller
    keys = BINDINGS.validated({},pad)
    set_process_input(false)
    add_theme_constant_override("separation",4)
    grid.add_theme_constant_override("h_separation",22)
    grid.add_theme_constant_override("v_separation",3)
    add_child(grid)
    for action in keys:
        var row := HBoxContainer.new()
        row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        grid.add_child(row)
        var title := Label.new()
        title.text = BINDINGS.LABELS[action]
        title.add_theme_color_override("font_color",UI.PAPER)
        title.add_theme_font_size_override("font_size",17)
        title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(title)
        var button := UI.action(row,"",_capture.bind(action))
        button.custom_minimum_size = Vector2(108,32)
        button.clip_text = true
        button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
        button.add_theme_font_size_override("font_size",16)
        button.add_theme_stylebox_override("normal",UI.surface(UI.BACKGROUND,4,3))
        controls[action] = button
    var bar := HBoxContainer.new()
    add_child(bar)
    var help := Label.new()
    help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    help.text = "Select a binding, then press a key or mouse button. Esc cancels."
    if pad:
        help.text = "Press a gamepad button to assign it. Menu or Esc cancels. B goes back in menus."
    help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    help.add_theme_color_override("font_color",UI.MUTED)
    help.add_theme_font_size_override("font_size",15)
    bar.add_child(help)
    UI.action(bar,"Reset buttons" if pad else "Reset keys",_reset)
    resized.connect(_size_grid)
    visibility_changed.connect(_on_visibility)
    _size_grid()

func _size_grid() -> void:
    grid.columns = 3 if size.x>=785 else (2 if size.x>=525 else 1)

func _on_visibility() -> void:
    if not is_visible_in_tree():
        cancel()

func set_keys(value: Dictionary) -> void:
    keys = BINDINGS.validated(value,pad)
    for action in keys:
        _sync(action)

func _sync(action: String) -> void:
    var button: Button = controls[action]
    var name_text := _name_for(keys[action])
    button.text = "[ "+name_text+" ]"
    button.tooltip_text = BINDINGS.LABELS[action]+"   /   "+name_text
    button.accessibility_name = BINDINGS.LABELS[action]+", "+name_text

func _name_for(code: int) -> String:
    return BINDINGS.PAD_NAMES[code] if pad else BINDINGS.label(code)

func _reset() -> void:
    set_keys({})
    edited.emit()
    feedback.emit("Default controls selected. Apply to save.")

func _capture(action: String) -> void:
    capture = action
    pending_swap = ""
    controls[action].text = "[ … ]"
    set_process_input(true)
    var device := "a gamepad button" if pad else "a key"
    feedback.emit("Press "+device+" for "+BINDINGS.LABELS[action]+". Esc cancels.")

func cancel() -> void:
    if capture.is_empty():
        return
    set_process_input(false)
    _sync(capture)
    capture = ""
    pending_swap = ""
    feedback.emit("")

func _input(event: InputEvent) -> void:
    if capture.is_empty() or not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
        return
    get_viewport().set_input_as_handled()
    if not event.is_pressed() or event.is_echo():
        return
    var code := BINDINGS.code_for(event)
    if code in [KEY_ESCAPE,-MOUSE_BUTTON_LEFT] or (event is InputEventJoypadButton and (not pad or code==JOY_BUTTON_START)):
        cancel()
        return
    if pad and (not event is InputEventJoypadButton or code not in BINDINGS.PAD_NAMES):
        feedback.emit("Use a face button, bumper, stick click, D-pad or View. Esc cancels.")
        return
    if not pad and not BINDINGS.allowed(code):
        feedback.emit("Choose a letter, number, arrow, modifier or mouse button 2–5.")
        return
    var other: Variant = keys.find_key(code)
    if other!=null and other!=capture:
        if pending_swap!=other:
            pending_swap = other
            feedback.emit("Press "+_name_for(code)+" again to swap with "+BINDINGS.LABELS[other]+", or Esc to cancel.")
            return
        keys[other] = keys[capture]
        _sync(other)
    keys[capture] = code
    cancel()
    edited.emit()
