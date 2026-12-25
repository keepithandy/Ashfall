extends Control
## This is an editor/dev entry point. No autoload, save or campaign controller.
const Catalog = preload("res://dev/catalog.gd")
const Hud = preload("res://dev/shared/lab_hud.gd")
const Style = preload("res://dev/shared/lab_style.gd")

@onready var groups: HBoxContainer = %Groups
@onready var menu: VBoxContainer = %Menu
@onready var shortcuts: GridContainer = %Shortcuts
@onready var path := Style.label("", 17, Style.SUBTLE)
@onready var copy := Style.button("Copy path", _copy_path)
@onready var launch := Style.button("Open scene    Enter", _open, true)

var group := 0
var selected := 0
var _opening := false

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    var last: String = get_tree().get_meta(Hud.LAST_SCENE, "")
    for i in Catalog.GROUPS.size():
        for j in Catalog.ENTRIES[i].size():
            if Catalog.ENTRIES[i][j].path == last:
                group = i
                selected = j
        var section := _choice(Catalog.GROUPS[i], _select_group.bind(i))
        section.custom_minimum_size.x = 124
        groups.add_child(section)
    var leave := Style.button("Exit", get_tree().quit)
    leave.focus_mode = Control.FOCUS_NONE
    $Page/Header.add_child(leave)
    launch.focus_mode = Control.FOCUS_NONE
    launch.custom_minimum_size.x = 168
    %Title.get_parent().add_child(launch)
    path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    %Source.add_child(path)
    copy.focus_mode = Control.FOCUS_NONE
    %Source.add_child(copy)
    %Help.add_theme_stylebox_override("panel", Style.surface(Style.PANEL, Style.LINE, 24, 20))
    for hint in ["Up / Down   Select scene", "Left / Right   Change group", "Enter   Open", "F9   Return to labs"]:
        $Page/Keys.add_child(Style.label(hint, 16, Style.SUBTLE))
    var count := Style.label("SOURCE BUILD", 15, Style.GOLD)
    count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    $Page/Keys.add_child(count)
    _select_group(group, selected)

func _choice(title: String, action: Callable) -> Button:
    var button := Style.button(title, action)
    button.focus_mode = Control.FOCUS_NONE
    button.toggle_mode = true
    button.add_theme_font_size_override("font_size", 19)
    button.add_theme_stylebox_override("normal", Style.surface(Color("#151c1d"), Color.TRANSPARENT, 18, 6))
    button.add_theme_stylebox_override("hover", Style.surface(Color("#263132"), Color.TRANSPARENT, 18, 6))
    var marked := Style.surface(Color("#32332c"), Color.TRANSPARENT, 18, 6)
    marked.border_color = Style.GOLD
    marked.border_width_left = 3
    button.add_theme_stylebox_override("pressed", marked)
    button.add_theme_stylebox_override("hover_pressed", marked)
    button.add_theme_color_override("font_pressed_color", Style.GOLD)
    button.add_theme_color_override("font_hover_pressed_color", Style.GOLD)
    return button

func _select_group(index: int, row := 0) -> void:
    group = wrapi(index, 0, Catalog.GROUPS.size())
    for i in groups.get_child_count():
        groups.get_child(i).set_pressed_no_signal(i == group)
    for child in menu.get_children():
        menu.remove_child(child)
        child.queue_free()
    var entries: Array = Catalog.ENTRIES[group]
    for i in entries.size():
        var button := _choice("%02d      %s" % [i + 1, entries[i].title], _open_entry.bind(i))
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.custom_minimum_size.y = 44
        button.size_flags_vertical = Control.SIZE_EXPAND_FILL
        button.gui_input.connect(_hover_entry.bind(i))
        menu.add_child(button)
    _select_entry(row)

func _hover_entry(event: InputEvent, index: int) -> void:
    if event is InputEventMouseMotion and event.relative != Vector2.ZERO and selected != index:
        _select_entry(index)

func _select_entry(index: int) -> void:
    selected = wrapi(index, 0, menu.get_child_count())
    for i in menu.get_child_count():
        menu.get_child(i).set_pressed_no_signal(i == selected)
    var entry: Dictionary = Catalog.ENTRIES[group][selected]
    %Title.text = entry.title
    %Description.text = entry.description
    path.text = entry.path
    copy.text = "Copy path"
    for child in shortcuts.get_children():
        shortcuts.remove_child(child)
        child.queue_free()
    for pair in entry.controls:
        shortcuts.add_child(Style.label(pair[0], 19, Style.GOLD))
        var action := Style.label(pair[1], 19)
        action.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        shortcuts.add_child(action)

func _copy_path() -> void:
    DisplayServer.clipboard_set(path.text)
    copy.text = "Copied"

func _open_entry(index: int) -> void:
    _select_entry(index)
    _open()

func _open() -> void:
    if not _opening:
        _opening = true
        _load_scene.call_deferred(path.text)

func _load_scene(scene_path: String) -> void:
    var error := get_tree().change_scene_to_file(scene_path)
    if error != OK:
        _opening = false
        %Description.text = "Could not open %s. %s" % [scene_path.get_file(), error_string(error)]

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.alt_pressed or event.ctrl_pressed or event.meta_pressed:
        return
    match event.keycode if event.keycode else event.physical_keycode:
        KEY_UP: _select_entry(selected - 1)
        KEY_DOWN: _select_entry(selected + 1)
        KEY_LEFT: _select_group(group - 1)
        KEY_RIGHT: _select_group(group + 1)
        KEY_ENTER, KEY_KP_ENTER:
            if not event.echo:
                _open()
        _: return
    get_viewport().set_input_as_handled()
