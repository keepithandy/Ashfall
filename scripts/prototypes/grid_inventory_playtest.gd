extends Control
## Standalone inventory experiment. Food images are rendered from shipping scenes.
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const ICONS = preload("res://scripts/levels/crossroads_inventory_icons.gd")
const COLS := 8
const ROWS := 6
const CELL := 72.0
const GRID_ORIGIN := Vector2(70,185)
const IVORY := Color(0.88,0.85,0.76)
## Prototype records only. The shared campaign registry and saves are untouched.
const LAB_FOOD := {
    "smoked_sprats":{"category":"food","grams":185,"rarity":"Common","description":"A shallow tin of smoked sprats. Inventory lab sample."},
    "buckwheat":{"category":"food","grams":515,"rarity":"Common","description":"A paper pouch of whole roasted buckwheat. Inventory lab sample."},
    "pickled_cucumbers":{"category":"food","grams":665,"rarity":"Common","description":"A glass jar of dill pickles. Inventory lab sample."},
}
const FOOD := [
    {"id":"canned_beans","name":"Canned beans","scene":"res://scenes/food/canned_beans.tscn","size":Vector2i(1,2)},
    {"id":"canned_meat","name":"Canned meat","scene":"res://scenes/food/canned_meat.tscn","size":Vector2i(2,1)},
    {"id":"instant_noodles","name":"Instant noodles","scene":"res://scenes/food/instant_noodles.tscn","size":Vector2i(2,1)},
    {"id":"juice","name":"Juice carton","scene":"res://scenes/food/juice_carton.tscn","size":Vector2i(1,2)},
    {"id":"smoked_sprats","name":"Smoked sprats","scene":"res://scenes/food/smoked_sprats.tscn","size":Vector2i(2,1)},
    {"id":"buckwheat","name":"Roasted buckwheat","scene":"res://scenes/food/buckwheat_pouch.tscn","size":Vector2i(2,2)},
    {"id":"pickled_cucumbers","name":"Dill pickles","scene":"res://scenes/food/pickled_cucumbers.tscn","size":Vector2i(1,2)},
    {"id":"water","name":"Water bottle","scene":"res://scenes/prototypes/water_bottle.tscn","size":Vector2i(1,2)}
]
var catalog: Array = FOOD.duplicate(true)
var items: Array[Dictionary] = []
var selected := -1
var holding := false
var pointer_offset := Vector2i.ZERO
var status: Label
var detail: Label
var weight_label: Label
var query := ""
var category := "all"

func item_data(id: String) -> Dictionary:
    return LAB_FOOD.get(id, STATE.ITEMS.get(id, {}))

