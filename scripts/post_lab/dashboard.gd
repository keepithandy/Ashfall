extends Control
const LOOKS = preload("res://scripts/post_lab/looks.gd")
const METER = preload("res://scripts/post_lab/instruments.gd")
const INK := Color("121a1dfb")
const PANEL := Color("1a2428")
const BUTTON := Color("253135")
const BORDER := Color("384649")
const TEXT := Color("e2e8e6")
const MUTED := Color("a1b1b3")
const GOLD := Color("e6bd82")
const TEAL := Color("96ccba")
const WIDTH := 398.
const GAP := 12.
var lab
var dock: PanelContainer
var outer: VBoxContainer
var panel_row: VBoxContainer
var top: HBoxContainer
var footer: PanelContainer
var hint: Label
var hint_until := 0
var presets: OptionButton
var view: OptionButton
var shots: OptionButton
var timebar: HSlider
var time_value: Label
var lamp: Button
var bypass_button: Button
var split_button: Button
var pin_button: Button
var undo_button: Button
var redo_button: Button
var slot_pick: OptionButton
var freeze: Button
var full_map: Button
var fly_speed: HSlider
var speed_label: Label
var guides: METER
var wipe: METER
var graph: METER
var scope: METER
var metrics_text: Label
var info: Label
var pos: Label
var stats: Label
var benchmark_text: Label
var clip: Label
var search: LineEdit
var scroll: ScrollContainer
var entries: VBoxContainer
var tools: VBoxContainer
var tabs: Array[Button] = []
var groups: Array = []
var rows := {}
var defaults := LOOKS.defaults()
var on_left := false
const GAME_TAB := 6
const RATES := [0.,1.,4.,12.,30.]
var selected := GAME_TAB
var play: VBoxContainer
var look_row: HBoxContainer
var look_actions: PanelContainer
var play_actions: PanelContainer
var scenario_count: OptionButton
var scenario_mode: OptionButton
var scenario_status: Label
var game_time: Label
var apply_time: Button
var clock_rate: OptionButton
var patrol_status: Label
var spawn_range: OptionButton
var hold_ai: Button
var remove_last: Button
var clear_units: Button
var player_stats: Label
var player_pos: Label
var readout: Button
var syncing := false
var full_size := Vector2.ZERO
var saved_scroll := [0,0,0,0,0,0,0]
var g_normal: Texture2D
var g_hover: Texture2D
var badge: Label
var no_results: Label
var clock_controls: HBoxContainer

func _panel_style(bg: Color, border := Color.TRANSPARENT, margin := 0, radius := 4) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.border_color = border
    s.set_border_width_all(1 if border.a>0. else 0)
    s.set_corner_radius_all(radius)
    s.set_content_margin_all(margin)
    return s

func _add(parent: Node, node: Control, fill := false) -> Control:
    if fill: node.size_flags_horizontal = SIZE_EXPAND_FILL
    parent.add_child(node)
    return node

func _box(parent: Node, vertical: bool, spacing := 6, fill := false) -> BoxContainer:
    var child: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
    child.add_theme_constant_override("separation",spacing)
    return _add(parent,child,fill)

func _text(parent: Node, copy: String, pt := 15, tint := TEXT, fill := false) -> Label:
    var l := Label.new()
    l.text = copy
    l.add_theme_color_override("font_color",tint)
    l.add_theme_font_size_override("font_size",pt)
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    return _add(parent,l,fill)

func _pad(parent: Node, x: int, y: int, bg := Color.TRANSPARENT) -> PanelContainer:
    var box := PanelContainer.new()
    var skin := _panel_style(bg,BORDER if bg==INK else Color.TRANSPARENT)
    skin.content_margin_left = x
    skin.content_margin_right = x
    skin.content_margin_top = y
    skin.content_margin_bottom = y
    box.add_theme_stylebox_override("panel",skin)
    return _add(parent,box)

func _style(b: Button, highlight := false) -> void:
    b.focus_mode = FOCUS_NONE
    b.custom_minimum_size.y = 30.
    b.add_theme_font_size_override("font_size",15)
    var accent := Color("413932") if highlight else BUTTON
    b.add_theme_stylebox_override("normal",_panel_style(accent,Color("685844") if highlight else Color.TRANSPARENT,5))
    b.add_theme_stylebox_override("hover",_panel_style(Color("354346"),Color("4b5f62"),5))
    b.add_theme_stylebox_override("pressed",_panel_style(Color("594734"),Color("967d5c"),5))
    b.add_theme_stylebox_override("disabled",_panel_style(Color("202a2d"),Color.TRANSPARENT,5))
    b.add_theme_color_override("font_color",GOLD if highlight else TEXT)
    b.add_theme_color_override("font_hover_color",Color.WHITE)
    b.add_theme_color_override("font_pressed_color",GOLD)
    b.add_theme_color_override("font_disabled_color",Color("728184"))

