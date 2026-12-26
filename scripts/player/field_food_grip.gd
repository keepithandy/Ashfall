extends RefCounted
## Shelf props retain their source meshes. The right glove's contact surface
## adapts once per item while the wrist remains seated in the same cuff.

const GLOVE = preload("res://assets/models/player/glove_beans.glb")
const WRIST := Vector3(0.066, -0.024, 0.063)
const FOOD_IDS := ["canned_beans", "smoked_sprats", "buckwheat", "juice", "pickled_cucumbers", "instant_noodles"]
# Horizontal radii, cross-section exponent and yaw in the original tin grip.
const FITS := {
    "smoked_sprats": Vector4(0.014, 0.037, 4.4, 0.0),
    "buckwheat": Vector4(0.016, 0.046, 2.4, 0.0),
    "juice": Vector4(0.030, 0.023, 5.0, 1.52),
    "pickled_cucumbers": Vector4(0.037, 0.037, 2.0, 0.0),
    "instant_noodles": Vector4(0.043, 0.043, 2.0, 0.0),
}
var _meshes := {}

func fit(id: String, prop: Node3D, glove: Node3D) -> void:
    match id:
        "canned_beans":
            prop.rotation.y = -0.95
        "smoked_sprats":
            prop.transform = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.013, 0, 0))
        "buckwheat":
            var axes := Basis(Vector3.BACK * 0.76, Vector3.LEFT, Vector3.DOWN)
            prop.transform = Transform3D(axes, Vector3(0.016, 0, 0))
        "juice":
            prop.rotation.y = FITS["juice"].w
        "instant_noodles":
            prop.position.y = 0.014
            prop.rotation.y = -1.05
        "pickled_cucumbers":
            prop.position.y = -0.056
            prop.rotation.y = -1.05
    if not FITS.has(id):
        return
    for child in glove.find_children("*", "MeshInstance3D", true, false):
        var hand := child as MeshInstance3D
        if not _meshes.has(id):
            _meshes[id] = _fit_mesh(hand.mesh, FITS[id])
        hand.mesh = _meshes[id]

func _fit_mesh(source: Mesh, profile: Vector4) -> ArrayMesh:
    var result := ArrayMesh.new()
    var axes := Basis(Vector3.UP, -profile.w)
    for i in source.get_surface_count():
        var arrays := source.surface_get_arrays(i)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        for j in vertices.size():
            var point := vertices[j]
            var radius := Vector2(point.x, point.z).length()
            if radius < 0.0001 or radius >= 0.080:
                continue
            var ray := axes * Vector3(point.x, 0.0, point.z) / radius
            var power := pow(absf(ray.x) / profile.x, profile.z) + pow(absf(ray.z) / profile.y, profile.z)
            var contact := pow(power, -1.0 / profile.z)
            var weight := 1.0 - smoothstep(0.049, 0.080, radius)
            var factor := maxf(0.35, 1.0 + (contact - 0.042) * weight / radius)
            vertices[j] = Vector3(point.x * factor, point.y, point.z * factor)
            var normal := normals[j]
            normals[j] = Vector3(normal.x / factor, normal.y, normal.z / factor).normalized()
        arrays[Mesh.ARRAY_VERTEX] = vertices
        arrays[Mesh.ARRAY_NORMAL] = normals
        result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return result
