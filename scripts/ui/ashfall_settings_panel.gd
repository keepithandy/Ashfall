extends Control
## Shared settings screen. Draft values are not saved until Apply/Keep.
const OPTIONS = preload("res://scripts/levels/crossroads_options.gd")
const UI = preload("res://scripts/ui/ashfall_inventory.gd")
const PRESETS := [Vector2i(960,540),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(1920,1200),Vector2i(2560,1080),Vector2i(2560,1440),Vector2i(3440,1440),Vector2i(3840,2160),Vector2i(5120,1440),Vector2i(5120,2880),Vector2i(7680,4320)]
const CONFIRM_MS := 15000
const UI_SCALES := [0.70,0.90,1.10,1.30]
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const RETICLE = preload("res://scripts/ui/ashfall_reticle.gd")
const KEY_EDITOR = preload("res://scripts/ui/ashfall_key_editor.gd")
const FINDER = preload("res://scripts/ui/ashfall_setting_search.gd")
var editor := KEY_EDITOR.new()
var pad_editor := KEY_EDITOR.new(true)
var finder := FINDER.new()
var devices: PackedStringArray
var sample: AudioStreamPlayer
var reticle_sample: RETICLE
var caption_sample: Label
var undo_button: Button
var find_button: Button
var discard_box: VBoxContainer
var previous_screen := -1
var dirty := false
var sections: Array[Array] = []
var selected_sections: Array[int] = []
var section_buttons: Array[Button] = []
var current_path := ""
var current: OPTIONS
var draft := OPTIONS.new()
var apply_callback: Callable
var close_callback: Callable
var tabs: TabContainer
var settings_index: CenterContainer
var settings_detail: PanelContainer
var logo: TextureRect
var option_rows: Array[HBoxContainer] = []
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
var custom_row: HBoxContainer
var custom_rule: ColorRect
var resolution_labels: Array[Label] = []
var previous_scale := 1.0
var scale_buttons: Array[Button] = []
var saved_scale: Label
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
    get_window().size_changed.connect(_refresh_resolution,CONNECT_DEFERRED)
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
    gap.custom_minimum_size.y = 12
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

    stack.add_child(finder)
    finder.chosen.connect(_result)
    _build_display()
    _build_graphics()
    _build_audio()
    _build_controls()
    _build_access()
    tabs.tab_changed.connect(_category_changed)
    _build_confirmation(stack)
    _build_discard(stack)
    message = _label(stack,"",16,true)
    message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message.custom_minimum_size.y = 26
    actions = HBoxContainer.new()
    stack.add_child(actions)
    back_button = UI.action(actions,"Back",cancel_or_back)
    find_button = UI.action(actions,"Find",_find,true,"Search every setting and binding   ·   Ctrl+F")
    undo_button = UI.action(actions,"Undo",_undo,false,"Restore applied values across all five categories")
    reset_button = UI.action(actions,"Reset defaults",_reset,true,"Reset all five categories. Apply to save.")
    apply_button = UI.action(actions,"Apply settings",_apply,true,"Apply changes across all five categories")
    for button in actions.get_children():
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.custom_minimum_size.y = 40
    resized.connect(_layout_detail)
    _layout_detail()
    _show_settings_index()

func _build_discard(stack: VBoxContainer) -> void:
    discard_box = VBoxContainer.new()
    discard_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
    discard_box.alignment = BoxContainer.ALIGNMENT_CENTER
    discard_box.add_theme_constant_override("separation",20)
    stack.add_child(discard_box)
    var question := _label(discard_box,"Discard unsaved changes?",28)
    question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.name = "Options"
    discard_box.add_child(row)
    _index_button(row,"Keep editing",_continue_edit).name = "Edit"
    _index_button(row,"Discard",dismiss)
    discard_box.hide()

func _continue_edit() -> void:
    discard_box.hide()
    tabs.show()
    message.show()
    actions.show()
    _open_category(selected_category)

func _try_dismiss() -> void:
    if not dirty:
        dismiss()
        return
    settings_index.hide()
    settings_detail.show()
    tabs.hide()
    actions.hide()
    message.hide()
    discard_box.show()
    (discard_box.get_node("Options/Edit") as Button).grab_focus()

func _edited(_value: Variant=null) -> void:
    if syncing:
        return
    dirty = true
    undo_button.disabled = false
    message.text = "Unsaved changes"
    _preview_access()

