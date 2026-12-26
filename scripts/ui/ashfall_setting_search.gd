extends VBoxContainer
## Index the actual controls so results cannot go stale when a page moves.
const UI = preload("res://scripts/ui/ashfall_inventory.gd")
const ALIASES := {
    "Center marker":"crosshair reticle aiming dot",
    "Captions":"subtitles warnings notifications",
    "Camera motion":"camera shake motion sickness sway bobbing",
    "Gamepad":"controller joystick thumbstick game pad",
    "Pad buttons":"controller gamepad joypad",
    "Interface":"ui scaling zoom larger fonts text",
    "Performance":"fps counter overlay",
    "Sound levels":"audio volume mix",
}
signal chosen(entry: Dictionary)
var entries: Array[Dictionary] = []
var query := LineEdit.new()
var hits := VBoxContainer.new()
var scroll := ScrollContainer.new()
var empty := Label.new()

func _init() -> void:
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    add_theme_constant_override("separation",10)
    add_child(query)
    query.custom_minimum_size.y = 38
    query.placeholder_text = "Find a setting or key binding"
    query.accessibility_name = "Find a setting"
    query.clear_button_enabled = true
    query.text_changed.connect(_filter)
    query.text_submitted.connect(_first_result)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.follow_focus = true
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    add_child(scroll)
    hits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(hits)
    empty.text = "No matching settings. Try a shorter search."
    empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    empty.add_theme_color_override("font_color",UI.MUTED)
    hits.add_child(empty)
    hide()

func index_control(page: int,section: int,path: String,title: String,control: Control,terms: String) -> void:
    var entry := {"page":page,"section":section,"control":control}
    var button := UI.action(hits,title,_open.bind(entry))
    button.text = title+"    /    "+path
    button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    button.custom_minimum_size.y = 36
    button.clip_text = true
    button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    entry["button"] = button
    var aliases := str(ALIASES.get(path.get_slice("/",1).strip_edges(),""))
    entry["terms"] = _normalize(path+" "+title+" "+terms+" "+aliases)
    entries.append(entry)

func begin() -> void:
    show()
    _filter(query.text)
    query.grab_focus()
    query.select_all()

func _normalize(value: String) -> String:
    return value.to_lower().replace("_"," ").replace("-"," ").replace("colour","color").replace("deadzone","dead zone")

func _filter(value: String) -> void:
    var terms := _normalize(value).split(" ",false)
    var found := false
    for entry in entries:
        var matches := true
        for term in terms:
            if not entry.terms.contains(term):
                matches = false
                break
        entry.button.visible = matches
        found = found or matches
    empty.visible = not found
    scroll.scroll_vertical = 0

func _first_result(_text: String) -> void:
    for entry in entries:
        if entry.button.visible:
            _open(entry)
            return

func _open(entry: Dictionary) -> void:
    chosen.emit(entry)
