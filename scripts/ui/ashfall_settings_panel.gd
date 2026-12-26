extends Control
## Shared settings screen. Draft values are not saved until Apply/Keep.
const OPTIONS = preload("res://scripts/levels/crossroads_options.gd")
const UI = preload("res://scripts/ui/ashfall_inventory.gd")
const PRESETS := [Vector2i(960,540),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(1920,1200),Vector2i(2560,1080),Vector2i(2560,1440),Vector2i(3440,1440),Vector2i(3840,2160),Vector2i(5120,1440),Vector2i(5120,2880),Vector2i(7680,4320)]
const CONFIRM_MS := 15000
var current: OPTIONS
var draft := OPTIONS.new()
var apply_callback: Callable
var close_callback: Callable
var tabs: TabContainer
var settings_index: CenterContainer
var settings_detail: PanelContainer
var logo: TextureRect
var option_rows: Array[HBoxContainer] = []
var guide: GridContainer
var actions: HBoxContainer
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

func _build() -> void:
    var shade := ColorRect.new()
    shade.color = Color.BLACK
    add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_settings_index()

    settings_detail = PanelContainer.new()
    settings_detail.name = "SettingsDetail"
    settings_detail.theme = UI.theme()
    settings_detail.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
    add_child(settings_detail)
    settings_detail.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation",0)
    settings_detail.add_child(stack)
    logo = UI.wordmark()
    logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    stack.add_child(logo)
    var gap := Control.new()
    gap.custom_minimum_size.y = 16
    stack.add_child(gap)

    tabs = TabContainer.new()
    tabs.tab_alignment = TabBar.ALIGNMENT_CENTER
    tabs.tab_focus_mode = Control.FOCUS_ALL
    tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
    tabs.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
    tabs.add_theme_stylebox_override("tabbar_background",StyleBoxEmpty.new())
    tabs.add_theme_stylebox_override("tab_focus",settings_detail.theme.get_stylebox("focus","Button"))
    tabs.add_theme_color_override("font_selected_color",UI.PAPER)
    tabs.add_theme_color_override("font_hovered_color",Color("#fff2d4"))
    tabs.add_theme_color_override("font_unselected_color",UI.MUTED)
    stack.add_child(tabs)

    var display := _page("Display")
    _choice(display,"window_mode","Window mode",["Windowed","Borderless fullscreen","Maximized"])
    var resolution := _row(display,"Resolution","Windowed sizes fit your desktop.")
    preset = _dropdown(resolution)
    preset.accessibility_name = "Resolution preset"
    preset.add_item("Custom")
    for size in PRESETS:
        preset.add_item("%d × %d" % [size.x,size.y])
    preset.item_selected.connect(_preset_selected)
    var dimensions := _row(display,"Custom size","Width and height in pixels")
    _spin(dimensions,"width",960,7680)
    _label(dimensions,"×",18,true).autowrap_mode = TextServer.AUTOWRAP_OFF
    _spin(dimensions,"height",540,4320)
    _toggle(display,"vsync","Vertical sync")
    _choice(display,"fps_limit","Frame rate limit",["Unlimited","30 FPS","60 FPS","90 FPS","120 FPS","144 FPS","165 FPS","240 FPS"])

    var graphics := _page("Graphics")
    _choice(graphics,"msaa","Anti-aliasing (MSAA)",["Off","2×","4×","8×"],"Smooths edges at a higher GPU cost.")
    _slider(graphics,"grass_range","Grass draw distance",0.5,1.0,0.05,true,"Grass is off for this playtest.")
    _toggle(graphics,"telemetry","Performance overlay","Show frame rate, draw calls and memory use.")

    var audio := _page("Audio")
    _slider(audio,"volume","Master volume",0.0,1.0,0.01,true)
    _toggle(audio,"mute","Mute all sound")
    _toggle(audio,"quiet_ambience","Quiet ambience","Lower ambience by 6 dB. Threat and interaction cues stay the same.")

    var controls := _page("Controls")
    _slider(controls,"sensitivity","Mouse sensitivity",0.5,2.0,0.05,false)
    _toggle(controls,"invert_y","Invert vertical look")
    _slider(controls,"fov","Field of view",65,95,1,false)
    _key_guide(controls)

    var access := _page("Accessibility")
    _toggle(access,"reduced_motion","Reduce interface motion","Skip panel transitions.")
    _toggle(access,"reduced_flash","Reduce injury flash","Hide the damage flash on the HUD.")
    _slider(access,"field_brightness","Field brightness",1.0,1.30,0.05,true,"Brighten your view without affecting enemy detection.")
    _toggle(access,"extended_feedback","Longer interaction messages","Keep messages on the HUD for 4.5 seconds.")

    tabs.tab_changed.connect(_category_changed)
    _build_confirmation(stack)
    message = _label(stack,"",16,true)
    message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message.custom_minimum_size.y = 26
    actions = HBoxContainer.new()
    stack.add_child(actions)
    back_button = UI.action(actions,"Back",cancel_or_back)
    reset_button = UI.action(actions,"Reset defaults",_reset,true,"Reset all five categories. Apply to save.")
    apply_button = UI.action(actions,"Apply settings",_apply,true,"Apply changes across all five categories")
    for button in [back_button,reset_button,apply_button]:
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.custom_minimum_size.y = 40
    resized.connect(_layout_detail)
    _layout_detail()
    _show_settings_index()

