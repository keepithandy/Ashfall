extends Control
## Only explicit playtest actions are dispatchable. No evaluation, files or shell.
const LOOKS = preload("res://scripts/post_lab/looks.gd")
const COMMANDS := {
    "time":"time 18:30 | dawn | noon | dusk | night     Set the game clock",
    "set gamehour":"set gamehour to 18.5     Same as time 18:30",
    "timescale":"timescale 0..60     Clock only. 0 freezes, 1 restores normal speed",
    "spawn patrol":"spawn patrol [count] [metres]     Add ahead, e.g. spawn patrol 5 12 (4 to 35 m)",
    "player.placeatme":"player.placeatme patrol 5     Same as spawn patrol 5",
    "patrols":"patrols     Show active, downed and practice hit counts",
    "tai":"tai     Freeze or resume all test patrols",
    "kill":"kill     Drop the selected test patrol",
    "disable":"disable     Remove the selected test patrol",
    "clear patrols":"clear patrols     Remove all test patrols and clear hits",
    "heal":"heal     Refill health, water, energy and stamina",
    "hud":"hud     Toggle live stats while playing",
    "getpos":"getpos     Report player coordinates and heading",
    "status":"status     Show clock, vitals, position and patrols",
    "fx":"fx <setting> [value]     Inspect or set a slider, e.g. fx vb_cloud_shadow 0.8",
    "reset":"reset     Restore clock, clear test patrols and hide the live readout",
    "clear":"clear     Clear console output",
    "help":"help [word]     Filter commands, e.g. help patrol",
    "exit":"exit     Return to play"
}
const HOURS := {"dawn":6.1,"noon":12.,"dusk":17.85,"night":0.}
const INK := Color("e4f1df")
const ACCENT := Color("efc98b")
var lab
var game
var from_play := false
var prompt: LineEdit
var output: Label
var scroll: ScrollContainer
var target: Label
var history: Array[String] = []
var lines: Array[String] = []
var cursor := 0
var draft := ""
var font := SystemFont.new()

func setup(owner_lab: CanvasLayer) -> void:
    lab = owner_lab
    game = lab.game
    name = "CommandConsole"
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    font.font_names = PackedStringArray(["Consolas","DejaVu Sans Mono","Courier New","monospace"])
    var shade := TextureRect.new()
    var fade := GradientTexture2D.new()
    fade.gradient = Gradient.new()
    fade.gradient.offsets = PackedFloat32Array([0.,.33,1.])
    fade.gradient.colors = PackedColorArray([Color("080e1000"),Color("080e10b0"),Color("060b0def")])
    fade.fill_to = Vector2(0.,1.)
    shade.texture = fade
    shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    shade.mouse_filter = MOUSE_FILTER_IGNORE
    add_child(shade)
    shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    shade.anchor_top = .48
    target = _label(self,ACCENT)
    target.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
    target.offset_top = 28.
    target.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var stack := VBoxContainer.new()
    add_child(stack)
    stack.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    stack.anchor_top = .65
    stack.offset_left = 24.
    stack.offset_right = -24.
    stack.offset_bottom = -16.
    scroll = ScrollContainer.new()
    scroll.size_flags_vertical = SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    stack.add_child(scroll)
    output = _label(scroll,INK)
    output.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    output.size_flags_horizontal = SIZE_EXPAND_FILL
    output.size_flags_vertical = SIZE_EXPAND_FILL
    output.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
    scroll.get_v_scroll_bar().changed.connect(_bottom)
    var row := HBoxContainer.new()
    stack.add_child(row)
    _label(row,ACCENT).text = "> "
    prompt = LineEdit.new()
    prompt.max_length = 128
    prompt.size_flags_horizontal = SIZE_EXPAND_FILL
    prompt.add_theme_font_override("font",font)
    prompt.add_theme_font_size_override("font_size",18)
    for style in ["normal","focus"]: prompt.add_theme_stylebox_override(style,StyleBoxEmpty.new())
    prompt.add_theme_color_override("font_color",INK)
    prompt.add_theme_color_override("caret_color",ACCENT)
    prompt.placeholder_text = "help    /    Tab complete    /    ↑ ↓ history    /    ` close"
    prompt.text_submitted.connect(submit)
    prompt.keep_editing_on_text_submit = true
    row.add_child(prompt)
    _write("ASHFALL    /    Console     ·     Click a test patrol to select it. Type help for commands.")
    hide()

func _label(parent: Control, tint: Color) -> Label:
    var label := Label.new()
    label.add_theme_font_override("font",font)
    label.add_theme_font_size_override("font_size",17)
    label.add_theme_color_override("font_color",tint)
    label.add_theme_color_override("font_shadow_color",Color.BLACK)
    label.add_theme_constant_override("shadow_offset_y",1)
    label.mouse_filter = MOUSE_FILTER_IGNORE
    parent.add_child(label)
    return label

func enter(direct: bool) -> void:
    from_play = direct
    lab.preview.stop_look()
    lab.panel.hide()
    cursor = history.size()
    target.text = game.selection()
    show()
    prompt.grab_focus()
    _bottom.call_deferred()

func leave() -> void:
    prompt.release_focus()
    prompt.clear()
    hide()
    lab.panel.visible = not lab.clean

func _bottom() -> void:
    scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)

func _write(message: String) -> void:
    if message.is_empty(): return
    for line in message.split("\n"):
        lines.append(line)
        if lines.size()>240: lines.pop_front()
    output.text = "\n".join(lines)
    _bottom.call_deferred()

