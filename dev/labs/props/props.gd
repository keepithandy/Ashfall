extends Node3D
## Inspect one source asset at a time, including procedural scenes and imported meshes.
const LabHud = preload("res://dev/shared/lab_hud.gd")
const Style = preload("res://dev/shared/lab_style.gd")
const StudioStage = preload("res://dev/shared/studio_stage.gd")
const OrbitCamera = preload("res://dev/shared/orbit_camera.gd")
const Inspection = preload("res://dev/labs/props/prop_inspection.gd")
const CATEGORIES := ["props", "equipment", "food", "items"]
const DOCK_INSET := 300.0
const START := "res://scenes/props/retail_cash_register.tscn"
const MODES := ["Original materials", "Neutral clay", "Material IDs"]
const CONTROLS := "Drag   Orbit     Right drag   Pan     Wheel   Zoom     F   Frame     Space   Spin\nLeft / Right   Browse     1–3   Flat views     M   Material view     L   Light     G   Grid"

@onready var stage: StudioStage = $StudioStage
@onready var orbit: OrbitCamera = $Camera3D
@onready var table: Node3D = $Turntable
@onready var assets: ItemList = %Assets
@onready var view: OptionButton = %View
@onready var search: LineEdit = %Filter
@onready var hud := LabHud.new()
@onready var spin := Style.button("Spin", _toggle_spin)
var paths: Array[String] = [
    "res://assets/models/player/glove_beans.glb",
    "res://assets/models/player/glove_flashlight.glb"
]
var subject: Node3D
var inspection: Inspection
var spinning := false

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    add_child(hud)
    hud.setup("Prop studio", CONTROLS)
    hud.ui_toggled.connect(_show_ui)
    _show_ui(true)
    _toolbar(%Tools, [Style.button("Frame", _frame), spin, Style.button("Light", _cycle_light)])
    _toolbar(%Axes, [Style.button("Front", _axis.bind(0)), Style.button("Side", _axis.bind(1)),
        Style.button("Top", _axis.bind(2))])
    view.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    view.add_theme_stylebox_override("normal", Style.surface(Style.INK, Style.LINE, 10, 4))
    for category in CATEGORIES:
        var directory := "res://scenes/" + str(category)
        for file in DirAccess.get_files_at(directory):
            if file.get_extension() == "tscn":
                paths.append(directory.path_join(file))
    paths.sort_custom(func(a: String, b: String): return a.get_file() < b.get_file())
    assets.item_selected.connect(_choose)
    view.item_selected.connect(_view_changed)
    view.get_popup().window_input.connect(hud._input)
    search.text_changed.connect(_filter)
    search.text_submitted.connect(_submit)
    _filter("")
    _choose(paths.find(START))

func _toolbar(row: HBoxContainer, buttons: Array[Button]) -> void:
    for button in buttons:
        button.focus_mode = Control.FOCUS_NONE
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(button)

func _show_ui(shown: bool) -> void:
    $Browser.visible = shown
    orbit.right_inset = DOCK_INSET if shown else 0.0
    if not shown:
        search.release_focus()
        view.get_popup().hide()

func _filter(query: String) -> void:
    assets.clear()
    query = query.strip_edges()
    for path in paths:
        var title := path.get_file().get_basename().capitalize()
        if not query.is_empty() and not title.containsn(query):
            continue
        var row := assets.add_item(title)
        assets.set_item_metadata(row, path)
        assets.set_item_tooltip(row, path)
        if subject and subject.scene_file_path == path:
            assets.select(row)
            assets.ensure_current_is_visible()
    %Count.text = "MODEL LIBRARY     /     %d" % assets.item_count if assets.item_count else "NO MATCHES"

func _submit(_query: String) -> void:
    if assets.item_count:
        _choose(0)
        search.release_focus()

func _browse(direction: int) -> void:
    if assets.item_count:
        var picked := assets.get_selected_items()
        var index := picked[0] + direction if not picked.is_empty() else 0
        _choose(posmod(index, assets.item_count))