func _btn(parent: Node, caption: String, action: Callable, tip := "", fill := false, highlight := false) -> Button:
    var b := Button.new()
    b.text = caption
    b.tooltip_text = tip
    _style(b,highlight)
    b.pressed.connect(action)
    return _add(parent,b,fill)

func _select(parent: Node, list: Array, action: Callable, fill := true) -> OptionButton:
    var menu := OptionButton.new()
    _style(menu)
    menu.fit_to_longest_item = false
    menu.allow_reselect = true
    menu.clip_text = true
    menu.add_theme_constant_override("arrow_margin",8)
    menu.add_theme_stylebox_override("normal",_panel_style(Color("202c30"),BORDER,6))
    menu.get_popup().add_theme_font_size_override("font_size",16)
    menu.get_popup().add_theme_constant_override("v_separation",7)
    for item in list: menu.add_item(item)
    menu.item_selected.connect(action)
    return _add(parent,menu,fill)

func _knob(color: Color, width: int) -> Texture2D:
    var texture := GradientTexture2D.new()
    texture.gradient = Gradient.new()
    texture.gradient.colors = PackedColorArray([color,color])
    texture.width = width
    texture.height = 13
    return texture

func _slider(parent: Node, spec: Array, action: Callable) -> HSlider:
    var s := HSlider.new()
    s.min_value = spec[3]
    s.max_value = spec[4]
    s.step = spec[5]
    s.value = spec[2]
    s.focus_mode = FOCUS_NONE
    s.scrollable = false
    s.custom_minimum_size = Vector2(64,26)
    s.size_flags_vertical = SIZE_SHRINK_CENTER
    s.add_theme_icon_override("grabber",g_normal)
    s.add_theme_icon_override("grabber_highlight",g_hover)
    for key in ["slider","grabber_area","grabber_area_highlight"]:
        var skin := _panel_style(Color("354447") if key=="slider" else (GOLD if key.ends_with("highlight") else Color("a38c6a")),Color.TRANSPARENT,2,2)
        s.add_theme_stylebox_override(key,skin)
    s.value_changed.connect(action)
    return _add(parent,s,true)

func _section(parent: Node, heading: String) -> void:
    var bar := _box(parent,false,10)
    bar.custom_minimum_size.y = 28
    _text(bar,heading.to_upper(),13,GOLD)
    var line := ColorRect.new()
    line.color = BORDER
    line.custom_minimum_size.y = 1
    line.size_flags_vertical = SIZE_SHRINK_CENTER
    _add(bar,line,true)

func build(owner_lab: CanvasLayer) -> void:
    lab = owner_lab
    name = "Dashboard"
    mouse_filter = MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    g_normal = _knob(GOLD,5)
    g_hover = _knob(Color("ffdcac"),8)
    wipe = METER.new("wipe")
    add_child(wipe)
    wipe.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    wipe.hide()
    guides = METER.new("guides")
    add_child(guides)
    guides.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    guides.hide()
    dock = _pad(self,0,0,INK)
    dock.name = "Inspector"
    panel_row = _box(dock,true,0)
    _header()
    _navigation()
    scroll = ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.size_flags_vertical = SIZE_EXPAND_FILL
    scroll.follow_focus = true
    _add(panel_row,scroll)
    var content := _pad(scroll,14,5)
    content.size_flags_horizontal = SIZE_EXPAND_FILL
    entries = _box(content,true,3)
    for group in LOOKS.GROUPS: _make_group(group)
    no_results = _text(entries,"No matching controls. Try fog, grain or focus.",16,MUTED)
    tools = _box(entries,true,6)
    _tools()
    play = _box(entries,true,6)
    _game_tools()
    _actions()
    _outside()
    resized.connect(_arrange)
    _arrange()
    _filter()
    _arrange.call_deferred()

func _header() -> void:
    var column := _box(_pad(panel_row,14,11),true,9)
    var line := _box(column,false,9)
    var logo := METER.new("aperture")
    logo.custom_minimum_size = Vector2(34,35)
    _add(line,logo)
    var title := _box(line,true,-3,true)
    _text(title,"A S H F A L L     /     D E V",11,GOLD)
    _text(title,"Debug Dashboard",17,TEXT)
    badge = _text(line,"PAUSED",13,TEAL)
    _btn(line,"Flip",_flip,"Dock the inspector on the other side.")
    _btn(line," F4   Play ",lab.close_lab,"Resume play. Keep the selected look. Escape also closes.",false,true)
    var data := _box(column,false,9)
    graph = METER.new("graph")
    graph.custom_minimum_size = Vector2(72,21)
    _add(data,graph)
    metrics_text = _text(data,"Measuring frame times",14,MUTED,true)
    metrics_text.clip_text = true
    metrics_text.tooltip_text = "Frame times over the last 150 frames. The reference line is 16.7 ms. Includes VSync and the paused dashboard."
    var row := _box(column,false,6)
    look_row = row
    presets = _select(row,LOOKS.PRESETS.keys(),_preset)
    presets.name = "Looks"
    presets.add_theme_font_size_override("font_size",17)
    presets.add_theme_color_override("font_color",GOLD)
    presets.tooltip_text = "Replace the current look. Undo restores your edits."
    bypass_button = _btn(row," Bypass ",_bypass,"B   Compare with the player's original settings.")
    bypass_button.toggle_mode = true
    split_button = _btn(row," Split ",_split,"Drag between a frozen A and the live view. Defaults to Original.")
    split_button.toggle_mode = true

