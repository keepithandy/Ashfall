@tool
extends Node3D
## Scene composition only: existing assets, terrain-matched routes and seeded vegetation.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const ROAD_ALBEDO = preload("res://assets/materials/concrete_floor_worn_001/albedo.jpg")
const ROAD_NORMAL = preload("res://assets/materials/concrete_floor_worn_001/normal.jpg")
const ROAD_ROUGHNESS = preload("res://assets/materials/concrete_floor_worn_001/roughness.jpg")
const SOIL_ALBEDO = preload("res://assets/materials/forest_ground_05/albedo.jpg")
const SOIL_NORMAL = preload("res://assets/materials/forest_ground_05/normal.jpg")
const PINE = preload("res://scenes/nature/forest_pine.tscn")
const BARE = preload("res://scenes/nature/bare_tree.tscn")
const BATCH_SOURCES := {
    "Grass": preload("res://scenes/nature/extra/dry_grass_tuft.tscn"),
    "Shrub": preload("res://scenes/nature/low_shrub.tscn"),
    "Fern": preload("res://scenes/nature/fern_clump.tscn"),
    "Bramble": preload("res://scenes/nature/dry_bramble.tscn"),
    "Stones": preload("res://scenes/nature/extra/stone_scatter.tscn")
}
var land = PROFILE.new()
var rng := RandomNumberGenerator.new()
var trees_placed := 0
var vegetation_placed := 0
var route_meshes := 0
var shoulder_meshes := 0
var batches: Dictionary = {}

func _ready() -> void:
    _ground_houses()
    if Engine.is_editor_hint() and DisplayServer.get_name() == "headless":
        return
    if not $Roads.has_node("VillageRoad"):
        _build_routes()
    if not $LocalNature.has_node("TreeStands"):
        _build_nature()
    var z := 174.0
    var x: float = land.main_road_x(z)
    var arrival := Vector3(x, land.surface_height_at(x, z) + 0.08, z)
    if Engine.is_editor_hint():
        $Player.position = arrival
    else:
        $Player.set_arrival(arrival, 0.0)

func _ground_houses() -> void:
    for site in PROFILE.HOMES:
        var house := $Houses.get_node_or_null(str(site["name"])) as Node3D
        if house == null:
            push_error("Crossroads residence missing: " + str(site["name"]))
            continue
        house.position.y = land.site_floor_height(site) + 0.04

func _material(tint: Color, color_map: Texture2D, normal_map: Texture2D) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.albedo_texture = color_map
    mat.normal_enabled = true
    mat.normal_texture = normal_map
    mat.normal_scale = 0.65
    mat.roughness = 0.92
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    return mat

func _build_routes() -> void:
    var asphalt := _material(Color(0.43, 0.44, 0.42), ROAD_ALBEDO, ROAD_NORMAL)
    asphalt.roughness_texture = ROAD_ROUGHNESS
    var dirt := _material(Color(0.80, 0.72, 0.58), SOIL_ALBEDO, SOIL_NORMAL)
    var verge := _material(Color(0.61, 0.58, 0.49), SOIL_ALBEDO, SOIL_NORMAL)
    _route("VillageRoad", PROFILE.MAIN_ROAD, PROFILE.MAIN_WIDTH, asphalt, 0.0, 0.072)
    _route("WestBackTrack", PROFILE.WEST_CART_TRACK, PROFILE.TRACK_WIDTH, dirt, 0.0, 0.052)
    _route("EastBackTrack", PROFILE.EAST_FARM_LANE, PROFILE.TRACK_WIDTH, dirt, 0.0, 0.052)
    _route("WestRoadShoulder", PROFILE.MAIN_ROAD, 1.30, verge, -3.48, 0.043, false)
    _route("EastRoadShoulder", PROFILE.MAIN_ROAD, 1.30, verge, 3.48, 0.043, false)
    for i in range(PROFILE.HOMES.size()):
        var site: Dictionary = PROFILE.HOMES[i]
        var door: Vector2 = land.door_approach(site)
        var road: Vector2 = land.approach_start(site)
        _route("HouseApproach%02d" % i, [road, road.lerp(door, 0.55) + Vector2(0.0, 0.35 * sin(float(i))), door], 1.25, verge)

