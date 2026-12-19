extends SceneTree
# Isolated renderer comparison; no game scene is loaded.
const GRASS = preload("res://scripts/environment/grass/grass_coverage.gd")
var world: Node3D
var camera: Camera3D
func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    if DisplayServer.get_name()=="headless":
        push_error("Tier reversal comparison requires a graphical renderer")
        quit(1)
        return
    root.size = Vector2i(960,540)
    world = Node3D.new()
    root.add_child(world)
    camera = Camera3D.new()
    world.add_child(camera)
    camera.position = Vector3(8,10,25)
    camera.look_at(Vector3(8,0,8))
    camera.current = true
    var light := DirectionalLight3D.new()
    world.add_child(light)
    light.rotation_degrees = Vector3(-60,-35,0)
    var uncached := await _measure(false)
    var cached := await _measure(true)
    world.free()
    if not uncached or not cached:
        push_error("Reversal comparison did not exercise both paths")
        quit(1)
        return
    print("GRASS_REVERSAL: PASS")
    quit(0)
func _measure(reuse: bool) -> bool:
    var grass := GRASS.new()
    grass.terrain_mode = 0
    grass.width = 32.0
    grass.depth = 32.0
    grass.density = 32
    grass.patch_variation = 0.0
    grass.botanical_strength = 0.8
    grass.ground_integration = 0.0
    grass.build_budget_ms = 3.0
    world.add_child(grass)
    grass.viewer_path = grass.get_path_to(camera)
    grass.set_process(false)
    grass._reset()
    var id := Vector2i.ZERO
    grass._wanted[id] = 0
    await grass._build_chunk(id,0,true)
    grass._wanted[id] = 1
    await grass._build_chunk(id,1,true)
    if not reuse:
        grass._discard_cached_tier()
    var before: int = grass.stats()["submission_count"]
    var start := Time.get_ticks_usec()
    grass._wanted[id] = 0
    await grass._build_chunk(id,0,true)
    var elapsed := float(Time.get_ticks_usec()-start)/1000.0
    var stats: Dictionary = grass.stats()
    var submissions := int(stats["submission_count"])-before
    for i in range(20):
        await process_frame
    await RenderingServer.frame_post_draw
    # This flat fixture disables litter. Its 3D transform plus custom data
    # uses 16 float32 values per submitted grass root.
    var payload := int(stats["instances"])*64 if submissions>0 else 0
    print("GRASS_REVERSAL mode=","cached" if reuse else "uncached"," submissions=",submissions," payload_bytes=",payload," roots=",stats["instances"]," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," elapsed_ms=",elapsed)
    var ok := int(stats["instances"])==8192 and (submissions==0 and int(stats["cached_tier_reuses"])==1 if reuse else submissions>0)
    grass.free()
    return ok

