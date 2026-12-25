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
    # each observed frame. The runtime limit remains 2,048 instances.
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
    ok = _expect(int(grass.stats()["submission_max_bytes"])<=2048*GRASS.GRASS_INSTANCE_FLOATS*4,"Streamed buffer exceeded the byte bound") and ok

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

    # Exercise the full 2,048-instance payload bound in a dense synthetic
    # chunk, including several submissions in each spatial section.
    grass.width = 32.0
    grass.depth = 32.0
    grass.density = 48
    grass.build_budget_ms = 100000.0
    grass._reset()
    grass._wanted[id] = 0
    grass._build_chunk(id,0,true)
    var dense_previous: int = grass.stats()["submission_count"]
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
        ok = _expect(int(grass._chunks[id]["batches"])==6 and dense_previous==6,"Dense build produced an unexpected batch count") and ok
    ok = _expect(int(grass.stats()["submission_max_bytes"])==2048*GRASS.GRASS_INSTANCE_FLOATS*4,"Dense build did not exercise the maximum buffer size") and ok

    # Slow calls that already submit a small buffer cannot benefit from
    # splitting, and should not increase draw calls for later dense chunks.
    grass.build_budget_ms = 2.0
    grass._record_stream_submission(3.0,1024)
    grass._record_stream_submission(3.0,64)
    ok = _expect(int(grass.stats()["stream_batch_capacity"])==2048,"Slow small buffers reduced the batch limit") and ok
    grass._record_stream_submission(3.0,2048)
    grass._record_stream_submission(3.0,1024)
    grass._record_stream_submission(3.0,2048)
    ok = _expect(int(grass.stats()["stream_batch_capacity"])==2048,"Slow small buffer did not break the large-buffer streak") and ok
    grass._record_stream_submission(1.0,1024)

    # A single outlier must not change the limit. Two expensive CPU calls
    # halve future batches; 64 inexpensive calls restore the original limit.
    grass.build_budget_ms = 2.0
    grass._record_stream_submission(3.0,2048)
    ok = _expect(int(grass.stats()["stream_batch_capacity"])==2048,"One slow call changed the batch limit") and ok
    grass._record_stream_submission(1.0,1024)
    grass._record_stream_submission(3.0,2048)
    ok = _expect(int(grass.stats()["stream_batch_capacity"])==2048,"A nonconsecutive slow call changed the limit") and ok
    grass._record_stream_submission(3.0,2048)
    ok = _expect(int(grass.stats()["stream_batch_capacity"])==1024,"Repeated slow calls did not reduce the limit") and ok
    for sample in range(63):
        grass._record_stream_submission(0.1,1024)
    ok = _expect(int(grass.stats()["stream_batch_capacity"])==1024,"Batch limit recovered too early") and ok
    grass._record_stream_submission(1.0,1024)
    for sample in range(63):
        grass._record_stream_submission(0.1,1024)
    ok = _expect(int(grass.stats()["stream_batch_capacity"])==1024,"A medium call did not reset the recovery streak") and ok
    grass._record_stream_submission(0.1,1024)
    ok = _expect(int(grass.stats()["stream_batch_capacity"])==2048,"Batch limit did not recover") and ok
    ok = _expect(int(grass.stats()["capacity_changes"])==2,"Capacity change count is incorrect") and ok

    # Exercise a dense build at the reduced limit. All roots remain, each
    # buffer is bounded, and no empty frame is inserted between parts.
    grass._reset()
    ok = _expect(int(grass.stats()["stream_batch_capacity"])==2048 and int(grass.stats()["capacity_changes"])==0,"Reset did not restore the batch limit") and ok
    grass.build_budget_ms = 2.0
    grass._record_stream_submission(3.0,2048)
    grass._record_stream_submission(3.0,2048)
    grass.build_budget_ms = 100000.0
    grass._wanted[id] = 0
    var small_start := Engine.get_process_frames()
    grass._build_chunk(id,0,true)
    var small_previous: int = grass.stats()["submission_count"]
    for frame in range(3000):
        await process_frame
        var count: int = grass.stats()["submission_count"]
        ok = _expect(count-small_previous<=1,"Reduced build submitted multiple buffers in one frame") and ok
        small_previous = count
        if not grass._stream_busy:
            break
    var small_frames := Engine.get_process_frames()-small_start
    print("GRASS_SMALL_BATCH: frames=",small_frames," submissions=",small_previous)
    ok = _expect(not grass._stream_busy and grass._chunks.has(id),"Reduced build failed to finish") and ok
    if grass._chunks.has(id):
        ok = _expect(int(grass._chunks[id]["count"])==16*16*48,"Reduced batches lost roots") and ok
        ok = _expect(int(grass._chunks[id]["batches"])==12 and small_previous==12,"Reduced build produced an unexpected batch count") and ok
    ok = _expect(int(grass.stats()["submission_max_bytes"])==1024*GRASS.GRASS_INSTANCE_FLOATS*4,"Reduced build exceeded its buffer limit") and ok
    ok = _expect(small_frames<=32,"Reduced build inserted extra idle frames") and ok

    # A capacity change in the middle of a morph must neither skip nor
    # duplicate instances. The first two buffers are large; subsequent buffers shrink.
    grass._reset()
    grass.build_budget_ms = 100000.0
    grass._wanted[id] = 0
    grass._build_chunk(id,0,true)
    var changed_during_build := false
    for frame in range(3000):
        await process_frame
        if int(grass.stats()["submission_count"])>=2 and grass._stream_busy:
            grass._record_stream_submission(100001.0,2048)
            grass._record_stream_submission(100001.0,2048)
            changed_during_build = true
            break
        if not grass._stream_busy:
            break
    for frame in range(3000):
        if not grass._stream_busy:
            break
        await process_frame
    ok = _expect(changed_during_build and not grass._stream_busy and grass._chunks.has(id),"Mid-build capacity change did not complete") and ok
    if grass._chunks.has(id):
        var total := 0
        var large := 0
        var parts := 0
        var root_node: Node3D = grass._chunks[id]["node"]
        for section in root_node.get_children():
            for batch in section.get_children():
                if batch is MultiMeshInstance3D and batch.multimesh!=null:
                    var amount: int = batch.multimesh.instance_count
                    total += amount
                    parts += 1
                    if amount>1024:
                        large += 1
        ok = _expect(total==16*16*48,"Mid-build resizing lost or duplicated roots") and ok
        ok = _expect(large==2 and parts==10,"Mid-build resizing did not apply to subsequent buffers") and ok
    grass.free()
    print("ASHFALL_GRASS_SUBMISSION: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _expect(condition: bool,message: String) -> bool:
    if not condition:
        push_error(message)
    return condition