func _undo() -> void:
    if finder.visible:
        _end_find()
    draft.assign_values(current.snapshot())
    _write_controls()
    dirty = false
    undo_button.disabled = true
    message.text = "Restored applied settings."
    tabs.get_tab_bar().grab_focus()

func _find() -> void:
    if finder.visible:
        _end_find()
        return
    tabs.hide()
    finder.begin()
    find_button.text = "[ Close find ]"

func _end_find() -> void:
    finder.hide()
    tabs.show()
    find_button.text = "[ Find ]"
    tabs.get_tab_bar().grab_focus()

func _result(entry: Dictionary) -> void:
    _end_find()
    tabs.current_tab = entry.page
    _show_section(entry.page,entry.section)
    var field: Control = entry.control
    field.grab_focus()
    var scroll: ScrollContainer = sections[entry.page][entry.section].scroll
    scroll.ensure_control_visible.call_deferred(field)

func _input(event: InputEvent) -> void:
    if not editor.capture.is_empty() or not pad_editor.capture.is_empty():
        return
    if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]:
        get_viewport().set_input_as_handled()
        cancel_or_back()
        return
    if not settings_detail.visible or deadline!=0 or discard_box.visible:
        return
    if event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed and event.keycode==KEY_F:
        get_viewport().set_input_as_handled()
        _find()

func _build_display() -> void:
    var page := _page("Display")
    var display := _section(page,"Window")
    if Engine.is_embedded_in_editor():
        var mode := _row(display,"Window mode","To fill the game view, choose Stretch to Fit in Godot’s top-right menu.")
        _label(mode,"Embedded in Godot",18,true).autowrap_mode = TextServer.AUTOWRAP_OFF
    else:
        _choice(display,"window_mode","Window mode",["Windowed","Borderless fullscreen","Maximized"])
        var monitors := ["Current display"]
        if DisplayServer.get_name()!="headless":
            for i in DisplayServer.get_screen_count():
                var dimensions := DisplayServer.screen_get_size(i)
                monitors.append("Display %d   ·   %d × %d" % [i+1,dimensions.x,dimensions.y])
        _choice(display,"monitor","Monitor",monitors,"Display changes revert after 15 seconds unless kept.")
    var resolution := _row(display,"Scene resolution","Graphics → 3D resolution scale adjusts this size.")
    preset = _dropdown(resolution)
    fields["match_window"] = preset
    preset.accessibility_name = "Scene resolution"
    preset.add_item("Match window")
    for size in PRESETS:
        preset.add_item("%d × %d" % [size.x,size.y])
    preset.add_item("Custom")
    preset.item_selected.connect(_preset_selected)
    _index_control("Scene resolution",preset,"preset custom size window width height native pixels")
    var dimensions := _row(display,"Custom size","Scene width and height in pixels.")
    custom_row = dimensions.get_parent()
    custom_rule = display.get_child(-2)
    _spin(dimensions,"width",960,7680)
    _label(dimensions,"×",18,true).autowrap_mode = TextServer.AUTOWRAP_OFF
    _spin(dimensions,"height",540,4320)
    _add_resolution_readout(display)

    var rate := _section(page,"Frame rate")
    _toggle(rate,"vsync","Vertical sync","Match screen refresh to reduce tearing.")
    var limits := ["Unlimited"]
    for fps in OPTIONS.FPS_LIMITS:
        if fps!=0:
            limits.append("%d FPS" % fps)
    _choice(rate,"fps_limit","Frame rate limit",limits,"Vertical sync can also limit the frame rate.")
    _choice(rate,"idle_fps","Background limit",["Same as active","15 FPS","30 FPS","60 FPS"],"Use less power while another window is active.")
    _toggle(rate,"pause_unfocused","Pause on focus loss","Open the field menu when switching apps during play.")

    var interface_page := _section(page,"Interface")
    _build_ui_scale(interface_page)
    _choice(interface_page,"inventory_layout","Inventory view",["Grid","List"],"List view offers buttons for moving items without dragging.")
    _choice(interface_page,"inventory_order","Inventory sorting",STATE.INVENTORY_SORTS)

func _add_resolution_readout(parent: VBoxContainer) -> void:
    var strip := PanelContainer.new()
    strip.add_theme_stylebox_override("panel",UI.surface(Color("#1e1c16"),10,9))
    parent.add_child(strip)
    var label := _label(strip,"",17)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_color_override("font_color",UI.ACCENT)
    resolution_labels.append(label)

func _refresh_resolution() -> void:
    if not is_inside_tree():
        return
    for label in resolution_labels:
        label.text = _resolution_details(current)

