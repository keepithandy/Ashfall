@tool
extends Node3D
## Bounded, visual-only forest-floor dressing. Anchored to accepted tree
## placements, not an independent layer of random grass.
const SURFACE = preload("res://scripts/environment/grass/grass_surface.gd")
const GEOMETRY = preload("res://scripts/environment/woodland/forest_floor_geometry.gd")
const CELL := 48.0
const MAX_PER_CELL := 12
const MAX_TOTAL := 960
const MAX_DRAW_DISTANCE := 96.0
const MAX_GRADE_ERROR := 0.10
const MAX_SLOPE := 32.0
const SEED := 711206
@export var ecology_enabled := false
@export var saplings_enabled := true
@export var protect_trunks := false
var _trunk_bins: Dictionary = {}
var _surface = SURFACE.new()
var placements: Dictionary = {}
var stats: Dictionary = {}
var _cells: Dictionary = {}
var _occupied: Dictionary = {}

static func footprint(kind: int,size_scale: float) -> float:
    return float(GEOMETRY.RADII[kind])*size_scale

# Footprint is checked against the actual terrain triangles, with five
# supporting samples around the pivot. Reject rough transitions rather
# than suspend wood over terrain or sink a whole log into the hillside.
func seat(at: Vector2,yaw: float,size_scale: float,kind: int) -> Variant:
    var radius := footprint(kind,size_scale)
    if absf(at.x)+radius>700.0 or absf(at.y)+radius>750.0 or _surface.blocked(at,radius+0.20):
        return null
    var frame: Vector4 = _surface.sample_frame(at)
    if not is_finite(frame.x) or frame.z<cos(deg_to_rad(MAX_SLOPE)):
        return null
    var normal := Vector3(frame.y,frame.z,frame.w)
    var forward := Vector2(cos(yaw),-sin(yaw))
    var across := Vector2(-forward.y,forward.x)
    for offset in [forward*radius,-forward*radius,across*radius,-across*radius]:
        var sample: Vector4 = _surface.sample_frame(at+offset)
        if not is_finite(sample.x) or _surface.blocked(at+offset,0.20):
            return null
        var predicted: float = frame.x-(normal.x*float(offset.x)+normal.z*float(offset.y))/normal.y
        if absf(predicted-sample.x)>MAX_GRADE_ERROR:
            return null
    var tilt := Basis(Quaternion(Vector3.UP,normal))
    return Transform3D(tilt*Basis(Vector3.UP,yaw).scaled(Vector3.ONE*size_scale),Vector3(at.x,frame.x-0.018,at.y))

func _reserve(at: Vector2,radius: float) -> bool:
    var cell := Vector2i(floori(at.x/3.0),floori(at.y/3.0))
    # Maximum summed footprint plus gap is below 3 m at authored scales.
    for dz in range(-1,2):
        for dx in range(-1,2):
            for other in _occupied.get(cell+Vector2i(dx,dz),[]):
                if at.distance_to(other[0])<radius+float(other[1])+0.10:
                    return false
    if not _occupied.has(cell):
        _occupied[cell]=[]
    _occupied[cell].append([at,radius])
    return true

