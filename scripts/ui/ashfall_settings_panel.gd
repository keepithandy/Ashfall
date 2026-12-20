extends Control
## Shared settings screen. Draft values are not saved until Apply/Keep.
const OPTIONS = preload("res://scripts/levels/crossroads_options.gd")
const PRESETS := [Vector2i(960,540),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(1920,1200),Vector2i(2560,1080),Vector2i(2560,1440),Vector2i(3440,1440),Vector2i(3840,2160),Vector2i(5120,1440),Vector2i(5120,2880),Vector2i(7680,4320)]
const CONFIRM_MS := 15000
var current: OPTIONS
var draft := OPTIONS.new()
var apply_callback: Callable
var close_callback: Callable
var tabs: TabContainer
var settings_index: CenterContainer
var settings_detail: PanelContainer
var detail_title: Label
var category_buttons: Array[Button] = []
var selected_category := 0
var message: Label
var confirm_box: VBoxContainer
var confirm_text: Label
var apply_button: Button
var reset_button: Button
var back_button: Button
var fields: Dictionary = {}
var preset: OptionButton
var syncing := false
var deadline := 0

func configure(model: OPTIONS,on_apply: Callable,on_close: Callable) -> void:
    current = model
    apply_callback = on_apply
    close_callback = on_close
    draft.assign_values(current.snapshot())
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    process_mode = Node.PROCESS_MODE_ALWAYS
    _build()
    _write_controls()
    set_process(false)

func _label(parent: Control,value: String,point_size: int=16,muted: bool=false) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size",point_size)
    label.add_theme_color_override("font_color",Color(0.70,0.67,0.60) if muted else Color(0.94,0.90,0.81))
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    parent.add_child(label)
    return label