func _resolution_details(model: OPTIONS) -> String:
    var window := get_window()
    var scale := OPTIONS.active_render_scale(window)
    var text := OPTIONS.resolution_text(window)
    if not model.match_window:
        var target := Vector2i(Vector2(model.width,model.height)*scale)
        var actual := OPTIONS.scene_pixels(window)
        if target.x>actual.x+1 or target.y>actual.y+1:
            return text+"\nEnlarge the window to render %d × %d." % [target.x,target.y]
    return text+"     ·     %d%% scale" % roundi(scale*100.0)

func _build_ui_scale(parent: VBoxContainer) -> void:
    var row := _row(parent,"UI scale","Resize menus, text and the HUD.")
    fields["ui_scale"] = row
    row.add_theme_constant_override("separation",6)
    saved_scale = _label(row,"",16,true)
    saved_scale.autowrap_mode = TextServer.AUTOWRAP_OFF
    var group := ButtonGroup.new()
    var selected := UI.surface(Color("#302b21"),8,4)
    selected.border_color = UI.ACCENT
    selected.border_width_bottom = 2
    for i in UI_SCALES.size():
        var button := Button.new()
        button.text = str(i+1)
        button.accessibility_name = "UI scale %d of %d" % [i+1,UI_SCALES.size()]
        button.toggle_mode = true
        button.button_group = group
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.custom_minimum_size.y = 36
        button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
        button.add_theme_stylebox_override("normal",UI.surface(UI.BACKGROUND,8,4))
        button.add_theme_stylebox_override("pressed",selected)
        button.add_theme_stylebox_override("hover_pressed",selected)
        button.add_theme_color_override("font_pressed_color",UI.PAPER)
        button.pressed.connect(_choose_ui_scale.bind(UI_SCALES[i]))
        scale_buttons.append(button)
        row.add_child(button)
    _index_control("UI scale",scale_buttons[0],"interface size menus text HUD")

func _choose_ui_scale(value: float) -> void:
    if is_equal_approx(draft.ui_scale,value):
        return
    draft.ui_scale = value
    _preview_ui_scale()
    _edited()

func _preview_ui_scale() -> void:
    # Keep an older, in-between scale intact until the player picks a number.
    saved_scale.visible = true
    saved_scale.text = "Current %d%%" % roundi(draft.ui_scale*100.0)
    for i in scale_buttons.size():
        var selected := is_equal_approx(draft.ui_scale,UI_SCALES[i])
        scale_buttons[i].button_pressed = selected
        if selected:
            saved_scale.hide()
    get_window().content_scale_factor = draft.ui_scale

func _build_graphics() -> void:
    var page := _page("Graphics")
    var graphics := _section(page,"Quality")
    var quick := _row(graphics,"Graphics presets","Set resolution scale, anti-aliasing, mesh detail and shadows.")
    var presets := ["Fast","Balanced","High"]
    for i in presets.size():
        var button := UI.action(quick,presets[i],_use_quality.bind(i))
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.add_theme_font_size_override("font_size",16)
        _index_control(presets[i]+" graphics",button,"presets performance")
    _slider(graphics,"render_scale","3D resolution scale",0.05,"percent","Lower for speed or raise for detail. Menus stay sharp.")
    _choice(graphics,"msaa","Anti-aliasing (MSAA)",["Off","2×","4×","8×"],"Smooth edges at a higher GPU cost.")
    _choice(graphics,"mesh_detail","Mesh detail",["Low","Standard","High"],"Affects objects with multiple detail levels.")
    _add_resolution_readout(graphics)

    var shadows := _section(page,"Shadows & distance")
    _choice(shadows,"sun_shadows","Outdoor shadows",["Off","Near   ·   45 m","Standard   ·   100 m","Far   ·   180 m"],"Limit how far sunlight and moonlight cast shadows.")
    _toggle(shadows,"torch_shadows","Flashlight shadows","Disable for speed. Light may pass through obstacles.")
    _toggle(shadows,"god_rays","God rays","Sunbeams and softer moonbeams through fog. Turn off to reduce GPU work on lower-end PCs.")
    _slider(shadows,"grass_range","Grass draw distance",0.05,"percent","Saved for grass-enabled maps. Grass is off in Crossroads.")

    var stats := _section(page,"Performance")
    _toggle(stats,"telemetry","Performance overlay","Show frame rate, draw calls and memory use in the field.")
    _toggle(stats,"fps_only","Compact overlay","Show only FPS when the overlay is enabled.")

