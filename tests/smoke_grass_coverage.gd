extends SceneTree
const COVERAGE = preload("res://scenes/nature/grass/ashfall_grass_coverage.tscn")
const SURFACE = preload("res://scripts/environment/grass/grass_surface.gd")
func _initialize() -> void:
    if "--live-config" in OS.get_cmdline_user_args():
        call_deferred("_check_live_config")
    else:
        call_deferred("_check")
func _check() -> void:
    # MultiMesh readback is a rendering-server contract. Prove the active
    # backend preserves nonzero transforms and custom data before inspecting
    # thousands of roots; a dummy backend must not masquerade as valid data.
    if not _check_instance_readback():
        push_error("Grass coverage requires working MultiMesh readback; run with Compatibility and a graphical display (Xvfb in CI), not --headless.")
        quit(1)
        return
    var grass = COVERAGE.instantiate()
    grass.terrain_mode = 0
    grass.width = 64.0
    grass.depth = 64.0
    grass.density = 12
    grass.patch_variation = 0.0
    root.add_child(grass)
    grass.set_process(false)
    grass._reset()
    var id := Vector2i.ZERO
    grass._build_chunk(id,0)
    var near: MultiMesh = grass._chunks[id]["node"].multimesh
    var ok := _expect(near.instance_count==16*16*12,"V1 near density")
    var first := near.get_instance_transform(0)
    grass._build_chunk(id,1)
    var middle: MultiMesh = grass._chunks[id]["node"].multimesh
    ok = _expect(middle.instance_count==16*16*3 and first.is_equal_approx(middle.get_instance_transform(0)), "coverage assertion 36") and ok
    grass._build_chunk(id,2)
    var far: MultiMesh = grass._chunks[id]["node"].multimesh
    ok = _expect(far.instance_count==16*16 and first.is_equal_approx(far.get_instance_transform(0)), "coverage assertion 39") and ok
    # V2: nonuniform meadow density; all retained roots and tint must agree
    # across LODs and repeated builds. No scene or chunk ordering dependence.
    grass.patch_variation = 0.65
    grass._build_chunk(id,0)
    var varied: MultiMesh = grass._chunks[id]["node"].multimesh
    ok = _expect(varied.instance_count<16*16*12 and varied.instance_count>16*16, "coverage assertion 45") and ok
    var roots: Dictionary = {}
    var has_dry := false
    for i in range(varied.instance_count):
        var transform := varied.get_instance_transform(i)
        var tint := varied.get_instance_custom_data(i)
        roots[transform.origin] = [transform,tint]
        has_dry = has_dry or tint.r>0.01
    ok = _expect(has_dry, "V2 dry pigment missing from readback") and ok
    for tier in [0,1,2]:
        grass._build_chunk(id,tier)
        var rebuilt: MultiMesh = grass._chunks[id]["node"].multimesh
        if tier==0:
            ok = _expect(rebuilt.instance_count==roots.size(), "V2 unique-root count differs on repeat build") and ok
        for i in range(rebuilt.instance_count):
            var transform := rebuilt.get_instance_transform(i)
            var tint := rebuilt.get_instance_custom_data(i)
            if not roots.has(transform.origin):
                push_error("Grass LOD root missing at assertion 63")
                ok = false
                continue
            var expected: Array = roots[transform.origin]
            ok = _expect(transform.is_equal_approx(expected[0]) and tint.is_equal_approx(expected[1]), "coverage assertion 66") and ok
    # V4: aggregate all morph batches, preserving the root budget and LOD subsets.
    grass.botanical_strength = 0.8
    grass.seasonal_dryness = 0.25
    grass._reset()
    grass._build_chunk(id,0)
    var botanical_roots := _snapshot(grass._chunks[id]["node"])
    var near_count: int = grass._chunks[id]["count"]
    ok = _expect(botanical_roots.size()==near_count and near_count==roots.size(), "V4 botanical root count differs from V2 or contains duplicates") and ok
    ok = _expect(int(grass._chunks[id]["batches"])>=2 and int(grass._chunks[id]["batches"])<=4, "coverage assertion 75") and ok
    ok = _expect(int(grass._chunks[id]["triangles"])<=near_count*25, "coverage assertion 76") and ok
    for tier in [0,1,2]:
        grass._build_chunk(id,tier)
        var rebuilt_roots := _snapshot(grass._chunks[id]["node"])
        ok = _expect(rebuilt_roots.size()==int(grass._chunks[id]["count"]), "V4 unique-root count differs from recorded count, tier %d" % tier) and ok
        if tier==0:
            ok = _expect(rebuilt_roots.size()==botanical_roots.size(), "coverage assertion 82") and ok
        elif tier==2:
            ok = _expect(int(grass._chunks[id]["batches"])==1, "coverage assertion 84") and ok
        for origin in rebuilt_roots:
            if not botanical_roots.has(origin):
                push_error("Grass LOD root missing at assertion 87")
                ok = false
                continue
            var original: Array = botanical_roots[origin]
            var rebuilt_values: Array = rebuilt_roots[origin]
            ok = _expect(original[0].is_equal_approx(rebuilt_values[0]) and original[1].is_equal_approx(rebuilt_values[1]), "coverage assertion 91") and ok
    # V5 ground integration retains LOD root identity and bounds litter.
    grass.ground_integration = 0.7
    grass._reset()
    grass._build_chunk(id,0)
    var integrated := _snapshot(grass._chunks[id]["node"])
    var near_litter: int = grass._chunks[id]["litter"]
    ok = _expect(integrated.size()>0 and integrated.size()<=near_count, "coverage assertion 98") and ok
    ok = _expect(near_litter>=0 and near_litter<=grass.MAX_LITTER_PER_CHUNK, "coverage assertion 99") and ok
    grass._build_chunk(id,2)
    var integrated_far := _snapshot(grass._chunks[id]["node"])
    ok = _expect(int(grass._chunks[id]["litter"])==0, "coverage assertion 102") and ok
    for origin in integrated_far:
        if not integrated.has(origin):
            push_error("Grass LOD root missing at assertion 105")
            ok = false
            continue
        var expected: Array = integrated[origin]
        var actual: Array = integrated_far[origin]
        ok = _expect(expected[0].is_equal_approx(actual[0]) and expected[1].is_equal_approx(actual[1]), "coverage assertion 109") and ok
    var metrics: Dictionary = grass.stats()
    ok = _expect(int(metrics["build_total"])==2 and int(metrics["build_sample_count"])==2, "coverage assertion 111") and ok
    ok = _expect(float(metrics["build_peak_ms"])>=float(metrics["build_p95_ms"]), "coverage assertion 112") and ok
    ok = _expect(int(metrics["triangles"])>=int(metrics["grass_triangles"]), "coverage assertion 113") and ok
    var slope_normal := Vector3(0.3,1.0,0.2).normalized()
    var contact: Basis = grass.contact_basis(0.4,1.0,1.0,slope_normal,1.0)
    ok = _expect(contact.y.is_equal_approx(slope_normal), "coverage assertion 116") and ok
    # V7: normalized habitat probabilities, colonies and maintenance priority.
    var open_weights: Vector4 = grass.botanical_weights(Vector4.ZERO,0.5,1.0)
    var verge_weights: Vector4 = grass.botanical_weights(Vector4(1,0,0,0),0.5,1.0)
    var wet_weights: Vector4 = grass.botanical_weights(Vector4(0,0,1,0),0.5,1.0)
    var wood_weights: Vector4 = grass.botanical_weights(Vector4(0,0,0,1),0.5,1.0)
    for weights in [open_weights,verge_weights,wet_weights,wood_weights,grass.botanical_weights(Vector4.ONE,1.0,1.0)]:
        ok = _expect(weights.x>=0.0 and weights.y>=0.0 and weights.z>=0.0 and weights.w>=0.0, "coverage assertion 123") and ok
        ok = _expect(is_equal_approx(weights.x+weights.y+weights.z+weights.w,1.0), "coverage assertion 124") and ok
    ok = _expect(verge_weights.z<open_weights.z and wet_weights.z>open_weights.z, "coverage assertion 125") and ok
    ok = _expect(wood_weights.w>open_weights.w and wood_weights.z<open_weights.z, "coverage assertion 126") and ok
    ok = _expect(grass.botanical_weights(Vector4.ONE,1.0,0.0).is_equal_approx(Vector4(1,0,0,0)), "coverage assertion 127") and ok
    ok = _expect(grass.botanical_weights(Vector4.ZERO,1.0,1.0).z>grass.botanical_weights(Vector4.ZERO,0.0,1.0).z, "coverage assertion 128") and ok
    grass.ground_integration = 0.0
    grass.botanical_strength = 0.0
    grass._reset()
    grass.patch_variation = 0.0
    var exclusions: Array[Rect2] = [Rect2(0,0,16,16)]
    grass.exclusion_rects = exclusions
    grass._build_chunk(id,0)
    ok = _expect(int(grass._chunks[id]["count"])==0, "coverage assertion 135") and ok
    grass.exclusion_rects.clear()
    grass.width = 1500.0
    grass.depth = 1500.0
    grass.render_distance = 250.0
    grass._plan(Vector2.ZERO)
    ok = _expect(grass._wanted.size()<=grass.MAX_RESIDENT and grass._wanted.size()>0, "coverage assertion 141") and ok
    var ordered: Array = grass._pending.duplicate()
    grass._plan(Vector2.ZERO)
    ok = _expect(ordered==grass._pending, "coverage assertion 144") and ok
    grass._build_chunk(Vector2i(-2,-3),0)
    var negative := _snapshot(grass._chunks[Vector2i(-2,-3)]["node"])
    ok = _expect(negative.size()>0, "coverage assertion 147") and ok
    for origin in negative:
        ok = _expect(origin.x>=-32.0 and origin.x< -16.0 and origin.z>=-48.0 and origin.z< -32.0, "coverage assertion 149") and ok
    grass._plan(Vector2(600,600))
    ok = _expect(not grass._chunks.has(id), "coverage assertion 151") and ok
    var surface = SURFACE.new()
    for at in [Vector2(30.73,12.18),Vector2(-179.97,209.8),Vector2(180.1,20.42),Vector2(-210.7,-240.8),Vector2(310.2,429.8)]:
        var value: Vector2 = surface.sample(at)
        var expected: float = surface.land.surface_height_at(at.x,at.y)
        ok = _expect(value.is_finite() and absf(value.x-expected)<0.001, "coverage assertion 156") and ok
        var frame: Vector4 = surface.sample_frame(at)
        var normal := Vector3(frame.y,frame.z,frame.w)
        ok = _expect(is_equal_approx(normal.length(),1.0) and normal.y>0.0, "coverage assertion 159") and ok
        ok = _expect(absf(frame.x-expected)<0.001, "coverage assertion 160") and ok
        ok = _expect(absf(value.y-rad_to_deg(acos(clampf(normal.y,0.0,1.0))))<0.001, "coverage assertion 161") and ok
        var exposure: float = SURFACE.exposed_weight(at)
        ok = _expect(exposure>=0.0 and exposure<=1.0, "coverage assertion 163") and ok
    # V3 habitat weights are based on existing terrain, plot and canopy data.
    var road_at := Vector2(surface.land.main_road_x(0),0)
    var road_habitat: Vector4 = surface.habitat(road_at)
    ok = _expect(road_habitat.x>0.95, "coverage assertion 167") and ok
    var plot_at: Vector2 = SURFACE.PROFILE.BUILD_PLOTS[0]["at"]
    var plot_habitat: Vector4 = surface.habitat(plot_at)
    ok = _expect(plot_habitat.y>0.95 and surface.blocked(plot_at,0.9), "coverage assertion 170") and ok
    var creek_at := Vector2(surface.land.creek_x(0)+8.0,0.0)
    var creek_habitat: Vector4 = surface.habitat(creek_at)
    ok = _expect(creek_habitat.z>0.25, "coverage assertion 173") and ok
    var grove_at := Vector2(-353,-185)
    var grove_habitat: Vector4 = surface.habitat(grove_at)
    ok = _expect(grove_habitat.w>0.95, "coverage assertion 176") and ok
    var canopy := Image.create_empty(2,2,false,Image.FORMAT_R8)
    canopy.fill(Color.BLACK)
    canopy.set_pixel(1,0,Color.RED)
    canopy.set_pixel(1,1,Color.RED)
    surface.set_woodland_mask(canopy,Rect2(400,400,2,2))
    ok = _expect(is_equal_approx(surface.canopy_weight(Vector2(401,401)),0.5), "coverage assertion 182") and ok
    ok = _expect(surface.canopy_weight(Vector2(399,400))==0.0, "coverage assertion 183") and ok
    var country := Image.create_empty(2,2,false,Image.FORMAT_R8)
    country.fill(Color.RED)
    surface.set_country_mask(country)
    ok = _expect(surface.canopy_weight(Vector2(0,0))==0.0, "coverage assertion 187") and ok
    ok = _expect(surface.canopy_weight(Vector2(500,500))>0.99, "coverage assertion 188") and ok
    # Cached faces must match the same surface across triangle edges.
    for at in [Vector2(0.21,0.26),Vector2(1.71,1.81),Vector2(0.4,0.6),Vector2(699.9,749.9)]:
        var cached: Vector4 = surface.sample_frame(at)
        var expected_height: float = surface.land.surface_height_at(at.x,at.y)
        ok = _expect(absf(cached.x-expected_height)<0.001, "coverage assertion 193") and ok
        ok = _expect(cached.is_equal_approx(surface.sample_frame(at)), "coverage assertion 194") and ok
    surface.clear()
    ok = _expect(surface.faces.is_empty() and surface.vertices.is_empty(), "coverage assertion 196") and ok
    ok = _expect(surface.blocked(road_at,0.9), "coverage assertion 197") and ok
    ok = _expect(surface.blocked(Vector2(12,181),0.9), "coverage assertion 198") and ok
    ok = _expect(not surface.sample(Vector2(701,0)).is_finite(), "coverage assertion 199") and ok
    # Interaction toggles must not rebuild or relocate geometry.
    grass.interaction_enabled = true
    grass.interaction_source_path = NodePath("")
    grass._reset()
    grass._build_chunk(Vector2i.ZERO,0)
    var stable_roots := _snapshot(grass._chunks[Vector2i.ZERO]["node"])
    for i in range(18):
        grass.submit_vegetation_sample(Vector3(float(i)*0.1,0,0),Vector3(3,0,0),grass.DISTURBANCE.Gait.WALK,true,1.0/30.0)
    grass._update_interaction(0.04)
    var active_metrics: Dictionary = grass.stats()
    ok = _expect(int(active_metrics["interaction"]["trail_count"])>0, "coverage assertion 210") and ok
    ok = _expect(stable_roots==_snapshot(grass._chunks[Vector2i.ZERO]["node"]), "coverage assertion 211") and ok
    grass.interaction_enabled = false
    grass._update_interaction(0.04)
    ok = _expect(int(grass.stats()["interaction"]["trail_count"])==0, "coverage assertion 214") and ok
    var idle_uploads: int = grass.stats()["interaction_uploads"]
    grass._update_interaction(0.04)
    ok = _expect(int(grass.stats()["interaction_uploads"])==idle_uploads, "coverage assertion 217") and ok
    # Stream the same chunk with a deliberately small budget. The old LOD
    # remains intact while sampling, and the completed roots must match.
    grass.build_budget_ms = 0.5
    grass._wanted[Vector2i.ZERO] = 0
    await grass._build_chunk(Vector2i.ZERO,0,true)
    ok = _expect(stable_roots==_snapshot(grass._chunks[Vector2i.ZERO]["node"]), "Sliced build must preserve root identity") and ok
    ok = _expect(not bool(grass.stats()["stream_busy"]) and int(grass.stats()["slice_count"])>=1, "Sliced build completes and reports work") and ok
    # A dense runtime chunk is partitioned without changing roots or tint.
    grass.botanical_strength = 0.0
    grass.patch_variation = 0.0
    grass.build_budget_ms = 0.5
    grass._reset()
    grass._build_chunk(Vector2i.ZERO,0)
    var dense_roots := _snapshot(grass._chunks[Vector2i.ZERO]["node"])
    grass._wanted[Vector2i.ZERO] = 0
    await grass._build_chunk(Vector2i.ZERO,0,true)
    var dense_node: MultiMeshInstance3D = grass._chunks[Vector2i.ZERO]["node"]
    ok = _expect(dense_roots==_snapshot(dense_node),"Partitioned stream must preserve all roots and tint") and ok
    var dense_batches: Array[MultiMeshInstance3D] = _grass_batches(dense_node)
    ok = _expect(dense_batches.size()>1,"Dense stream should create multiple bounded batches") and ok
    for batch in dense_batches:
        if batch.multimesh!=null:
            ok = _expect(batch.multimesh.instance_count<=2048,"Streamed batch exceeds allocation limit") and ok
    stable_roots = dense_roots
    # Invalidated requests must not publish a replacement chunk.
    # Zero is a test-only budget to force the first checkpoint to yield.
    grass.build_budget_ms = 0.0
    grass._wanted[Vector2i.ZERO] = 1
    grass._build_chunk(Vector2i.ZERO,1,true)
    ok = _expect(bool(grass.stats()["stream_busy"]), "Forced slice must suspend") and ok
    grass._wanted.clear()
    await process_frame
    await process_frame
    ok = _expect(not bool(grass.stats()["stream_busy"]) and int(grass._chunks[Vector2i.ZERO]["tier"])==0, "Cancelled stream must retain previous LOD") and ok
    grass.free()
    # Return from this function so all local Mesh/MultiMesh references are
    # released before flushing deferred frees and ending the render server.
    call_deferred("_finish",ok)

