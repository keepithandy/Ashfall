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
    grass._plan(Vector2(600,600))
    ok = ok and not grass._chunks.has(id)
    var surface = SURFACE.new()
    for at in [Vector2(30.73,12.18),Vector2(-179.97,209.8),Vector2(180.1,20.42),Vector2(-210.7,-240.8),Vector2(310.2,429.8)]:
        var value: Vector2 = surface.sample(at)
        var expected: float = surface.land.surface_height_at(at.x,at.y)
        ok = ok and value.is_finite() and absf(value.x-expected)<0.001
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
    ok = ok and surface.blocked(road_at,0.9)
    ok = ok and surface.blocked(Vector2(12,181),0.9)
    ok = ok and not surface.sample(Vector2(701,0)).is_finite()
    grass.free()
    print("ASHFALL_GRASS_COVERAGE: ", "PASS" if ok else "FAIL")
    quit(0 if ok else 1)