func _build_audio() -> void:
    var page := _page("Audio")
    var audio := _section(page,"Output")
    devices = AudioServer.get_output_device_list()
    if not "Default" in devices:
        devices.insert(0,"Default")
    var labels := Array(devices)
    labels[devices.find("Default")] = "System default"
    _choice(audio,"output_device","Output device",labels,"Uses the system default when a device disconnects.")
    _slider(audio,"volume","Master volume",0.01,"percent")
    _toggle(audio,"mute","Mute all sound")
    _toggle(audio,"mute_unfocused","Mute in background","Silence Ashfall while another window is active.")
    var play := _row(audio,"Sound check","Play a menu sound using the applied settings.")
    _index_control("Sound check",UI.action(play,"Play sample",_sample),"test audio output speaker")
    var mix := _section(page,"Sound levels")
    _slider(mix,"music_volume","Music",0.01,"percent","“Dead Air” on the intro and pause menus.")
    _slider(mix,"ambience_volume","World ambience",0.01,"percent","Wind, water and environmental sounds.")
    _slider(mix,"player_volume","Player sounds",0.01,"percent","Footsteps and gear. Enemies still hear you normally.")
    _slider(mix,"threat_volume","Threat sounds",0.01,"percent","Lowering this may make approaching threats harder to hear.")
    _slider(mix,"interaction_volume","Interactions",0.01,"percent","World actions and short feedback sounds.")
    _slider(mix,"interface_volume","Menu sounds",0.01,"percent","Button and inventory sounds.")
    var listening := _section(page,"Listening")
    _toggle(listening,"mono","Mono audio","Mix left and right together for single-ear listening.")
    _toggle(listening,"night_audio","Night mode","Soften loud peaks without raising quiet sounds.")
    _toggle(listening,"quiet_ambience","Quiet ambience","Reduce the ambience mix by an additional 6 dB.")

func _sample() -> void:
    if not is_instance_valid(sample):
        sample = AudioStreamPlayer.new()
        sample.bus = OPTIONS.MIX.route(OPTIONS.MIX.UI)
        sample.stream = preload("res://assets/ui/audio/select.wav")
        add_child(sample)
    if current.mute or current.volume<=0.0 or current.interface_volume<=0.0:
        message.text = "The applied master or menu volume is muted."
        return
    sample.play()

func _use_quality(index: int) -> void:
    fields.render_scale.value = [0.70,0.90,1.0][index]
    fields.msaa.select([0,1,2][index])
    fields.mesh_detail.select(index)
    fields.sun_shadows.select(index+1)
    fields.torch_shadows.button_pressed = index!=0
    fields.god_rays.button_pressed = index!=0
    _edited()
    message.text = "Graphics preset selected. Apply to save."

func _build_controls() -> void:
    var page := _page("Controls")
    var look := _section(page,"Mouse & view")
    _slider(look,"sensitivity","Mouse sensitivity",0.05,"times","Overall turning speed.")
    _slider(look,"vertical_scale","Vertical sensitivity",0.05,"times","Multiplier for looking up and down.")
    _toggle(look,"invert_x","Invert horizontal look")
    _toggle(look,"invert_y","Invert vertical look")
    _toggle(look,"screen_mouse","Resolution-independent look","Use physical mouse motion regardless of window size.")
    _slider(look,"fov","Field of view",1,"degrees","Vertical viewing angle before sprint and breathing effects.")
    var movement := _section(page,"Movement")
    _toggle(movement,"toggle_sprint","Toggle sprint","Tap to sprint. Stop, crouch or tap again to walk.")
    _toggle(movement,"hold_crouch","Hold to crouch","Stand on release when there is enough headroom.")
    _toggle(movement,"toggle_watch","Toggle watch","Tap once to raise your wrist and again to lower it.")
    _toggle(movement,"auto_walk","Enable auto-walk","Use the auto-walk key to move forward. Any movement key stops it.")
    var aim := _section(page,"Look speed")
    _toggle(aim,"key_look","Look with keys","Turn and look up or down using the assigned keys.")
    _slider(aim,"key_speed","Keyboard turning speed",5,"speed")
    _slider(aim,"pad_speed","Gamepad look speed",5,"speed")
    _slider(aim,"pad_vertical","Gamepad vertical sensitivity",0.05,"times")
    _choice(aim,"pad_curve","Stick response",["Linear","Progressive","Fine control"],"Fine control makes small stick movements slower.")
    var keys := _section(page,"Key bindings")
    keys.add_child(editor)
    fields["bindings"] = editor
    editor.edited.connect(_edited)
    editor.feedback.connect(func(value: String): message.text = value)
    for action in editor.controls:
        _index_control(OPTIONS.BINDINGS.LABELS[action],editor.controls[action],"remap rebind keyboard mouse "+action)
    var pad := _section(page,"Gamepad")
    _toggle(pad,"gamepad","Enable gamepad in the field","Use Menu to pause. B goes back in menus.")
    _toggle(pad,"swap_sticks","Swap sticks","Move with the right stick and look with the left.")
    _slider(pad,"move_deadzone","Movement dead zone",0.01,"percent","Raise to prevent unintended walking.")
    _slider(pad,"look_deadzone","Look dead zone",0.01,"percent","Raise to prevent camera drift.")
    _toggle(pad,"pad_invert_x","Invert horizontal look")
    _toggle(pad,"pad_invert_y","Invert vertical look")
    var buttons := _section(page,"Pad buttons")
    buttons.add_child(pad_editor)
    fields["pad_bindings"] = pad_editor
    pad_editor.edited.connect(_edited)
    pad_editor.feedback.connect(func(value: String): message.text = value)
    for action in pad_editor.controls:
        _index_control(OPTIONS.BINDINGS.LABELS[action],pad_editor.controls[action],"remap rebind gamepad controller "+action)

