extends SceneTree
const COVERAGE = preload("res://scenes/nature/grass/ashfall_grass_coverage.tscn")
var grass
func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    if DisplayServer.get_name()=="headless":
        push_error("Mesh handoff capture requires a graphical renderer")
        quit(1)
        return
    var directory := OS.get_environment("ASHFALL_GRASS_CAPTURE_DIR")
    if directory.is_empty() or not DirAccess.dir_exists_absolute(directory):
        push_error("ASHFALL_GRASS_CAPTURE_DIR must name an existing directory")
        quit(1)
        return
    root.size = Vector2i(960,540)
    var world := Node3D.new()
    root.add_child(world)
    var camera := Camera3D.new()
    world.add_child(camera)
    camera.position = Vector3(8,8,22)
    camera.look_at(Vector3(8,0,8))
    camera.current = true
    var light := DirectionalLight3D.new()
    world.add_child(light)
    light.rotation_degrees = Vector3(-60,-35,0)
    var environment := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.22,0.25,0.27)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(1,1,1)
    env.ambient_light_energy = 1.0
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
    grass.wind_strength = 0.0
    world.add_child(grass)
    grass.viewer_path = grass.get_path_to(camera)
    grass.set_process(false)
    grass._reset()
    var id := Vector2i.ZERO
    var upgrading := OS.get_environment("ASHFALL_GRASS_UPGRADE")=="1"
    var initial_tier := 1 if upgrading else 0
    var target_tier := 0 if upgrading else 1
    grass._wanted[id] = initial_tier
    await grass._build_chunk(id,initial_tier,true)
    var old: Node3D = grass._chunks[id]["node"]
    await RenderingServer.frame_post_draw
    grass._wanted[id] = target_tier
    grass._build_chunk(id,target_tier,true)
    var captured := 0
    var completed := false
    var direction := "upgrade" if upgrading else "downgrade"
    for frame in range(3000):
        await process_frame
        var stage: Node3D = grass._stream_stage
        if is_instance_valid(stage) and (_has_partial(old) or _has_partial(stage)):
            await RenderingServer.frame_post_draw
            var label := "%02d" % captured
            var path := OS.get_environment("ASHFALL_GRASS_CAPTURE_DIR").path_join("mesh-pop-"+direction+"-"+label+".png")
            if root.get_texture().get_image().save_png(path)!=OK:
                push_error("Unable to save capture: "+path)
                quit(1)
                return
            print("MESH_POP frame=",label," old=",old.visible," stage=",stage.visible," old_visible=",_visible_count(old)," stage_visible=",_visible_count(stage))
            captured += 1
        if not grass._stream_busy:
            await RenderingServer.frame_post_draw
            var path := OS.get_environment("ASHFALL_GRASS_CAPTURE_DIR").path_join("mesh-pop-"+direction+"-final.png")
            if root.get_texture().get_image().save_png(path)!=OK:
                push_error("Unable to save capture: "+path)
                quit(1)
                return
            print("MESH_POP final old=",is_instance_valid(old) and old.visible," new=",grass._chunks[id]["node"].visible)
            completed = true
            break
    if captured==0 or not completed:
        push_error("Transition capture did not complete")
        quit(1)
        return
    world.free()
    quit(0)
func _has_partial(chunk: Node3D) -> bool:
    for section in chunk.get_children():
        for batch in section.get_children():
            if batch is MultiMeshInstance3D and batch.multimesh!=null and batch.multimesh.visible_instance_count>=0:
                return true
    return false
func _visible_count(chunk: Node3D) -> int:
    var count := 0
    for section in chunk.get_children():
        for batch in section.get_children():
            if batch is MultiMeshInstance3D and batch.multimesh!=null and batch.name!="GroundLitter":
                count += batch.multimesh.instance_count if batch.multimesh.visible_instance_count<0 else batch.multimesh.visible_instance_count
    return count