func _navigation() -> void:
    var strip := _box(_pad(panel_row,10,4,PANEL),false,3)
    var pages := LOOKS.TABS+["Game"]
    for i in pages.size():
        var b := _btn(strip,pages[i],_tab.bind(i),"",true)
        b.add_theme_stylebox_override("normal",_panel_style(Color.TRANSPARENT,Color.TRANSPARENT,1))
        b.add_theme_stylebox_override("pressed",_panel_style(Color("3e3930"),Color.TRANSPARENT,1))
        b.add_theme_font_size_override("font_size",15)
        b.add_theme_color_override("font_color",MUTED)
        b.toggle_mode=true
        tabs.append(b)
    strip.move_child(tabs[GAME_TAB],0)

func _actions() -> void:
    play_actions = _pad(panel_row,12,10,PANEL)
    var commands := _box(play_actions,false,6)
    _btn(commands,"Console    `",lab.toggle_console,"Open the command line. Type help to see available commands.",true,true)
    _btn(commands,"Reset tests",func(): note(lab.game.reset()),"Restore the clock, clear practice patrols and hide the live HUD.",true)
    look_actions = _pad(panel_row,12,10,PANEL)
    var column := _box(look_actions,true,7)
    var row := _box(column,false,5)
    search = LineEdit.new()
    search.placeholder_text = "Find effect    Ctrl+F"
    search.clear_button_enabled = true
    search.add_theme_font_size_override("font_size",14)
    search.add_theme_stylebox_override("normal",_panel_style(INK,BORDER,5))
    search.add_theme_stylebox_override("focus",_panel_style(INK,GOLD,5))
    search.text_changed.connect(_search)
    search.text_submitted.connect(func(_s): search.release_focus())
    _add(row,search,true)
    undo_button = _btn(row,"Undo",lab.travel.bind(false),"Ctrl+Z   Undo last edit.")
    redo_button = _btn(row,"Redo",lab.travel.bind(true),"Ctrl+Y   Redo.")
    _btn(row,"Reset",lab.reset,"Shift+F4   Reset all visual and gameplay overrides.")
    var files := _box(column,false,6)
    pin_button = _btn(files,"Pin A",_pin,"Freeze this image and its settings for a split comparison.",true)
    _btn(files,"Slots",_tab.bind(5),"Save or load looks and use the clipboard.",true)
    _btn(files,"Save PNG",lab.capture.bind("save"),"P   Save the clean image and JSON settings.",true,true)

func _outside() -> void:
    outer = _box(self,true,5)
    outer.mouse_filter = MOUSE_FILTER_IGNORE
    var bar := _pad(outer,7,6,INK)
    top = _box(bar,false,6)
    shots = _select(top,lab.world.VERBOVE_CAMERAS if lab.world.has_method("verbove_shot") else LOOKS.SHOTS,lab.shot,true)
    shots.custom_minimum_size.x = 159
    shots.tooltip_text = "Jump to a test camera. The player stays in place."
    view = _select(top,LOOKS.VIEWS,lab.set_view,false)
    view.custom_minimum_size.x = 144
    view.tooltip_text = "Inspect the renderer. The SSAO view always shows the depth shader."
    lamp = _btn(top,"Light",lab.toggle_lamp,"L   Toggle the preview flashlight.")
    lamp.toggle_mode = true
    _btn(top,"Hide  H",lab.toggle_clean,"H   Toggle a clean full-screen preview.")
    var time_panel := _pad(outer,8,4,INK)
    clock_controls = _box(time_panel,false,8)
    time_value = _text(clock_controls,"08:30",16,GOLD)
    time_value.custom_minimum_size.x = 41
    timebar = _slider(clock_controls,["hour","Clock",8.5,0.,23.983333,.0166666667],_hour)
    timebar.custom_minimum_size.x = 134
    timebar.tooltip_text = "Preview only. Use Game → Set to apply this time during play."
    _btn(clock_controls,"Dawn",lab.set_hour.bind(6.1))
    _btn(clock_controls,"Noon",lab.set_hour.bind(12.))
    _btn(clock_controls,"Dusk",lab.set_hour.bind(17.85))
    _btn(clock_controls,"Night",lab.set_hour.bind(0.))
    _btn(clock_controls,"Now",lab.set_hour.bind(-1.),"Follow the expedition clock.")
    footer = _pad(self,12,7,INK)
    hint = _text(footer,"",15,TEXT)
    hint.clip_text = true
    hint.custom_minimum_size.y = 20
    _hint()