func _build_confirmation(stack: VBoxContainer) -> void:
    confirm_box = VBoxContainer.new()
    confirm_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
    confirm_box.alignment = BoxContainer.ALIGNMENT_CENTER
    confirm_box.add_theme_constant_override("separation",14)
    stack.add_child(confirm_box)
    var question := _label(confirm_box,"Keep these display settings?",28)
    question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    confirm_text = _label(confirm_box,"",18,true)
    confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var buttons := HBoxContainer.new()
    buttons.name = "ConfirmActions"
    buttons.alignment = BoxContainer.ALIGNMENT_CENTER
    buttons.add_theme_constant_override("separation",28)
    confirm_box.add_child(buttons)
    _index_button(buttons,"Keep changes",_keep)
    _index_button(buttons,"Revert",_revert).name = "Revert"
    confirm_box.hide()

func _underline(color: Color,thickness: int,padding: int) -> StyleBoxFlat:
    var style := UI.surface(Color.TRANSPARENT,padding,10)
    style.border_color = color
    style.border_width_bottom = thickness
    return style

func _layout_detail() -> void:
    var compact := size.y<620 or size.x<830
    var half := (size*0.5-Vector2(18,12)).min(Vector2(420,288)).floor()
    settings_detail.offset_left = -half.x
    settings_detail.offset_right = half.x
    settings_detail.offset_top = -half.y
    settings_detail.offset_bottom = half.y
    logo.custom_minimum_size = Vector2(166,40) if compact else Vector2(250,60)
    var pad := 11 if compact else 24
    tabs.add_theme_font_size_override("font_size",17 if compact else 21)
    tabs.add_theme_stylebox_override("tab_selected",_underline(UI.ACCENT,2,pad))
    tabs.add_theme_stylebox_override("tab_unselected",_underline(UI.LINE,1,pad))
    tabs.add_theme_stylebox_override("tab_hovered",_underline(UI.MUTED,1,pad))
    for row in option_rows:
        row.custom_minimum_size.y = 56 if compact else 70
    for button in [back_button,reset_button,apply_button]:
        button.add_theme_font_size_override("font_size",18 if compact else 21)
    guide.columns = 3 if compact else 4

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
    var button := UI.action(parent,label,callback)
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
    tabs.current_tab = index
    settings_index.hide()
    settings_detail.show()
    tabs.get_tab_bar().grab_focus()

func _category_changed(index: int) -> void:
    selected_category = index
    (tabs.get_tab_control(index) as ScrollContainer).scroll_vertical = 0

func _show_settings_index() -> void:
    settings_detail.hide()
    settings_index.show()
    category_buttons[selected_category].grab_focus()

func _page(title: String) -> VBoxContainer:
    var scroll := ScrollContainer.new()
    scroll.name = title
    scroll.follow_focus = true
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    tabs.add_child(scroll)
    tabs.set_tab_title(scroll.get_index(),"[ "+title+" ]")
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.alignment = BoxContainer.ALIGNMENT_CENTER
    content.add_theme_constant_override("separation",0)
    scroll.add_child(content)
    return content

func _rule(parent: Control) -> void:
    var rule := ColorRect.new()
    rule.custom_minimum_size.y = 1
    rule.color = Color("#25241f")
    rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(rule)

func _row(parent: VBoxContainer,title: String,hint: String="") -> HBoxContainer:
    if parent.get_child_count()>0:
        _rule(parent)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation",20)
    parent.add_child(row)
    option_rows.append(row)
    var caption := VBoxContainer.new()
    caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    caption.size_flags_stretch_ratio = 1.25
    caption.alignment = BoxContainer.ALIGNMENT_CENTER
    caption.add_theme_constant_override("separation",2)
    row.add_child(caption)
    _label(caption,title,20)
    if not hint.is_empty():
        _label(caption,hint,15,true)
    var values := HBoxContainer.new()
    values.alignment = BoxContainer.ALIGNMENT_END
    values.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    values.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    values.add_theme_constant_override("separation",12)
    row.add_child(values)
    return values

