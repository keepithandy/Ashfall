extends SceneTree
const COVERAGE = preload("res://scenes/nature/grass/ashfall_grass_coverage.tscn")
var grass
var camera
var capture_error := false
func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    if DisplayServer.get_name()=="headless":
        push_error("Grass comparison requires a graphical renderer")
        quit(1)
        return
    root.size = Vector2i(960,540)
    var world := Node3D.new()
    root.add_child(world)
    camera = Camera3D.new()
    world.add_child(camera)
    camera.position = Vector3(8,10,25)
    camera.look_at(Vector3(8,0,8))
    camera.current = true
    var light := DirectionalLight3D.new()
    world.add_child(light)
    light.rotation_degrees = Vector3(-60,-35,0)
    var environment := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.12,0.16,0.2)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.75,0.75,0.75)
    env.ambient_light_energy = 0.8
    environment.environment = env
    world.add_child(environment)
    grass = COVERAGE.instantiate()
    grass.terrain_mode = 0
    grass.width = 32.0
    grass.depth = 32.0
    grass.density = 32
    grass.patch_variation = 0.0
    grass.botanical_strength = 0.8
    grass.ground_integration = 0.0
    world.add_child(grass)
    grass.viewer_path = grass.get_path_to(camera)
    grass.set_process(false)
    grass._reset()
    var id := Vector2i.ZERO
    grass._build_chunk(id,0)
    await _capture("direct")
    grass._reset()
    # Optional fixture-only cap; the game keeps its normal adaptive policy.
    var cap_text := OS.get_environment("ASHFALL_GRASS_BATCH_LIMIT")
    if not cap_text.is_empty():
        if cap_text!="1024" and cap_text!="2048":
            push_error("ASHFALL_GRASS_BATCH_LIMIT must be 1024 or 2048")
            world.free()
            quit(1)
            return
        grass._stream_batch_capacity = int(cap_text)
        print("GRASS_CAPTURE requested_batch_limit=",cap_text)
    grass._wanted[id] = 0
    await grass._build_chunk(id,0,true)
    await _capture("streamed")
    world.free()
    quit(1 if capture_error else 0)
func _capture(label: String) -> void:
    for i in range(20):
        await process_frame
    await RenderingServer.frame_post_draw
    var im := root.get_texture().get_image()
    var directory := OS.get_environment("ASHFALL_GRASS_CAPTURE_DIR")
    if not directory.is_empty():
        var err := im.save_png(directory.path_join("grass-fixture-"+label+".png"))
        if err!=OK:
            capture_error = true
            push_error("Could not save grass fixture image: "+str(err))
    print("GRASS_CAPTURE ",label," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," stats=",JSON.stringify(grass.stats()))