func _fill(text: String) -> void:
    prompt.text = text
    prompt.caret_column = text.length()

func handle(event: InputEvent) -> bool:
    if event is InputEventMouseButton and event.pressed:
        if event.button_index==MOUSE_BUTTON_LEFT and event.position.y<scroll.global_position.y:
            target.text = game.pick(event.position)
            prompt.grab_focus()
            return true
        if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
            scroll.scroll_vertical += -60 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 60
            return true
    if not event is InputEventKey or not event.pressed: return false
    match event.keycode:
        KEY_ESCAPE:
            if not event.echo: lab.toggle_console()
        KEY_UP,KEY_DOWN:
            if cursor==history.size(): draft = prompt.text
            cursor = clampi(cursor+(-1 if event.keycode==KEY_UP else 1),0,history.size())
            _fill(draft if cursor==history.size() else history[cursor])
        KEY_PAGEUP,KEY_PAGEDOWN:
            scroll.scroll_vertical += int(scroll.size.y)*(-1 if event.keycode==KEY_PAGEUP else 1)
        KEY_TAB:
            var prefix := prompt.text.to_lower().strip_edges()
            var options: Array[String] = []
            for name_text: String in COMMANDS:
                if prefix.is_empty() or name_text.begins_with(prefix): options.append(name_text)
            if options.size()==1: _fill(options[0]+" ")
            else: _write("   ".join(options) if not options.is_empty() else "No match. Type help.")
        _: return false
    return true

func submit(raw: String) -> void:
    var text := raw.strip_edges()
    prompt.clear()
    if text.is_empty(): return
    if history.is_empty() or history.back()!=text:
        history.append(text)
        if history.size()>80: history.pop_front()
    cursor = history.size()
    draft = ""
    _write("> "+text)
    _write(run(text))
    if visible:
        target.text = game.selection()
        lab.panel.sync()
        prompt.grab_focus()

func _time(value: String) -> String:
    if HOURS.has(value): return game.set_clock(HOURS[value])
    if value.is_valid_float() and value.to_float()>=0. and value.to_float()<24.:
        return game.set_clock(value.to_float())
    var parts := value.split(":")
    if parts.size()==2 and parts[0].is_valid_int() and parts[1].is_valid_int():
        var h := parts[0].to_int()
        var m := parts[1].to_int()
        if h>=0 and h<24 and m>=0 and m<60: return game.set_clock(h+m/60.)
    return COMMANDS.time

func _effect(args: PackedStringArray) -> String:
    if args.size() not in [2,3]: return COMMANDS.fx
    var key := args[1]
    if key.begins_with("vb_") and not lab.field.verbove: return "Verbove only."
    for group in LOOKS.GROUPS:
        for spec in group[2]:
            if spec[0]!=key or spec[3] is Array: continue
            if args.size()==3:
                var value := args[2].to_float()
                if not args[2].is_valid_float() or not is_finite(value) or value<spec[3] or value>spec[4]:
                    return "%s accepts %s to %s."%[key,spec[3],spec[4]]
                lab.edit(key,value)
            return "%s = %s"%[spec[1],lab.look[key]]
    return "Unknown slider. "+COMMANDS.fx

func run(text: String) -> String:
    var args := text.to_lower().replace("\t"," ").split(" ",false)
    if args.is_empty(): return ""
    var line := " ".join(args)
    match line:
        "clear":
            lines.clear()
            output.text = ""
            return ""
        "clear patrols": return game.clear_patrols()
        "tai": return game.freeze_patrols()
        "patrols": return game.patrol_text()
        "hud": return game.toggle_hud()
        "status": return game.status()
        "getpos": return game.position_text()
        "heal": return game.heal()
        "reset": return game.reset()
        "exit":
            lab.close_lab()
            return ""
        "kill","disable":
            if game.selected==null: return "Click a test patrol first."
            var id: String = game.selected.name
            if line=="disable": game.remove(game.selected)
            else: game.selected.receive_hit(game.selected.MAX_HEALTH)
            return id+(" removed" if line=="disable" else " down")
    if args[0]=="help":
        var term := line.trim_prefix("help").strip_edges()
        var matches: Array[String] = []
        for usage: String in COMMANDS.values():
            if term.is_empty() or term in usage.to_lower(): matches.append(usage)
        return "\n".join(matches)+"\nPgUp / PgDn to scroll." if not matches.is_empty() else "No matching command."
    if args[0]=="fx": return _effect(args)
    if args[0]=="time": return _time(args[1]) if args.size()==2 else COMMANDS.time
    if args.size()==4 and line.begins_with("set gamehour to "): return _time(args[3])
    if args[0]=="timescale":
        if args.size()==2 and args[1].is_valid_float():
            var rate := args[1].to_float()
            if is_finite(rate) and rate>=0. and rate<=60.: return game.set_speed(rate)
        return COMMANDS.timescale
    if args[0] in ["spawn","player.placeatme"]:
        if args.size()<2 or args.size()>4 or args[1]!="patrol": return COMMANDS["spawn patrol"]
        if args.size()>=3 and (not args[2].is_valid_int() or args[2].length()>9): return COMMANDS["spawn patrol"]
        if args.size()==4 and not args[3].is_valid_float(): return COMMANDS["spawn patrol"]
        var count := args[2].to_int() if args.size()>=3 else 1
        var metres := args[3].to_float() if args.size()==4 else 12.
        if count<=0 or not is_finite(metres) or metres<4. or metres>35.: return "Use a positive count and 4 to 35 metres."
        return game.spawn(count,metres)
    return "Unknown command or arguments. Type help."
