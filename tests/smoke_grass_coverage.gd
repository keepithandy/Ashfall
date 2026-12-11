extends SceneTree
const COVERAGE = preload("res://scenes/nature/grass/ashfall_grass_coverage.tscn")
const SURFACE = preload("res://scripts/environment/grass/grass_surface.gd")
func _initialize() -> void:
    call_deferred("_check")
func _check() -> void:
    # Validate the actual live scene without entering its gameplay tree.
    var live_scene := load("res://scenes/levels/crossroads.tscn") as PackedScene
    var live := live_scene.instantiate()
    var layer := live.get_node_or_null("AshfallGrassCoverage")
    var live_ok := layer!=null and live.get_node("Houses").get_child_count()==0
    if layer!=null:
        live_ok = live_ok and float(layer.get("width"))==1400.0 and float(layer.get("depth"))==1500.0
        live_ok = live_ok and float(layer.get("render_distance"))==120.0 and int(layer.get("terrain_mode"))==1
        live_ok = live_ok and is_equal_approx(float(layer.get("habitat_strength")),0.85)
        live_ok = live_ok and is_equal_approx(float(layer.get("botanical_strength")),0.8)
        live_ok = live_ok and is_equal_approx(float(layer.get("ground_integration")),0.7)
        live_ok = live_ok and bool(layer.get("interaction_enabled")) and str(layer.get("interaction_source_path"))=="../Player"
    live.free()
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
    var ok := live_ok and near.instance_count==16*16*12
    var first := near.get_instance_transform(0)
    grass._build_chunk(id,1)
    var middle: MultiMesh = grass._chunks[id]["node"].multimesh
    ok = ok and middle.instance_count==16*16*3 and first.is_equal_approx(middle.get_instance_transform(0))
    grass._build_chunk(id,2)
    var far: MultiMesh = grass._chunks[id]["node"].multimesh
    ok = ok and far.instance_count==16*16 and first.is_equal_approx(far.get_instance_transform(0))
    # V2: nonuniform meadow density; all retained roots and tint must agree
    # across LODs and repeated builds. No scene or chunk ordering dependence.
    grass.patch_variation = 0.65
    grass._build_chunk(id,0)
    var varied: MultiMesh = grass._chunks[id]["node"].multimesh
    ok = ok and varied.instance_count<16*16*12 and varied.instance_count>16*16
    var roots: Dictionary = {}
    var has_dry := false
    for i in range(varied.instance_count):
        var transform := varied.get_instance_transform(i)
        var tint := varied.get_instance_custom_data(i)
        roots[transform.origin] = [transform,tint]
        has_dry = has_dry or tint.r>0.01
    ok = ok and has_dry
    for tier in [0,1,2]:
        grass._build_chunk(id,tier)
        var rebuilt: MultiMesh = grass._chunks[id]["node"].multimesh
        if tier==0:
            ok = ok and rebuilt.instance_count==roots.size()
        for i in range(rebuilt.instance_count):
            var transform := rebuilt.get_instance_transform(i)
            var tint := rebuilt.get_instance_custom_data(i)
            if not roots.has(transform.origin):
                ok = false
                continue
            var expected: Array = roots[transform.origin]
            ok = ok and transform.is_equal_approx(expected[0]) and tint.is_equal_approx(expected[1])
    # V4: aggregate all morph batches, preserving the root budget and LOD subsets.
    grass.botanical_strength = 0.8
    grass.seasonal_dryness = 0.25
    grass._reset()
    grass._build_chunk(id,0)
    var botanical_roots := _snapshot(grass._chunks[id]["node"])
    var near_count: int = grass._chunks[id]["count"]
    ok = ok and botanical_roots.size()==near_count and near_count==roots.size()
    ok = ok and int(grass._chunks[id]["batches"])>=2 and int(grass._chunks[id]["batches"])<=4
    ok = ok and int(grass._chunks[id]["triangles"])<=near_count*25
    for tier in [0,1,2]:
        grass._build_chunk(id,tier)
        var rebuilt_roots := _snapshot(grass._chunks[id]["node"])
        ok = ok and rebuilt_roots.size()==int(grass._chunks[id]["count"])
        if tier==0:
            ok = ok and rebuilt_roots.size()==botanical_roots.size()
        elif tier==2:
            ok = ok and int(grass._chunks[id]["batches"])==1
        for origin in rebuilt_roots:
            if not botanical_roots.has(origin):
                ok = false
                continue
            var original: Array = botanical_roots[origin]
            var rebuilt_values: Array = rebuilt_roots[origin]
            ok = ok and original[0].is_equal_approx(rebuilt_values[0]) and original[1].is_equal_approx(rebuilt_values[1])
    # V5 ground integration retains LOD root identity and bounds litter.
    grass.ground_integration = 0.7
    grass._reset()
    grass._build_chunk(id,0)
    var integrated := _snapshot(grass._chunks[id]["node"])
    var near_litter: int = grass._chunks[id]["litter"]
    ok = ok and integrated.size()>0 and integrated.size()<=near_count
    ok = ok and near_litter>=0 and near_litter<=grass.MAX_LITTER_PER_CHUNK
    grass._build_chunk(id,2)
    var integrated_far := _snapshot(grass._chunks[id]["node"])
    ok = ok and int(grass._chunks[id]["litter"])==0
    for origin in integrated_far:
        if not integrated.has(origin):
            ok = false
            continue
        var expected: Array = integrated[origin]
        var actual: Array = integrated_far[origin]
        ok = ok and expected[0].is_equal_approx(actual[0]) and expected[1].is_equal_approx(actual[1])
    var metrics: Dictionary = grass.stats()
    ok = ok and int(metrics["build_total"])==2 and int(metrics["build_sample_count"])==2
    ok = ok and float(metrics["build_peak_ms"])>=float(metrics["build_p95_ms"])
    ok = ok and int(metrics["triangles"])>=int(metrics["grass_triangles"])
    var slope_normal := Vector3(0.3,1.0,0.2).normalized()
    var contact: Basis = grass.contact_basis(0.4,1.0,1.0,slope_normal,1.0)
    ok = ok and contact.y.is_equal_approx(slope_normal)
    # V7: normalized habitat probabilities, colonies and maintenance priority.
    var open_weights: Vector4 = grass.botanical_weights(Vector4.ZERO,0.5,1.0)
    var verge_weights: Vector4 = grass.botanical_weights(Vector4(1,0,0,0),0.5,1.0)
    var wet_weights: Vector4 = grass.botanical_weights(Vector4(0,0,1,0),0.5,1.0)
    var wood_weights: Vector4 = grass.botanical_weights(Vector4(0,0,0,1),0.5,1.0)
    for weights in [open_weights,verge_weights,wet_weights,wood_weights,grass.botanical_weights(Vector4.ONE,1.0,1.0)]:
        ok = ok and weights.x>=0.0 and weights.y>=0.0 and weights.z>=0.0 and weights.w>=0.0
        ok = ok and is_equal_approx(weights.x+weights.y+weights.z+weights.w,1.0)
    ok = ok and verge_weights.z<open_weights.z and wet_weights.z>open_weights.z
    ok = ok and wood_weights.w>open_weights.w and wood_weights.z<open_weights.z
    ok = ok and grass.botanical_weights(Vector4.ONE,1.0,0.0).is_equal_approx(Vector4(1,0,0,0))
    ok = ok and grass.botanical_weights(Vector4.ZERO,1.0,1.0).z>grass.botanical_weights(Vector4.ZERO,0.0,1.0).z
    grass.ground_integration = 0.0
    grass.botanical_strength = 0.0
    grass._reset()
    grass.patch_variation = 0.0
    grass.exclusion_rects = [Rect2(0,0,16,16)]
    grass._build_chunk(id,0)
    ok = ok and int(grass._chunks[id]["count"])==0
    grass.exclusion_rects = []
    grass.width = 1500.0
    grass.depth = 1500.0
    grass.render_distance = 250.0
    grass._plan(Vector2.ZERO)
    ok = ok and grass._wanted.size()<=grass.MAX_RESIDENT and grass._wanted.size()>0
    var ordered: Array = grass._pending.duplicate()
    grass._plan(Vector2.ZERO)
    ok = ok and ordered==grass._pending
    grass._build_chunk(Vector2i(-2,-3),0)
    var negative := _snapshot(grass._chunks[Vector2i(-2,-3)]["node"])
    ok = ok and negative.size()>0
    for origin in negative:
        ok = ok and origin.x>=-32.0 and origin.x< -16.0 and origin.z>=-48.0 and origin.z< -32.0
    grass._plan(Vector2(600,600))
    ok = ok and not grass._chunks.has(id)
    var surface = SURFACE.new()
    for at in [Vector2(30.73,12.18),Vector2(-179.97,209.8),Vector2(180.1,20.42),Vector2(-210.7,-240.8),Vector2(310.2,429.8)]:
        var value: Vector2 = surface.sample(at)
        var expected: float = surface.land.surface_height_at(at.x,at.y)
        ok = ok and value.is_finite() and absf(value.x-expected)<0.001
        var frame: Vector4 = surface.sample_frame(at)
        var normal := Vector3(frame.y,frame.z,frame.w)
        ok = ok and is_equal_approx(normal.length(),1.0) and normal.y>0.0
        ok = ok and absf(frame.x-expected)<0.001
        ok = ok and absf(value.y-rad_to_deg(acos(clampf(normal.y,0.0,1.0))))<0.001
        var exposure: float = SURFACE.exposed_weight(at)
        ok = ok and exposure>=0.0 and exposure<=1.0
    # V3 habitat weights are based on existing terrain, plot and canopy data.
    var road_at := Vector2(surface.land.main_road_x(0),0)
    var road_habitat: Vector4 = surface.habitat(road_at)
    ok = ok and road_habitat.x>0.95
    var plot_at: Vector2 = SURFACE.PROFILE.BUILD_PLOTS[0]["at"]
    var plot_habitat: Vector4 = surface.habitat(plot_at)
    ok = ok and plot_habitat.y>0.95 and surface.blocked(plot_at,0.9)
    var creek_at := Vector2(surface.land.creek_x(0)+8.0,0.0)
    var creek_habitat: Vector4 = surface.habitat(creek_at)
    ok = ok and creek_habitat.z>0.25
    var grove_at := Vector2(-353,-185)
    var grove_habitat: Vector4 = surface.habitat(grove_at)
    ok = ok and grove_habitat.w>0.95
    var canopy := Image.create_empty(2,2,false,Image.FORMAT_R8)
    canopy.fill(Color.BLACK)
    canopy.set_pixel(1,0,Color.RED)
    canopy.set_pixel(1,1,Color.RED)
    surface.set_woodland_mask(canopy,Rect2(400,400,2,2))
    ok = ok and is_equal_approx(surface.canopy_weight(Vector2(401,401)),0.5)
    ok = ok and surface.canopy_weight(Vector2(399,400))==0.0
    var country := Image.create_empty(2,2,false,Image.FORMAT_R8)
    country.fill(Color.RED)
    surface.set_country_mask(country)
    ok = ok and surface.canopy_weight(Vector2(0,0))==0.0
    ok = ok and surface.canopy_weight(Vector2(500,500))>0.99
    # Cached faces must match the same surface across triangle edges.
    for at in [Vector2(0.21,0.26),Vector2(1.71,1.81),Vector2(0.4,0.6),Vector2(699.9,749.9)]:
        var cached: Vector4 = surface.sample_frame(at)
        var expected_height: float = surface.land.surface_height_at(at.x,at.y)
        ok = ok and absf(cached.x-expected_height)<0.001
        ok = ok and cached.is_equal_approx(surface.sample_frame(at))
    surface.clear()
    ok = ok and surface.faces.is_empty() and surface.vertices.is_empty()
    ok = ok and surface.blocked(road_at,0.9)
    ok = ok and surface.blocked(Vector2(12,181),0.9)
    ok = ok and not surface.sample(Vector2(701,0)).is_finite()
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
    ok = ok and int(active_metrics["interaction"]["trail_count"])>0
    ok = ok and stable_roots==_snapshot(grass._chunks[Vector2i.ZERO]["node"])
    grass.interaction_enabled = false
    grass._update_interaction(0.04)
    ok = ok and int(grass.stats()["interaction"]["trail_count"])==0
    var idle_uploads: int = grass.stats()["interaction_uploads"]
    grass._update_interaction(0.04)
    ok = ok and int(grass.stats()["interaction_uploads"])==idle_uploads
    grass.free()
    print("ASHFALL_GRASS_COVERAGE: ", "PASS" if ok else "FAIL")
    quit(0 if ok else 1)

# Root identity is independent of the mesh bucket and child traversal order.
func _snapshot(node: MultiMeshInstance3D) -> Dictionary:
    var result: Dictionary = {}
    var batches: Array[MultiMeshInstance3D] = [node]
    for child in node.get_children():
        if child is MultiMeshInstance3D and child.name!="GroundLitter":
            batches.append(child)
    for batch in batches:
        var mm := batch.multimesh
        if mm==null:
            continue
        for i in range(mm.instance_count):
            var transform := mm.get_instance_transform(i)
            # Batches are chunk-local; compare roots in coverage-local space.
            transform.origin += node.position
            result[transform.origin] = [transform,mm.get_instance_custom_data(i)]
    return result