func _build_access() -> void:
    var page := _page("Accessibility")
    var visuals := _section(page,"Visuals")
    _toggle(visuals,"reduced_motion","Reduce interface motion","Skip menu fades and shorten hand and watch transitions.")
    _toggle(visuals,"reduced_flash","Reduce injury flash","Suppress injury and lightning flashes. A steady caption signals lightning when the field HUD is on.")
    _slider(visuals,"field_brightness","Field brightness",0.05,"percent","Brighten your view without affecting enemy detection.")
    _slider(visuals,"field_contrast","Contrast",0.05,"percent","Adjust the difference between light and dark areas.")
    _slider(visuals,"field_saturation","Color saturation",0.05,"percent","Set to zero for a grayscale view of the world.")

    var motion := _section(page,"Camera motion")
    var quick := _row(motion,"Camera presets","Set all six motion controls together.")
    _index_control("Steady view",UI.action(quick,"Steady view",_set_motion.bind(0.0)),"reduce motion sickness")
    _index_control("Full motion",UI.action(quick,"Full motion",_set_motion.bind(1.0)),"default camera motion")
    _slider(motion,"head_bob","Head bob",0.05,"percent")
    _slider(motion,"camera_roll","Sideways tilt",0.05,"percent")
    _slider(motion,"breathing","Breathing movement",0.05,"percent")
    _slider(motion,"landing_dip","Landing dip",0.05,"percent")
    _slider(motion,"sprint_fov","Sprint field of view change",0.05,"percent")
    _slider(motion,"light_sway","Flashlight sway",0.05,"percent")

    var hud := _section(page,"Field HUD")
    _toggle(hud,"hud_prompts","Interaction prompts","Show the available action and extraction progress.")
    _toggle(hud,"hud_objective","Objective and directions","Show the current task, bearing and distance.")
    _toggle(hud,"hud_indicators","Survival icons","Show health, food, water, stamina, pack load and battery in the lower right.")
    _toggle(hud,"hud_condition","Field condition","Show health, pack weight, supplies and injury flash.")
    _toggle(hud,"hud_notices","Action messages","Show feedback after local actions.")
    _toggle(hud,"hud_keys","Control reminders","Show your assigned keys along the bottom of the screen.")

    var captions := _section(page,"Captions")
    _toggle(captions,"hud_captions","Field captions","Show attacks, injuries, lightning and thunder that muffles footsteps, even when muted.")
    _choice(captions,"caption_size","Field text size",["Small","Standard","Large","Extra large"],"For captions, action messages and interaction prompts.")
    _toggle(captions,"caption_backdrop","Dark text background","Add a dark panel behind warning captions.")
    _toggle(captions,"extended_feedback","Longer action messages","Keep messages visible for 4.5 seconds instead of 2.5.")
    var sample_row := _row(captions,"Preview")
    var backdrop := PanelContainer.new()
    backdrop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    backdrop.add_theme_stylebox_override("panel",UI.surface(Color("#5e625d"),8,5))
    sample_row.add_child(backdrop)
    caption_sample = _label(backdrop,"HOSTILE CONTACT   /   EVADE",18)
    caption_sample.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    caption_sample.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

    var marker := _section(page,"Center marker")
    _toggle(marker,"weapon_spread","Weapon crosshair","Show shot spread from the hip and hit feedback. Amber means the weapon is still settling.")
    _choice(marker,"reticle","Shape",RETICLE.SHAPES,"A fixed point of reference in the center of the screen.")
    _choice(marker,"reticle_color","Marker color",RETICLE.COLORS)
    _slider(marker,"reticle_size","Marker size",0.05,"percent")
    _slider(marker,"reticle_opacity","Marker opacity",0.05,"percent")
    var target := _row(marker,"Preview","The field stays clear when the shape is Off.")
    var sample_card := PanelContainer.new()
    sample_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    sample_card.add_theme_stylebox_override("panel",UI.surface(Color("#383932")))
    target.add_child(sample_card)
    reticle_sample = RETICLE.new()
    sample_card.add_child(reticle_sample)