func _route(label: String, path: Array, width: float, material: Material, offset: float = 0.0, elevation: float = 0.058, main_route: bool = true) -> void:
    var points: Array[Vector2] = []
    points.append(path[0])
    for i in range(path.size() - 1):
        var a: Vector2 = path[i]
        var b: Vector2 = path[i + 1]
        var count := maxi(1, ceili(a.distance_to(b) / 1.0))
        for j in range(1, count + 1):
            points.append(a.lerp(b, float(j) / float(count)))
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(material)
    var bands := maxi(2, ceili(width / 0.9))
    for i in range(points.size() - 1):
        var a := points[i]
        var b := points[i + 1]
        var sa := _side(points, i)
        var sb := _side(points, i + 1)
        for j in range(bands):
            var lo := offset + width * (float(j) / bands - 0.5)
            var hi := offset + width * (float(j + 1) / bands - 0.5)
            var va := a + sa * lo
            var vb := a + sa * hi
            var vc := b + sb * lo
            var vd := b + sb * hi
            for point in [va, vc, vb, vb, vc, vd]:
                var p: Vector2 = point
                st.set_normal(Vector3.UP)
                st.set_uv(p / 4.0)
                st.add_vertex(Vector3(p.x, _ground(p.x, p.y) + elevation, p.y))
    st.generate_tangents()
    var mesh := MeshInstance3D.new()
    mesh.name = label
    mesh.mesh = st.commit()
    mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    $Roads.add_child(mesh)
    if main_route:
        route_meshes += 1
    else:
        shoulder_meshes += 1

func _side(points: Array[Vector2], i: int) -> Vector2:
    var a := (points[i] - points[maxi(i - 1, 0)]).normalized()
    var b := (points[mini(i + 1, points.size() - 1)] - points[i]).normalized()
    if a.is_zero_approx():
        a = b
    if b.is_zero_approx():
        b = a
    var left := Vector2(-a.y, a.x)
    var right := Vector2(-b.y, b.x)
    var joined := (left + right).normalized()
    return right if joined.is_zero_approx() else joined * minf(1.3, 1.0 / maxf(0.7, joined.dot(right)))

func _clear(x: float, z: float, margin: float) -> bool:
    if land.is_thoroughfare(x, z, margin):
        return false
    for site in PROFILE.HOMES:
        var hx := float(site["x"])
        var hz := float(site["z"])
        if Vector2(x - hx, z - hz).length() < 10.0 + margin:
            return false
        # Keep the full front approach open, not just the front door.
        if absf(z - hz) < 3.3 + margin and x * float(site["side"]) > 0.0 and absf(x) < absf(hx):
            return false
    return true

func _build_nature() -> void:
    rng.seed = 120519
    var trees := Node3D.new()
    trees.name = "TreeStands"
    $LocalNature.add_child(trees)
    for i in range(180):
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := side * rng.randf_range(52.0, 153.0)
        var z := rng.randf_range(-194.0, 194.0)
        if not _clear(x, z, 2.5):
            continue
        var packed: PackedScene = BARE if i % 5 == 0 else PINE
        var tree := packed.instantiate() as Node3D
        tree.name = "WoodlandTree%03d" % i
        tree.position = Vector3(x, _ground(x, z), z)
        tree.rotation.y = rng.randf_range(-PI, PI)
        tree.scale = Vector3.ONE * rng.randf_range(0.75, 1.20)
        trees.add_child(tree)
        trees_placed += 1
    for i in range(2100):
        var x := rng.randf_range(-132.0, 132.0)
        var z := rng.randf_range(-202.0, 202.0)
        if i % 3 != 0:
            var side := -1.0 if i % 2 == 0 else 1.0
            x = land.main_road_x(z) + side * rng.randf_range(6.2, 24.0)
        if not _clear(x, z, 0.25):
            continue
        var kind := "Grass"
        if i % 11 == 0:
            kind = "Stones"
        elif i % 7 == 0:
            kind = "Fern"
        elif i % 5 == 0:
            kind = "Bramble"
        elif i % 3 == 0:
            kind = "Shrub"
        var cell := Vector2i(floori(x / 55.0), floori(z / 55.0))
        var key := "%s|%d|%d" % [kind, cell.x, cell.y]
        if not batches.has(key):
            batches[key] = []
        var transforms: Array = batches[key]
        var basis := Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
        transforms.append(Transform3D(basis, Vector3(x, _ground(x, z) - 0.015, z)))
        vegetation_placed += 1
    _create_batches()

