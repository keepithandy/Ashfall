@tool
extends Node3D

const SHARED := {
    "concrete": preload("res://assets/crossroads_kit/materials/concrete.tres"),
    "plaster": preload("res://assets/crossroads_kit/materials/plaster.tres"),
    "steel": preload("res://assets/crossroads_kit/materials/steel.tres"),
    "paint": preload("res://assets/crossroads_kit/materials/paint.tres"),
    "dark": preload("res://assets/crossroads_kit/materials/dark.tres")
}

# Resolve imported surfaces to the same project materials for every kit instance.
func _ready() -> void:
    _apply_to(get_node_or_null("Visual"))

func _apply_to(node: Node) -> void:
    if node == null:
        return
    if node is MeshInstance3D:
        var mesh_instance := node as MeshInstance3D
        if mesh_instance.mesh == null:
            return
        for surface in mesh_instance.mesh.get_surface_count():
            var original := mesh_instance.mesh.surface_get_material(surface)
            if original == null:
                continue
            var mat_name := original.resource_name.to_lower()
            var file := ""
            if "concrete" in mat_name: file = "concrete"
            elif "plaster" in mat_name: file = "plaster"
            elif "corroded" in mat_name: file = "steel"
            elif "enamel" in mat_name: file = "paint"
            elif "blackened" in mat_name: file = "dark"
            if SHARED.has(file):
                mesh_instance.set_surface_override_material(surface, SHARED[file])
    for child in node.get_children():
        _apply_to(child)
