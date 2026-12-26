extends Control
## Physical layout only. The field controller owns quantities, filters and item actions.
signal item_selected(id: String)
signal feedback(message: String)
signal layout_changed

const Grid = preload("res://scripts/levels/crossroads_pack_grid.gd")
const Items = preload("res://scripts/levels/crossroads_expedition_state.gd")
const Icons = preload("res://scripts/levels/crossroads_inventory_icons.gd")
const Visuals = preload("res://scripts/items/field_item_visuals.gd")
const IVORY := Color("#e2dcc7")
const GOLD := Color("#e2bd75")
const BAR := 36
const BOARD := Vector2i(Grid.COLS, Grid.ROWS)
const DIRECTIONS := {
    "ui_left": Vector2i.LEFT, "ui_right": Vector2i.RIGHT,
    "ui_up": Vector2i.UP, "ui_down": Vector2i.DOWN,
}

var grid: Grid
var selected_id := ""
var selected_stack := 0
var page := 0
var _visible_ids: Variant
var _views := {}
var _hover := -1
var _lifted := false
var _mouse_drag := false
var _previous_id := ""
var _previous_stack := 0
var _previous_page := 0
var _offset := Vector2i.ZERO
var _target := Vector2i.ZERO
var _turn := false

@onready var _bar := HBoxContainer.new()
@onready var _hint := Label.new()
@onready var _rotate := Button.new()
@onready var _back := Button.new()
@onready var _pages := Label.new()
@onready var _next := Button.new()

func _init() -> void:
    name = "PackGrid"
    custom_minimum_size = Vector2(320, 240 + BAR)
    size_flags_horizontal = SIZE_EXPAND_FILL
    size_flags_vertical = SIZE_EXPAND_FILL
    clip_contents = true
    focus_mode = FOCUS_ALL

func _ready() -> void:
    add_child(_bar)
    _bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
    _bar.offset_top = -BAR + 4
    _bar.mouse_filter = MOUSE_FILTER_IGNORE
    for control in [_hint, _rotate, _back, _pages, _next]:
        _bar.add_child(control)
        control.add_theme_font_size_override("font_size", 15)
        if control is Button:
            control.focus_mode = FOCUS_NONE
            control.mouse_default_cursor_shape = CURSOR_POINTING_HAND
        else:
            control.mouse_filter = MOUSE_FILTER_IGNORE
    _hint.size_flags_horizontal = SIZE_EXPAND_FILL
    _hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    _hint.clip_text = true
    _rotate.text = "R  Rotate"
    _rotate.tooltip_text = "Turn a stack before placing it. Press R or controller X."
    _rotate.pressed.connect(rotate_selected)
    _back.text = "<"
    _back.pressed.connect(_change_page.bind(-1))
    _next.text = ">"
    _next.pressed.connect(_change_page.bind(1))
    _back.tooltip_text = "Previous page  ·  Page Up"
    _next.tooltip_text = "Next page  ·  Page Down"
    mouse_exited.connect(_hover_cell.bind(-1))
    focus_entered.connect(queue_redraw)
    focus_exited.connect(_lose_focus)
    visibility_changed.connect(_visibility)
    refresh()

func bind_grid(model: Grid, selection := "", visible_ids: Variant = null, preferred_stack := 0) -> void:
    grid = model
    selected_id = selection
    selected_stack = preferred_stack
    _visible_ids = visible_ids
    refresh()

func _matches(entry: Dictionary) -> bool:
    return _visible_ids == null or entry.id in _visible_ids

func _selected() -> int:
    return grid.index_of(selected_id, selected_stack) if grid and not selected_id.is_empty() else -1

func refresh() -> void:
    _lifted = false
    _turn = false
    _hover = -1
    if not grid:
        return
    var index := _selected()
    if index < 0:
        selected_stack = 0
        index = _selected()
    page = clampi(page, 0, grid.page_count() - 1)
    if index >= 0 and _matches(grid.entries[index]):
        page = grid.entries[index].page
    else:
        selected_id = ""
        selected_stack = 0
        if _visible_ids != null:
            var first_page := -1
            for entry in grid.entries:
                if _matches(entry):
                    if first_page < 0:
                        first_page = entry.page
                    if entry.page == page:
                        first_page = page
                        break
            if first_page >= 0:
                page = first_page
    _refresh_page()

func _lose_focus() -> void:
    cancel_drag()
    queue_redraw()

func _visibility() -> void:
    if is_visible_in_tree() or not cancel_drag():
        _refresh_page()

