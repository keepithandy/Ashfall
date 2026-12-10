@tool
extends RefCounted
## Shared carton visual; leaves names, transforms, physics and interaction IDs intact.
const MESH = preload("res://assets/models/safehouse/police_station_archive_carton.obj")
const MATERIAL = preload("res://assets/materials/shared/cardboard_box.tres")
const BASE_SIZE := Vector3(0.44, 0.30, 0.39)

static func apply_to(visual: MeshInstance3D, dimensions: Vector3) -> void:
    visual.mesh = MESH
    visual.material_override = MATERIAL
    visual.scale *= dimensions / BASE_SIZE
