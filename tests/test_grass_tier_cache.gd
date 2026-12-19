extends SceneTree
const GRASS = preload("res://scripts/environment/grass/grass_coverage.gd")
var ok := true
func _initialize() -> void:
    call_deferred("_run")
func _run() -> void:
    var grass := GRASS.new()
    root.add_child(grass)
    grass.set_process(false)
    grass.terrain_mode = 0
    grass.width = 64.0
    grass.depth = 64.0
    grass.density = 8
    grass.botanical_strength = 0.8
    grass.ground_integration = 0.0
    grass.build_budget_ms = 100.0
    grass._reset()
    var id := Vector2i.ZERO
    grass._wanted[id] = 0
    await grass._build_chunk(id,0,true)
    var first: Node3D = grass._chunks[id]["node"]
    grass._wanted[id] = 1
    await grass._build_chunk(id,1,true)
    var lower: Node3D = grass._chunks[id]["node"]
    _expect(not first.visible and grass._cached_tier.get("node")==first,"Old tier was not cached hidden")
    var uploads: int = grass.stats()["submission_count"]
    grass._wanted[id] = 0
    await grass._build_chunk(id,0,true)
    _expect(grass._chunks[id]["node"]==first and first.visible,"Reverse did not reuse the original tier")
    _expect(int(grass.stats()["submission_count"])==uploads,"Reverse submitted another instance buffer")
    _expect(int(grass.stats()["cached_tier_reuses"])==1,"Reuse counter did not advance")
    _expect(grass._cached_tier.get("node")==lower and not lower.visible,"Replaced tier was not retained")
    # Cancellation of a cache hit must restore the current tier and discard
    # the partially switched stage, without new buffer submissions.
    grass._wanted[id] = 1
    grass._build_chunk(id,1,true)
    var saw := false
    for frame in range(30):
        await process_frame
        if is_instance_valid(grass._stream_stage) and _partial(first):
            saw = true
            grass._wanted[id] = 0
            break
    for frame in range(4):
        await process_frame
    _expect(saw and not grass._stream_busy,"Cached handoff cancellation did not complete")
    _expect(grass._chunks[id]["node"]==first and first.visible,"Cancellation failed to restore the current tier")
    _expect(not is_instance_valid(grass._stream_stage) and grass._cached_tier.is_empty(),"Cancellation retained the staged cache")
    _expect(not _partial(first),"Cancellation left the current tier partially hidden")
    _expect(int(grass.stats()["submission_count"])==uploads,"Cancelled cache hit submitted a buffer")
    # Rebuild and verify a cache entry is invalidated by chunk eviction.
    grass._wanted[id] = 1
    await grass._build_chunk(id,1,true)
    _expect(not grass._cached_tier.is_empty(),"Rebuild did not cache the previous tier")
    grass._drop(id)
    _expect(grass._cached_tier.is_empty() and not grass._chunks.has(id),"Eviction retained cached tier")
    # Expiry and reset invalidate the cached entry too.
    grass._wanted[id] = 0
    await grass._build_chunk(id,0,true)
    grass._wanted[id] = 1
    await grass._build_chunk(id,1,true)
    grass._clock = -100.0
    grass._signature = grass._config_key()
    grass._process(3.1)
    _expect(grass._cached_tier.is_empty(),"Cache did not expire")
    grass._wanted[id] = 0
    await grass._build_chunk(id,0,true)
    _expect(not grass._cached_tier.is_empty(),"No tier cached before reset")
    var current: Node3D = grass._chunks[id]["node"]
    grass._wanted[id] = 1
    grass._build_chunk(id,1,true)
    var reset_during_hit := false
    for frame in range(30):
        await process_frame
        if is_instance_valid(grass._stream_stage) and _partial(current):
            grass._reset()
            reset_during_hit = true
            break
    for frame in range(4):
        await process_frame
    _expect(reset_during_hit and not grass._stream_busy,"Reset did not cancel cached handoff")
    _expect(grass._cached_tier.is_empty() and grass._chunks.is_empty() and not is_instance_valid(grass._stream_stage),"Reset retained cached state")
    grass.free()
    print("GRASS_TIER_CACHE: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)
func _partial(chunk: Node3D) -> bool:
    for section in chunk.get_children():
        for batch in section.get_children():
            if batch is MultiMeshInstance3D and batch.multimesh!=null and batch.multimesh.visible_instance_count>=0:
                return true
    return false
func _expect(condition: bool,message: String) -> void:
    if not condition:
        ok = false
        push_error(message)

