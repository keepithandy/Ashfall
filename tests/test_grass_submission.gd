extends SceneTree
# Synthetic streamer test. No game scene or GPU readback is required.
const GRASS = preload("res://scripts/environment/grass/grass_coverage.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var grass := GRASS.new()
    root.add_child(grass)
    grass.set_process(false)
    grass.terrain_mode = 0
    grass.width = 8.0
    grass.depth = 8.0
    grass.density = 4
    grass.patch_variation = 0.0
    grass.ground_integration = 0.0
    grass._reset()
    var id := Vector2i.ZERO
    grass._build_chunk(id,0)
    var original: Node3D = grass._chunks[id]["node"]
    var prior_submissions: int = grass.stats()["submission_count"]
    # A preceding direct submission in this frame must also force a wait,
    # even when the elapsed-time budget is deliberately very large.
    grass.build_budget_ms = 100000.0
    grass._wanted[id] = 1
    grass._build_chunk(id,1,true)
    var ok := _expect(int(grass.stats()["submission_deferred_count"])==1,"Same-frame submission was not deferred")
    ok = _expect(int(grass.stats()["submission_count"])==prior_submissions,"Same-frame submission was not held") and ok
    grass._wanted.clear()
    for frame in range(4):
        await process_frame
    ok = _expect(not grass._stream_busy and grass._chunks[id]["node"]==original,"Same-frame cancellation displaced the old tier") and ok

    var prior_deferrals: int = grass.stats()["submission_deferred_count"]
    grass.build_budget_ms = 0.0
    grass._wanted[id] = 1
    grass._build_chunk(id,1,true)

    # Cancel after packing, exactly while a budget-limited submission waits.
    var saw_deferred := false
    for frame in range(3000):
        await process_frame
        if int(grass.stats()["submission_deferred_count"])>prior_deferrals:
            saw_deferred = true
            grass._wanted.clear()
            break
        if not grass._stream_busy:
            break
    ok = _expect(saw_deferred,"Submission checkpoint was not reached") and ok
    for frame in range(4):
        await process_frame
    ok = _expect(not grass._stream_busy,"Cancelled submission did not stop") and ok
    ok = _expect(grass._chunks[id]["node"]==original and original.visible,"Cancellation displaced the old tier") and ok
    ok = _expect(int(grass.stats()["submission_count"])==prior_submissions,"Cancelled batch was submitted") and ok

    # A complete streamed build should submit at most one grass buffer in
    # each observed frame. The runtime limit remains 1,024 instances.
    grass._wanted[id] = 0
    grass._build_chunk(id,0,true)
    var last_count: int = grass.stats()["submission_count"]
    var saw_submission := false
    for frame in range(3000):
        await process_frame
        var count: int = grass.stats()["submission_count"]
        ok = _expect(count-last_count<=1,"Multiple grass buffers submitted in one frame") and ok
        if count>last_count:
            saw_submission = true
        last_count = count
        if not grass._stream_busy:
            break
    ok = _expect(saw_submission and not grass._stream_busy,"Streamed build failed to finish") and ok
    ok = _expect(last_count-prior_submissions==int(grass._chunks[id]["batches"]),"Submission count differs from published batches") and ok
    ok = _expect(int(grass.stats()["submission_max_bytes"])<=1024*16*4,"Streamed buffer exceeded the byte bound") and ok

    # Reset while a packed batch is waiting. The suspended build must
    # discard its staged node and leave the new generation idle.
    var before_reset_deferrals: int = grass.stats()["submission_deferred_count"]
    grass._wanted[id] = 1
    grass._build_chunk(id,1,true)
    var reset_while_waiting := false
    for frame in range(3000):
        await process_frame
        if int(grass.stats()["submission_deferred_count"])>before_reset_deferrals:
            grass._reset()
            reset_while_waiting = true
            break
        if not grass._stream_busy:
            break
    for frame in range(4):
        await process_frame
    ok = _expect(reset_while_waiting and not grass._stream_busy and grass._chunks.is_empty(),"Reset retained a waiting submission") and ok
    var reset_stats: Dictionary = grass.stats()
    ok = _expect(int(reset_stats["submission_count"])==0 and int(reset_stats["submission_deferred_count"])==0,"Reset retained submission counters") and ok
    while not grass._retired_chunks.is_empty():
        grass._drain_retired_chunk()
        await process_frame
    for child in grass.get_children():
        ok = _expect(not (child is MultiMeshInstance3D),"Reset left a staged or retired chunk") and ok

    # Exercise the full 1,024-instance payload bound in a dense synthetic
    # chunk, including several submissions in each spatial section.
    grass.width = 32.0
    grass.depth = 32.0
    grass.density = 48
    grass.build_budget_ms = 100000.0
    grass._reset()
    grass._wanted[id] = 0
    var dense_previous := 0
    grass._build_chunk(id,0,true)
    for frame in range(3000):
        await process_frame
        var count: int = grass.stats()["submission_count"]
        ok = _expect(count-dense_previous<=1,"Dense build submitted multiple grass buffers in one frame") and ok
        dense_previous = count
        if not grass._stream_busy:
            break
    ok = _expect(not grass._stream_busy and grass._chunks.has(id),"Dense streamed build failed to finish") and ok
    if grass._chunks.has(id):
        ok = _expect(int(grass._chunks[id]["count"])==16*16*48,"Dense build lost roots") and ok
        ok = _expect(int(grass._chunks[id]["batches"])==12 and dense_previous==12,"Dense build produced an unexpected batch count") and ok
    ok = _expect(int(grass.stats()["submission_max_bytes"])==1024*16*4,"Dense build did not exercise the maximum buffer size") and ok
    grass.free()
    print("ASHFALL_GRASS_SUBMISSION: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _expect(condition: bool,message: String) -> bool:
    if not condition:
        push_error(message)
    return condition
