extends Camera3D
## Asset-only fly camera, no project input action changes.
func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        rotation.y -= event.relative.x*0.002
        rotation.x = clampf(rotation.x-event.relative.y*0.002,-1.45,1.45)
    if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _process(delta: float) -> void:
    var axis := Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0.0,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
    var speed := 14.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 4.0
    position += Basis(Vector3.UP,rotation.y)*axis.normalized()*speed*delta
    position.y += (float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q)))*speed*delta
    position.y = maxf(position.y,0.25)