func _set_motion(value: float) -> void:
    for key in ["head_bob","camera_roll","breathing","landing_dip","sprint_fov","light_sway"]:
        fields[key].value = value
    message.text = "Camera preset selected. Apply to save."

func _preview_access() -> void:
    reticle_sample.configure(fields.reticle.selected,fields.reticle_color.selected,
        fields.reticle_size.value,fields.reticle_opacity.value)
    caption_sample.add_theme_font_size_override("font_size",[15,18,22,26][fields.caption_size.selected])
    caption_sample.add_theme_color_override("font_color",Color(0.94,0.73,0.56))
    caption_sample.add_theme_color_override("font_outline_color",Color.BLACK)
    caption_sample.add_theme_constant_override("outline_size",2)
    var card := UI.surface(Color(0,0,0,0.9) if fields.caption_backdrop.button_pressed else Color.TRANSPARENT,8,4)
    caption_sample.add_theme_stylebox_override("normal",card)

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
    var half := (size*0.5-Vector2(18,12)).min(Vector2(410,270)).floor()
    settings_detail.offset_left = -half.x
    settings_detail.offset_right = half.x
    settings_detail.offset_top = -half.y
    settings_detail.offset_bottom = half.y
    logo.custom_minimum_size = Vector2(166,40) if compact else Vector2(192,46)
    var pad := 11 if compact else 18
    tabs.add_theme_font_size_override("font_size",17 if compact else 19)
    tabs.add_theme_stylebox_override("tab_selected",_underline(UI.ACCENT,2,pad))
    tabs.add_theme_stylebox_override("tab_unselected",_underline(UI.LINE,1,pad))
    tabs.add_theme_stylebox_override("tab_hovered",_underline(UI.MUTED,1,pad))
    for row in option_rows:
        var count := row.get_parent().get_child_count()
        row.custom_minimum_size.y = (43 if compact else 48) if count>9 else (52 if compact else 56)
    for button in actions.get_children():
        button.add_theme_font_size_override("font_size",16 if compact else 18)
    for button in section_buttons:
        button.add_theme_font_size_override("font_size",15 if compact else 17)

func _build_settings_index() -> void:
    settings_index = CenterContainer.new()
    add_child(settings_index)
    settings_index.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation",4)
    settings_index.add_child(column)
    var heading := _label(column,"Settings",34)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var gap := Control.new()
    gap.custom_minimum_size.y = 18
    column.add_child(gap)
    var names := ["Display","Graphics","Audio","Controls","Accessibility"]
    for i in names.size():
        var button := _index_button(column,names[i],_open_category.bind(i))
        category_buttons.append(button)
    _index_button(column,"Back",_try_dismiss)

func _index_button(parent: Control,label: String,callback: Callable) -> Button:
    var button := UI.action(parent,label,callback)
    button.custom_minimum_size = Vector2(250,34)
    button.add_theme_font_size_override("font_size",20)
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
    _show_section(index,selected_sections[index])

func _show_settings_index() -> void:
    settings_detail.hide()
    settings_index.show()
    category_buttons[selected_category].grab_focus()

func _page(title: String) -> VBoxContainer:
    var page := VBoxContainer.new()
    page.name = title
    page.add_theme_constant_override("separation",4)
    tabs.add_child(page)
    tabs.set_tab_title(page.get_index(),"[ "+title+" ]")
    sections.append([])
    selected_sections.append(0)
    var navigation := HBoxContainer.new()
    navigation.alignment = BoxContainer.ALIGNMENT_CENTER
    navigation.name = "Sections"
    navigation.add_theme_constant_override("separation",8)
    page.add_child(navigation)
    return page