func _ready() -> void:
    catalog.append({"id":"bandage","name":"Field dressing","scene":"res://scenes/prototypes/field_dressing.tscn","size":Vector2i(1,1)})
    catalog.append({"id":"duct_tape","name":"Duct tape","scene":"res://scenes/prototypes/duct_tape.tscn","size":Vector2i(1,1)})
    catalog.append({"id":"matches","name":STATE.ITEMS["matches"].name,"scene":"res://scenes/prototypes/matches.tscn","size":Vector2i(1,1)})
    catalog.append({"id":"batteries","name":STATE.ITEMS["batteries"].name,"scene":"res://scenes/prototypes/batteries.tscn","size":Vector2i(1,1)})
    catalog.append({"id":"spare_flashlight","name":STATE.ITEMS["spare_flashlight"].name,"scene":"res://scenes/prototypes/spare_flashlight.tscn","size":Vector2i(1,2)})
    catalog.append({"id":"gauze","name":STATE.ITEMS["gauze"].name,"scene":"res://scenes/prototypes/gauze.tscn","size":Vector2i(1,1)})
    catalog.append({"id":"medical_tape","name":STATE.ITEMS["medical_tape"].name,"scene":"res://scenes/prototypes/medical_tape.tscn","size":Vector2i(1,1)})
    catalog.append({"id":"rope","name":STATE.ITEMS["rope"].name,"scene":"res://scenes/prototypes/rope.tscn","size":Vector2i(1,1)})
    for id in ["empty_bottle", "untreated_water", "potable_water"]:
        catalog.append({"id":id,"name":STATE.ITEMS[id].name,"scene":"res://scenes/prototypes/water_bottle.tscn","size":Vector2i(1,1)})
    catalog.append({"id":"cookware","name":STATE.ITEMS["cookware"].name,"scene":"res://scenes/prototypes/saucepan.tscn","size":Vector2i(1,1)})
    for kind in ["beans","stew","soup","noodles","meat_noodles","milk_cereal"]:
        for prefix in ["prepared_","half_"]:
            var id: String = prefix + kind
            catalog.append({"id":id,"name":STATE.ITEMS[id].name,"scene":"res://scenes/prototypes/prepared_meal.tscn","size":Vector2i(1,1)})
    for id in STATE.ITEMS:
        if not catalog.any(func(entry): return entry.id==id):
            catalog.append({"id":id,"name":STATE.ITEMS[id].name,"scene":"","size":Vector2i(1,1)})
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    var title := _label("I N V E N T O R Y",30,Vector2(70,34))
    add_child(title)
    add_child(_label("FIELD PACK     /     Drag items to arrange      R  Rotate",16,Vector2(70,115)))
    var search := LineEdit.new()
    search.placeholder_text = "Search items..."
    search.position = Vector2(70,140)
    search.size = Vector2(220,32)
    search.text_changed.connect(func(value): query = value.to_lower(); _refresh())
    add_child(search)
    var filter := OptionButton.new()
    filter.position = Vector2(300,140)
    filter.add_item("All categories")
    var categories: Array[String] = []
    for id in STATE.ITEMS:
        var cat := str(STATE.ITEMS[id].category)
        if not categories.has(cat):
            categories.append(cat)
    categories.sort()
    for cat in categories:
        filter.add_item(cat.capitalize())
    filter.item_selected.connect(func(index): category = "all" if index==0 else categories[index-1]; _refresh())
    add_child(filter)
    var sort := OptionButton.new()
    sort.position = Vector2(460,140)
    sort.add_item("Sort: Name")
    sort.add_item("Sort: Weight")
    sort.add_item("Sort: Rarity")
    sort.item_selected.connect(_sort_items)
    add_child(sort)
    weight_label = _label("0.00 / 8.00 kg",17,Vector2(650,145))
    add_child(weight_label)
    detail = _label("Select an item",22,Vector2(720,235))
    detail.size = Vector2(460,260)
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    add_child(detail)
    status = _label("Drag to move  /  R Rotate  /  Tab Return",16,Vector2(70,655))
    add_child(status)
    var back := Button.new()
    back.text = "Back"
    back.position = Vector2(1030,635)
    back.pressed.connect(func(): hide(); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
    add_child(back)
    queue_redraw()

func _label(value: String,font_size: int,at: Vector2) -> Label:
    var l := Label.new()
    l.text = value
    l.position = at
    l.add_theme_font_size_override("font_size",font_size)
    l.add_theme_color_override("font_color",IVORY)
    return l

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO,size),Color.BLACK)
    draw_line(Vector2(70,87),Vector2(1190,87),IVORY,1)
    for y in ROWS+1:
        draw_line(GRID_ORIGIN+Vector2(0,y*CELL),GRID_ORIGIN+Vector2(COLS*CELL,y*CELL),Color(0.3,0.29,0.27),1)
    for x in COLS+1:
        draw_line(GRID_ORIGIN+Vector2(x*CELL,0),GRID_ORIGIN+Vector2(x*CELL,ROWS*CELL),Color(0.3,0.29,0.27),1)
    if selected>=0 and selected<items.size():
        var item := items[selected]
        draw_rect(Rect2(GRID_ORIGIN+Vector2(item.pos)*CELL,Vector2(item.size)*CELL),IVORY,false,2)

func _fits(pos: Vector2i, dims: Vector2i, exclude: int=-1) -> bool:
    if pos.x<0 or pos.y<0 or pos.x+dims.x>COLS or pos.y+dims.y>ROWS:
        return false
    var proposed := Rect2i(pos,dims)
    for i in items.size():
        if i!=exclude and proposed.intersects(Rect2i(items[i].pos,items[i].size)):
            return false
    return true