func _refresh_page() -> void:
    if not _bar or not _bar.is_inside_tree() or not grid:
        return
    var required := {}
    if is_visible_in_tree() and DisplayServer.get_name() != "headless":
        for entry in grid.entries:
            if (entry.page == page and _matches(entry)) or (_lifted and entry.id == selected_id):
                required[entry.id] = true
    for id in _views.keys():
        if not required.has(id):
            _views[id].queue_free()
            _views.erase(id)
    for id in required:
        if not _views.has(id):
            var path := Visuals.scene_path(id)
            if not path.is_empty():
                var view := _thumbnail(id, path)
                if view:
                    _views[id] = view
    _back.visible = grid.page_count() > 1
    _next.visible = _back.visible
    _pages.visible = _back.visible
    _back.disabled = page == 0
    _next.disabled = page + 1 >= grid.page_count()
    _pages.text = "%d / %d" % [page + 1, grid.page_count()]
    _update_hint()

func _update_hint() -> void:
    _rotate.disabled = selected_id.is_empty()
    _hint.text = "Drag to move   ·   Enter to lift"
    if _lifted:
        _hint.text = "Release to place" if _mouse_drag else "Arrows to move   ·   Enter to place"
        if not grid.can_move(_selected(), _target, page, _turn):
            _hint.text = "No room here"
    elif _hover >= 0 and _hover < grid.entries.size():
        var entry := grid.entries[_hover]
        _hint.text = _title(entry.id) if _matches(entry) else "Reserved by a filtered item"
    elif not selected_id.is_empty():
        _hint.text = _title(selected_id) + "   ·   Drag to move"
    elif grid.entries.is_empty():
        _hint.text = "Pack empty"
    elif _visible_ids != null and _visible_ids.is_empty():
        _hint.text = "No matching items"
    queue_redraw()

func _change_page(direction: int) -> void:
    var next := clampi(page + direction, 0, grid.page_count() - 1)
    if next == page:
        return
    page = next
    _hover = -1
    if not _lifted:
        selected_id = ""
        selected_stack = 0
    _refresh_page()
    if not _lifted:
        item_selected.emit("")

func _select(index: int) -> void:
    var entry := grid.entries[index]
    selected_id = entry.id
    selected_stack = entry.stack
    _target = entry.pos
    _update_hint()

func _lift(index: int, mouse: bool, offset := Vector2i.ZERO) -> void:
    _previous_id = selected_id
    _previous_stack = selected_stack
    _previous_page = page
    _lifted = true
    _turn = false
    _mouse_drag = mouse
    _offset = offset
    _select(index)

func cancel_drag() -> bool:
    if not _lifted:
        return false
    selected_id = _previous_id
    selected_stack = _previous_stack
    page = _previous_page
    refresh()
    return true

func rotate_selected() -> bool:
    var index := _selected()
    if index < 0:
        return false
    if _lifted:
        # Keep the grabbed cell under the pointer through each quarter turn.
        if _mouse_drag:
            var entry := grid.entries[index]
            var dims: Vector2i = entry.size
            if _turn:
                dims = Vector2i(dims.y, dims.x)
            var anchor := _offset
            if entry.rotated != _turn:
                _offset = Vector2i(anchor.y, dims.x - 1 - anchor.x)
            else:
                _offset = Vector2i(dims.y - 1 - anchor.y, anchor.x)
            _target += anchor - _offset
        _turn = not _turn
        _update_hint()
        return true
    if not grid.rotate(index):
        feedback.emit("No room to rotate here.")
        return false
    queue_redraw()
    layout_changed.emit()
    return true

func _drop() -> void:
    var index := _selected()
    if index < 0:
        cancel_drag()
        return
    var entry := grid.entries[index]
    var changed: bool = _turn or _target != entry.pos or page != entry.page
    var accepted := not changed or grid.move(index, _target, page, _turn)
    refresh()
    if accepted and changed:
        layout_changed.emit()
    item_selected.emit(selected_id)
    if not accepted:
        feedback.emit("That stack doesn't fit here.")

func _cell_size() -> float:
    return maxf(1.0, floorf(minf(size.x / Grid.COLS, (size.y - BAR) / Grid.ROWS)))

func _origin() -> Vector2:
    return ((size - Vector2(0, BAR) - Vector2(BOARD) * _cell_size()) * 0.5).floor()

func _cell(point: Vector2) -> Vector2i:
    return Vector2i(((point - _origin()) / _cell_size()).floor())

func _hover_cell(index: int) -> void:
    if index == _hover or not grid:
        return
    _hover = index
    mouse_default_cursor_shape = CURSOR_POINTING_HAND if index >= 0 and _matches(grid.entries[index]) else CURSOR_ARROW
    _update_hint()

