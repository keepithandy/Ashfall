@tool
extends StaticBody3D
## Walkable Crossroads terrain. Actual 2m triangles AND matching collision:
## house foundations, road vertices and decoration sample the same profile.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const EARTH_SURFACE = preload("res://assets/materials/crossroads_living_earth.tres")
var terrain = PROFILE.new()
var vertex_count: int = 0
var cell_count: int = 0


func _ready() -> void:
    # Keep authored node name stable for scene editing and path-based acceptance checks.
    collision_layer = 1
    collision_mask = 0
    rebuild()


func get_height(x: float, z: float) -> float:
    return terrain.surface_height_at(x, z)


func rebuild() -> void:
    if has_node("WalkableTerrainVisual"):
        return
    var crop := PROFILE.CROP_FIELD
    EARTH_SURFACE.set_shader_parameter("crop_parcel",Vector4(crop.position.x,crop.position.y,crop.size.x,crop.size.y))
    EARTH_SURFACE.set_shader_parameter("crop_row_axis",terrain.crop_row_axis())
    var pasture := PROFILE.PASTURE
    EARTH_SURFACE.set_shader_parameter("pasture_parcel",Vector4(pasture.position.x,pasture.position.y,pasture.size.x,pasture.size.y))
    var width := PROFILE.WIDTH
    var depth := PROFILE.DEPTH
    var columns := PROFILE.COLUMNS
    var rows := PROFILE.ROWS
    var dx := width / float(columns)
    var dz := depth / float(rows)
    var stride := columns + 1
    var count := stride * (rows + 1)
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var uv := PackedVector2Array()
    var colors := PackedColorArray()
    vertices.resize(count)
    normals.resize(count)
    uv.resize(count)
    colors.resize(count)
    # Sample a one-cell border once. The old loop recalculated every shared
    # height up to five times while constructing the same mesh.
    var sample_stride := columns + 3
    var samples := PackedFloat64Array()
    samples.resize(sample_stride * (rows + 3))
    for sample_row in range(rows + 3):
        var sample_z := -depth * 0.5 + float(sample_row - 1) * dz
        for sample_col in range(columns + 3):
            var sample_x := -width * 0.5 + float(sample_col - 1) * dx
            samples[sample_row * sample_stride + sample_col] = terrain.height_at(sample_x,sample_z)
    for row in range(rows + 1):
        var z := -depth * 0.5 + float(row) * dz
        for col in range(columns + 1):
            var x := -width * 0.5 + float(col) * dx
            var index := row * stride + col
            var sample := (row + 1) * sample_stride + col + 1
            var y := samples[sample]
            var grad_x := (samples[sample+1] - samples[sample-1]) / (2.0 * dx)
            var grad_z := (samples[sample+sample_stride] - samples[sample-sample_stride]) / (2.0 * dz)
            vertices[index] = Vector3(x, y, z)
            normals[index] = Vector3(-grad_x, 1.0, -grad_z).normalized()
            uv[index] = Vector2(x / 8.0, z / 8.0)
            var hue := clampf(0.91 + terrain.noise.get_noise_2d(x * 2.0, z * 2.0) * 0.12, 0.78, 1.0)
            colors[index] = Color(hue, hue * 0.96, hue * 0.89, 1)
    var tris := PackedInt32Array()
    tris.resize(rows * columns * 6)
    var cursor := 0
    for row in range(rows):
        for col in range(columns):
            var a := row * stride + col
            var b := a + 1
            var c := a + stride
            var d := c + 1
            # Godot front faces are clockwise when seen from above.
            # Previous a,c,b / b,c,d ordering presented the UNDERSIDE,
            # so the material was never visible despite working collision.
            tris[cursor] = a
            tris[cursor + 1] = b
            tris[cursor + 2] = c
            tris[cursor + 3] = b
            tris[cursor + 4] = d
            tris[cursor + 5] = c
            cursor += 6
    var arrays: Array = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_TEX_UV] = uv
    arrays[Mesh.ARRAY_COLOR] = colors
    arrays[Mesh.ARRAY_INDEX] = tris
    PROFILE.VillageGrade.excavate(arrays,stride)
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    # Shared world-space grass continues across the countryside joins.
    mesh.surface_set_material(0, EARTH_SURFACE)
    var visual := MeshInstance3D.new()
    visual.name = "WalkableTerrainVisual"
    visual.mesh = mesh
    add_child(visual)
    var collision := CollisionShape3D.new()
    collision.name = "WalkableTerrainCollision"
    var hit_shape := mesh.create_trimesh_shape() as ConcavePolygonShape3D
    # A traversable heightfield must respond from both sides at intersecting
    # slopes and shared borders; the visible mesh stays unchanged.
    hit_shape.backface_collision = true
    collision.shape = hit_shape
    add_child(collision)
    vertex_count = vertices.size()
    cell_count = rows * columns