func _choose(row: int) -> void:
    var path: String = assets.get_item_metadata(row)
    var packed := load(path) as PackedScene
    if not packed:
        hud.set_readout("Unable to load " + path.get_file())
        return
    var candidate := packed.instantiate()
    if not candidate is Node3D:
        candidate.free()
        hud.set_readout("Expected a 3D prop in " + path.get_file())
        return
    table.add_child(candidate)
    var data := Inspection.new(candidate)
    if data.parts.is_empty():
        candidate.free()
        hud.set_readout("No visible meshes in " + path.get_file())
        return
    if subject:
        subject.free()
    subject = candidate
    inspection = data
    var bounds := inspection.bounds
    var center := bounds.get_center()
    subject.position -= Vector3(center.x, bounds.position.y, center.z)
    stage.configure(bounds.size[bounds.size.max_axis_index()])
    assets.select(row)
    assets.ensure_current_is_visible()
    _frame()

    var previous := view.selected if view.selected in [Inspection.View.CLAY, Inspection.View.IDS] else 0
    view.clear()
    for title in MODES:
        view.add_item(title)
    view.add_separator("Isolate a material")
    for slot in data.materials.size():
        view.add_item("%02d    %s" % [slot + 1, data.names[slot]], Inspection.View.SOLO + slot)
    _view_changed(previous)

func _frame() -> void:
    if not inspection:
        return
    table.rotation.y = 0.0
    # Bound every yaw of the turntable, leaving headroom for the HUD.
    var size := inspection.bounds.size
    var breadth := Vector2(size.x, size.z).length()
    var pitch := deg_to_rad(21.0)
    var height := size.y * cos(pitch) + breadth * sin(pitch)
    var depth := size.y * sin(pitch) + breadth * cos(pitch)
    var display := get_viewport().get_visible_rect().size
    var aspect := (display.x - DOCK_INSET) / display.y
    var span := maxf(height / 0.73, breadth / maxf(0.1, aspect * 0.82))
    var distance := 0.5 * (span / tan(deg_to_rad(orbit.fov * 0.5)) + depth)
    orbit.near = distance * 0.004
    orbit.far = distance * 14.0
    var yaw := 135.0 if subject.scene_file_path.ends_with("/flashlight.tscn") else 28.0
    orbit.frame(Vector3.UP * size.y * 0.5, distance, yaw, 21)
    _readout()

func _axis(index: int) -> void:
    if spinning:
        _toggle_spin()
    table.rotation.y = 0.0
    orbit.axis_view(90.0 if index == 1 else 0.0, 90.0 if index == 2 else 0.0)
    _readout()

func _view_changed(index: int) -> void:
    view.select(index)
    var mode := view.get_item_id(index)
    inspection.show(mode)
    %Details.text = inspection.describe(mode)
    _readout()

func _readout() -> void:
    if not subject:
        return
    var dimensions := inspection.bounds.size * 1000.0
    var prefix := "Flat    •    " if orbit.projection == Camera3D.PROJECTION_ORTHOGONAL else ""
    var scale_text := "%.0f mm grid" % (1000.0 * stage.grid_spacing) if stage.grid_visible else "Grid off"
    hud.set_readout("%s\nW × H × D     %.0f × %.0f × %.0f mm\n%s    •    %s" % [
        subject.scene_file_path.get_file().get_basename().capitalize(),
        dimensions.x, dimensions.y, dimensions.z, prefix + stage.light_name, scale_text])

func _cycle_light() -> void:
    stage.cycle_lighting()
    _readout()

func _toggle_spin() -> void:
    spinning = not spinning
    spin.text = "Pause" if spinning else "Spin"

func _process(delta: float) -> void:
    if spinning:
        table.rotate_y(delta * 0.5)

func _input(event: InputEvent) -> void:
    if search.has_focus() and event is InputEventMouseButton and event.pressed:
        if not search.get_global_rect().has_point(event.position):
            search.release_focus()

func _unhandled_key_input(event: InputEvent) -> void:
    if not event.pressed or event.echo or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
        return
    match event.physical_keycode if event.physical_keycode else event.keycode:
        KEY_LEFT: _browse(-1)
        KEY_RIGHT: _browse(1)
        KEY_F: _frame()
        KEY_1: _axis(0)
        KEY_2: _axis(1)
        KEY_3: _axis(2)
        KEY_SPACE: _toggle_spin()
        KEY_L: _cycle_light()
        KEY_G:
            stage.toggle_grid()
            _readout()
        KEY_M:
            if inspection:
                _view_changed((view.selected + 1) % MODES.size() if view.selected < MODES.size() else 0)
        _: return
    get_viewport().set_input_as_handled()
