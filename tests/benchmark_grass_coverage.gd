extends SceneTree
## Repeatable CPU-only streaming sample. No gameplay, GPU or FPS claims.
const COVERAGE = preload("res://scenes/nature/grass/ashfall_grass_coverage.tscn")
const STATIONS := [Vector2(16.0,174.0),Vector2(-145.0,65.0),Vector2(72.0,-151.0),Vector2(-353.0,-185.0)]
const BUILDS_PER_STATION := 12

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var packed := load("res://scenes/levels/crossroads.tscn") as PackedScene
    if packed==null:
        push_error("Crossroads scene failed to load")
        quit(1)
        return
    var live := packed.instantiate()
    var source := live.get_node_or_null("AshfallGrassCoverage")
    if source==null:
        live.free()
        push_error("Live grass layer missing")
        quit(1)
        return
    var grass = COVERAGE.instantiate()
    for property in ["terrain_mode","style","width","depth","density","chunk_size","near_distance","mid_distance","render_distance","blade_height","wind_strength","max_slope_degrees","placement_seed","patch_variation","habitat_strength","wind_direction_degrees","botanical_strength","seasonal_dryness","ground_integration","avoid_infrastructure","exclusion_rects"]:
        grass.set(property,source.get(property))
    live.free()
    root.add_child(grass)
    grass.set_process(false)
    grass._reset()
    var ok := true
    for station in STATIONS:
        grass._plan(station)
        var builds := 0
        var tier_builds := [0,0,0]
        # Sample each LOD, not just the closest near chunks.
        for tier in range(3):
            for id in grass._pending.duplicate():
                if tier_builds[tier]>=BUILDS_PER_STATION/3:
                    break
                if not grass._wanted.has(id) or int(grass._wanted[id])!=tier:
                    continue
                grass._pending.erase(id)
                grass._build_chunk(id,tier)
                tier_builds[tier] += 1
                builds += 1
        var metrics: Dictionary = grass.stats()
        print("ASHFALL_GRASS_BENCH_STATION ",JSON.stringify({"x":station.x,"z":station.y,"builds":builds,"tier_builds":tier_builds,"metrics":metrics}))
        ok = ok and builds>0 and int(metrics["resident"])<=grass.MAX_RESIDENT
        for chunk in grass._chunks.values():
            ok = ok and int(chunk["count"])<=grass.chunk_size*grass.chunk_size*grass.density
            ok = ok and int(chunk["litter"])<=grass.MAX_LITTER_PER_CHUNK
    var final_metrics: Dictionary = grass.stats()
    print("ASHFALL_GRASS_BENCH_TOTAL ",JSON.stringify(final_metrics))
    print("ASHFALL_GRASS_BENCH: ","PASS" if ok else "FAIL")
    grass.free()
    quit(0 if ok else 1)
