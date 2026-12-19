extends SceneTree
const GRASS = preload("res://scripts/environment/grass/grass_coverage.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var grass := GRASS.new()
    root.add_child(grass)
    grass.set_process(false)
    grass.terrain_mode = 0
    grass.width = 16.0
    grass.depth = 16.0
    grass.density = 4
    grass.patch_variation = 0.0
    grass.build_budget_ms = 2.0
    grass._reset()
    var id := Vector2i.ZERO
    grass._wanted[id] = 0
    grass._build_chunk(id,0,true)
    var saw_early := false
    var early_frame := -1
    for frame in range(3000):
        await process_frame
        if grass._chunks.has(id) or not grass._stream_busy:
            break
        for child in grass.get_children():
            if child is MultiMeshInstance3D and child.visible:
                var ready_sections := 0
                var visible_sections := 0
                for section in child.get_children():
                    if section is Node3D:
                        if section.get_child_count()>0:
                            ready_sections += 1
                        if section.visible:
                            visible_sections += 1
                if visible_sections>0 and visible_sections<2:
                    saw_early = true
                    early_frame = frame
        if saw_early:
            break
    var ok := _expect(saw_early,"Initial grass was not visible before the chunk completed")
    # Cancellation after the first visible section must remove the partial
    # chunk and leave no published entry.
    grass._wanted.clear()
    for frame in range(8):
        await process_frame
        if not grass._stream_busy:
            break
    ok = _expect(not grass._stream_busy and not grass._chunks.has(id),"Cancelled initial build was published") and ok
    ok = _expect(not is_instance_valid(grass._stream_stage),"Cancelled initial build retained its stage") and ok
    for child in grass.get_children():
        ok = _expect(not (child is MultiMeshInstance3D),"Cancelled initial build left visible grass") and ok

    # A graphics change during an initial partial build must remove that
    # stage immediately, before the suspended build resumes.
    grass._wanted[id] = 0
    grass._build_chunk(id,0,true)
    var saw_reset_stage := false
    for frame in range(3000):
        await process_frame
        if is_instance_valid(grass._stream_stage) and grass._stream_stage.visible and not grass._chunks.has(id):
            saw_reset_stage = true
            grass._reset()
            ok = _expect(not is_instance_valid(grass._stream_stage),"Reset kept a partially visible stage") and ok
            break
        if not grass._stream_busy:
            break
    for frame in range(4):
        await process_frame
    ok = _expect(saw_reset_stage and not grass._stream_busy and not grass._chunks.has(id),"Reset did not cancel an initial partial build") and ok
    for child in grass.get_children():
        ok = _expect(not (child is MultiMeshInstance3D),"Reset left a partial initial chunk") and ok

    grass._wanted[id] = 0
    await grass._build_chunk(id,0,true)
    var original: Node3D = grass._chunks[id]["node"]
    ok = _expect(original.has_meta("grass_sections"),"Initial chunk lacks sections") and ok
    ok = _expect(not is_instance_valid(grass._stream_stage),"Completed chunk retained its staging reference") and ok
    print("GRASS_INITIAL_SECTION: first visible poll=",early_frame)
    var total_instances := 0
    for section in original.get_children():
        var section_instances := 0
        for batch in section.get_children():
            if batch is MultiMeshInstance3D and batch.multimesh!=null:
                section_instances += batch.multimesh.instance_count
        ok = _expect(section_instances==128,"Section has the wrong number of roots") and ok
        total_instances += section_instances
    ok = _expect(total_instances==int(grass._chunks[id]["count"]),"Section counts differ from the chunk count") and ok
    ok = await _transition(grass,id,original,true) and ok
    ok = _expect(grass._chunks[id]["node"]==original and int(grass._chunks[id]["tier"])==0,"Cancelled transition replaced old chunk") and ok
    for section in original.get_children():
        ok = _expect(section.visible,"Cancelled transition left a gap") and ok
    ok = await _transition(grass,id,original,false) and ok
    ok = _expect(grass._chunks[id]["node"]!=original and int(grass._chunks[id]["tier"])==1,"Completed transition did not publish") and ok
    while not grass._retired_chunks.is_empty():
        grass._drain_retired_chunk()
        await process_frame
    var current: Node3D = grass._chunks[id]["node"]
    grass._wanted[id] = 0
    grass._build_chunk(id,0,true)
    var reset_during_transition := false
    for frame in range(3000):
        await process_frame
        for child in grass.get_children():
            if child is MultiMeshInstance3D and child!=current and child.visible and child==grass._stream_stage:
                grass._reset()
                reset_during_transition = true
                break
        if reset_during_transition or not grass._stream_busy:
            break
    await process_frame
    await process_frame
    await process_frame
    ok = _expect(reset_during_transition,"Reset did not occur during section switching") and ok
    ok = _expect(grass._chunks.is_empty() and not grass._stream_busy,"Reset retained an active transition") and ok
    while not grass._retired_chunks.is_empty():
        grass._drain_retired_chunk()
        await process_frame
    for child in grass.get_children():
        ok = _expect(not (child is MultiMeshInstance3D),"Reset left a staged chunk") and ok
    grass.free()
    print("GRASS_SECTIONS: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _transition(grass: Node,id: Vector2i,old: Node3D,cancel: bool) -> bool:
    grass._wanted[id] = 1
    grass._build_chunk(id,1,true)
    var observed := false
    var requested := false
    var ok := true
    for frame in range(3000):
        await process_frame
        var stage: Node3D = null
        for child in grass.get_children():
            if child is MultiMeshInstance3D and child!=old and not grass._retired_chunks.has(child):
                stage = child
        if stage!=null and (_has_partial(old) or stage.visible):
            observed = true
            ok = _expect(old.visible!=stage.visible,"Tier handoff has a gap or overlap") and ok
            if cancel and not requested:
                grass._wanted[id] = 0
                requested = true
        if not grass._stream_busy:
            break
    ok = _expect(observed,"Transition was not observed") and ok
    ok = _expect(not grass._stream_busy,"Transition failed to complete") and ok
    if cancel:
        ok = _expect(requested,"Cancellation was not exercised") and ok
    return ok

func _has_partial(chunk: Node3D) -> bool:
    for section in chunk.get_children():
        for batch in section.get_children():
            if batch is MultiMeshInstance3D and batch.multimesh!=null and batch.multimesh.visible_instance_count>=0:
                return true
    return false

func _expect(value: bool, message: String) -> bool:
    if not value:
        push_error(message)
    return value