func _button(parent: Control,value: String,callback: Callable) -> Button:
    var button := Button.new()
    button.text = value
    button.custom_minimum_size = Vector2(112,42)
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func _style(color: Color,border: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = border
    style.set_border_width_all(1)
    style.set_corner_radius_all(0)
    return style

func _build() -> void:
    var shade := ColorRect.new()
    shade.color = Color.BLACK
    add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_settings_index()
    var shell := PanelContainer.new()
    settings_detail = shell
    add_child(shell)
    shell.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shell.offset_left = 24
    shell.offset_top = 18
    shell.offset_right = -24
    shell.offset_bottom = -18
    shell.add_theme_stylebox_override("panel",_style(Color(0.052,0.049,0.045),Color(0.32,0.28,0.22)))
    var margin := MarginContainer.new()
    for side in ["left","right","top","bottom"]:
        margin.add_theme_constant_override("margin_"+side,18)
    shell.add_child(margin)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation",9)
    margin.add_child(stack)
    detail_title = _label(stack,"Settings",30)
    tabs = TabContainer.new()
    tabs.tabs_visible = false
    tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
    stack.add_child(tabs)
    var display := _page("Display")
    _label(display,"Window and resolution",21)
    _choice(display,"window_mode","Window mode",["Windowed","Borderless fullscreen (desktop)","Maximized"])
    var row := _row(display,"Resolution preset")
    preset = OptionButton.new()
    preset.add_item("Custom")
    for size in PRESETS:
        preset.add_item("%d × %d" % [size.x,size.y])
    row.add_child(preset)
    preset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    preset.item_selected.connect(_preset_selected)
    _spin(display,"width","Custom width (pixels)",960,7680)
    _spin(display,"height","Custom height (pixels)",540,4320)
    _label(display,"Windowed: custom dimensions are fitted to your monitor's usable desktop. Fullscreen and maximized use the desktop resolution. Your requested windowed size is remembered.",15,true)
    _toggle(display,"vsync","Vertical sync")
    _choice(display,"fps_limit","Frame-rate cap",["Unlimited","30 FPS","60 FPS","90 FPS","120 FPS","144 FPS","165 FPS","240 FPS"])
    _label(display,"VSync and the frame cap can both limit frame rate. Display changes require confirmation.",15,true)
    var graphics := _page("Graphics")
    _label(graphics,"Performance and image quality",21)
    _choice(graphics,"msaa","Multisample anti-aliasing",["Off","2×","4×","8×"])
    _slider(graphics,"grass_range","Meadow render distance",0.5,1.0,0.05,true)
    _toggle(graphics,"telemetry","Performance overlay (in field)")
    _label(graphics,"Higher anti-aliasing and grass distances increase GPU cost. Ashfall uses the Compatibility renderer.",15,true)
    var audio := _page("Audio")
    _label(audio,"Sound output",21)
    _slider(audio,"volume","Master volume",0.0,1.0,0.01,true)
    _toggle(audio,"mute","Mute all sound")
    _toggle(audio,"quiet_ambience","Quiet background ambience")
    _label(audio,"Reduces the world ambience bus by 6 dB in Crossroads. Threat and interaction cue levels are preserved; Master volume and mute still apply.",15,true)
    _label(audio,"Master volume controls all game sound, including environmental audio. Threat hearing and simulation are not changed.",15,true)
    var controls := _page("Controls")
    _label(controls,"Mouse and camera",21)
    _slider(controls,"sensitivity","Mouse sensitivity",0.5,2.0,0.05,false)
    _toggle(controls,"invert_y","Invert vertical mouse look")
    _slider(controls,"fov","Field of view (degrees)",65,95,1,false)
    _label(controls,"Field controls",21)
    _label(controls,"W A S D  Move    Shift  Sprint    Space  Jump    C  Crouch\nE  Interact    F  Flashlight    Tab  Inventory    G  Distraction\nEsc  Field menu",16,true)
    var access := _page("Accessibility")
    _label(access,"Visual comfort",21)
    _toggle(access,"reduced_motion","Reduce interface motion")
    _toggle(access,"reduced_flash","Reduce injury screen flash")
    _slider(access,"field_brightness","Crossroads display brightness",1.0,1.30,0.05,true)
    _toggle(access,"extended_feedback","Longer interaction messages")
    _label(access,"Brightness adjusts the rendered image only, not enemy sight. Longer messages keep confirmed local actions readable. Essential contact and injury text remains on even with sound muted; there are no distant enemy indicators.",15,true)
    _label(access,"Suppresses the injury damage overlay. The game may still contain dark environments and other light changes.",15,true)
    confirm_box = VBoxContainer.new()
    confirm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
    confirm_box.alignment = BoxContainer.ALIGNMENT_CENTER
    stack.add_child(confirm_box)
    _label(confirm_box,"Keep the new display settings?",27)
    confirm_text = _label(confirm_box,"",18)
    var confirm_actions := HBoxContainer.new()
    confirm_box.add_child(confirm_actions)
    _button(confirm_actions,"Keep changes",_keep)
    var revert := _button(confirm_actions,"Revert",_revert)
    confirm_actions.name = "ConfirmActions"
    revert.name = "Revert"
    confirm_box.hide()
    message = _label(stack,"",15,true)
    var actions := HBoxContainer.new()
    stack.add_child(actions)
    back_button = _button(actions,"[ Back ]",cancel_or_back)
    reset_button = _button(actions,"[ Reset defaults ]",_reset)
    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    actions.add_child(spacer)
    apply_button = _button(actions,"[ Apply settings ]",_apply)
    _show_settings_index()

func _build_settings_index() -> void:
    settings_index = CenterContainer.new()
    add_child(settings_index)
    settings_index.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation",4)
    settings_index.add_child(column)
    var heading := _label(column,"Settings",40)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var gap := Control.new()
    gap.custom_minimum_size.y = 28
    column.add_child(gap)
    var names := ["Display","Graphics","Audio","Controls","Accessibility"]
    for i in names.size():
        var button := _index_button(column,names[i],_open_category.bind(i))
        category_buttons.append(button)
    _index_button(column,"Back",dismiss)

func _index_button(parent: Control,label: String,callback: Callable) -> Button:
    var button := _button(parent,"[ "+label+" ]",callback)
    button.custom_minimum_size = Vector2(250,38)
    button.add_theme_font_size_override("font_size",22)
    button.add_theme_color_override("font_color",Color(0.67,0.67,0.65))
    button.add_theme_color_override("font_hover_color",Color(1.0,0.95,0.83))
    button.add_theme_color_override("font_focus_color",Color(1.0,0.95,0.83))
    var empty := StyleBoxEmpty.new()
    for state in ["normal","hover","pressed","disabled"]:
        button.add_theme_stylebox_override(state,empty)
    var focus := StyleBoxFlat.new()
    focus.draw_center = false
    focus.border_color = Color(0.74,0.68,0.55)
    focus.border_width_left = 2
    focus.border_width_right = 2
    button.add_theme_stylebox_override("focus",focus)
    return button

func _open_category(index: int) -> void:
    selected_category = index
    tabs.current_tab = index
    detail_title.text = tabs.get_tab_title(index)
    settings_index.hide()
    settings_detail.show()
    back_button.grab_focus()

func _show_settings_index() -> void:
    settings_detail.hide()
    settings_index.show()
    category_buttons[selected_category].grab_focus()

func _page(title: String) -> VBoxContainer:
    var scroll := ScrollContainer.new()
    scroll.name = title
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    tabs.add_child(scroll)
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation",14)
    scroll.add_child(content)
    return content

func _row(parent: VBoxContainer,title: String) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation",16)
    parent.add_child(row)
    var label := _label(row,title,17)
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    return row

func _choice(parent: VBoxContainer,key: String,title: String,items: Array) -> void:
    var row := _row(parent,title)
    var field := OptionButton.new()
    for item in items:
        field.add_item(str(item))
    field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(field)
    fields[key] = field

func _toggle(parent: VBoxContainer,key: String,title: String) -> void:
    var row := _row(parent,title)
    var field := CheckButton.new()
    row.add_child(field)
    fields[key] = field

func _spin(parent: VBoxContainer,key: String,title: String,low: int,high: int) -> void:
    var row := _row(parent,title)
    var field := SpinBox.new()
    field.min_value = low
    field.max_value = high
    field.step = 1
    field.custom_minimum_size.x = 155
    row.add_child(field)
    fields[key] = field
    field.value_changed.connect(_custom_changed)

func _slider(parent: VBoxContainer,key: String,title: String,low: float,high: float,step: float,percent: bool) -> void:
    var row := _row(parent,title)
    var field := HSlider.new()
    field.min_value = low
    field.max_value = high
    field.step = step
    field.custom_minimum_size = Vector2(160,32)
    field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(field)
    var readout := _label(row,"%d%%" % roundi(low*100.0) if percent else ("%.0f°" % low if key=="fov" else "%.2fx" % low),16,true)
    readout.custom_minimum_size.x = 76
    field.value_changed.connect(func(value: float): readout.text = "%d%%" % roundi(value*100.0) if percent else ("%.0f°" % value if key=="fov" else "%.2fx" % value))
    fields[key] = field

func _preset_selected(index: int) -> void:
    if index==0:
        return
    syncing = true
    _write_dimension(fields["width"] as SpinBox,PRESETS[index-1].x)
    _write_dimension(fields["height"] as SpinBox,PRESETS[index-1].y)
    syncing = false

func _custom_changed(_value: float) -> void:
    if not syncing:
        preset.select(0)

# SpinBox.apply reads its LineEdit, which can still contain a previous
# resolution until a deferred text refresh. Keep both authoritative values
# synchronized whenever Reset, preset selection or Revert writes a dimension.
func _write_dimension(field: SpinBox,value: int) -> void:
    field.value = value
    field.get_line_edit().text = str(roundi(field.value))

func _write_controls() -> void:
    syncing = true
    for key in fields:
        var field: Control = fields[key]
        var value: Variant = draft.get(key)
        if field is OptionButton:
            (field as OptionButton).select(OPTIONS.FPS_LIMITS.find(value) if key=="fps_limit" else int(value))
        elif field is CheckButton:
            (field as CheckButton).button_pressed = bool(value)
        elif field is SpinBox:
            _write_dimension(field as SpinBox,int(value))
        elif field is Range:
            (field as Range).value = float(value)
    preset.select(PRESETS.find(Vector2i(draft.width,draft.height))+1)
    syncing = false

func _read_controls() -> void:
    var values := {}
    for key in fields:
        var field: Control = fields[key]
        if field is OptionButton:
            var selected := (field as OptionButton).selected
            values[key] = OPTIONS.FPS_LIMITS[selected] if key=="fps_limit" else selected
        elif field is CheckButton:
            values[key] = (field as CheckButton).button_pressed
        elif field is Range:
            if field is SpinBox:
                (field as SpinBox).apply()
                values[key] = roundi((field as SpinBox).value)
            else:
                # Sliders use at most two decimal places. Normalize binary
                # step rounding so Reset/Apply round trips canonical defaults.
                values[key] = roundf((field as Range).value*100.0)/100.0
    draft.assign_values(values)

func _reset() -> void:
    draft.assign_values(OPTIONS.DEFAULTS)
    _write_controls()
    message.text = "Defaults selected. Apply to save."

func _apply() -> void:
    if deadline!=0:
        return
    _read_controls()
    if draft.display_differs(current.snapshot()) and DisplayServer.get_name()!="headless":
        draft.apply_display()
        deadline = Time.get_ticks_msec()+CONFIRM_MS
        tabs.hide()
        confirm_box.show()
        apply_button.disabled = true
        reset_button.disabled = true
        (confirm_box.get_node("ConfirmActions/Revert") as Button).grab_focus()
        set_process(true)
        _process(0.0)
    else:
        _commit()

func _process(_delta: float) -> void:
    if deadline==0:
        return
    var remaining_ms := deadline-Time.get_ticks_msec()
    confirm_text.text = "Actual window: %s. Reverting in %d seconds unless confirmed." % [str(DisplayServer.window_get_size()),maxi(0,ceili(remaining_ms/1000.0))]
    if remaining_ms<=0:
        _revert()

func _end_preview() -> void:
    deadline = 0
    set_process(false)
    confirm_box.hide()
    tabs.show()
    apply_button.disabled = false
    reset_button.disabled = false

func _keep() -> void:
    if deadline==0:
        return
    _end_preview()
    _commit()

func _revert() -> void:
    if deadline==0:
        return
    current.apply_display()
    _end_preview()
    draft.assign_values(current.snapshot())
    _write_controls()
    message.text = "Display change reverted. No changes saved."

func discard_preview() -> void:
    if deadline!=0:
        current.apply_display()
        _end_preview()

func _commit() -> void:
    var saved: bool = bool(apply_callback.call(draft.snapshot()))
    message.text = "Settings applied and saved." if saved else "Settings applied; the file could not be saved."
    if current.memory_only and saved:
        message.text = "Settings applied for this isolated session."

func dismiss() -> void:
    discard_preview()
    close_callback.call()

func cancel_or_back() -> void:
    if deadline!=0:
        _revert()
    elif settings_detail.visible:
        _show_settings_index()
    else:
        dismiss()

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
        get_viewport().set_input_as_handled()
        cancel_or_back()
