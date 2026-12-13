extends SceneTree
const FLOOR = preload("res://scripts/environment/woodland/forest_floor.gd")
const GEOMETRY = preload("res://scripts/environment/woodland/forest_floor_geometry.gd")
const BACKGROUND = preload("res://scripts/environment/crossroads_background_dressing.gd")
const SURFACE = preload("res://scripts/environment/grass/grass_surface.gd")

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
    var anchors: Array[Vector2] = background.forest_floor_anchors()
    var floor_layer = FLOOR.new()
    owner.add_child(floor_layer)
    floor_layer.collect(anchors)
    var first: Dictionary = floor_layer.placements.duplicate(true)
    var stats: Dictionary = floor_layer.stats.duplicate(true)
    var survey = SURFACE.new()
    var ok := _expect(int(stats["accepted"])>0 and int(stats["accepted"])<=FLOOR.MAX_TOTAL,"accepted count")
    ok = _expect(int(stats["attempts"])==int(stats["accepted"])+int(stats["rejected_ground"])+int(stats["rejected_spacing"])+int(stats["rejected_budget"]),"attempt accounting") and ok
    ok = _expect(int(stats["clearings"])>0 and int(stats["unique_anchors"])==anchors.size(),"clearings and anchor identity") and ok
    var cells: Dictionary = {}
    var counts := [0,0,0,0,0]
    var occupied: Dictionary = {}
    for key in first:
        var parts := str(key).split("|")
        var kind := int(parts[0])
        var cell := Vector2i(int(parts[2]),int(parts[3]))
        for value in first[key]:
            var pose: Transform3D = value
            var at := Vector2(pose.origin.x,pose.origin.z)
            var scale := pose.basis.get_scale().x
            var radius := FLOOR.footprint(kind,scale)
            ok = _expect(Vector2i(floori(at.x/FLOOR.CELL),floori(at.y/FLOOR.CELL))==cell,"spatial batch ownership") and ok
            cells[cell] = int(cells.get(cell,0))+1
            counts[kind] += 1
            ok = _expect(not survey.blocked(at,radius+0.19),"reserved infrastructure clearance") and ok
            var frame: Vector4 = survey.sample_frame(at)
            ok = _expect(absf(pose.origin.y-frame.x+0.018)<0.001,"grounded pivot") and ok
            ok = _expect(pose.basis.y.normalized().dot(Vector3(frame.y,frame.z,frame.w))>0.999,"terrain normal alignment") and ok
            var bin := Vector2i(floori(at.x/3.0),floori(at.y/3.0))
            for dz in range(-1,2):
                for dx in range(-1,2):
                    for other in occupied.get(bin+Vector2i(dx,dz),[]):
                        ok = _expect(at.distance_to(other[0])+0.001>=radius+float(other[1])+0.10,"floor footprint overlap") and ok
            if not occupied.has(bin):
                occupied[bin]=[]
            occupied[bin].append([at,radius])
    for cell in cells:
        ok = _expect(int(cells[cell])<=FLOOR.MAX_PER_CELL,"cell budget") and ok
    ok = _expect(counts==stats["kinds"],"kind totals") and ok
    anchors.reverse()
    floor_layer.collect(anchors)
    ok = _expect(first==floor_layer.placements and stats==floor_layer.stats,"order-independent deterministic scatter") and ok
    # Geometry is independently testable even for a sparse habitat where
    # a particular species is absent. Confirm every vertex fits the declared
    # horizontal clearance disc, not merely an approximate mesh bounding box.
    for kind in range(GEOMETRY.KINDS.size()):
        for variant in range(2):
            var mesh := GEOMETRY.build(kind,variant)
            ok = _expect(mesh!=null and mesh.get_surface_count()>0,"mesh surfaces") and ok
            if mesh==null:
                continue
            ok = _expect(mesh==GEOMETRY.build(kind,variant),"cache reuse") and ok
            var triangles := 0
            for surface in range(mesh.get_surface_count()):
                var arrays := mesh.surface_get_arrays(surface)
                var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
                for vertex in verts:
                    ok = _expect(vertex.is_finite() and Vector2(vertex.x,vertex.z).length()<=float(GEOMETRY.RADII[kind])+0.001,"declared footprint bound") and ok
                var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
                triangles += int(indices.size()/3) if not indices.is_empty() else int(verts.size()/3)
            ok = _expect(triangles>0 and triangles<=1000,"per-asset triangle bound") and ok
    floor_layer.collect([])
    ok = _expect(floor_layer.placements.is_empty() and int(floor_layer.stats["accepted"])==0,"empty anchor handling") and ok
    owner.free()
    print("ASHFALL_FOREST_FLOOR_SURVEY: ",JSON.stringify(stats))
    print("ASHFALL_FOREST_FLOOR_V2: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _expect(condition: bool,label: String) -> bool:
    if not condition:
        push_error(label)
    return condition
