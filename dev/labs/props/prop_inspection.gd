extends RefCounted
## Snapshot a single live prop, including geometry built in _ready(). Only change
## instance overrides so that switching display modes never edits a shared mesh.

enum View { ORIGINAL, CLAY, IDS, SOLO }

class Part:
    var instance: MeshInstance3D
    var original: Material
    var overrides: Array[Material] = []
    var slots: Array[int] = []

var parts: Array[Part] = []
var bounds := AABB()
var triangles := 0
var surfaces := 0
var materials: Array[Material] = []
var names := PackedStringArray()
var colors: Array[Material] = []
var clay := StandardMaterial3D.new()
var muted := StandardMaterial3D.new()

func _init(subject: Node3D) -> void:
    clay.albedo_color = Color("c3bdb5")
    clay.roughness = 0.82
    muted.albedo_color = Color("323739")
    muted.roughness = 1.0
    var meshes := subject.find_children("*", "MeshInstance3D", true, false)
    if subject is MeshInstance3D:
        meshes.push_front(subject)
    var to_table := subject.get_parent_node_3d().global_transform.affine_inverse()
    var counts := {}
    for instance: MeshInstance3D in meshes:
        var mesh := instance.mesh
        if mesh == null or not instance.is_visible_in_tree():
            continue
        var box := (to_table * instance.global_transform) * instance.get_aabb()
        bounds = box if parts.is_empty() else bounds.merge(box)
        if not counts.has(mesh):
            counts[mesh] = mesh.get_faces().size() / 3
        triangles += counts[mesh]
        var part := Part.new()
        part.instance = instance
        part.original = instance.material_override
        for surface in mesh.get_surface_count():
            var material := instance.get_active_material(surface)
            if not materials.has(material):
                var color := StandardMaterial3D.new()
                color.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
                color.albedo_color = Color.from_hsv(fposmod(materials.size() * 0.618, 1.0), 0.58, 0.90)
                colors.append(color)
                materials.append(material)
                var title := material.resource_name if material else ""
                names.append(title if not title.is_empty() else instance.name.capitalize())
            part.slots.append(materials.find(material))
            part.overrides.append(instance.get_surface_override_material(surface))
            surfaces += 1
        parts.append(part)

func show(mode: int) -> void:
    for part in parts:
        var mesh := part.instance
        mesh.material_override = part.original if mode == View.ORIGINAL else null
        for index in part.slots.size():
            var slot := part.slots[index]
            var display := part.overrides[index]
            match mode:
                View.CLAY: display = clay
                View.IDS: display = colors[slot]
                View.ORIGINAL: pass
                _: display = materials[slot] if mode == View.SOLO + slot else muted
            mesh.set_surface_override_material(index, display)

func describe(mode: int) -> String:
    if mode < View.SOLO:
        return "%d meshes    %d triangles\n%d surfaces    %d materials" % [
            parts.size(), triangles, surfaces, materials.size()]
    var material := materials[mode - View.SOLO]
    if material is BaseMaterial3D:
        return "%s\nRoughness %.2f    Metallic %.2f" % [
            material.get_class(), material.roughness, material.metallic]
    if material is ShaderMaterial and material.shader:
        var path: String = material.shader.resource_path
        return "Shader material\n" + ("Embedded shader" if "::" in path or path.is_empty() else path.get_file())
    return "No material assigned" if material == null else material.get_class()