func _arrange() -> void:
    if not is_instance_valid(footer): return
    var factor := minf(1.,size.y/644.)
    factor = minf(factor,size.x/940.)
    factor = maxf(.55,factor)
    full_size = size/factor
    for node in [dock,outer,footer]: node.scale=Vector2.ONE*factor
    dock.position = Vector2(GAP if on_left else full_size.x-GAP-WIDTH,GAP)*factor
    dock.size = Vector2(WIDTH,full_size.y-2.*GAP)
    var x := WIDTH+2.*GAP if on_left else GAP
    outer.position = Vector2(x,GAP)*factor
    outer.size = outer.get_combined_minimum_size()
    footer.position = Vector2(x,full_size.y-49.)*factor
    footer.size = Vector2(minf(504.,full_size.x-WIDTH-3.*GAP),36.)
    if wipe.visible: wipe.split = .65 if on_left else .35
    wipe.queue_redraw()

func _flip() -> void:
    on_left = not on_left
    _arrange()

func on_world(point: Vector2) -> bool:
    for node in [dock,outer,footer]:
        if node.get_global_rect().has_point(point): return false
    return true

func _preset(index: int) -> void:
    var key: String = LOOKS.PRESETS.keys()[index]
    lab.replace(LOOKS.preset(key),key)

func _hour(value: float) -> void:
    if not syncing: lab.set_hour(value)

func _bypass() -> void:
    lab.set_bypass(not lab.bypass)

func _split() -> void:
    if lab.pinned==null: lab.capture("original")
    else: set_wipe(not wipe.visible)

func _pin() -> void:
    lab.capture("pin")

func set_wipe(enabled: bool) -> void:
    wipe.photo = lab.pinned
    wipe.tag = "A   /   "+lab.pin_label
    wipe.visible = enabled and wipe.photo!=null
    wipe.dragging = false
    split_button.set_pressed_no_signal(wipe.visible)
    wipe.queue_redraw()

func _tab(index: int) -> void:
    if search.text.is_empty(): saved_scroll[selected] = scroll.scroll_vertical
    search.clear()
    search.release_focus()
    selected = index
    _filter()
    scroll.set_deferred("scroll_vertical",saved_scroll[index])
    sync()

func find_effect() -> void:
    if lab.clean: lab.toggle_clean()
    if selected==GAME_TAB: _tab(0)
    search.grab_focus()
    search.select_all()

func _search(_term: String) -> void:
    _filter()
    scroll.scroll_vertical = 0

func _filter() -> void:
    var term := search.text.to_lower().strip_edges()
    for i in tabs.size(): tabs[i].set_pressed_no_signal(i==selected and term.is_empty())
    var any := false
    for group in groups:
        var show_group := false
        for key in group.keys_in_group:
            var item: Dictionary = rows[key]
            if str(key).begins_with("vb_") and not lab.world.has_method("apply_verbove_style"):
                item.row.hide()
                continue
            var match_row: bool = selected==group.page if term.is_empty() else term in item.index
            item.row.visible = match_row
            show_group = show_group or match_row
        group.box.visible = show_group
        any = any or show_group
    tools.visible = term.is_empty() and selected==5
    play.visible = term.is_empty() and selected==GAME_TAB
    play_actions.visible = play.visible
    look_actions.visible = not play.visible
    look_row.visible = not play.visible
    no_results.visible = not any and not tools.visible and not play.visible

