@tool
extends Node3D
## Deterministic vegetation patch with optional Crossroads surface sampling. No collision, no terrain modification.
## Generated children are deliberately not saved into the packed scene.
const LIBRARY = preload("res://scripts/environment/ashfall_grass_library.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const UNDERSTORY = preload("res://scripts/environment/crossroads_understory_geometry.gd")
const SPACING := [0.48, 0.52, 0.65, 0.48, 0.78]
const BATCH_NAMES := ["ShortVerge", "Meadow", "FenceEdge", "SeedHead", "DryGrass", "Fern", "Sedge"]

@export_enum("Short verge", "Dense meadow", "Dry grass", "Overgrown edge", "Woodland understory") var preset: int = 1:
    set(value):
        preset = clampi(value, 0, 4)
        _refresh_if_ready()
@export_range(1.0, 20.0, 0.5) var width: float = 8.0:
    set(value):
        width = clampf(value, 1.0, 20.0)
        _refresh_if_ready()
@export_range(1.0, 20.0, 0.5) var depth: float = 6.0:
    set(value):
        depth = clampf(value, 1.0, 20.0)
        _refresh_if_ready()
@export var placement_seed: int = 870125:
    set(value):
        placement_seed = value
        _refresh_if_ready()
@export var low_detail: bool = false:
    set(value):
        low_detail = value
        _refresh_if_ready()

@export_enum("Flat local", "Crossroads terrain") var terrain_mode: int = 0:
    set(value):
        terrain_mode = clampi(value, 0, 1)
        _refresh_if_ready()
@export_range(0.1, 1.0, 0.05) var density: float = 1.0:
    set(value):
        density = clampf(value, 0.1, 1.0)
        _refresh_if_ready()
@export_range(0.0, 60.0, 1.0) var max_slope_degrees: float = 32.0:
    set(value):
        max_slope_degrees = clampf(value, 0.0, 60.0)
        _refresh_if_ready()
@export var avoid_thoroughfares: bool = true:
    set(value):
        avoid_thoroughfares = value
        _refresh_if_ready()

# Local X/Z rectangles, for doors, paths, foundations and other hand-authored clearances.
@export var exclusion_rects: Array[Rect2] = []:
    set(value):
        exclusion_rects = value
        _refresh_if_ready()

var _profile = PROFILE.new()
var _transform_refresh_queued := false
var _batches: Array[MultiMeshInstance3D] = []

func _ready() -> void:
    set_notify_transform(true)
    _rebuild()

func _notification(what: int) -> void:
    if what == NOTIFICATION_TRANSFORM_CHANGED and terrain_mode == 1 and is_node_ready() and not _transform_refresh_queued:
        _transform_refresh_queued = true
        call_deferred("_refresh_transform")

func _refresh_transform() -> void:
    _transform_refresh_queued = false
    if is_node_ready() and terrain_mode == 1:
        _rebuild()

# Crossroads terrain uses world-aligned X/Z and the same triangulated profile
# as its collision. Other levels retain flat local mode.
func _sample_ground(local: Vector3) -> Vector3:
    if terrain_mode == 0:
        return local
    var at := to_global(local)
    if absf(at.x) > PROFILE.WIDTH * 0.5 - 0.5 or absf(at.z) > PROFILE.DEPTH * 0.5 - 0.5:
        return Vector3.INF
    if avoid_thoroughfares and _profile.is_thoroughfare(at.x, at.z, 0.65):
        return Vector3.INF
    var dx: float = _profile.surface_height_at(at.x + 0.25, at.z) - _profile.surface_height_at(at.x - 0.25, at.z)
    var dz: float = _profile.surface_height_at(at.x, at.z + 0.25) - _profile.surface_height_at(at.x, at.z - 0.25)
    var slope := rad_to_deg(atan(Vector2(dx, dz).length() / 0.5))
    if slope > max_slope_degrees:
        return Vector3.INF
    at.y = _profile.surface_height_at(at.x, at.z) - 0.025
    return to_local(at)

func _refresh_if_ready() -> void:
    if is_node_ready():
        _rebuild()

func _variant(roll: float) -> int:
    match preset:
        0: return 0 if roll < 0.88 else 1
        1: return 1 if roll < 0.72 else (3 if roll < 0.90 else 0)
        2: return 4 if roll < 0.85 else 0
        3: return 2 if roll < 0.62 else (3 if roll < 0.82 else 1)
        4: return 5 if roll < 0.40 else (6 if roll < 0.65 else (2 if roll < 0.82 else 4))
    return 1

func _mesh_for(kind: int) -> Mesh:
    match kind:
        5: return UNDERSTORY.fern()
        6: return UNDERSTORY.sedge()
    return LIBRARY.build(kind, low_detail)

func _excluded(x: float, z: float) -> bool:
    for rectangle in exclusion_rects:
        if rectangle.abs().has_point(Vector2(x, z)):
            return true
    return false

func _rebuild() -> void:
    for batch in _batches:
        remove_child(batch)
        batch.queue_free()
    _batches.clear()
    var rng := RandomNumberGenerator.new()
    rng.seed = placement_seed
    var spacing: float = SPACING[preset]
    var columns := maxi(1, ceili(width / spacing))
    var rows := maxi(1, ceili(depth / spacing))
    var groups: Array = [[], [], [], [], [], [], []]
    var phase := rng.randf_range(0.0, TAU)
    for iz in range(rows):
        for ix in range(columns):
            var x := ((float(ix) + rng.randf_range(0.22, 0.78)) / float(columns) - 0.5) * width
            var z := ((float(iz) + rng.randf_range(0.22, 0.78)) / float(rows) - 0.5) * depth
            var nx := x / (width * 0.5)
            var nz := z / (depth * 0.5)
            var radius := Vector2(nx, nz).length()
            var angle := atan2(nz, nx)
            var edge := 0.86 + 0.08 * sin(angle * 3.0 + phase) + 0.05 * cos(angle * 5.0 - phase)
            # Draw every candidate's random values before filtering so changing
            # density, exclusions or terrain never reshuffles the other plants.
            var edge_roll := rng.randf()
            var dry_roll := rng.randf()
            var density_roll := rng.randf()
            var kind := _variant(rng.randf())
            var scale_factor := rng.randf_range(0.78, 1.18)
            var vertical := rng.randf_range(0.82, 1.18)
            var yaw := rng.randf_range(0.0, TAU)
            if radius > edge or (radius > edge - 0.14 and edge_roll < 0.25):
                continue
            if preset == 2 and dry_roll < 0.18:
                continue
            if density_roll > density or _excluded(x, z):
                continue
            var ground := _sample_ground(Vector3(x, 0.0, z))
            if not ground.is_finite():
                continue
            var blade_basis := Basis(Vector3.UP, yaw).scaled(Vector3(scale_factor, vertical, scale_factor))
            groups[kind].append(Transform3D(blade_basis, ground))
    # Guarantee a visible unfiltered flat stamp at minimum dimensions.
    if terrain_mode == 0 and density == 1.0 and exclusion_rects.is_empty() and groups.all(func(items): return items.is_empty()):
        groups[_variant(0.0)].append(Transform3D.IDENTITY)
    for kind in range(groups.size()):
        var placements: Array = groups[kind]
        if placements.is_empty():
            continue
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = _mesh_for(kind)
        mm.instance_count = placements.size()
        for i in range(placements.size()):
            mm.set_instance_transform(i, placements[i])
        var batch := MultiMeshInstance3D.new()
        batch.name = "Grass_" + str(BATCH_NAMES[kind])
        batch.multimesh = mm
        batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        batch.visibility_range_end = 65.0
        batch.visibility_range_end_margin = 6.0
        add_child(batch)
        _batches.append(batch)