func _create_batches() -> void:
    var parent := Node3D.new()
    parent.name = "VegetationBatches"
    $LocalNature.add_child(parent)
    for kind in BATCH_SOURCES.keys():
        var sample := (BATCH_SOURCES[kind] as PackedScene).instantiate() as Node3D
        var sources := sample.find_children("*", "MeshInstance3D", true, false)
        if sample is MeshInstance3D:
            sources.push_front(sample)
        for key in batches.keys():
            if not str(key).begins_with(str(kind) + "|"):
                continue
            var placements: Array = batches[key]
            for i in range(sources.size()):
                var source := sources[i] as MeshInstance3D
                if source.mesh == null:
                    continue
                var local := source.transform
                var ancestor := source.get_parent()
                while ancestor is Node3D and ancestor != sample:
                    local = (ancestor as Node3D).transform * local
                    ancestor = ancestor.get_parent()
                var mm := MultiMesh.new()
                mm.transform_format = MultiMesh.TRANSFORM_3D
                mm.mesh = source.mesh
                mm.instance_count = placements.size()
                for j in range(placements.size()):
                    var placement: Transform3D = placements[j]
                    mm.set_instance_transform(j, placement * local)
                var visual := MultiMeshInstance3D.new()
                visual.name = "%s_%d" % [str(key).replace("|", "_"), i]
                visual.multimesh = mm
                if source.material_override != null:
                    visual.material_override = source.material_override
                visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                visual.visibility_range_end = 175.0
                parent.add_child(visual)
        sample.free()

func _ground(x: float, z: float) -> float:
    # Outer fields have a 15m collision grid. Sample the *actual triangle
    # planes*, not the analytic height function, so tree roots sit on the
    # physical ground and no low shrub hovers in a coarse field triangle.
    if absf(x) <= PROFILE.WIDTH * 0.5 and absf(z) <= PROFILE.DEPTH * 0.5:
        return land.surface_height_at(x, z)
    if z < -210.0:
        return _field_height(x, z, -700.0, 700.0, -750.0, -210.0, 92, 36)
    if z > 210.0:
        return _field_height(x, z, -700.0, 700.0, 210.0, 750.0, 92, 36)
    if x < -180.0:
        return _field_height(x, z, -700.0, -180.0, -210.0, 210.0, 36, 30)
    return _field_height(x, z, 180.0, 700.0, -210.0, 210.0, 36, 30)


func _field_height(x: float, z: float, west: float, east: float, north: float, south: float, cols: int, rows: int) -> float:
    var dx := (east - west) / float(cols)
    var dz := (south - north) / float(rows)
    var gx := clampf((x - west) / dx, 0.0, float(cols) - 0.00001)
    var gz := clampf((z - north) / dz, 0.0, float(rows) - 0.00001)
    var col := int(floor(gx))
    var row := int(floor(gz))
    var tx := gx - float(col)
    var tz := gz - float(row)
    var x0 := west + float(col) * dx
    var z0 := north + float(row) * dz
    var a := land.outer_height_at(x0, z0)
    var b := land.outer_height_at(x0 + dx, z0)
    var c := land.outer_height_at(x0, z0 + dz)
    var d := land.outer_height_at(x0 + dx, z0 + dz)
    if tx + tz <= 1.0:
        return a * (1.0 - tx - tz) + b * tx + c * tz
    return d * (tx + tz - 1.0) + b * (1.0 - tz) + c * (1.0 - tx)


