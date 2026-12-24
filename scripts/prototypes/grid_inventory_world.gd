extends Node3D
const MENU = preload("res://scenes/prototypes/grid_inventory_playtest.tscn")
const HOLD = preload("res://scripts/prototypes/grid_inventory_food_hold.gd")
const PANTRY := [
    ["canned_beans","BEANS",0.056,0.0],
    ["smoked_sprats","SPRATS",0.004,0.013],
    ["buckwheat","BUCKWHEAT",0.003,0.014],
    ["juice","APPLE JUICE",0.047,0.003],
    ["pickled_cucumbers","DILL PICKLES",0.001,0.058],
]
const PANTRY_Z := 3.10
const SHELF_TOP := 1.13
var held: HOLD
var pantry_items: Array[String] = []
var selected_food := -1
var help_text := "WASD Move   Mouse Look   E Pick up   Tab Inventory   Q Next held food   H Inspect   F Flashlight"
var menu: Control
var camera: Camera3D
var prompt: Label
var objects: Array[Dictionary] = []
var yaw := 0.0
var pitch := -0.25
var player_pos := Vector3(0,1.65,4.65)

func _ready() -> void:
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color(0.035,0.035,0.032)
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.65,0.64,0.58)
    e.ambient_light_energy = 0.8
    env.environment = e
    add_child(env)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-50,-30,0)
    light.light_energy = 1.5
    add_child(light)
    _box(Vector3(0,-0.1,0),Vector3(18,0.2,80),Color(0.19,0.18,0.16))
    camera = Camera3D.new()
    add_child(camera)
    camera.position = player_pos
    camera.rotation.x = pitch
    camera.near = 0.028
    camera.make_current()
    held = HOLD.new()
    held.name = "PantryHeldProp"
    held.camera = camera
    camera.add_child(held)
    var layer := CanvasLayer.new()
    add_child(layer)
    menu = MENU.instantiate()
    layer.add_child(menu)
    menu.hide()
    menu.visibility_changed.connect(func(): held.visible = not menu.visible)
    var grouped := {}
    _build_pantry()
    for entry in menu.catalog:
        if HOLD.FOOD_IDS.has(entry.id):
            continue
        var category := str(menu.item_data(entry.id).category)
        if not grouped.has(category):
            grouped[category] = []
        grouped[category].append(entry)
    var row_z := 0.50
    for category in grouped:
        var entries: Array = grouped[category]
        var row_count := ceili(entries.size()/6.0)
        for row in row_count:
            _box(Vector3(0,0.72,row_z-row*1.0),Vector3(7.0,0.12,0.7),Color(0.30,0.25,0.19))
        var heading := Label3D.new()
        heading.text = str(category).to_upper()
        heading.font_size = 64
        heading.pixel_size = 0.01
        heading.position = Vector3(-4.0,1.65,row_z)
        heading.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        add_child(heading)
        for index in entries.size():
            var i: int = menu.catalog.find(entries[index])
            _spawn_pickup(i,Vector3(-2.75+(index%6)*1.1,0.83,row_z-floori(index/6.0)))
        row_z -= row_count+2.5
    _box(Vector3(0,-0.1,(row_z+5.0)*0.5),Vector3(18,0.2,absf(row_z)+15.0),Color(0.19,0.18,0.16))
    prompt = Label.new()
    prompt.position = Vector2(25,25)
    prompt.text = help_text
    prompt.add_theme_font_size_override("font_size",18)
    layer.add_child(prompt)
    var reticle := Label.new()
    reticle.text = "+"
    reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
    reticle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    reticle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    reticle.add_theme_font_size_override("font_size",20)
    layer.add_child(reticle)
    reticle.set_anchors_preset(Control.PRESET_CENTER)
    reticle.offset_left = -12
    reticle.offset_right = 12
    reticle.offset_top = -14
    reticle.offset_bottom = 14
    menu.visibility_changed.connect(func():
        prompt.visible = not menu.visible
        reticle.visible = not menu.visible
    )
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_pantry() -> void:
    _box(Vector3(0,SHELF_TOP-0.058,PANTRY_Z),Vector3(1.78,0.116,0.64),Color("#504431"))
    for x in [-0.76,0.76]:
        _box(Vector3(x,(SHELF_TOP-0.116)*0.5,PANTRY_Z),Vector3(0.09,SHELF_TOP-0.116,0.50),Color("#322d26"))
    _box(Vector3(0,1.36,PANTRY_Z-0.31),Vector3(1.78,0.43,0.06),Color("#393229"))
    _pantry_label("PANTRY  /  PICKUPS",Vector3(0,1.39,PANTRY_Z-0.275),0.0025,34)
    for index in PANTRY.size():
        var row: Array = PANTRY[index]
        var kind: int = menu.catalog.find_custom(func(e): return e.id == row[0])
        var x := (index-2)*0.31
        if kind >= 0:
            _spawn_pickup(kind,Vector3(x,SHELF_TOP+float(row[2]),PANTRY_Z),float(row[3]))
        _pantry_label(str(row[1]),Vector3(x,SHELF_TOP-0.050,PANTRY_Z+0.324),0.0018,20)