func _make_group(group: Array) -> void:
    var box := _box(entries,true,2)
    _section(box,group[1])
    var keys := []
    for spec in group[2]:
        var key: String = spec[0]
        keys.append(key)
        var row := _box(box,false,8)
        row.name = key
        var title := _text(row,spec[1],15,TEXT)
        title.custom_minimum_size.x=141
        title.mouse_filter = MOUSE_FILTER_STOP
        title.tooltip_text = spec[-1]+"  Right-click to reset."
        title.gui_input.connect(_reset_event.bind(key))
        var index := (str(spec[0])+" "+str(spec[1])+" "+str(group[1])+" "+str(spec[-1])).to_lower()
        var item := {"row":row,"title":title,"spec":spec,"index":index}
        if spec[3] is Array:
            var choice := _select(row,spec[3],_changed.bind(key))
            choice.tooltip_text=title.tooltip_text
            choice.custom_minimum_size.y=27
            item.choice=choice
        else:
            var s := _slider(row,spec,_changed.bind(key))
            s.tooltip_text = title.tooltip_text
            s.drag_started.connect(lab.begin_edit)
            s.drag_ended.connect(_released)
            s.gui_input.connect(_reset_event.bind(key))
            item.slider = s
            var value := LineEdit.new()
            value.alignment = HORIZONTAL_ALIGNMENT_CENTER
            value.custom_minimum_size = Vector2(54,26)
            value.size_flags_vertical = SIZE_SHRINK_CENTER
            value.add_theme_constant_override("minimum_character_width",1)
            value.add_theme_stylebox_override("normal",_panel_style(PANEL,Color.TRANSPARENT,2,3))
            value.add_theme_stylebox_override("focus",_panel_style(PANEL,GOLD,2,3))
            value.add_theme_font_size_override("font_size",14)
            value.select_all_on_focus = true
            value.tooltip_text="Type a value between %s and %s."%[spec[3],spec[4]]
            value.text_submitted.connect(_submit.bind(key))
            value.focus_exited.connect(_commit.bind(key))
            _add(row,value)
            item.number=value
        rows[key]=item
    if "vb_local_fog" in keys and lab.world.has_method("apply_verbove_style"):
        var buttons := _box(box,false,6)
        _btn(buttons,"Place fog 12 m ahead",_place_fog,"Return to the player view and place one bank on the ground ahead.",true,true)
        _btn(buttons,"Clear",lab.edit.bind("vb_local_fog",0.),"Remove the local fog bank.")
    if "lut" in keys:
        var lut_row := _box(box,false,6)
        _btn(lut_row,"Export LUT",_save_cube,"Write the selected stock or an identity cube. Excludes the other grade controls.",true)
        _btn(lut_row,"Reload custom",_reload_cube,"Read custom.cube again and select it.",true)
        _btn(lut_row,"Folder",lab.open_folder,"Open the custom LUT directory.",true)
    groups.append({"page":group[0],"keys_in_group":keys,"box":box})

func _place_fog() -> void:
    lab.rig.place_fog()
    if lab.look.vb_local_fog == 0.:
        lab.edit("vb_local_fog",.65)
    lab.bypass = false
    lab.debug_view = 0
    lab.shot(0)
    note("Fog placed 12 m ahead. Press F4 to walk through it.")

func _save_cube() -> void:
    note(lab.rig.tables.export_stock(lab.look.lut))

func _reload_cube() -> void:
    if lab.rig.tables.reload_custom():
        lab.edit("lut",4)
    elif lab.look.lut==4:
        lab.edit("lut",0)
    lab.refresh()
    note(lab.rig.tables.message)

func _reset_event(event: InputEvent, key: String) -> void:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
        lab.edit(key,defaults[key])
        get_viewport().set_input_as_handled()

func _changed(value: Variant, key: String) -> void:
    if not syncing: lab.edit(key,value)

func _released(_changed_value: bool) -> void:
    lab.end_edit()

func _submit(_s: String,key: String) -> void:
    rows[key].number.release_focus()

func _commit(key: String) -> void:
    if syncing: return
    var item: Dictionary=rows[key]
    var value: String=item.number.text.strip_edges()
    if value.is_valid_float() and is_finite(float(value)):
        item.slider.value = float(value)
    sync()

func _game_tools() -> void:
    var game = lab.game
    _section(play,"Game clock")
    var clock := _box(play,false,6)
    game_time = _text(clock,"",15,TEAL,true)
    apply_time = _btn(clock,"Set time",func(): note(game.set_clock(lab.rig.effective_hour())),
        "Choose a time on the preview bar, then apply it to the game and wristwatch.",true,true)
    _btn(clock,"Restore",func(): note(game.restore_clock()),"Return to the original game time and speed.")
    var rate := _box(play,false,6)
    _text(rate,"Clock speed",15,MUTED,true)
    clock_rate = _select(rate,["Frozen","Normal","4×","12×","30×"],func(i): note(game.set_speed(RATES[i])))
    clock_rate.custom_minimum_size.x = 153
    _section(play,"Scenario Lab")
    var presets_row := _box(play,false,6)
    scenario_count = _select(presets_row,["0 · Baseline","5 patrols","10 patrols","20 patrols","40 patrols"],func(_i): pass)
    scenario_mode = _select(presets_row,["Active","Held"],func(_i): pass)
    var scenario_actions := _box(play,false,6)
    _btn(scenario_actions,"Stage",_prepare_scenario,"Use your current location, heading and practice spawn range.",true)
    _btn(scenario_actions,"Clear scenario",_clear_scenario,"Remove patrols placed by Scenario Lab.",true)
    scenario_status = _text(play,"",14,MUTED)
    scenario_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _section(play,"Practice patrols")
    patrol_status = _text(play,"",14,TEAL)
    var spawn := _box(play,false,6)
    spawn_range = _select(spawn,["8 m","12 m","20 m"],func(_i): pass)
    spawn_range.custom_minimum_size.x = 78.
    spawn_range.select(1)
    for count in [1,5,10]:
        _btn(spawn,"Spawn 1" if count==1 else "+%d"%count,_spawn.bind(count),
            "Add patrols ahead of the player on clear ground. Repeat to add more.",true,count==1)
    var manage := _box(play,false,6)
    hold_ai = _btn(manage,"Freeze AI",func(): note(game.freeze_patrols()),"Hold the test actors while you walk around.",true)
    hold_ai.toggle_mode = true
    remove_last = _btn(manage,"Remove last",_remove_last,"Remove the most recently spawned patrol.",true)
    clear_units = _btn(manage,"Clear all",_clear_units,"Clear test actors only. The assignment patrol stays.",true)
    _text(play,"Hits count for practice. You keep your health.",14,MUTED)
    _section(play,"Player")
    player_stats = _text(play,"",14,TEAL)
    player_pos = _text(play,"",14,MUTED)
    var actions := _box(play,false,6)
    _btn(actions,"Refill vitals",func(): note(game.heal()),"Restore health, food, water and stamina.",true)
    readout = _btn(actions,"Live HUD",func(): note(game.toggle_hud()); sync(),"Show clock, FPS, coordinates and patrols during play.",true)
    readout.toggle_mode = true
    _btn(actions,"Copy XYZ",_copy_position,"Copy the player's position and heading.",true)

