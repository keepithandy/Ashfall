extends CanvasLayer
## Orthographic workbench. Instantiate the same editable scenes as the live kit.
signal equip_requested(id: String)

const Tools = preload("res://dev/labs/equipment/field_tools.gd")
const Style = preload("res://dev/shared/lab_style.gd")
const NAMES := ["Compass","Radio","UV lamp","Lantern","Flare","Decoy","Water"]
var index := 0
var camera := Camera3D.new()
var pivot := Node3D.new()
var buttons: Array[Button] = []
var caption := Style.label("",18,Style.GOLD)
var zoom := 1.0
var yaw := 0.0
var pitch := 0.0
var span := 0.0
var previous_mouse: Input.MouseMode
var item: Node3D

func _ready() -> void:
    name = "Isolate"
    layer = 100
    process_mode = PROCESS_MODE_ALWAYS
    previous_mouse = Input.mouse_mode
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    get_tree().paused = true
    var screen := SubViewportContainer.new()
    screen.stretch = true
    screen.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(screen)
    screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var view := SubViewport.new()
    view.own_world_3d = true
    view.gui_disable_input = true
    view.msaa_3d = Viewport.MSAA_4X
    screen.add_child(view)
    view.add_child(pivot)
    view.add_child(camera)
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.position.z = 1
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("#212b30")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("#e4eeff")
    env.ambient_light_energy = 0.47
    camera.environment = env
    for direction in [Vector3(-0.78,-0.65,0),Vector3(-0.32,2.35,0)]:
        var light := DirectionalLight3D.new()
        light.rotation = direction
        light.light_energy = 1.05 if direction.y < 0 else 0.64
        view.add_child(light)
    var row := HBoxContainer.new()
    add_child(row)
    row.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    row.offset_top = 24
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    for i in NAMES.size():
        var button := Style.button(NAMES[i],select.bind(i))
        button.toggle_mode = true
        button.focus_mode = Control.FOCUS_NONE
        button.add_theme_color_override("font_pressed_color",Style.INK)
        row.add_child(button)
        buttons.append(button)
    var footer := VBoxContainer.new()
    add_child(footer)
    footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
    footer.offset_bottom = -18
    footer.add_child(caption)
    caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var help := Style.label("Drag   Rotate      Wheel   Zoom      ← / →   Item      F   Front      R   Reset view      Enter   Equip      O / Esc   Return",17)
    help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    footer.add_child(help)
    select(index)

func select(slot: int) -> void:
    index = posmod(slot,Tools.ITEMS.size())
    for i in buttons.size():
        buttons[i].set_pressed_no_signal(i == index)
    if item:
        pivot.remove_child(item)
        item.queue_free()
    var id: String = Tools.ITEMS.keys()[index]
    item = Tools.build(id)
    pivot.add_child(item)
    var bounds := AABB()
    for mesh in item.find_children("*","MeshInstance3D",true,false):
        var box: AABB = (pivot.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
        bounds = bounds.merge(box)
    item.position = -bounds.get_center()
    span = bounds.get_longest_axis_size() * 1.76
    caption.text = "%02d / %02d     %s" % [index+1,buttons.size(),item.scene_file_path.get_file()]
    if id == "water":
        caption.text += "     ·     W   Water state   /   Water"
    _reset(false)

func _reset(front: bool) -> void:
    zoom = 1.0
    yaw = 0.0 if front or index == 0 else -PI/4
    pitch = 0.0 if front else 0.61548
    if index == 0:
        pitch = PI/2 if front else 1.12
    if Tools.ITEMS.keys()[index] == "radio":
        yaw = 0.0 if front else 0.47
        pitch = 0.0 if front else 0.26
        zoom = 1.20
    if Tools.ITEMS.keys()[index] == "water" and not front:
        pitch = 0.24
        yaw = -0.24
        zoom = 1.18
    if Tools.ITEMS.keys()[index] == "uv_light":
        yaw = PI/2 if front else 2.32
    _pose()

func _pose() -> void:
    camera.size = span / zoom
    pivot.basis = Basis(Vector3.RIGHT,pitch) * Basis(Vector3.UP,yaw)

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.physical_keycode if event.physical_keycode else event.keycode:
            KEY_LEFT: select(index-1)
            KEY_RIGHT, KEY_G: select(index+1)
            KEY_W:
                if item.has_method("set_item_id"):
                    var states := ["water","empty_bottle","untreated_water","potable_water"]
                    var next: String = states[(states.find(item.item_id)+1)%states.size()]
                    item.set_item_id(next)
                    caption.text = caption.text.get_slice("   /   ",0) + "   /   " + next.capitalize()
            KEY_R: _reset(false)
            KEY_F: _reset(true)
            KEY_O, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER:
                if event.keycode in [KEY_ENTER,KEY_KP_ENTER] or event.physical_keycode in [KEY_ENTER,KEY_KP_ENTER]:
                    equip_requested.emit(Tools.ITEMS.keys()[index])
                Input.mouse_mode = previous_mouse
                get_tree().paused = false
                queue_free()
            _: pass
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
        yaw += event.relative.x * 0.01
        pitch -= event.relative.y * 0.01
        _pose()
    elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
        zoom = clampf(zoom * (1.12 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1/1.12),0.5,3.0)
        _pose()
        get_viewport().set_input_as_handled()
