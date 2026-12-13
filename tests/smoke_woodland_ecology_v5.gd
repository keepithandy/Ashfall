extends SceneTree
const ECO = preload("res://scripts/environment/woodland/woodland_ecology.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const FLOOR = preload("res://scripts/environment/woodland/forest_floor.gd")
const GEO = preload("res://scripts/environment/woodland/forest_floor_geometry.gd")
const BG = preload("res://scripts/environment/crossroads_background_dressing.gd")
const SURFACE = preload("res://scripts/environment/grass/grass_surface.gd")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var ok := true
    var land = PROFILE.new()
    var dry: Dictionary = {}
    var wet: Dictionary = {}
    for i in range(300):
        var at := Vector2(200.0+float(i%30),-100.0+float(i))
        var taxon := ECO.species_for("broadleaf",at,i)
        dry[taxon] = int(dry.get(taxon,0))+1
        var z := float(i%200)-100.0
        var center := PROFILE.creek_center_x(z)
        ok = _expect(is_equal_approx(center,land.creek_x(z)),"shared creek center") and ok
        var creek := Vector2(center+22.0,z)
        taxon = ECO.species_for("broadleaf",creek,i)
        wet[taxon] = int(wet.get(taxon,0))+1
    ok = _expect(dry.has("white_oak") and dry.has("sugar_maple") and not dry.has("river_birch"),"upland oak/maple mix") and ok
    ok = _expect(wet.has("river_birch") and ECO.species_for("pine",Vector2.ZERO,0)=="white_pine","riparian birch and conifer") and ok
    var sizes: Dictionary = {}
    for taxon in ECO.SPECIES:
        var kind := "pine" if taxon=="white_pine" else "broadleaf"
        var near := TREES.crown(kind,false,true,0,taxon)
        var far := TREES.crown(kind,true,true,0,taxon)
        var outer := TREES.woodland_crown(kind,0,taxon)
        ok = _expect(near.get_surface_count()==2 and far.get_surface_count()==2 and outer.get_surface_count()==2,"species LOD surfaces") and ok
        ok = _expect(near==TREES.crown(kind,false,true,0,taxon) and near.get_aabb().has_volume(),"species cache and geometry") and ok
        sizes[taxon] = near.get_aabb().size.x
        if taxon=="river_birch":
            ok = _expect(near.surface_get_material(1)==TREES.BIRCH_BARK and far.surface_get_material(1)==TREES.BIRCH_BARK,"birch bark in both tiers") and ok
    ok = _expect(float(sizes["white_oak"])>float(sizes["river_birch"]),"oak and birch silhouettes") and ok
    var owner := Node3D.new()
    var grass := Node3D.new()
    grass.name = "AshfallGrassCoverage"
    owner.add_child(grass)
    var background = BG.new()
    owner.add_child(background)
    background.collect_placements()
    var anchors: Array[Vector2] = background.forest_floor_anchors()
    var floor_layer = FLOOR.new()
    owner.add_child(floor_layer)
    floor_layer.ecology_enabled = true
    floor_layer.collect(anchors)
    var stats: Dictionary = floor_layer.stats.duplicate(true)
    var original: Dictionary = floor_layer.placements.duplicate(true)
    var survey = SURFACE.new()
    var counts := [0,0,0,0,0,0,0,0,0]
    var cells: Dictionary = {}
    for key in original:
        var parts := str(key).split("|")
        var kind := int(parts[0])
        var cell := Vector2i(int(parts[2]),int(parts[3]))
        for value in original[key]:
            var pose: Transform3D = value
            var at := Vector2(pose.origin.x,pose.origin.z)
            var radius := FLOOR.footprint(kind,pose.basis.get_scale().x)
            ok = _expect(not survey.blocked(at,radius+0.19),"ecology protected route clearance") and ok
            counts[kind] += 1
            cells[cell] = int(cells.get(cell,0))+1
    for cell in cells:
        ok = _expect(int(cells[cell])<=FLOOR.MAX_PER_CELL,"shared cell budget") and ok
    ok = _expect(counts==stats["kinds"] and int(stats["accepted"])<=FLOOR.MAX_TOTAL,"shared total and kind accounting") and ok
    for kind in range(5,9):
        ok = _expect(counts[kind]>0,"ecology category present "+GEO.KINDS[kind]) and ok
    anchors.reverse()
    floor_layer.collect(anchors)
    ok = _expect(original==floor_layer.placements and stats==floor_layer.stats,"ecology deterministic under reordered anchors") and ok
    owner.free()
    print("ASHFALL_ECOLOGY_SURVEY: ",JSON.stringify({"upland":dry,"riparian":wet,"floor":stats}))
    print("ASHFALL_WOODLAND_ECOLOGY_V5: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _expect(condition: bool,label: String) -> bool:
    if not condition:
        push_error(label)
    return condition