func _section(page: VBoxContainer,title: String) -> VBoxContainer:
    var index := page.get_index()
    var number := sections[index].size()
    var line := page.get_node("Sections") as HBoxContainer
    var button := Button.new()
    button.text = title
    button.toggle_mode = true
    button.button_group = ButtonGroup.new() if number==0 else sections[index][0].button.button_group
    button.button_pressed = number==0
    button.custom_minimum_size.y = 32
    button.add_theme_color_override("font_color",UI.MUTED)
    button.add_theme_color_override("font_pressed_color",UI.PAPER)
    button.add_theme_stylebox_override("pressed",UI.surface(Color("#28251e"),8,4))
    button.add_theme_stylebox_override("hover_pressed",UI.surface(Color("#343026"),8,4))
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    button.pressed.connect(_show_section.bind(index,number))
    section_buttons.append(button)
    line.add_child(button)
    var scroll := ScrollContainer.new()
    scroll.follow_focus = true
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    page.add_child(scroll)
    scroll.visible = number==0
    sections[index].append({"button":button,"scroll":scroll})
    current_path = str(page.name)+"   /   "+title
    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.alignment = BoxContainer.ALIGNMENT_CENTER
    content.add_theme_constant_override("separation",0)
    scroll.add_child(content)
    return content

func _show_section(page: int,number: int) -> void:
    selected_sections[page] = number
    for i in sections[page].size():
        var part: Dictionary = sections[page][i]
        part.scroll.visible = i==number
        if i==number:
            part.button.button_pressed = true
            part.scroll.scroll_vertical = 0

func _index_control(title: String,control: Control,terms: String) -> void:
    var page := sections.size()-1
    finder.index_control(page,sections[page].size()-1,current_path,title,control,terms)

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
    field.fit_to_longest_item = false
    field.clip_text = true
    field.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    field.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    parent.add_child(field)
    return field

func _choice(parent: VBoxContainer,key: String,title: String,items: Array,hint: String="") -> void:
    var field := _dropdown(_row(parent,title,hint))
    field.accessibility_name = title
    for item in items:
        field.add_item(str(item))
    field.item_selected.connect(_edited)
    _index_control(title,field,key+" "+hint+" "+" ".join(items))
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
    field.toggled.connect(_edited)
    _index_control(title,field,key+" "+hint)
    fields[key] = field

func _spin(parent: Control,key: String,low: int,high: int) -> void:
    var field := SpinBox.new()
    field.min_value = low
    field.max_value = high
    field.step = 1
    field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    field.custom_minimum_size.y = 36
    field.get_line_edit().accessibility_name = "Scene "+key
    parent.add_child(field)
    fields[key] = field
    field.value_changed.connect(_custom_changed)
    field.value_changed.connect(_edited)

func _slider(parent: VBoxContainer,key: String,title: String,step: float,unit: String,hint: String="") -> void:
    var row := _row(parent,title,hint)
    var field := HSlider.new()
    var limits: Vector2 = OPTIONS.BOUNDS[key]
    field.min_value = limits.x
    field.max_value = limits.y
    field.step = step
    field.accessibility_name = title
    field.custom_minimum_size = Vector2(120,36)
    field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    field.add_theme_stylebox_override("slider",UI.surface(UI.LINE,0,2))
    field.add_theme_stylebox_override("grabber_area",UI.surface(UI.ACCENT,0,2))
    field.add_theme_stylebox_override("grabber_area_highlight",UI.surface(UI.PAPER,0,2))
    field.add_theme_stylebox_override("focus",settings_detail.theme.get_stylebox("focus","Button"))
    row.add_child(field)
    var format := str({"percent":"%d%%","degrees":"%.0f°","times":"%.2f×","speed":"%.0f°/s"}[unit])
    var readout := _label(row,"",18)
    readout.custom_minimum_size.x = 58
    readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    var update_value := func(value: float): readout.text = format % (roundi(value*100.0) if unit=="percent" else value)
    field.value_changed.connect(update_value)
    update_value.call(field.value)
    field.value_changed.connect(_edited)
    _index_control(title,field,key+" "+hint)
    fields[key] = field