func _prepare_scenario() -> void:
    var game = lab.game
    var count: int = game.SCENARIO_COUNTS[scenario_count.selected]
    note(game.prepare_scenario(count,scenario_mode.selected == 1,[8.,12.,20.][spawn_range.selected]))
    sync()

func _clear_scenario() -> void:
    note(lab.game.clear_scenario())
    sync()

func _spawn(count: int) -> void:
    note(lab.game.spawn(count,[8.,12.,20.][spawn_range.selected]))

func _remove_last() -> void:
    if not lab.game.patrols.is_empty(): lab.game.remove(lab.game.patrols.back())
    sync()

func _clear_units() -> void:
    note(lab.game.clear_patrols())
    sync()

func _copy_position() -> void:
    DisplayServer.clipboard_set(lab.game.position_text())
    note("Player coordinates and heading copied")

func _sync_game() -> void:
    var game = lab.game
    scenario_status.text = game.scenario_status()
    game_time.text = "Live   "+game.clock_text(lab.world.sky_hour)
    apply_time.text = "Set to "+time_value.text
    clock_rate.select(RATES.find(game.speed))
    if clock_rate.selected<0: clock_rate.text = str(game.speed)+"×"
    hold_ai.set_pressed_no_signal(game.frozen)
    remove_last.disabled = game.patrols.is_empty()
    clear_units.disabled = game.patrols.is_empty()
    patrol_status.text = game.patrol_text()
    var c = lab.field.condition
    player_stats.text = "HP %d     Food %d     Water %d     Stamina %d"%[c.health,c.energy,c.hydration,lab.field.player.stamina]
    player_pos.text = game.position_text()
    readout.set_pressed_no_signal(game.is_processing())

