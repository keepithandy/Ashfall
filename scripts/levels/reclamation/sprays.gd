@tool
extends MultiMeshInstance3D
## The headless baker has no GPU instance buffer to serialize. Keep the
## measured transforms in the scene and submit them in one batch on load.
@export_storage var prototype: ArrayMesh
@export_storage var placements: PackedFloat32Array

func _enter_tree() -> void:
    if prototype==null or placements.is_empty():
        return
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.mesh = prototype
    batch.instance_count = placements.size()/12
    batch.buffer = placements
    multimesh = batch
