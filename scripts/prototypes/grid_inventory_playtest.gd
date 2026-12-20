extends Control
## Standalone inventory experiment. Food images are rendered from shipping scenes.
const COLS := 8
const ROWS := 6
const CELL := 72.0
const GRID_ORIGIN := Vector2(70,185)
const IVORY := Color(0.88,0.85,0.76)
const FOOD := [
    {"name":"Canned beans","scene":"res://scenes/food/canned_beans.tscn","size":Vector2i(1,2)},
    {"name":"Canned meat","scene":"res://scenes/food/canned_meat.tscn","size":Vector2i(2,1)},
    {"name":"Instant noodles","scene":"res://scenes/food/instant_noodles.tscn","size":Vector2i(2,1)},
    {"name":"Juice carton","scene":"res://scenes/food/juice_carton.tscn","size":Vector2i(1,2)}
]
var items: Array[Dictionary] = []
var selected := -1
var holding := false
var pointer_offset := Vector2i.ZERO
var status: Label
var detail: Label

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    var title := _label("I N V E N T O R Y",30,Vector2(70,34))
    add_child(title)
    add_child(_label("PICK UP",17,Vector2(70,110)))
    for i in FOOD.size():
        var b := Button.new()
        b.text = "+ "+str(FOOD[i].name)
        b.position = Vector2(180+i*170,100)
        b.size = Vector2(160,38)
        b.pressed.connect(_pickup.bind(i))
        add_child(b)
    detail = _label("Select an item",22,Vector2(720,235))
    add_child(detail)
    status = _label("Pick up an item above. Drag to move; press R to rotate.",16,Vector2(70,655))
    add_child(status)
    var back := Button.new()
    back.text = "Quit playtest"
    back.position = Vector2(1030,635)
    back.pressed.connect(get_tree().quit)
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

func _pickup(kind: int) -> void:
    var dims: Vector2i = FOOD[kind].size
    for y in ROWS:
        for x in COLS:
            var pos := Vector2i(x,y)
            if _fits(pos,dims):
                var image := _model_preview(FOOD[kind].scene)
                add_child(image)
                items.append({"kind":kind,"pos":pos,"size":dims,"image":image,"rotated":false})
                selected = items.size()-1
                _refresh()
                status.text = "Picked up "+str(FOOD[kind].name)+". Drag to move; R rotates."
                return
    status.text = "No room for "+str(FOOD[kind].name)+"."

func _model_preview(path: String) -> SubViewportContainer:
    var container := SubViewportContainer.new()
    container.mouse_filter = Control.MOUSE_FILTER_IGNORE
    container.stretch = true
    var view := SubViewport.new()
    view.transparent_bg = true
    view.size = Vector2i(256,256)
    view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    container.add_child(view)
    var world := Node3D.new()
    view.add_child(world)
    var model := (load(path) as PackedScene).instantiate() as Node3D
    world.add_child(model)
    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 0.28
    camera.position = Vector3(0.18,0.15,0.28)
    world.add_child(camera)
    camera.rotation = Vector3(-0.42,0.57,0)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-45,-35,0)
    light.light_energy = 2.0
    world.add_child(light)
    return container

func _refresh() -> void:
    for item in items:
        var c: Control = item.image
        c.position = GRID_ORIGIN+Vector2(item.pos)*CELL
        c.size = Vector2(item.size)*CELL
        var model := c.get_child(0).get_child(0).get_child(0) as Node3D
        model.rotation.z = PI/2.0 if item.rotated else 0.0
    if selected>=0:
        var item := items[selected]
        detail.text = str(FOOD[item.kind].name)+"\n\nDrag to arrange\nR  Rotate"
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        var cell := Vector2i(floori((event.position.x-GRID_ORIGIN.x)/CELL),floori((event.position.y-GRID_ORIGIN.y)/CELL))
        if event.pressed:
            for i in range(items.size()-1,-1,-1):
                if Rect2i(items[i].pos,items[i].size).has_point(cell):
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

