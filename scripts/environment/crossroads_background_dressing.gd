@tool
extends Node3D
## Crossroads countryside composition, v2.3.
## Field-edge shelterbelts, small copses and planted margins.
## Everything here is visual. All vegetation meshes/materials are reused
## from the existing Ashfall scenes. No new collisions or game systems.
##
## Placement/variant cells are 170 m; rendering batches are 64 m cells.
## Smaller bounds improve culling at the cost of more potential draw calls.
const LIVING_TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const GRASS_LIBRARY = preload("res://scripts/environment/ashfall_grass_library.gd")
const VEGETATION_STYLE = preload("res://scripts/levels/crossroads_vegetation_style.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const PINE = preload("res://scenes/nature/forest_pine.tscn")
const BARE = preload("res://scenes/nature/bare_tree.tscn")
const SHRUB = preload("res://scenes/nature/low_shrub.tscn")
const BRAMBLE = preload("res://scenes/nature/dry_bramble.tscn")
const GRASS = preload("res://scenes/nature/extra/dry_grass_tuft.tscn")
const CELL := 170.0
const RENDER_CELL := 64.0
const CLEARANCE = preload("res://scripts/environment/grass/grass_surface.gd")
const SPACING_CELL := 4.0
const CROWN_VARIANTS := 4

const SOURCES := {
    "Pine": PINE, "Broadleaf": BARE, "Shrub": SHRUB,
    "Bramble": BRAMBLE, "Grass": GRASS
}

const BELTS := [
    # Long western and eastern village shelterbelts, broken and irregular.
    [Vector2(-238.0, -630.0), Vector2(-243.0, 610.0), 3, 12.0],
    [Vector2(246.0, -650.0), Vector2(252.0, 605.0), 3, 12.0],
    # Cross-field windbreaks; road opening is enforced at placement.
    [Vector2(-570.0, -347.0), Vector2(555.0, -362.0), 2, 14.2],
    [Vector2(-545.0, 345.0), Vector2(570.0, 365.0), 2, 14.2],
    # Fainter deeper belts give the long horizon more than one silhouette.
    [Vector2(-511.0, -580.0), Vector2(-504.0, 540.0), 2, 17.0],
    [Vector2(518.0, -585.0), Vector2(512.0, 540.0), 2, 17.0],
    # Outer belts make the furthest playable country read as sheltered,
    # rather than ending on an empty straight horizon.
    [Vector2(-624.0, -590.0), Vector2(-634.0, 593.0), 2, 19.0],
    [Vector2(626.0, -590.0), Vector2(638.0, 590.0), 2, 19.0],
    [Vector2(-555.0, -628.0), Vector2(554.0, -638.0), 2, 19.0],
    [Vector2(-555.0, 628.0), Vector2(554.0, 639.0), 2, 19.0]
]

# Existing hedgerows define the field margins across the continuous grass.
const FIELDS := [
    [-655.0, -307.0, -560.0, -382.0],
    [-645.0, -332.0, -319.0, -144.0],
    [-650.0, -311.0, -82.0, 124.0],
    [-652.0, -308.0, 201.0, 321.0],
    [313.0, 659.0, -570.0, -381.0],
    [319.0, 650.0, -320.0, -139.0],
    [312.0, 650.0, -81.0, 133.0],
    [306.0, 658.0, 199.0, 313.0],
    [-362.0, -40.0, -629.0, -468.0],
    [48.0, 381.0, 490.0, 631.0],
    [-379.0, -49.0, 481.0, 624.0],
    [52.0, 384.0, -638.0, -474.0]
]

var land = PROFILE.new()
var rng := RandomNumberGenerator.new()
var placements: Dictionary = {}
var planted_trees := 0
var planted_scrub := 0
var belts_authored := 0
var planted_groves := 0
var draw_batches := 0
var road_margin_checks := 0
var prototypes_used := 0
var placement_attempts := 0
var rejected_bounds := 0
var rejected_route := 0
var rejected_reserved := 0
var rejected_spacing := 0
var retired_grass := 0
var skipped_disabled := 0
var _clearance = CLEARANCE.new()
var _occupied: Dictionary = {}
@export var trees_enabled := true


func _ready() -> void:
    build()


func build() -> void:
    if has_node("LandscapeComposition"):
        return
    var root := Node3D.new()
    root.name = "LandscapeComposition"
    add_child(root)
    var vegetation := Node3D.new()
    vegetation.name = "BatchedVegetation"
    root.add_child(vegetation)

    collect_placements()
    _build_batches(vegetation)

# Source-only survey: the test and runtime use precisely the same scatter.
# No meshes, Nodes or collisions are generated here.
func collect_placements() -> void:
    rng.seed = 231118
    placements.clear()
    _occupied.clear()
    placement_attempts = 0
    rejected_bounds = 0
    rejected_route = 0
    rejected_reserved = 0
    rejected_spacing = 0
    retired_grass = 0
    skipped_disabled = 0
    planted_trees = 0
    planted_scrub = 0
    belts_authored = 0
    planted_groves = 0
    draw_batches = 0
    road_margin_checks = 0
    prototypes_used = 0
    _shelterbelts()
    _small_woodlands()
    _field_margins()
    _road_edges()
    _occupied.clear()

func placement_stats() -> Dictionary:
    return {"attempts":placement_attempts,"trees":planted_trees,"scrub":planted_scrub,
        "rejected_bounds":rejected_bounds,"rejected_route":rejected_route,
        "rejected_reserved":rejected_reserved,"rejected_spacing":rejected_spacing,
        "retired_grass":retired_grass,"skipped_disabled":skipped_disabled,
        "batches":draw_batches,"prototypes":prototypes_used}

static func crown_variant(cx: int, cz: int, kind: String) -> int:
    var salt := 0 if kind=="Pine" else (1 if kind=="Broadleaf" else 2)
    return posmod(cx*37+cz*19+salt,CROWN_VARIANTS)

static func tree_radius(size: float) -> float:
    return clampf(size*0.90,0.85,1.8)

# A bounded local grid prevents interpenetrating trunk clusters within this
# background layer. No collision is added; other vegetation layers are separate.
func _reserve_tree(at: Vector2,radius: float) -> bool:
    var cell := Vector2i(floori(at.x/SPACING_CELL),floori(at.y/SPACING_CELL))
    for dz in range(-1,2):
        for dx in range(-1,2):
            for other in _occupied.get(cell+Vector2i(dx,dz),[]):
                if at.distance_squared_to(other[0])<pow(radius+float(other[1]),2.0):
                    return false
    if not _occupied.has(cell):
        _occupied[cell] = []
    _occupied[cell].append([at,radius])
    return true


func _ground(x: float, z: float) -> float:
    return land.surface_height_at(x,z)

func _open_route(point: Vector2, radius: float = 0.0) -> bool:
    road_margin_checks += 1
    # Road shoulders, rear cart tracks and all twelve private approaches
    # stay traversable. The belts form no invisible walls.
    if land.distance_to_line(point, PROFILE.MAIN_ROAD) < 10.0 + radius:
        return true
    if land.distance_to_line(point, PROFILE.WEST_CART_TRACK) < 7.0 + radius:
        return true
    if land.distance_to_line(point, PROFILE.EAST_FARM_LANE) < 7.0 + radius:
        return true
    if absf(point.x) <= 178.0 and absf(point.y) <= 205.0:
        for site in PROFILE.HOMES:
            if point.distance_to(Vector2(float(site["x"]), float(site["z"]))) < 21.0 + radius:
                return true
    return false


func _plant(kind: String, pos: Vector2, size: float = 1.0, ignore_road: bool = false) -> void:
    placement_attempts += 1
    if absf(pos.x) > 670.0 or absf(pos.y) > 710.0:
        rejected_bounds += 1
        return
    if not ignore_road and _open_route(pos):
        rejected_route += 1
        return
    var angle := rng.randf_range(-PI, PI)
    var scale_vec := Vector3(
        size * rng.randf_range(0.92, 1.06),
        size * rng.randf_range(0.94, 1.10),
        size * rng.randf_range(0.91, 1.05)
    )
    # Preserve the old random stream: new filters are after all legacy
    # placement draws, so later candidates retain their original poses.
    if kind=="Grass" and get_parent()!=null and get_parent().has_node("AshfallGrassCoverage"):
        retired_grass += 1
        return
    var tree := kind=="Pine" or kind=="Broadleaf"
    if (tree and not trees_enabled) or (not tree and not PROFILE.LOW_VEGETATION):
        skipped_disabled += 1
        return
    var radius := tree_radius(maxf(scale_vec.x,scale_vec.z)) if tree else clampf(size*0.45,0.25,0.9)
    # Shared parcel, creek, farm, facility and route exclusions from the
    # accepted grass layer. Even explicit road overrides respect these masks.
    if _clearance.blocked(pos,radius):
        rejected_reserved += 1
        return
    if tree and not _reserve_tree(pos,radius):
        rejected_spacing += 1
        return
    var cx := floori(pos.x/CELL)
    var cz := floori(pos.y/CELL)
    var key := "%s|%d|%d" % [kind,cx,cz]
    if not placements.has(key):
        placements[key] = []
    var instance_position := Vector3(pos.x,_ground(pos.x,pos.y)-0.035,pos.y)
    placements[key].append(Transform3D(Basis(Vector3.UP,angle).scaled(scale_vec),instance_position))
    if tree:
        planted_trees += 1
    else:
        planted_scrub += 1


func _shelterbelts() -> void:
    for spec in BELTS:
        var a: Vector2 = spec[0]
        var b: Vector2 = spec[1]
        var rows: int = spec[2]
        var stride: float = spec[3]
        var along := (b - a).normalized()
        var across := Vector2(-along.y, along.x)
        var count := int(ceil(a.distance_to(b) / stride))
        for row in range(rows):
            for k in range(count):
                # Irregular omissions look like years of storm damage, yet
                # most of each belt still reads as a continuous windbreak.
                if (k * 13 + row * 17 + belts_authored) % 29 == 0:
                    continue
                var t := clampf((float(k) + rng.randf_range(-0.21, 0.21)) / float(count), 0.0, 1.0)
                var point := a.lerp(b, t) + across * (float(row) - float(rows - 1) * 0.5) * 3.8
                point += Vector2(rng.randf_range(-1.45, 1.45), rng.randf_range(-1.45, 1.45))
                var kind := "Pine" if (k + 2 * row + belts_authored)%3==0 else "Broadleaf"
                _plant(kind, point, rng.randf_range(1.35, 2.00))
                if (k + row) % 4 == 0:
                    _plant("Shrub", point + across * rng.randf_range(3.0, 6.3), rng.randf_range(1.1, 1.75))
        belts_authored += 1


func _small_woodlands() -> void:
    var woods: Array = PROFILE.BACKGROUND_WOODLAND_CENTERS
    for index in range(woods.size()):
        var center: Vector2 = woods[index]
        var count := 50 if index < 4 else 32
        for j in range(count):
            var angle := rng.randf_range(-PI, PI)
            var r := sqrt(rng.randf()) * (34.0 if index < 4 else 26.0)
            var point := center + Vector2(cos(angle), sin(angle)) * r
            var kind := "Pine" if (j + index)%3==0 else "Broadleaf"
            _plant(kind, point, rng.randf_range(1.05, 1.75))
            if j % 7 == 0:
                _plant("Shrub", point + Vector2(1.5, -1.9), rng.randf_range(0.8, 1.25))
        planted_groves += 1


func _field_margins() -> void:
    # Scrub remains near planted field borders, the backs of yards and old
    # hedgerows. Don't form uniform dots or fill the cropped field centres.
    for parcel in FIELDS:
        var west: float = parcel[0]
        var east: float = parcel[1]
        var north: float = parcel[2]
        var south: float = parcel[3]
        var perimeter := 2.0 * ((east - west) + (south - north))
        var count := int(perimeter / 7.0)
        for n in range(count):
            var t := rng.randf()
            var x := west if n % 4 == 0 else (east if n % 4 == 1 else lerpf(west, east, t))
            var z := lerpf(north, south, t) if n % 4 < 2 else (north if n % 4 == 2 else south)
            var p := Vector2(x + rng.randf_range(-4.0, 4.0), z + rng.randf_range(-4.0, 4.0))
            _plant("Grass" if n % 2 == 0 else "Bramble", p, rng.randf_range(1.0, 1.65))
            if n % 5 == 0:
                _plant("Shrub", p + Vector2(2.1, -1.6), rng.randf_range(0.9, 1.3))
    # Original village has existing shrubs; this fills the dead gap between
    # its last fences and the first proper field shelterbelts.
    for _iteration in range(930):
        var x := rng.randf_range(-315.0, 315.0)
        var z := rng.randf_range(-385.0, 385.0)
        if absf(x) < 102.0 and absf(z) < 210.0:
            continue
        var p := Vector2(x, z)
        if _open_route(p, 2.0):
            continue
        var kind := "Grass" if _iteration % 3 != 0 else ("Shrub" if _iteration % 5 == 0 else "Bramble")
        _plant(kind, p, rng.randf_range(0.80, 1.35))


func _road_edges() -> void:
    # Distant approaches need everyday plant life, not an asphalt ribbon
    # extending into open empty space. Keep a clear carriageway and verges.
    for sign_value in [-1.0, 1.0]:
        for j in range(235):
            var z: float = float(sign_value) * (226.0 + float(j) * 1.85)
            var x := land.main_road_x(z)
            var side := -1.0 if j % 2 == 0 else 1.0
            var offset := side * rng.randf_range(11.5, 23.5)
            var pos := Vector2(x + offset, z)
            if j % 12 == 0:
                _plant("Broadleaf", pos + Vector2(side * 4.0, 0.0), rng.randf_range(1.05, 1.5))
            elif j % 4 == 0:
                _plant("Shrub", pos, rng.randf_range(0.7, 1.2))
            else:
                _plant("Grass" if j % 3 else "Bramble", pos, rng.randf_range(0.9, 1.35))


static func partition_render_poses(instances: Array) -> Dictionary:
    var cells: Dictionary = {}
    for pose in instances:
        var tf: Transform3D = pose
        var cell := Vector2i(floori(tf.origin.x/RENDER_CELL),floori(tf.origin.z/RENDER_CELL))
        if not cells.has(cell):
            cells[cell] = []
        cells[cell].append(tf)
    return cells

func _build_batches(parent: Node3D) -> void:
    # Each source PackedScene is constructed exactly once, then its already
    # authored mesh and material resources are shared by every instance.
    # No clones of a 950KB tree scene per trunk or serialized GLBs.
    for kind in SOURCES.keys():
        var packed: PackedScene = SOURCES[kind]
        var sample := packed.instantiate() as Node3D
        if sample == null:
            push_error("Crossroads missing existing vegetation: " + str(kind))
            continue
        prototypes_used += 1
        # Full distant silhouettes are one shared mesh, including the trunk.
        # Do not send the original high-detail twig meshes to horizon batches.
        if str(kind) in ["Pine","Broadleaf","Shrub","Grass"]:
            for child in sample.get_children():
                child.free()
            var visual := MeshInstance3D.new()
            var species := "pine" if kind=="Pine" else ("broadleaf" if kind=="Broadleaf" else "shrub")
            visual.mesh = GRASS_LIBRARY.build(2,true) if kind=="Grass" else LIVING_TREES.crown(species,true,kind!="Shrub")
            sample.add_child(visual)
        var meshes: Array = sample.find_children("*", "MeshInstance3D", true, false)
        var group := Node3D.new()
        group.name = str(kind) + "ShelterbeltBatches"
        parent.add_child(group)
        for key in placements.keys():
            var parts := str(key).split("|")
            if parts[0] != str(kind):
                continue
            var instances: Array = placements[key]
            var render_cells := partition_render_poses(instances)
            for part in range(meshes.size()):
                var source := meshes[part] as MeshInstance3D
                if source.mesh == null:
                    continue
                var mesh: Mesh = source.mesh
                # One botanical silhouette per existing spatial batch:
                # variation without adding a batch, tree, or collision.
                if kind in ["Pine","Broadleaf","Shrub"]:
                    var species := "pine" if kind=="Pine" else ("broadleaf" if kind=="Broadleaf" else "shrub")
                    var variant := crown_variant(int(parts[1]),int(parts[2]),str(kind))
                    var first: Transform3D = instances[0]
                    var taxon := LIVING_TREES.ECO.species_for(species,Vector2(first.origin.x,first.origin.z),variant)
                    mesh = LIVING_TREES.crown(species,true,kind!="Shrub",variant,taxon)
                # Keep placement/variant selection in the original 170 m cell.
                # Split only the rendered instances into smaller spatial groups.
                for cell_key in render_cells:
                    var render_cell: Vector2i = cell_key
                    var poses: Array = render_cells[render_cell]
                    var origin := Vector3(render_cell.x*RENDER_CELL,0.0,render_cell.y*RENDER_CELL)
                    var local_mm := MultiMesh.new()
                    local_mm.transform_format = MultiMesh.TRANSFORM_3D
                    local_mm.mesh = mesh
                    local_mm.instance_count = poses.size()
                    for i in range(poses.size()):
                        var tf: Transform3D = poses[i] * source.transform
                        tf.origin -= origin
                        local_mm.set_instance_transform(i,tf)
                    var batch := MultiMeshInstance3D.new()
                    batch.position = origin
                    batch.name = "Chunk_%s_Mesh%d_%d_%d" % [str(key).replace("|","_"),part,render_cell.x,render_cell.y]
                    batch.multimesh = local_mm
                    if source.material_override != null:
                        batch.material_override = VEGETATION_STYLE.material_for(source.material_override)
                    batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                    batch.visibility_range_end = 770.0 if kind in ["Pine","Broadleaf"] else 160.0
                    group.add_child(batch)
                    draw_batches += 1

        sample.free()



# Read-only accepted tree anchors for the forest-floor layer.
func forest_floor_anchors() -> Array[Vector2]:
    var result: Array[Vector2] = []
    for key in placements:
        if not str(key).begins_with("Pine|") and not str(key).begins_with("Broadleaf|"):
            continue
        for pose in placements[key]:
            result.append(Vector2(pose.origin.x,pose.origin.z))
    return result

func woodland_species_anchors(kind: String) -> Array[Vector3]:
    var result: Array[Vector3] = []
    for key in placements:
        if str(key).begins_with(kind+"|"):
            for pose in placements[key]:
                result.append(pose.origin)
    return result
