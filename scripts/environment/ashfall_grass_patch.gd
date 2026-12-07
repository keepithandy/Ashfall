@tool
extends Node3D
## Deterministic, planar vegetation patch. No collision, no terrain modification.
## Generated children are deliberately not saved into the packed scene.
const LIBRARY = preload("res://scripts/environment/ashfall_grass_library.gd")
const SPACING := [0.48, 0.52, 0.65, 0.48]

@export_enum("Short verge", "Dense meadow", "Dry grass", "Overgrown edge") var preset: int = 1:
    set(value):
        preset = clampi(value, 0, 3)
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

var _batches: Array[MultiMeshInstance3D] = []

func _ready() -> void:
    _rebuild()

func _refresh_if_ready() -> void:
    if is_node_ready():
        _rebuild()

func _variant(roll: float) -> int:
    match preset:
        0: return 0 if roll < 0.88 else 1
        1: return 1 if roll < 0.72 else (3 if roll < 0.90 else 0)
        2: return 4 if roll < 0.85 else 0
        3: return 2 if roll < 0.62 else (3 if roll < 0.82 else 1)
    return 1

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
    var groups: Array = [[], [], [], [], []]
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
            if radius > edge or (radius > edge - 0.14 and rng.randf() < 0.25):
                continue
            if preset == 2 and rng.randf() < 0.18:
                continue
            var kind := _variant(rng.randf())
            var scale_factor := rng.randf_range(0.78, 1.18)
            var vertical := rng.randf_range(0.82, 1.18)
            var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale_factor, vertical, scale_factor))
            groups[kind].append(Transform3D(basis, Vector3(x, 0.0, z)))
    # Guarantee a visible patch even at the minimum dimensions.
    if groups.all(func(items): return items.is_empty()):
        groups[_variant(0.0)].append(Transform3D.IDENTITY)
    for kind in range(groups.size()):
        var placements: Array = groups[kind]
        if placements.is_empty():
            continue
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = LIBRARY.build(kind, low_detail)
        mm.instance_count = placements.size()
        for i in range(placements.size()):
            mm.set_instance_transform(i, placements[i])
        var batch := MultiMeshInstance3D.new()
        batch.name = "Grass_" + str(LIBRARY.NAMES[kind])
        batch.multimesh = mm
        batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(batch)
        _batches.append(batch)
