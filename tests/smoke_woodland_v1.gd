extends SceneTree
const BACKGROUND = preload("res://scripts/environment/crossroads_background_dressing.gd")
const SURFACE = preload("res://scripts/environment/grass/grass_surface.gd")
const TREES = preload("res://scripts/levels/crossroads_living_trees.gd")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var owner := Node3D.new()
    var grass := Node3D.new()
    grass.name = "AshfallGrassCoverage"
    owner.add_child(grass)
    var background = BACKGROUND.new()
    owner.add_child(background)
    background.collect_placements()
    var original: Dictionary = background.placements.duplicate(true)
    var stats: Dictionary = background.placement_stats()
    var accepted := int(stats["trees"])+int(stats["scrub"])
    var ok := _expect(int(stats["trees"])>0,"woodland survey contains trees")
    if BACKGROUND.PROFILE.LOW_VEGETATION:
        ok = _expect(int(stats["scrub"])>0 and int(stats["skipped_disabled"])==0,"scrub enabled in survey") and ok
    else:
        ok = _expect(int(stats["scrub"])==0 and int(stats["skipped_disabled"])>0,"scrub disabled in survey") and ok
    ok = _expect(_balanced(stats),"placement accounting") and ok
    ok = _expect(int(stats["retired_grass"])>0 and int(stats["rejected_reserved"])>0,"grass replacement and shared masks") and ok
    var survey = SURFACE.new()
    var counted := 0
    var bins: Dictionary = {}
    var seen_variants: Dictionary = {}
    for key in original:
        var parts := str(key).split("|")
        var kind := parts[0]
        ok = _expect(kind!="Grass","no overlapping background grass") and ok
        var is_tree := kind=="Pine" or kind=="Broadleaf"
        ok = _expect(is_tree or BACKGROUND.PROFILE.LOW_VEGETATION,"disabled scrub in placement batches") and ok
        if is_tree:
            seen_variants[BACKGROUND.crown_variant(int(parts[1]),int(parts[2]),kind)] = true
        for pose in original[key]:
            var at := Vector2(pose.origin.x,pose.origin.z)
            var scale: Vector3 = pose.basis.get_scale()
            var size := maxf(scale.x,scale.z)
            var radius := BACKGROUND.tree_radius(size) if is_tree else 0.25
            ok = _expect(not survey.blocked(at,radius),"plant inside reserved infrastructure: "+str(at)) and ok
            ok = _expect(absf(pose.origin.y-survey.land.surface_height_at(at.x,at.y)+0.035)<0.001,"plant not seated: "+str(at)) and ok
            counted += 1
            if is_tree:
                var cell := Vector2i(floori(at.x/BACKGROUND.SPACING_CELL),floori(at.y/BACKGROUND.SPACING_CELL))
                for dz in range(-1,2):
                    for dx in range(-1,2):
                        for other in bins.get(cell+Vector2i(dx,dz),[]):
                            ok = _expect(at.distance_to(other[0])+0.001>=radius+float(other[1]),"background trunk overlap") and ok
                if not bins.has(cell):
                    bins[cell]=[]
                bins[cell].append([at,radius])
    ok = _expect(counted==accepted and seen_variants.size()==BACKGROUND.CROWN_VARIANTS,"placement totals and crown diversity") and ok
    # Rendering partitions must preserve every accepted world transform,
    # including negative coordinates, without changing botanical cells.
    var partitioned_count := 0
    for key in original:
        var cells: Dictionary = BACKGROUND.partition_render_poses(original[key])
        var recovered: Array = []
        for cell_key in cells:
            var cell: Vector2i = cell_key
            for pose in cells[cell]:
                var tf: Transform3D = pose
                ok = _expect(Vector2i(floori(tf.origin.x/BACKGROUND.RENDER_CELL),floori(tf.origin.z/BACKGROUND.RENDER_CELL))==cell,"render cell mismatch") and ok
                recovered.append(tf)
                partitioned_count += 1
        ok = _expect(recovered.size()==original[key].size(),"render partition count") and ok
        for pose in original[key]:
            ok = _expect(recovered.has(pose),"render partition lost pose") and ok
    ok = _expect(partitioned_count==accepted,"render partition total") and ok
    background.collect_placements()
    ok = _expect(original==background.placements and stats==background.placement_stats(),"repeatable placement survey") and ok
    # Match the live scene as well as the standalone tree survey above.
    if not BACKGROUND.PROFILE.LOW_VEGETATION:
        background.trees_enabled = false
        background.collect_placements()
        var disabled: Dictionary = background.placement_stats()
        ok = _expect(background.placements.is_empty() and disabled["trees"]==0 and disabled["scrub"]==0,
            "disabled vegetation placed") and ok
        ok = _expect(disabled["attempts"]==stats["attempts"] and disabled["skipped_disabled"]>stats["skipped_disabled"],
            "disabled tree candidates missing from survey") and ok
        ok = _expect(_balanced(disabled),"disabled placement accounting") and ok
    owner.free()
    for species in ["pine","broadleaf","shrub"]:
        for variant in range(BACKGROUND.CROWN_VARIANTS):
            var mesh := TREES.crown(species,true,species!="shrub",variant)
            ok = _expect(mesh!=null and mesh.get_surface_count()==2,"missing crown surfaces") and ok
            if mesh!=null:
                var bounds := mesh.get_aabb()
                ok = _expect(bounds.has_volume() and bounds.size.is_finite(),"invalid crown bounds") and ok
                ok = _expect(mesh==TREES.crown(species,true,species!="shrub",variant),"crown cache not reused") and ok
    print("ASHFALL_WOODLAND_SURVEY: ",JSON.stringify(stats))
    print("ASHFALL_WOODLAND_V1: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _balanced(stats: Dictionary) -> bool:
    var total := int(stats["trees"])+int(stats["scrub"])+int(stats["retired_grass"])+int(stats["skipped_disabled"])
    for reason in ["rejected_bounds","rejected_route","rejected_reserved","rejected_spacing"]:
        total += int(stats[reason])
    return total==int(stats["attempts"])

func _expect(condition: bool,label: String) -> bool:
    if not condition:
        push_error(label)
    return condition