func _dropdown(parent: Control) -> OptionButton:
    var field := OptionButton.new()
    field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    field.custom_minimum_size.y = 36
    field.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    parent.add_child(field)
    return field

func _choice(parent: VBoxContainer,key: String,title: String,items: Array,hint: String="") -> void:
    var field := _dropdown(_row(parent,title,hint))
    field.accessibility_name = title
    for item in items:
        field.add_item(str(item))
    fields[key] = field

func _toggle(parent: VBoxContainer,key: String,title: String,hint: String="") -> void:
    var row := _row(parent,title,hint)
    var field := CheckButton.new()
    field.custom_minimum_size = Vector2(108,36)
    field.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    field.accessibility_name = title
    field.text = "Off"
    field.toggled.connect(func(enabled: bool): field.text = "On" if enabled else "Off")
    field.add_theme_color_override("button_checked_color",UI.ACCENT)
    field.add_theme_color_override("button_unchecked_color",UI.MUTED)
    field.add_theme_color_override("font_pressed_color",UI.PAPER)
    field.add_theme_color_override("font_color",UI.MUTED)
    field.add_theme_constant_override("h_separation",14)
    for state in ["normal","pressed","hover","hover_pressed"]:
        field.add_theme_stylebox_override(state,UI.surface(Color.TRANSPARENT,8,4))
    field.add_theme_stylebox_override("focus",settings_detail.theme.get_stylebox("focus","Button"))
    row.add_child(field)
    fields[key] = field

func _spin(parent: Control,key: String,low: int,high: int) -> void:
    var field := SpinBox.new()
    field.min_value = low
    field.max_value = high
    field.step = 1
    field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    field.custom_minimum_size.y = 36
    field.get_line_edit().accessibility_name = "Window "+key
    parent.add_child(field)
    fields[key] = field
    field.value_changed.connect(_custom_changed)

func _slider(parent: VBoxContainer,key: String,title: String,low: float,high: float,step: float,percent: bool,hint: String="") -> void:
    var row := _row(parent,title,hint)
    var field := HSlider.new()
    field.min_value = low
    field.max_value = high
    field.step = step
    field.accessibility_name = title
    field.custom_minimum_size = Vector2(120,36)
    field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    field.add_theme_stylebox_override("slider",UI.surface(UI.LINE,0,2))
    field.add_theme_stylebox_override("grabber_area",UI.surface(UI.ACCENT,0,2))
    field.add_theme_stylebox_override("grabber_area_highlight",UI.surface(UI.PAPER,0,2))
    field.add_theme_stylebox_override("focus",settings_detail.theme.get_stylebox("focus","Button"))
    row.add_child(field)
    var format := "%d%%" if percent else ("%.0f°" if key=="fov" else "%.2f×")
    var readout := _label(row,"",18)
    readout.custom_minimum_size.x = 58
    readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    var update_value := func(value: float): readout.text = format % (roundi(value*100.0) if percent else value)
    field.value_changed.connect(update_value)
    update_value.call(field.value)
    fields[key] = field

func _key_guide(parent: VBoxContainer) -> void:
    _rule(parent)
    var header := HBoxContainer.new()
    header.custom_minimum_size.y = 32
    parent.add_child(header)
    _label(header,"FIELD CONTROLS",14,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _label(header,"Esc",16).autowrap_mode = TextServer.AUTOWRAP_OFF
    _label(header,"Field menu",16,true).autowrap_mode = TextServer.AUTOWRAP_OFF
    guide = GridContainer.new()
    guide.add_theme_constant_override("h_separation",16)
    guide.add_theme_constant_override("v_separation",5)
    parent.add_child(guide)
    var keys := {"WASD":"Move","Shift":"Sprint","Space":"Jump","C":"Crouch",
        "E":"Interact","Tab":"Inventory","F":"Flashlight","T":"Watch",
        "H":"Inspect","J":"Stow","Q":"Swap","G":"Distraction"}
    for key in keys:
        var pair := HBoxContainer.new()
        pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        guide.add_child(pair)
        var input := _label(pair,key,16)
        input.custom_minimum_size.x = 46
        _label(pair,keys[key],16,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL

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
        actions.hide()
        message.hide()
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
    var actual := DisplayServer.window_get_size()
    confirm_text.text = "%d × %d    ·    Reverting in %d s" % [actual.x,actual.y,maxi(0,ceili(remaining_ms/1000.0))]
    if remaining_ms<=0:
        _revert()

func _end_preview() -> void:
    deadline = 0
    set_process(false)
    confirm_box.hide()
    tabs.show()
    actions.show()
    message.show()
    apply_button.disabled = false
    reset_button.disabled = false
    apply_button.grab_focus()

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
    message.text = "Settings applied and saved." if saved else "Settings applied for this session only. Saving failed."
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
