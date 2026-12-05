extends RefCounted
## Overrides are applied only to Crossroads instances. Never mutate the shared
## nature materials or the original reusable PackedScenes.
const LEAF = preload("res://assets/materials/crossroads_leaf.tres")
const BARK = preload("res://assets/materials/crossroads_bark.tres")

static func material_for(original: Material) -> Material:
    if original == null:
        return null
    match original.resource_path:
        "res://assets/nature/foliage.tres": return LEAF
        "res://assets/nature/bark.tres": return BARK
    return original

static func apply(root: Node3D) -> void:
    for node in root.find_children("*","MeshInstance3D",true,false):
        var visual := node as MeshInstance3D
        if visual.material_override != null:
            visual.material_override = material_for(visual.material_override)
