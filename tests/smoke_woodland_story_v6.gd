extends SceneTree
const STORY = preload("res://scripts/environment/woodland/woodland_story.gd")
const ART = preload("res://scripts/environment/woodland/woodland_story_geometry.gd")
const SURFACE = preload("res://scripts/environment/grass/grass_surface.gd")
const LEVEL = preload("res://scripts/levels/crossroads_scene.gd")
const FLOOR = preload("res://scripts/environment/woodland/forest_floor.gd")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var ok := true
    var counts: Dictionary = {}
    for kind in range(ART.LABELS.size()):
        var prop := ART.build(kind)
        var meshes := prop.find_children("*","MeshInstance3D",true,false)
        counts[ART.LABELS[kind]] = meshes.size()
        ok = _expect(meshes.size()>=6 and meshes.size()<=48 and prop.get_meta("decorative_only",false),"bounded decorative assembly") and ok
        ok = _expect(prop.find_children("*","CollisionObject3D",true,false).is_empty(),"no new physics or hidden walls") and ok
        for node in meshes:
            var visual := node as MeshInstance3D
            ok = _expect(visual.mesh!=null and visual.mesh.get_aabb().has_volume(),"valid visible mesh") and ok
            if visual.mesh==null:
                continue
            for surface in range(visual.mesh.get_surface_count()):
                var arrays := visual.mesh.surface_get_arrays(surface)
                var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
                for vertex in vertices:
                    var point := visual.transform*vertex
                    ok = _expect(point.is_finite() and Vector2(point.x,point.z).length()<=STORY.SITE_RADIUS+0.001,"assembly stays inside footprint") and ok
        prop.free()
    # Reproduce the actual initial local tree scatter using the level's
    # clearance predicate and RNG contract. Ridge/infill and countryside
    # anchors are not simulated by this CPU-only receipt.
    var level := LEVEL.new()
    var anchors: Array[Vector2] = []
    var rng := RandomNumberGenerator.new()
    rng.seed = 120519
    for i in range(232):
        var side := -1.0 if i%2==0 else 1.0
        var x := side*rng.randf_range(52.0,153.0)
        var z := rng.randf_range(-194.0,194.0)
        if not level._clear(x,z,2.5):
            continue
        anchors.append(Vector2(x,z))
        rng.randf_range(-PI,PI)
        rng.randf_range(0.85,1.35)
    level.free()
    var floor_layer := FLOOR.new()
    floor_layer.ecology_enabled = true
    floor_layer.collect(anchors)
    var obstacles: Array[Vector3] = []
    for key in floor_layer.placements:
        var kind := int(str(key).get_slice("|",0))
        for value in floor_layer.placements[key]:
            var pose: Transform3D = value
            obstacles.append(Vector3(pose.origin.x,pose.origin.z,FLOOR.footprint(kind,pose.basis.get_scale().x)))
    floor_layer.free()
    var story := STORY.new()
    story.survey(anchors,obstacles)
    var receipt: Dictionary = story.stats.duplicate(true)
    var first: Array[Dictionary] = story.sites.duplicate(true)
    ok = _expect(first.size()==ART.LABELS.size(),"all four authored districts fit initial local scatter") and ok
    var survey := SURFACE.new()
    for site in first:
        var at: Vector2 = site["at"]
        var pose: Transform3D = site["pose"]
        var trail: Array[Vector2] = site["trail"]
        ok = _expect(at.distance_to(STORY.SEARCH[int(site["kind"])])<=STORY.SEARCH_RADIUS+0.001,"district bounds") and ok
        ok = _expect(not survey.blocked(at,STORY.SITE_RADIUS+0.25),"site infrastructure clearance") and ok
        ok = _expect(absf(pose.origin.y-survey.sample_frame(at).x)<0.001,"terrain pivot") and ok
        for tree in anchors:
            ok = _expect(at.distance_to(tree)+0.001>=STORY.SITE_RADIUS+0.95,"tree clearance") and ok
        for item in obstacles:
            ok = _expect(at.distance_to(Vector2(item.x,item.y))+0.001>=STORY.SITE_RADIUS+item.z,"floor clearance") and ok
        ok = _expect(trail.size()>=5 and trail.size()<=STORY.TRAIL_STEPS,"bounded faded approach") and ok
        for point in trail:
            ok = _expect(not survey.blocked(point,0.73),"trail respects route reservation") and ok
            for tree in anchors:
                ok = _expect(point.distance_to(tree)+0.001>=1.43,"trail respects trunks") and ok
    anchors.reverse()
    obstacles.reverse()
    story.survey(anchors,obstacles)
    ok = _expect(first==story.sites and receipt==story.stats,"order-independent authored district fit") and ok
    story.survey([],[])
    ok = _expect(story.sites.is_empty() and story.stats["missing"].size()==4,"no trees means safe omission") and ok
    story.free()
    print("ASHFALL_WOODLAND_STORY_SURVEY: ",JSON.stringify({"sites":receipt,"meshes":counts}))
    print("ASHFALL_WOODLAND_STORY_V6: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _expect(condition: bool,label: String) -> bool:
    if not condition:
        push_error(label)
    return condition