func _pickup(kind: int) -> bool:
    var total := 0
    for item in items:
        total += int(item_data(catalog[item.kind].id).grams)
    if total + int(item_data(catalog[kind].id).grams) > STATE.CAPACITY_G:
        status.text = "Pack weight limit reached."
        return false
    var dims: Vector2i = catalog[kind].size
    for y in ROWS:
        for x in COLS:
            var pos := Vector2i(x,y)
            if _fits(pos,dims):
                var image := _item_preview(kind)
                add_child(image)
                items.append({"kind":kind,"pos":pos,"size":dims,"image":image,"rotated":false})
                selected = items.size()-1
                _refresh()
                status.text = "Picked up "+str(catalog[kind].name)+". Drag to move; R rotates."
                return true
    status.text = "No room for "+str(catalog[kind].name)+"."
    return false

func _item_preview(kind: int) -> Control:
    if not str(catalog[kind].scene).is_empty():
        return _model_preview(catalog[kind].scene, catalog[kind].id)
    var icon := TextureRect.new()
    icon.texture = ICONS.texture_for(catalog[kind].id, item_data(catalog[kind].id).category)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return icon

func _model_preview(path: String, item_id: String) -> SubViewportContainer:
    var container := SubViewportContainer.new()
    container.mouse_filter = Control.MOUSE_FILTER_IGNORE
    container.stretch = true
    var view := SubViewport.new()
    view.transparent_bg = true
    view.own_world_3d = true
    view.size = Vector2i(256,256)
    view.render_target_update_mode = SubViewport.UPDATE_ONCE
    container.add_child(view)
    var world := Node3D.new()
    view.add_child(world)
    var model := (load(path) as PackedScene).instantiate() as Node3D
    world.add_child(model)
    if model.has_method("set_item_id"):
        model.call("set_item_id", item_id)
    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 0.18
    camera.position = Vector3(0.18,0.15,0.28)
    world.add_child(camera)
    camera.rotation = Vector3(-0.42,0.57,0)
    camera.make_current()
    container.set_meta("preview_model", model)
    container.set_meta("preview_camera", camera)
    container.set_meta("preview_view", view)
    container.set_meta("preview_dirty", true)
    container.visibility_changed.connect(func():
        container.set_meta("preview_dirty", true)
        _update_model_preview.call_deferred(container)
    )
    container.resized.connect(func(): container.set_meta("preview_dirty", true); _update_model_preview(container))
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-45,-35,0)
    light.light_energy = 2.0
    world.add_child(light)
    return container

func _mesh_bounds(node: Node3D, root: Node3D) -> AABB:
    var bounds := AABB()
    if node is MeshInstance3D and node.mesh != null:
        bounds = (root.global_transform.affine_inverse() * node.global_transform) * node.get_aabb()
    for child in node.get_children():
        if child is Node3D:
            var child_bounds := _mesh_bounds(child, root)
            if child_bounds.has_volume():
                bounds = bounds.merge(child_bounds) if bounds.has_volume() else child_bounds
    return bounds

func _update_model_preview(c: SubViewportContainer) -> void:
    if not is_instance_valid(c) or not c.is_inside_tree():
        return
    if not c.is_visible_in_tree():
        var hidden_view := c.get_meta("preview_view") as SubViewport
        hidden_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
        return
    if not bool(c.get_meta("preview_dirty", false)):
        return
    var model := c.get_meta("preview_model") as Node3D
    var camera := c.get_meta("preview_camera") as Camera3D
    var view := c.get_meta("preview_view") as SubViewport
    var bounds := _mesh_bounds(model, model)
    if bounds.has_volume():
        var center := model.transform * bounds.get_center()
        var radius := bounds.size.length() * 0.5
        var aspect := maxf(c.size.x, 1.0) / maxf(c.size.y, 1.0)
        camera.size = maxf(0.01, radius * 2.3 / minf(aspect, 1.0))
        camera.position = center + Vector3(0.18, 0.15, 0.28).normalized() * maxf(radius * 4.0, 0.35)
        camera.look_at(center)
    view.render_target_update_mode = SubViewport.UPDATE_ONCE
    c.set_meta("preview_dirty", false)