func _preset_selected(index: int) -> void:
    preset.select(index)
    syncing = true
    if index<=PRESETS.size():
        var size_px := Vector2i(current.width,current.height) if index==0 else Vector2i(PRESETS[index-1])
        _write_dimension(fields.width,size_px.x)
        _write_dimension(fields.height,size_px.y)
    _show_custom_size()
    syncing = false
    _edited()

func _show_custom_size() -> void:
    custom_row.visible = preset.selected==preset.item_count-1
    custom_rule.visible = custom_row.visible

func _custom_changed(_value: float) -> void:
    if not syncing:
        preset.select(preset.item_count-1)
        _show_custom_size()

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
        if key=="match_window":
            var index := PRESETS.find(Vector2i(draft.width,draft.height))
            preset.select(0 if draft.match_window else (index+1 if index>=0 else preset.item_count-1))
            _show_custom_size()
        elif key=="ui_scale":
            _preview_ui_scale()
        elif field is KEY_EDITOR:
            field.set_keys(value)
        elif field is OptionButton:
            if key=="output_device":
                field.select(devices.find(value) if value in devices else devices.find("Default"))
            else:
                field.select(OPTIONS.FPS_LIMITS.find(value) if key=="fps_limit" else int(value))
        elif field is CheckButton:
            (field as CheckButton).button_pressed = bool(value)
        elif field is SpinBox:
            _write_dimension(field as SpinBox,int(value))
        elif field is Range:
            (field as Range).value = float(value)
    syncing = false
    _refresh_resolution()
    _preview_access()

func _read_controls() -> void:
    var values := {"window_mode":draft.window_mode,"monitor":draft.monitor}
    for key in fields:
        var field: Control = fields[key]
        if key=="match_window":
            values[key] = preset.selected==0
        elif key=="ui_scale":
            values[key] = draft.ui_scale
        elif field is KEY_EDITOR:
            values[key] = field.keys.duplicate()
        elif field is OptionButton:
            var selected := (field as OptionButton).selected
            if key=="output_device":
                values[key] = devices[selected]
            else:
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
    _edited()
    message.text = "Defaults selected. Apply to save."

func _apply() -> void:
    if deadline!=0:
        return
    if finder.visible:
        _end_find()
    _read_controls()
    if draft.display_differs(current.snapshot()) and DisplayServer.get_name()!="headless":
        previous_screen = DisplayServer.window_get_current_screen()
        previous_scale = OPTIONS.active_render_scale(get_window())
        draft.apply_display()
        draft.apply_scene_resolution(get_window())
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
    confirm_text.text = _resolution_details(draft)+"\nReverting in %d s" % maxi(0,ceili(remaining_ms/1000.0))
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
    _restore_display()
    _end_preview()
    var values := draft.snapshot()
    var applied := current.snapshot()
    for key in ["window_mode","monitor","width","height","match_window","ui_scale"]:
        values[key] = applied[key]
    draft.assign_values(values)
    _write_controls()
    dirty = values!=applied
    undo_button.disabled = not dirty
    message.text = "Display reverted. Other edits are still pending." if dirty else "Display change reverted."

func _restore_display() -> void:
    if not Engine.is_embedded_in_editor() and previous_screen>=0 and previous_screen<DisplayServer.get_screen_count() and previous_screen!=DisplayServer.window_get_current_screen():
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
        DisplayServer.window_set_current_screen(previous_screen)
    current.apply_display()
    current.apply_scene_resolution(get_window(),previous_scale)

func discard_preview() -> void:
    get_window().content_scale_factor = current.ui_scale
    if deadline!=0:
        _restore_display()
        _end_preview()

func _commit() -> void:
    var saved: bool = bool(apply_callback.call(draft.snapshot()))
    _refresh_resolution()
    dirty = false
    undo_button.disabled = true
    message.text = "Settings applied and saved." if saved else "Settings applied for this session only. Saving failed."
    if current.memory_only and saved:
        message.text = "Settings applied for this isolated session."

func dismiss() -> void:
    discard_preview()
    close_callback.call()

func cancel_or_back() -> void:
    if deadline!=0:
        _revert()
    elif discard_box.visible:
        _continue_edit()
    elif not editor.capture.is_empty():
        editor.cancel()
    elif not pad_editor.capture.is_empty():
        pad_editor.cancel()
    elif finder.visible:
        _end_find()
    elif settings_detail.visible:
        _show_settings_index()
    else:
        _try_dismiss()

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and OPTIONS.BINDINGS.code_for(event)==KEY_ESCAPE:
        get_viewport().set_input_as_handled()
        cancel_or_back()
