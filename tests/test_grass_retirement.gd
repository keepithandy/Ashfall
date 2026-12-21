extends SceneTree
# Exercise retirement without constructing or launching the game.
const COVERAGE = preload("res://scripts/environment/grass/grass_coverage.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var grass := COVERAGE.new()
    root.add_child(grass)
    grass.set_process(false)
    var first := Node3D.new()
    var child_a := Node3D.new()
    var child_b := Node3D.new()
    first.add_child(child_a)
    first.add_child(child_b)
    grass.add_child(first)
    var second := Node3D.new()
    grass.add_child(second)

    grass._retire_chunk(first)
    grass._retire_chunk(second)
    var ok := _expect(not first.visible and not second.visible,"Retired roots remain visible")
    ok = _expect(grass._retired_chunks.size()==2,"Retirement queue lost a root") and ok
    grass._drain_retired_chunk()
    ok = _expect(first.get_child_count()==2,"Retirement ran during the publication frame") and ok
    await process_frame
    await process_frame

    grass._drain_retired_chunk()
    ok = _expect(first.get_child_count()==1 and grass._retired_chunks.size()==2,"First drain did not release exactly one child") and ok
    await process_frame
    ok = _expect(not is_instance_valid(child_a),"First child was not freed") and ok
    grass._drain_retired_chunk()
    ok = _expect(first.get_child_count()==0 and grass._retired_chunks.size()==2,"Second drain did not release exactly one child") and ok
    await process_frame
    ok = _expect(not is_instance_valid(child_b),"Second child was not freed") and ok
    grass._drain_retired_chunk()
    ok = _expect(grass._retired_chunks.size()==1 and not first.is_inside_tree(),"Empty first root was not retired") and ok
    await process_frame
    ok = _expect(not is_instance_valid(first),"First root was not freed") and ok
    grass._drain_retired_chunk()
    ok = _expect(grass._retired_chunks.is_empty() and not second.is_inside_tree(),"Second root did not retire in order") and ok
    await process_frame
    ok = _expect(not is_instance_valid(second),"Second root was not freed") and ok
    grass._drain_retired_chunk()

    # A root freed by an external owner must not stall the queue.
    var abandoned := Node3D.new()
    grass.add_child(abandoned)
    grass._retire_chunk(abandoned)
    abandoned.free()
    await process_frame
    grass._drain_retired_chunk()
    ok = _expect(grass._retired_chunks.is_empty(),"Freed root stalled retirement") and ok

    # A full queue holds later builds until old renderer resources drain.
    for index in range(grass.MAX_RETIRED_CHUNKS):
        var retired := Node3D.new()
        retired.add_child(Node3D.new())
        grass.add_child(retired)
        grass._retire_chunk(retired)
    grass._signature = grass._config_key()
    grass._clock = -1000.0
    grass._pending.append(Vector2i.ZERO)
    grass._wanted[Vector2i.ZERO] = 0
    grass._process(0.0)
    ok = _expect(grass._pending.size()==1 and not grass._stream_busy,"Full retirement queue did not pause new builds") and ok
    while not grass._retired_chunks.is_empty():
        grass._drain_retired_chunk()
        await process_frame

    # Build a small synthetic chunk twice without a game scene or renderer
    # readback. The old node is hidden and queued when the replacement lands.
    grass.terrain_mode = 0
    grass.width = 16.0
    grass.depth = 16.0
    grass.density = 2
    grass.patch_variation = 0.0
    grass._reset()
    var id := Vector2i.ZERO
    grass._build_chunk(id,0)
    var original: Node3D = grass._chunks[id]["node"]
    grass._wanted[id] = 0
    await grass._build_chunk(id,0,true)
    var replacement: Node3D = grass._chunks[id]["node"]
    ok = _expect(replacement!=original and replacement.visible,"Replacement was not published") and ok
    ok = _expect(not original.visible and grass._retired_chunks.has(original),"Old tier was not hidden and queued") and ok
    while not grass._retired_chunks.is_empty():
        grass._drain_retired_chunk()
        await process_frame
    ok = _expect(not is_instance_valid(original) and is_instance_valid(replacement),"Retiring the old tier affected the replacement") and ok

    # A graphics settings reset may occur while retired batches are pending.
    var before_reset := Node3D.new()
    before_reset.add_child(Node3D.new())
    grass.add_child(before_reset)
    grass._retire_chunk(before_reset)
    grass._reset()
    ok = _expect(grass._retired_chunks.has(before_reset) and not before_reset.visible,"Reset lost track of a retired chunk") and ok
    while not grass._retired_chunks.is_empty():
        grass._drain_retired_chunk()
        await process_frame
    ok = _expect(not is_instance_valid(before_reset),"Reset left a retired chunk behind") and ok

    grass.free()
    print("ASHFALL_GRASS_RETIREMENT: ", "PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _expect(condition: bool, message: String) -> bool:
    if not condition:
        push_error(message)
    return condition