func _finish(ok: bool) -> void:
    await process_frame
    await process_frame
    await RenderingServer.frame_post_draw
    print("ASHFALL_GRASS_COVERAGE: ", "PASS" if ok else "FAIL")
    quit(0 if ok else 1)

# Root identity is independent of the mesh bucket and child traversal order.
func _snapshot(node: MultiMeshInstance3D) -> Dictionary:
    var result: Dictionary = {}
    for batch in _grass_batches(node):
        var mm := batch.multimesh
        if mm==null:
            continue
        for i in range(mm.instance_count):
            var transform := mm.get_instance_transform(i)
            # Batches are chunk-local; compare roots in coverage-local space.
            transform.origin += node.position
            result[transform.origin] = [transform,mm.get_instance_custom_data(i)]
    return result

# Streamed chunks contain spatial sections; direct builds remain flat.
func _grass_batches(node: Node) -> Array[MultiMeshInstance3D]:
    var batches: Array[MultiMeshInstance3D] = []
    var pending: Array[Node] = [node]
    while not pending.is_empty():
        var current: Node = pending.pop_back()
        if current is MultiMeshInstance3D and current.name!="GroundLitter":
            batches.append(current)
        for child in current.get_children():
            pending.append(child)
    return batches

# Evaluate each invariant even after an earlier failure, so CI identifies
# the failed contract rather than only reporting a final false boolean.
func _expect(condition: bool, label: String) -> bool:
    if not condition:
        push_error(label)
    return condition