func _gui_input(event: InputEvent) -> void:
    if not grid:
        return
    if event is InputEventMouseMotion:
        var cell := _cell(event.position)
        _hover_cell(grid.at_cell(cell, page))
        if _lifted and _mouse_drag and _target != cell - _offset:
            _target = cell - _offset
            _update_hint()
        return
    if event is InputEventMouseButton:
        var cell := _cell(event.position)
        if event.button_index == MOUSE_BUTTON_LEFT:
            if event.pressed:
                grab_focus()
                var index := grid.at_cell(cell, page)
                if _lifted and not _mouse_drag:
                    _mouse_drag = true
                    _target = cell
                    _update_hint()
                elif index >= 0 and _matches(grid.entries[index]):
                    _lift(index, true, cell - grid.entries[index].pos)
            elif _lifted and _mouse_drag:
                _target = cell - _offset
                _drop()
            accept_event()
        elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and cancel_drag():
            accept_event()
        elif event.pressed and grid.page_count() > 1 and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
            _change_page(1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
            accept_event()
        return
    if event is InputEventKey and (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
        return
    if event.is_action_pressed("ui_cancel") and cancel_drag():
        accept_event()
    elif event.is_action_pressed("ui_accept"):
        if _lifted:
            _drop()
        elif _selected() >= 0:
            _lift(_selected(), false)
        else:
            _navigate(Vector2i.RIGHT)
        accept_event()
    elif event is InputEventKey and event.pressed and not event.echo and KEY_R in [event.keycode, event.physical_keycode]:
        rotate_selected()
        accept_event()
    elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X:
        rotate_selected()
        accept_event()
    elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
        _change_page(-1 if event.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
        accept_event()
    elif event.is_action_pressed("ui_page_up") or event.is_action_pressed("ui_page_down"):
        _change_page(-1 if event.is_action_pressed("ui_page_up") else 1)
        accept_event()
    else:
        for action in DIRECTIONS:
            if event.is_action_pressed(action, true):
                if _navigate(DIRECTIONS[action]):
                    accept_event()
                return

func _navigate(axis: Vector2i) -> bool:
    _hover = -1
    if _lifted:
        if _mouse_drag:
            return true
        _target = (_target + axis).clamp(Vector2i.ZERO, BOARD - Vector2i.ONE)
        _update_hint()
        return true
    var current := _selected()
    var best := -1
    var score := INF
    for i in grid.entries.size():
        var entry := grid.entries[i]
        if entry.page != page or not _matches(entry):
            continue
        var delta: Vector2i = entry.pos if current < 0 else entry.pos - grid.entries[current].pos
        if current >= 0 and Vector2(axis).dot(Vector2(delta)) <= 0.0:
            continue
        var rank := float(delta.y * Grid.COLS + delta.x) if current < 0 else Vector2(delta).length() + absf(Vector2(axis).cross(Vector2(delta)))
        if rank < score:
            score = rank
            best = i
    if best < 0:
        return false
    _select(best)
    item_selected.emit(selected_id)
    return true

func _title(id: String) -> String:
    return str(Items.ITEMS.get(id, {}).get("name", id.capitalize()))

func _get_tooltip(point: Vector2) -> String:
    if not grid or _lifted:
        return ""
    var index := grid.at_cell(_cell(point), page)
    if index < 0:
        return ""
    var entry := grid.entries[index]
    if not _matches(entry):
        return "Clear the filter to move this item."
    var info: Dictionary = Items.ITEMS.get(entry.id, {})
    return "%s  ×%d\n%s   ·   %d g each\n%s" % [_title(entry.id), entry.count,
        info.get("rarity", ""), info.get("grams", 0), info.get("description", "")]

func _draw() -> void:
    if not grid:
        return
    var cell := _cell_size()
    var corner := _origin()
    var board := Rect2(corner, Vector2(BOARD) * cell)
    draw_rect(board, Color("#131b18"))
    for x in Grid.COLS + 1:
        var start := corner + Vector2(x * cell, 0)
        draw_line(start, start + Vector2(0, board.size.y), Color("#39463e"))
    for y in Grid.ROWS + 1:
        var start := corner + Vector2(0, y * cell)
        draw_line(start, start + Vector2(board.size.x, 0), Color("#39463e"))
    if has_focus():
        draw_rect(board, Color("#819179"), false, 2)
    var selected := _selected()
    for i in grid.entries.size():
        var entry := grid.entries[i]
        if entry.page != page or (_lifted and selected == i):
            continue
        var rect := Rect2(corner + Vector2(entry.pos) * cell, Vector2(entry.size) * cell).grow(-2)
        if not _matches(entry):
            draw_rect(rect, Color("#202823"))
            draw_line(rect.position, rect.end, Color("#445247"))
            continue
        var color := GOLD if selected == i else (IVORY if i == _hover else Color("#526354"))
        _draw_stack(entry, rect, color, entry.rotated, selected == i)
    if _lifted and selected >= 0:
        var held := grid.entries[selected]
        var dims: Vector2i = held.size
        if _turn:
            dims = Vector2i(dims.y, dims.x)
        var rect := Rect2(corner + Vector2(_target) * cell, Vector2(dims) * cell).grow(-2)
        var valid := grid.can_move(selected, _target, page, _turn)
        _draw_stack(held, rect, Color("#abda92") if valid else Color("#ed856d"), held.rotated != _turn, true)

func _draw_stack(entry: Dictionary, rect: Rect2, edge: Color, rotated: bool, active: bool) -> void:
    var id: String = entry.id
    var item: Dictionary = Items.ITEMS.get(id, {})
    var tint := Color("#d9e0d0") if id != Items.OBJECTIVE else GOLD
    draw_rect(rect, Color("#1b241f").lerp(edge, 0.18 if active else 0.04))
    draw_rect(rect, edge, false, 2 if active else 1)
    var preview := _views.get(id) as SubViewport
    var image: Texture2D = preview.get_texture() if preview else Icons.texture_for(id, str(item.get("category", "")))
    if image:
        var available := rect.size - Vector2(8, 8)
        if rotated:
            available = Vector2(available.y, available.x)
        var factor := minf(available.x / image.get_width(), available.y / image.get_height())
        var extent := image.get_size() * factor
        draw_set_transform(rect.get_center(), PI / 2.0 if rotated else 0.0)
        draw_texture_rect(image, Rect2(-extent * 0.5, extent), false, Color.WHITE if preview else tint)
        draw_set_transform(Vector2.ZERO)
    if entry.count > 1:
        var badge := "×%d" % entry.count
        var font := get_theme_default_font()
        var width := ceilf(font.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) + 7
        var at := rect.end - Vector2(width + 1, 18)
        draw_rect(Rect2(at, Vector2(width, 17)), Color("#0a100eee"))
        draw_string(font, at + Vector2(3, 13), badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, IVORY)

# One transparent, single-frame view per distinct model on this page. Stacks
# share the same texture. Rotating or moving a stack only redraws its 2D card.
func _thumbnail(id: String, path: String) -> SubViewport:
    var scene := load(path) as PackedScene
    if not scene:
        return null
    var view := SubViewport.new()
    view.name = "Preview_" + id
    view.size = Grid.footprint(id) * 128
    view.own_world_3d = true
    view.transparent_bg = true
    view.render_target_update_mode = SubViewport.UPDATE_ONCE
    view.gui_disable_input = true
    add_child(view)
    var model := scene.instantiate() as Node3D
    if not model:
        view.queue_free()
        return null
    if model.has_method("set_item_id"):
        model.call("set_item_id", id)
    view.add_child(model)
    for source: Light3D in model.find_children("*", "Light3D", true, false):
        source.hide()
    for body: CollisionObject3D in model.find_children("*", "CollisionObject3D", true, false):
        body.collision_layer = 0
        body.collision_mask = 0
    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.near = 0.001
    camera.rotation_degrees = Vector3(-44 if id in Visuals.SERVINGS else -18, 19, 0)
    camera.environment = Environment.new()
    camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    camera.environment.ambient_light_color = Color("#dae1ee")
    camera.environment.ambient_light_energy = 0.42
    view.add_child(camera)
    camera.make_current()
    var bounds := AABB()
    var projected := camera.global_transform.affine_inverse()
    for part: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
        if not part.is_visible_in_tree():
            continue
        var extent: AABB = (projected * part.global_transform) * part.get_aabb()
        bounds = bounds.merge(extent) if bounds.has_volume() else extent
    var aspect := float(view.size.x) / view.size.y
    camera.size = maxf(0.01, maxf(bounds.size.x / aspect, bounds.size.y) * 1.10)
    camera.position = camera.basis * (bounds.get_center() + Vector3.BACK * (bounds.size.z + 0.3))
    for angle: Vector3 in [Vector3(-35, 36, 0), Vector3(-18, -75, 0)]:
        var light := DirectionalLight3D.new()
        light.rotation_degrees = angle
        light.light_energy = 1.65 if angle.y > 0 else 0.62
        view.add_child(light)
    return view
