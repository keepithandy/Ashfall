extends SceneTree
const GRASS = preload("res://scripts/environment/grass/grass_coverage.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    if DisplayServer.get_name()=="headless":
        push_error("This fixture requires a rendered MultiMesh readback")
        quit(1)
        return
    var grass := GRASS.new()
    root.add_child(grass)
    grass.set_process(false)
    grass.terrain_mode = 0
    grass.width = 16.0
    grass.depth = 16.0
    grass.density = 8
    grass.patch_variation = 0.0
    grass.botanical_strength = 0.8
    grass.ground_integration = 0.0
    grass.build_budget_ms = 100.0
    var id := Vector2i.ZERO
    for old_tier in range(3):
        for new_tier in range(3):
            if old_tier==new_tier:
                continue
            grass._reset()
            grass._wanted[id] = old_tier
            await grass._build_chunk(id,old_tier,true)
            var old: Node3D = grass._chunks[id]["node"]
            var old_all := _roots(old,false)
            grass._wanted[id] = new_tier
            grass._build_chunk(id,new_tier,true)
            var observed := false
            for frame in range(3000):
                await process_frame
                var stage: Node3D = grass._stream_stage
                if is_instance_valid(stage) and (_has_partial(old) or stage.visible):
                    observed = true
                    _expect(old.visible!=stage.visible,"Both tiers active or both hidden")
                    var new_all := _roots(stage,false)
                    var active := stage if stage.visible else old
                    var visible := _roots(active,true)
                    for key in old_all:
                        if new_all.has(key):
                            _expect(visible.has(key),"Common root disappeared during handoff")
                if not grass._stream_busy:
                    break
            _expect(observed,"Handoff was not observed")
            _expect(not grass._stream_busy and int(grass._chunks[id]["tier"])==new_tier,"Handoff did not finish")
            print("PREFIX_PAIR ",old_tier,"->",new_tier," observed=",observed)
            var before_reuse: int = grass.stats()["submission_count"]
            var previous: Node3D = grass._chunks[id]["node"]
            var previous_all := _roots(previous,false)
            grass._wanted[id] = old_tier
            grass._build_chunk(id,old_tier,true)
            var reuse_observed := false
            for frame in range(3000):
                await process_frame
                var staged: Node3D = grass._stream_stage
                if is_instance_valid(staged) and (_has_partial(previous) or staged.visible):
                    reuse_observed = true
                    _expect(previous.visible!=staged.visible,"Cached handoff overlapped or hid both tiers")
                    var active := staged if staged.visible else previous
                    var visible := _roots(active,true)
                    for key in old_all:
                        if previous_all.has(key):
                            _expect(visible.has(key),"Common root disappeared during cached handoff")
                if not grass._stream_busy:
                    break
            _expect(reuse_observed and grass._chunks[id]["node"]==old,"Cached reversal did not restore old tier")
            _expect(int(grass.stats()["submission_count"])==before_reuse,"Cached reversal submitted a buffer")
    for pair in [[0,1],[1,0]]:
        await _cancel_during_handoff(grass,id,pair[0],pair[1],false)
        await _cancel_during_handoff(grass,id,pair[0],pair[1],true)
    grass.free()
    print("PREFIX_TRANSITIONS: ","PASS" if failures==0 else "FAIL"," failures=",failures)
    quit(0 if failures==0 else 1)

func _cancel_during_handoff(grass: Node,id: Vector2i,old_tier: int,new_tier: int,reset: bool) -> void:
    grass._reset()
    grass._wanted[id] = old_tier
    await grass._build_chunk(id,old_tier,true)
    var original: Node3D = grass._chunks[id]["node"]
    var full := _roots(original,false)
    grass._wanted[id] = new_tier
    grass._build_chunk(id,new_tier,true)
    var cancelled := false
    for frame in range(3000):
        await process_frame
        var stage: Node3D = grass._stream_stage
        if is_instance_valid(stage) and (_has_partial(original) or stage.visible):
            if reset:
                grass._reset()
            else:
                grass._wanted.clear()
            cancelled = true
            break
        if not grass._stream_busy:
            break
    for frame in range(4):
        await process_frame
    _expect(cancelled and not grass._stream_busy,"Cancellation did not stop the handoff")
    _expect(not is_instance_valid(grass._stream_stage),"Cancellation retained the staged node")
    if reset:
        _expect(grass._chunks.is_empty(),"Reset retained the old chunk")
    else:
        _expect(grass._chunks.has(id) and grass._chunks[id]["node"]==original and original.visible,"Cancellation did not restore the old tier")
        if is_instance_valid(original):
            var visible := _roots(original,true)
            _expect(visible.size()==full.size(),"Cancellation did not restore all old roots")
            for key in full:
                _expect(visible.has(key),"Cancellation lost an old root")

func _has_partial(chunk: Node3D) -> bool:
    for section in chunk.get_children():
        for batch in section.get_children():
            if batch is MultiMeshInstance3D and batch.multimesh!=null and batch.multimesh.visible_instance_count>=0:
                return true
    return false

func _roots(chunk: Node3D,visible_only: bool) -> Dictionary:
    var result := {}
    for section in chunk.get_children():
        if visible_only and not section.visible:
            continue
        for batch in section.get_children():
            if not (batch is MultiMeshInstance3D) or batch.multimesh==null or batch.name=="GroundLitter":
                continue
            var mm: MultiMesh = batch.multimesh
            _expect(mm.use_colors and mm.get_instance_color(0).is_equal_approx(Color.WHITE),"Grass batch must supply neutral instance color")
            var count := mm.instance_count
            if visible_only and mm.visible_instance_count>=0:
                count = mm.visible_instance_count
            for i in range(count):
                var point := mm.get_instance_transform(i).origin+chunk.position
                if visible_only:
                    _expect(not result.has(point),"A root was drawn twice")
                result[point] = true
    return result

func _expect(value: bool,message: String) -> void:
    if not value:
        failures += 1
        if failures<10:
            push_error(message)


