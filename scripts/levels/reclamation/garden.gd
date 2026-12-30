extends Node3D
## PackedScene sources stay shared with the garden kit. A yard submits
## one batch per foliage layer, reusing its original shader and LOD.
const Sprays = preload("res://scripts/levels/reclamation/sprays.gd")
@export_storage var plants: Array[PackedScene] = []
@export_storage var transforms: Array[PackedFloat32Array] = []
@export_storage var trees: Array[PackedScene] = []
@export_storage var roots: Array[Transform3D] = []

func _ready() -> void:
    for i in plants.size():
        var donor := plants[i].instantiate() as Node3D
        for member: MeshInstance3D in donor.get_children():
            var group := Sprays.new()
            group.name = donor.name+member.name
            group.prototype = member.mesh
            group.placements = transforms[i]
            group.cast_shadow = member.cast_shadow
            group.visibility_range_begin = member.visibility_range_begin
            group.visibility_range_begin_margin = member.visibility_range_begin_margin
            group.visibility_range_end = member.visibility_range_end
            group.visibility_range_end_margin = member.visibility_range_end_margin
            group.extra_cull_margin = member.extra_cull_margin
            add_child(group)
        donor.free()
    var crown: ShaderMaterial
    for i in trees.size():
        var tree := trees[i].instantiate() as Node3D
        tree.name = "Tree%02d"%i
        tree.transform = roots[i]
        if not crown:
            crown = _canopy(tree)
        for part in tree.get_children():
            if part is MeshInstance3D and crown:
                part.material_override = crown
        add_child(tree)

func _canopy(tree: Node3D) -> ShaderMaterial:
    var house := get_parent()
    if not house or not "bounds" in house:
        return null
    var area: Rect2 = house.bounds
    var center := area.get_center()
    var direction := global_basis.x.normalized()
    var high := 5.68 if house.upper else 2.83
    if house.plot=="W04":
        high = 7.19
    # One set of parameters for the entire garden, including all LODs.
    var model := tree.get_node("Leaves00") as MeshInstance3D
    var surface := model.get_active_material(0).duplicate() as ShaderMaterial
    var half := area.size*.5
    surface.set_shader_parameter("house_axes",Vector4(direction.x,direction.z,half.x,half.y))
    surface.set_shader_parameter("roof_centre",to_global(Vector3(center.x,high,center.y)))
    return surface
