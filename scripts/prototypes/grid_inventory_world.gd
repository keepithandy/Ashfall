extends Node3D
const MENU = preload("res://scenes/prototypes/grid_inventory_playtest.tscn")
const INVENTORY = preload("res://scripts/prototypes/grid_inventory_playtest.gd")
var menu: Control
var camera: Camera3D
var prompt: Label
var objects: Array[Dictionary] = []
var yaw := 0.0
var pitch := 0.0
var player_pos := Vector3(0,1.65,4.0)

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
    _box(Vector3(0,-0.1,0),Vector3(12,0.2,12),Color(0.19,0.18,0.16))
    _box(Vector3(0,0.72,0),Vector3(5,0.12,1.3),Color(0.30,0.25,0.19))
    camera = Camera3D.new()
    add_child(camera)
    camera.position = player_pos
    for i in INVENTORY.FOOD.size():
        var model := (load(INVENTORY.FOOD[i].scene) as PackedScene).instantiate() as Node3D
        add_child(model)
        model.position = Vector3(-1.3+i*0.85,0.83,0)
        objects.append({"node":model,"kind":i})
    var layer := CanvasLayer.new()
    add_child(layer)
    prompt = Label.new()
    prompt.position = Vector2(25,25)
    prompt.text = "WASD Move   Mouse Look   E Pick up   Tab Inventory   Esc Release mouse"
    prompt.add_theme_font_size_override("font_size",18)
    layer.add_child(prompt)
    menu = MENU.instantiate()
    layer.add_child(menu)
    menu.hide()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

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
        player_pos.x = clampf(player_pos.x,-5.5,5.5)
        player_pos.z = clampf(player_pos.z,-5.5,5.5)
        camera.position = player_pos
    var target := _target()
    prompt.text = "WASD Move   Mouse Look   E Pick up   Tab Inventory   Esc Release mouse"
    if target>=0:
        prompt.text += "\n[E] Pick up "+str(INVENTORY.FOOD[objects[target].kind].name)

func _target() -> int:
    var best := -1
    var distance := 2.3
    for i in objects.size():
        var p: Vector3 = objects[i].node.global_position
        var diff := p-camera.global_position
        var d := diff.length()
        if d<distance and diff.normalized().dot(-camera.global_basis.z)>0.94:
            best = i
            distance = d
    return best

func _input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and not menu.visible:
        yaw -= event.relative.x*0.003
        pitch = clampf(pitch-event.relative.y*0.003,-1.4,1.4)
        camera.rotation = Vector3(pitch,yaw,0)
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_TAB:
            menu.visible = not menu.visible
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu.visible else Input.MOUSE_MODE_CAPTURED
            get_viewport().set_input_as_handled()
        elif event.keycode==KEY_ESCAPE:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        elif event.keycode==KEY_E and not menu.visible:
            var target := _target()
            if target>=0 and menu._pickup(objects[target].kind):
                objects[target].node.queue_free()
                objects.remove_at(target)
    if event is InputEventMouseButton and event.pressed and not menu.visible:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