func _tools() -> void:
    _section(tools,"Look library")
    var row := _box(tools,false,6)
    slot_pick = _select(row,["Slot 1","Slot 2","Slot 3","Slot 4","Slot 5","Slot 6"],_pick_slot)
    _btn(row," Save ",lab.save_slot,"Replace this local slot with your current look.",false,true)
    _btn(row," Load ",lab.load_slot,"Recall this slot. Undo to revert.")
    var share := _box(tools,false,6)
    _btn(share,"Copy JSON",_copy,"Copy settings to the clipboard.",true)
    _btn(share,"Paste JSON",_paste,"Read and validate a copied look.",true)
    _btn(share,"Folder",lab.open_folder,"Open the directory with slots and paired PNG + JSON captures.",true)
    _section(tools,"Comparison & camera")
    var compare := _box(tools,false,6)
    _btn(compare,"Original A",lab.capture.bind("original"),"Capture a clean baseline at this exact angle, time and field of view.",true)
    _btn(compare,"Recall A",_recall,"Use the pinned look as a starting point.",true)
    _btn(compare,"Pick focus",_focus_pick,"Click a solid surface to set manual focus and enable depth of field.",true)
    var camera := _box(tools,false,6)
    freeze = _btn(camera,"Freeze FX",_freeze,"Freeze procedural mist, ash, grain and film drift.",true)
    freeze.toggle_mode = true
    var grid := _btn(camera,"Guides",_guides,"Rule of thirds, safe area and frame center.",true)
    grid.toggle_mode = true
    _btn(camera,"Recenter",_recenter,"Restore this camera's saved position and field of view.",true)
    full_map = _btn(tools,"Render distance: Full map",_toggle_map,"Extend the inspection camera range and clear distant haze. F4 remembers this choice for this map session.",true)
    full_map.toggle_mode = true
    var flight := _box(tools,false,6)
    _text(flight,"Fly speed")
    fly_speed = _slider(flight,["fly_speed","Fly speed",lab.preview.fly_speed,1.,300.,1.],_set_fly_speed)
    fly_speed.exp_edit = true
    fly_speed.tooltip_text = "Camera speed in metres per second. Hold Shift to boost. F4 remembers this speed for this map session."
    speed_label = _text(flight,"",15,GOLD)
    speed_label.custom_minimum_size.x = 68
    _section(tools,"Frame analysis")
    scope = METER.new("scope")
    scope.custom_minimum_size.y=70.
    _add(tools,scope)
    var metering := _box(tools,false,6)
    _btn(metering,"Sample RGB",lab.capture.bind("scope"),"Measure a clean frame. White counts pixels with any channel at or above 98.5%.")
    clip = _text(metering,"No sample yet",14,MUTED,true)
    info = _text(tools,"",15,TEAL)
    pos = _text(tools,"",15,MUTED)
    stats = _text(tools,"",14,MUTED)
    _section(tools,"Performance comparison")
    _btn(tools,"Time original and current look",lab.benchmark,"Hides the panel for 240 frames. Escape cancels.")
    benchmark_text = _text(tools,"",15,TEAL)
    _paragraph("Paired p95 frame times in ms, 100 frames each after warm-up. The panel hides during the run. Frame caps and VSync can mask the difference. Esc cancels.")
    _section(tools,"Shortcuts")
    _paragraph("Hold right mouse to look. Move with W A S D, use Q and E for height and hold Shift for speed. Scroll over the world to zoom.")
    _paragraph("B   Bypass      H   Hide UI      L   Preview lamp      P   Capture\nCtrl+Z   Undo      Ctrl+Y   Redo      Shift+F4   Reset\nRight-click a slider or label to reset one control.")
    _paragraph("The preview camera, time and test light return on exit. Use Game to apply a clock change. The look stays on until bypassed or reset. Save a slot to recall it after a restart.")
    _paragraph("Depth and SSAO diagnostics use opaque geometry. Focus shows sharp areas in green, near in orange, far in blue. Clipping marks crushed blacks in blue and clipped channels in red. The green false-color band marks 18% display luminance.")
    _paragraph("SSAO only previews the custom depth shader at a minimum strength of 1. Wet reflections and indirect light use visible surfaces only. Motion blur follows the camera.")
    _paragraph("Auto exposure uses the current frame. Grain and drift respect reduced motion. Reduced flash limits bright lens effects. The inspector never saves over player preferences.")

func _paragraph(copy: String) -> void:
    var l := _text(tools,copy,15,MUTED)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.custom_minimum_size.y=28

func _pick_slot(index: int) -> void:
    lab.slot = index+1

func _copy() -> void:
    DisplayServer.clipboard_set(LOOKS.encode(lab.look))
    note("Copied look settings")

func _paste() -> void:
    lab.read_look(DisplayServer.clipboard_get(),"Clipboard")

func _recall() -> void:
    if lab.pinned==null:
        note("Pin a frame first")
        return
    lab.replace(lab.pin_look,"Pinned A")
    set_wipe(false)

func _set_fly_speed(value: float) -> void:
    lab.preview.fly_speed = value
    speed_label.text = "%d m/s" % int(value)

func _toggle_map() -> void:
    lab.preview.set_full_map(full_map.button_pressed)

func _freeze() -> void:
    lab.rig.frozen = not lab.rig.frozen
    sync()

func _guides() -> void:
    guides.visible=not guides.visible

func _recenter() -> void:
    lab.preview.set_shot(lab.preview.shot)
    sync()

func _focus_pick() -> void:
    lab.picking=true
    note("Click a solid surface to set focus     /     Esc cancels")

func note(message: String) -> void:
    hint.text = message
    hint.add_theme_color_override("font_color",GOLD)
    hint_until = Time.get_ticks_msec()+3700