func _check_instance_readback() -> bool:
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.mesh = BoxMesh.new()
    mm.use_custom_data = true
    mm.instance_count = 2
    var a := Transform3D(Basis.IDENTITY,Vector3(1.25,0.125,2.5))
    var b := Transform3D(Basis.IDENTITY,Vector3(3.5,0.25,4.75))
    var tint := Color(0.25,0.5,0.75,1.0)
    mm.set_instance_transform(0,a)
    mm.set_instance_transform(1,b)
    mm.set_instance_custom_data(0,tint)
    var ra := mm.get_instance_transform(0)
    var rb := mm.get_instance_transform(1)
    var read_tint := mm.get_instance_custom_data(0)
    var ok := ra.is_equal_approx(a) and rb.is_equal_approx(b) and read_tint.is_equal_approx(tint)
    print("ASHFALL_GRASS_READBACK: ","PASS" if ok else "FAIL"," display=",DisplayServer.get_name()," a=",ra.origin," b=",rb.origin," custom=",read_tint)
    return ok

# Off-tree scene configuration does not need a GPU. Keep the full live
# scene (including its Sky resources) out of the isolated MultiMesh process.
func _check_live_config() -> void:
    var orphan_baseline := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    var live_scene := load("res://scenes/levels/crossroads.tscn") as PackedScene
    if live_scene==null:
        push_error("Crossroads scene missing")
        quit(1)
        return
    var live := live_scene.instantiate()
    var layer := live.get_node_or_null("AshfallGrassCoverage")
    var live_ok := layer!=null and SURFACE.PROFILE.houses_match(live.get_node_or_null("Houses"))
    if layer!=null:
        live_ok = live_ok and float(layer.get("width"))==1400.0 and float(layer.get("depth"))==1500.0
        live_ok = live_ok and float(layer.get("render_distance"))==120.0 and int(layer.get("terrain_mode"))==1
        live_ok = live_ok and is_equal_approx(float(layer.get("habitat_strength")),0.85)
        live_ok = live_ok and is_equal_approx(float(layer.get("botanical_strength")),0.8)
        live_ok = live_ok and is_equal_approx(float(layer.get("ground_integration")),0.7)
        live_ok = live_ok and bool(layer.get("interaction_enabled")) and str(layer.get("interaction_source_path"))=="../Player"
    # The expedition UI must not allocate an unparented audio player
    # before its installation. This also protects aborted level loads.
    var expedition := live.get_node_or_null("FieldExpedition")
    live_ok = _expect(expedition!=null and expedition.get("interface_player")==null,"Off-tree interface audio allocated prematurely") and live_ok
    # A newly loaded Sky must survive a draw on the compatibility renderer.
    # Headless checks have no render loop. Keep the orphan count assertion below.
    if DisplayServer.get_name()!="headless":
        await RenderingServer.frame_post_draw
    live.free()
    live_scene = null
    call_deferred("_finish_live_config",live_ok,orphan_baseline)

func _finish_live_config(ok: bool, orphan_baseline: int) -> void:
    await process_frame
    await process_frame
    var orphan_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    ok = _expect(orphan_after<=orphan_baseline,"Off-tree Crossroads leaked %d orphan nodes" % (orphan_after-orphan_baseline)) and ok
    print("ASHFALL_GRASS_ORPHANS: before=",orphan_baseline," after=",orphan_after)
    if not ok:
        Node.print_orphan_nodes()
    print("ASHFALL_GRASS_LIVE_CONFIG: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)