# Tree anchors come from accepted background and countryside placements.
# Each root uses an independent seeded stream; rejected placements cannot
# shift subsequent trees. Existing grass habitat fields guide open patches.
func collect(anchors: Array[Vector2],country_mask: Image=null) -> void:
    placements.clear()
    _cells.clear()
    _occupied.clear()
    _trunk_bins.clear()
    _surface.clear()
    _surface.set_country_mask(country_mask)
    stats = {"anchors":anchors.size(),"attempts":0,"accepted":0,"clearings":0,"rejected_ground":0,"rejected_spacing":0,"rejected_budget":0,"kinds":[0,0,0,0,0]}
    if ecology_enabled:
        stats["kinds"] = [0,0,0,0,0,0,0,0,0]
    var ordered := anchors.duplicate()
    ordered.sort_custom(func(a: Vector2,b: Vector2)->bool: return a.x<b.x if a.x!=b.x else a.y<b.y)
    # Remove duplicates before the independent shuffle. A cap must not
    # exhaust the western half of the map just because x sorts first.
    var unique: Array[Vector2] = []
    var previous := Vector2.INF
    for anchor in ordered:
        if anchor.is_finite() and anchor!=previous:
            unique.append(anchor)
            previous = anchor
    if protect_trunks:
        for at in unique:
            var bin := Vector2i(floori(at.x/3.0),floori(at.y/3.0))
            if not _trunk_bins.has(bin):
                _trunk_bins[bin] = []
            _trunk_bins[bin].append(at)
    var rng := RandomNumberGenerator.new()
    rng.seed = SEED
    for i in range(unique.size()-1,0,-1):
        var j := rng.randi_range(0,i)
        var saved := unique[i]
        unique[i] = unique[j]
        unique[j] = saved
    var clearing := FastNoiseLite.new()
    clearing.seed = SEED
    clearing.frequency = 0.045
    stats["unique_anchors"] = unique.size()
    for anchor in unique:
        rng.seed = SEED+roundi(anchor.x*100.0)*73856093+roundi(anchor.y*100.0)*19349663
        var openness := clearing.get_noise_2d(anchor.x,anchor.y)
        if openness>0.24 or rng.randf()>0.38:
            stats["clearings"] += 1
            continue
        for attempt in range(2):
            stats["attempts"] += 1
            var angle := rng.randf_range(0.0,TAU)
            var at: Vector2 = anchor+Vector2(cos(angle),sin(angle))*rng.randf_range(1.6,4.8)
            var habitat: Vector4 = _surface.habitat(at)
            var choice := rng.randf()
            var exposed: float = SURFACE.exposed_weight(at)
            # Root/wood debris in the shade, sparse fern clusters where
            # canopy or dampness supports them. Moss prefers exposed ground.
            var kind := 0 if choice<0.15 else (1 if choice<0.38 else (2 if choice<0.60 else (3 if exposed>0.15 or choice<0.77 else 4)))
            if kind==4 and maxf(habitat.w,habitat.z)<0.22:
                kind = 1
            if ecology_enabled:
                kind = ecology_kind(kind,at,habitat,exposed)
            if kind==5 and not saplings_enabled:
                kind = 4
            var size_scale := rng.randf_range(0.65,1.10)
            if kind==0:
                size_scale = rng.randf_range(0.72,1.18)
            var yaw := rng.randf_range(-PI,PI)
            var variant := rng.randi_range(0,1)
            var cell := Vector2i(floori(at.x/CELL),floori(at.y/CELL))
            if int(stats["accepted"])>=MAX_TOTAL or int(_cells.get(cell,0))>=MAX_PER_CELL:
                stats["rejected_budget"] += 1
                continue
            var candidate: Variant = seat(at,yaw,size_scale,kind)
            if candidate==null:
                stats["rejected_ground"] += 1
                continue
            if (protect_trunks and not trunk_clear(at,footprint(kind,size_scale))) or not _reserve(at,footprint(kind,size_scale)):
                stats["rejected_spacing"] += 1
                continue
            var key := "%d|%d|%d|%d" % [kind,variant,cell.x,cell.y]
            if not placements.has(key):
                placements[key]=[]
            placements[key].append(candidate)
            _cells[cell] = int(_cells.get(cell,0))+1
            stats["accepted"] += 1
            stats["kinds"][kind] += 1
    _surface.clear()
    _occupied.clear()
    _trunk_bins.clear()

func rebuild(anchors: Array[Vector2],country_mask: Image=null) -> void:
    for child in get_children():
        remove_child(child)
        child.queue_free()
    collect(anchors,country_mask)
    for key in placements:
        var parts := str(key).split("|")
        var kind := int(parts[0])
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = GEOMETRY.build(kind,int(parts[1]))
        var poses: Array = placements[key]
        mm.instance_count = poses.size()
        var origin := Vector3(float(parts[2].to_int())*CELL,0,float(parts[3].to_int())*CELL)
        for i in range(poses.size()):
            var pose: Transform3D = poses[i]
            pose.origin -= origin
            mm.set_instance_transform(i,pose)
        var batch := MultiMeshInstance3D.new()
        batch.name = "Floor_"+str(key).replace("|","_")
        batch.position = origin
        batch.multimesh = mm
        batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        batch.visibility_range_end = MAX_DRAW_DISTANCE
        batch.visibility_range_end_margin = 8.0
        add_child(batch)
    stats["batches"] = get_child_count()
    print("ASHFALL_FOREST_FLOOR: ",JSON.stringify(stats))

# Replacement within the existing floor budget. No separate scatter,
# extra RNG draws, or placement exemptions for the new ecological assets.
static func ecology_kind(legacy: int,at: Vector2,habitat: Vector4,exposed: float) -> int:
    var roll := posmod(roundi(at.x*100.0)*31+roundi(at.y*100.0)*19,100)
    if habitat.x>0.55 or habitat.y>0.60:
        return legacy
    if roll<10 and habitat.w<0.80 and exposed<0.65:
        return 5
    if roll>=10 and roll<21 and maxf(habitat.w,habitat.z)>0.22:
        return 6
    if roll>=21 and roll<29 and habitat.w<0.62 and exposed<0.55:
        return 7
    if roll>=29 and roll<36:
        return 8
    return legacy

func trunk_clear(at: Vector2,radius: float) -> bool:
    var bin := Vector2i(floori(at.x/3.0),floori(at.y/3.0))
    for dz in range(-1,2):
        for dx in range(-1,2):
            for tree in _trunk_bins.get(bin+Vector2i(dx,dz),[]):
                if at.distance_to(tree)<radius+0.65:
                    return false
    return true