func _hint() -> void:
    if Time.get_ticks_msec()<hint_until: return
    var message := "RMB   Look + WASD fly         Scroll   Zoom         B   Bypass         P   Capture"
    if lab.bypass: message = "BYPASS    /    Showing original settings. Press B to restore edits."
    elif lab.picking: message = "Click a solid surface to set focus     /     Esc cancels"
    elif wipe.visible: message = "Drag the divider     /     A   "+lab.pin_label+"      B   "+lab.describe()
    elif play.visible: message = "Set time above, then apply it here.     `   Console     F4   Play"
    elif lab.debug_view==3: message = "SSAO    /    Custom depth pass. Dark areas indicate occlusion."
    elif lab.debug_view==4: message = "FOCUS    /    Orange   Near       Green   Sharp       Blue   Far"
    elif lab.debug_view==9: message = "CLIPPING    /    Blue   Near black       Red   Blown channel"
    elif lab.field.options.reduced_motion or lab.field.options.reduced_flash:
        message = "Accessibility limits active    /    " + ("Reduced motion   " if lab.field.options.reduced_motion else "") + ("Reduced flash" if lab.field.options.reduced_flash else "")
    elif lab.rig.sky.get_shader_parameter("daylight")<.5 and lab.look.night_blend>.5:
        message = "Darkness protected    /    Reduce Night protection in Grade to edit night."
    hint.text = message
    hint.add_theme_color_override("font_color",GOLD if lab.bypass or lab.picking else TEXT)

func sample(image: Image) -> void:
    scope.measure(image)
    clip.text = scope.clip_text
    note("Sampled the image without the dashboard or HUD")

func sync() -> void:
    if syncing or not lab.opened: return
    syncing = true
    var index := LOOKS.PRESETS.keys().find(lab.label)
    presets.select(index)
    presets.text = lab.describe()
    bypass_button.set_pressed_no_signal(lab.bypass)
    lamp.set_pressed_no_signal(lab.preview.lamp.visible)
    full_map.set_pressed_no_signal(lab.preview.full_map)
    fly_speed.set_value_no_signal(lab.preview.fly_speed)
    speed_label.text = "%d m/s" % int(lab.preview.fly_speed)
    freeze.set_pressed_no_signal(lab.rig.frozen)
    undo_button.disabled = lab.undo_stack.is_empty()
    redo_button.disabled = lab.redo_stack.is_empty()
    pin_button.text = "Pin A" if lab.pinned==null else "Repin A"
    shots.select(lab.preview.shot)
    view.select(lab.debug_view)
    var hour: float = lab.rig.effective_hour()
    timebar.set_value_no_signal(hour)
    time_value.text = "%02d:%02d"%[floori(hour),floori(hour*60.+.0001)%60]
    if play.visible: _sync_game()
    badge.text = "BYPASS" if lab.bypass else ("PREVIEW" if "--post-lab" in OS.get_cmdline_user_args() else "PAUSED")
    badge.add_theme_color_override("font_color",GOLD if lab.bypass else TEAL)
    for key in rows:
        var item: Dictionary=rows[key]
        if not item.row.visible: continue
        var value: Variant = lab.look[key]
        var changed := not is_equal_approx(float(value),float(defaults[key]))
        item.title.add_theme_color_override("font_color",GOLD if changed else TEXT)
        if item.has("choice"):
            item.choice.select(value)
        else:
            item.slider.set_value_no_signal(value)
            if not item.number.has_focus():
                var precision := maxi(0,step_decimals(item.spec[5]))
                item.number.text = "%.*f"%[precision,float(value)]
            item.number.add_theme_color_override("font_color",GOLD if changed else MUTED)
    if tools.visible:
        benchmark_text.text = "No timing yet" if lab.comparison.is_empty() else lab.comparison
        for i in 6:
            var used := FileAccess.file_exists(LOOKS.ROOT.path_join("look_%d.json"%(i+1)))
            slot_pick.set_item_text(i,"Slot %d    /    %s"%[i+1,"Saved" if used else "Empty"])
        slot_pick.select(lab.slot-1)
    _hint()
    syncing = false

func metrics(samples: Array[float]) -> void:
    _hint()
    if samples.is_empty(): return
    var sorted := samples.duplicate()
    sorted.sort()
    var med: float = sorted[sorted.size()/2]
    var p95: float = sorted[ceili(sorted.size()*.95)-1]
    var speed := roundi(1000.*samples.size()/maxf(.01,samples.reduce(func(a,b):return a+b,0.)))
    metrics_text.text = "%d FPS      %.1f ms      p95   %.1f ms      %d calls"%[speed,med,p95,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]
    graph.samples = samples
    graph.queue_redraw()
    if tools.visible:
        var cam: Camera3D = lab.preview.camera
        var p := cam.global_position
        var vp := get_viewport()
        var dim := get_window().size
        info.text = "%d x %d     /     3D  %.0f%%     /     MSAA  %s     /     %.0f° FOV"%[dim.x,dim.y,vp.scaling_3d_scale*100.,["Off","2x","4x","8x"][vp.msaa_3d],cam.fov]
        pos.text = "X  %.2f      Y  %.2f      Z  %.2f      /      %.1f° yaw"%[p.x,p.y,p.z,cam.rotation_degrees.y]
        stats.text = "%s    /    %.2f M primitives    /    %.0f MB VRAM"%[RenderingServer.get_current_rendering_method(),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)*.000001,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.]
