extends SceneTree
## Controlled art review, independent of full Crossroads startup.
const STAMP = preload("res://scenes/nature/ashfall_ground_detail.tscn")
const LABELS := ["mud","tire","puddle","cracks","leaves","moss","gravel","concrete","bottles","cans","paper","bricks","boards","mixed"]
var failed := false
var records: Array[Dictionary] = []

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var output := OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if output.is_empty() or DisplayServer.get_name()=="headless":
        push_error("ER-02 needs real rendering and output directory")
        quit(1)
        return
    if DirAccess.make_dir_recursive_absolute(output)!=OK:
        quit(1)
        return
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    var stage := Node3D.new()
    root.add_child(stage)
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.035,0.044,0.065)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.48,0.53,0.60)
    env.ambient_light_energy = 0.32
    env_node.environment = env
    stage.add_child(env_node)
    var moon := DirectionalLight3D.new()
    moon.rotation_degrees = Vector3(-37,-35,0)
    moon.light_color = Color(0.66,0.76,1.0)
    moon.light_energy = 0.45
    stage.add_child(moon)
    var camera := Camera3D.new()
    camera.position = Vector3(0,1.65,3.0)
    camera.fov = 65
    stage.add_child(camera)
    camera.look_at(Vector3.ZERO)
    camera.make_current()
    var torch := SpotLight3D.new()
    torch.light_energy = 3.0
    torch.light_color = Color(1.0,0.94,0.82)
    torch.spot_range = 12.0
    torch.spot_angle = 38.0
    camera.add_child(torch)
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(12,12)
    ground.mesh = plane
    var soil := StandardMaterial3D.new()
    soil.albedo_color = Color(0.19,0.16,0.12)
    soil.roughness = 0.95
    stage.add_child(ground)
    var concrete = preload("res://assets/materials/shared/concrete.tres")
    var stamp := STAMP.instantiate() as Node3D
    stage.add_child(stamp)
    for i in range(LABELS.size()):
        ground.material_override = concrete if i in [3,5,7,8,9,10,11,12,13] else soil
        stamp.set("preset",i)
        if not stamp.has_node("GroundDetailVisual"):
            push_error("ER-02 missing preset "+LABELS[i])
            failed = true
            continue
        for lit in [false,true]:
            torch.visible = lit
            for frame in range(3):
                await RenderingServer.frame_post_draw
            var label: String = LABELS[i]+("-torch" if lit else "-moon")
            var shot := root.get_texture().get_image()
            if shot==null or shot.is_empty() or shot.save_png(output.path_join(label+".png"))!=OK:
                push_error("ER-02 failed capture "+label)
                failed = true
                continue
            records.append({"view":label,"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)})
    var manifest := FileAccess.open(output.path_join("er02-review.json"),FileAccess.WRITE)
    if manifest==null:
        quit(1)
        return
    manifest.store_string(JSON.stringify({"revision":OS.get_environment("ASHFALL_REVIEW_REVISION"),"renderer":RenderingServer.get_current_rendering_method(),"scope":"isolated controlled lighting; not gameplay benchmark","views":records},"  "))
    manifest.close()
    if failed or records.size()!=28:
        quit(1)
        return
    print("ASHFALL_ER02_REVIEW: PASS views=",records.size())
    quit(0)