func _refresh() -> void:
    for item in items:
        var c: Control = item.image
        c.position = GRID_ORIGIN+Vector2(item.pos)*CELL
        c.size = Vector2(item.size)*CELL
        c.visible = (query.is_empty() or str(catalog[item.kind].name).to_lower().contains(query)) and (category=="all" or item_data(catalog[item.kind].id).category==category)
        if c is SubViewportContainer:
            var model := c.get_meta("preview_model") as Node3D
            var angle := PI/2.0 if item.rotated else 0.0
            if not is_equal_approx(model.rotation.z, angle):
                model.rotation.z = angle
                c.set_meta("preview_dirty", true)
            _update_model_preview(c)
    if selected>=0:
        var item := items[selected]
        var data: Dictionary = item_data(catalog[item.kind].id)
        detail.text = str(catalog[item.kind].name)+"\n\n"+str(data.get("description","Existing food asset."))+"\n"+("%.2f kg" % (float(data.get("grams",0))/1000.0))+"\n\nDrag to arrange\nR  Rotate"
    var grams := 0
    for item in items:
        grams += int(item_data(catalog[item.kind].id).get("grams",0))
    weight_label.text = "%.2f / 8.00 kg" % (grams/1000.0)
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        var cell := Vector2i(floori((event.position.x-GRID_ORIGIN.x)/CELL),floori((event.position.y-GRID_ORIGIN.y)/CELL))
        if event.pressed:
            for i in range(items.size()-1,-1,-1):
                if items[i].image.visible and Rect2i(items[i].pos,items[i].size).has_point(cell):
                    selected = i
                    pointer_offset = cell-items[i].pos
                    holding = true
                    _refresh()
                    return
        else:
            holding = false
    elif event is InputEventMouseMotion and holding and selected>=0:
        var cell := Vector2i(floori((event.position.x-GRID_ORIGIN.x)/CELL),floori((event.position.y-GRID_ORIGIN.y)/CELL))-pointer_offset
        if _fits(cell,items[selected].size,selected):
            items[selected].pos = cell
            _refresh()

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_R and selected>=0:
        var item := items[selected]
        var rotated := Vector2i(item.size.y,item.size.x)
        if _fits(item.pos,rotated,selected):
            item.size = rotated
            item.rotated = not item.rotated
            pointer_offset = Vector2i.ZERO
            _refresh()
        else:
            status.text = "Not enough space to rotate here."

func _sort_items(mode: int) -> void:
    var original := items.duplicate()
    var positions: Array = []
    for item in items:
        positions.append(item.pos)
    items.sort_custom(func(a,b):
        if mode==0:
            return str(catalog[a.kind].name)<str(catalog[b.kind].name)
        if mode==1:
            return int(item_data(catalog[a.kind].id).grams) > int(item_data(catalog[b.kind].id).grams)
        var rarity := ["Common","Uncommon","Rare","Very Rare","Exceptional"]
        return rarity.find(item_data(catalog[a.kind].id).rarity) > rarity.find(item_data(catalog[b.kind].id).rarity)
    )
    var placed: Array[Dictionary] = []
    for item in items:
        var found := false
        for y in ROWS:
            for x in COLS:
                var rect := Rect2i(Vector2i(x,y),item.size)
                var blocked: bool = x+item.size.x>COLS or y+item.size.y>ROWS
                for other in placed:
                    blocked = blocked or rect.intersects(Rect2i(other.pos,other.size))
                if not blocked:
                    item.pos = Vector2i(x,y)
                    placed.append(item)
                    found = true
                    break
            if found:
                break
        if not found:
            items = original
            for i in items.size():
                items[i].pos = positions[i]
            status.text = "Items could not be sorted into the available grid."
            _refresh()
            return
    selected = -1
    detail.text = "Select an item"
    _refresh()


