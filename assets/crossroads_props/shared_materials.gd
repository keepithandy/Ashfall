@tool
extends Node3D

const SHARED := {
    "shared_bark": preload("res://assets/crossroads_props/materials/root_bark.tres"),
    "shared_endgrain": preload("res://assets/nature/endgrain.tres"),
    "fungus_cap": preload("res://assets/crossroads_props/materials/fungus_cap.tres"),
    "fungus_gill_detail": preload("res://assets/crossroads_props/materials/fungus_gill_detail.tres"),
    "fungus_gill": preload("res://assets/crossroads_props/materials/fungus_gill.tres"),
    "root_soil": preload("res://assets/crossroads_props/materials/root_soil.tres"),
    "root_moss": preload("res://assets/crossroads_props/materials/root_moss.tres")
}
func _ready() -> void:
    _apply(get_node_or_null("Visual"))
func _apply(node: Node) -> void:
    if node == null: return
    if node is MeshInstance3D:
        var mesh_node := node as MeshInstance3D
        if mesh_node.mesh == null:
            return
        for i in range(mesh_node.mesh.get_surface_count()):
            var source := mesh_node.mesh.surface_get_material(i)
            if source == null: continue
            var key := source.resource_name.to_lower()
            if SHARED.has(key): mesh_node.set_surface_override_material(i, SHARED[key])
    for child in node.get_children(): _apply(child)