func _pantry_label(value: String, at: Vector3, pixels: float, font_px: int) -> void:
    var label := Label3D.new()
    label.text = value
    label.position = at
    label.font_size = font_px
    label.pixel_size = pixels
    label.modulate = Color("#d2c4a2")
    add_child(label)

func _spawn_pickup(i: int, pickup_position: Vector3, aim_y: float = 0.0) -> void:
    var entry: Dictionary = menu.catalog[i]
    var model: Node3D
    if not str(entry.scene).is_empty():
        model = (load(entry.scene) as PackedScene).instantiate() as Node3D
    else:
        model = Node3D.new()
        var sprite := Sprite3D.new()
        sprite.texture = preload("res://scripts/levels/crossroads_inventory_icons.gd").texture_for(entry.id, menu.item_data(entry.id).category)
        sprite.pixel_size = 0.003
        sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        model.add_child(sprite)
    add_child(model)
    if model.has_method("set_item_id"):
        model.call("set_item_id", str(entry.id))
    model.position = pickup_position
    objects.append({"node":model,"kind":i,"aim_y":aim_y})

func _box(pos: Vector3,dims: Vector3,color: Color) -> void:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dims
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mesh.material = mat
    instance.mesh = mesh
    instance.position = pos
    add_child(instance)

func _process(delta: float) -> void:
    if menu.visible:
        return
    var input := Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
    var direction := (camera.global_basis.x*input.x+camera.global_basis.z*input.y)
    direction.y = 0
    if direction.length()>0:
        player_pos += direction.normalized()*3.0*delta
        player_pos.x = clampf(player_pos.x,-7.5,7.5)
        player_pos.z = clampf(player_pos.z,-65.0,7.5)
        camera.position = player_pos
    held.update_view(delta, minf(input.length(), 1.0))
    var target := _target()
    prompt.text = help_text
    if not held.item_id.is_empty():
        var held_name := "Flashlight" if held.item_id == "flashlight" else str(menu.catalog[_catalog_index(held.item_id)].name)
        prompt.text += "\nHeld: "+held_name
    if target>=0:
        prompt.text += "\n[E] Pick up "+str(menu.catalog[objects[target].kind].name)

func _target() -> int:
    var best := -1
    var score := -1.0
    for i in objects.size():
        var p: Vector3 = objects[i].node.global_position + Vector3.UP*float(objects[i].aim_y)
        var diff := p-camera.global_position
        var d := diff.length()
        var alignment := diff.normalized().dot(-camera.global_basis.z)
        var candidate := alignment-d*0.003
        if d < 2.3 and alignment > 0.96 and candidate > score:
            best = i
            score = candidate
    return best

func _catalog_index(id: String) -> int:
    return menu.catalog.find_custom(func(e): return e.id == id)

func _hold_food() -> void:
    if selected_food < 0 or selected_food >= pantry_items.size():
        held.show_item("", "")
        return
    var id := pantry_items[selected_food]
    held.show_item(id, str(menu.catalog[_catalog_index(id)].scene))

func _pick_up_target() -> void:
    var target := _target()
    if target < 0:
        return
    var kind: int = objects[target].kind
    if not menu._pickup(kind):
        return
    var id: String = menu.catalog[kind].id
    if HOLD.FOOD_IDS.has(id):
        pantry_items.append(id)
        selected_food = pantry_items.size()-1
        _hold_food()
    objects[target].node.queue_free()
    objects.remove_at(target)

func _input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not menu.visible:
        yaw -= event.relative.x*0.003
        pitch = clampf(pitch-event.relative.y*0.003,-1.4,1.4)
        camera.rotation = Vector3(pitch,yaw,0)
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_TAB:
            menu.visible = not menu.visible
            held.visible = not menu.visible
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu.visible else Input.MOUSE_MODE_CAPTURED
            get_viewport().set_input_as_handled()
        elif event.keycode==KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        elif event.keycode==KEY_E and not menu.visible:
            _pick_up_target()
        elif event.keycode==KEY_Q and not menu.visible and not pantry_items.is_empty():
            selected_food = (selected_food+1)%pantry_items.size()
            _hold_food()
        elif event.keycode==KEY_H and not menu.visible:
            held.inspect = not held.inspect
        elif event.keycode==KEY_F and not menu.visible:
            if held.item_id == "flashlight":
                _hold_food()
            else:
                held.show_item("flashlight", "")
    if event is InputEventMouseButton and event.pressed and not menu.visible:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

