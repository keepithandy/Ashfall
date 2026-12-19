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
    await grass._build_chunk(id,0,true)
    var original: Node3D = grass._chunks[id]["node"]
    var ok := _expect(original.has_meta("grass_sections"),"Initial chunk lacks sections")
    var total_instances := 0
    for section in original.get_children():
        var section_instances := 0
        for batch in section.get_children():
            if batch is MultiMeshInstance3D and batch.multimesh!=null:
                section_instances += batch.multimesh.instance_count
        ok = _expect(section_instances==64,"Section has the wrong number of roots") and ok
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
            if child is MultiMeshInstance3D and child!=current and child.visible and not child.has_meta("grass_sections"):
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
        if stage!=null and stage.visible and not stage.has_meta("grass_sections"):
            observed = true
            for section in range(4):
                var old_section := old.get_node("Section%d" % section) as Node3D
                var new_section := stage.get_node("Section%d" % section) as Node3D
                ok = _expect(old_section.visible!=new_section.visible,"Section has a gap or overlapping tiers") and ok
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

func _expect(value: bool, message: String) -> bool:
    if not value:
        push_error(message)
    return value
