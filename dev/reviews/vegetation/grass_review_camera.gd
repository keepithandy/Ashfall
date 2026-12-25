extends Camera3D
## Asset-only review controls. Does not change project input actions.
## F5 daylight/night, F6 interaction toggle, F7 10-second frame sample.
var _grass: Node3D
var _light: DirectionalLight3D
var _env: Environment
var _night := false
var _samples: Array[float] = []
var _sample_left := 0.0

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _grass = get_node("../AshfallGrassCoverage") as Node3D
    _light = get_node("../Sun") as DirectionalLight3D
    var world := get_node("../WorldEnvironment") as WorldEnvironment
    _env = world.environment.duplicate() as Environment
    world.environment = _env
    print("GRASS REVIEW: WASD move, Shift sprint, C crouch gait, Q/E elevation; F5 moonlight, F6 interaction, F7 frame sample; Escape releases mouse.")

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        rotation.y -= event.relative.x*0.002
        rotation.x = clampf(rotation.x-event.relative.y*0.002,-1.45,1.45)
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_ESCAPE:
                Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
            KEY_F5:
                _night = not _night
                _light.light_color = Color(0.78,0.84,0.95) if _night else Color(0.91,0.92,0.85)
                _light.light_energy = 0.18 if _night else 0.85
                _env.ambient_light_color = Color(0.65,0.72,0.84) if _night else Color(0.65,0.72,0.82)
                _env.ambient_light_energy = 0.035 if _night else 0.55
                _env.background_color = Color(0.004,0.006,0.012) if _night else Color(0.28,0.33,0.37)
                print("GRASS REVIEW NIGHT: ",_night)
            KEY_F6:
                _grass.set("interaction_enabled",not bool(_grass.get("interaction_enabled")))
                print("GRASS REVIEW INTERACTION: ",_grass.get("interaction_enabled"))
            KEY_F7:
                _samples.clear()
                _sample_left = 10.0
                print("GRASS REVIEW FRAME SAMPLE START")
    if event is InputEventMouseButton and event.pressed:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(delta: float) -> void:
    var axis := Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0.0,float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
    var crouch := Input.is_physical_key_pressed(KEY_C)
    var sprint := Input.is_physical_key_pressed(KEY_SHIFT) and not crouch
    var speed := 2.0 if crouch else (6.0 if sprint else 4.0)
    var before := global_position
    position += Basis(Vector3.UP,rotation.y)*axis.normalized()*speed*delta
    position.y += (float(Input.is_physical_key_pressed(KEY_E))-float(Input.is_physical_key_pressed(KEY_Q)))*speed*delta
    position.y = maxf(position.y,0.25)
    # Asset-only external source: emulate feet on the plane, stop influence
    # while flying above ordinary eye height. No actual gameplay controller.
    var feet := Vector3(global_position.x,0.0,global_position.z)
    var gait := 2 if crouch else (1 if sprint else 0)
    if _grass!=null:
        _grass.call("submit_vegetation_sample",feet,(global_position-before)/maxf(delta,0.00001),gait,global_position.y<=2.0,delta)
    if _sample_left>0.0:
        _sample_left -= delta
        _samples.append(delta*1000.0)
        if _sample_left<=0.0:
            _samples.sort()
            var p95 := float(_samples[ceili(_samples.size()*0.95)-1])
            var median := float(_samples[floori(float(_samples.size())/2.0)])
            print("GRASS REVIEW FRAME SAMPLE ",JSON.stringify({"frames":_samples.size(),"median_ms":median,"p95_ms":p95,"night":_night,"interaction":_grass.get("interaction_enabled"),"resolution":str(get_viewport().get_visible_rect().size),"grass":_grass.call("stats")}))
