extends "res://tools/verbove/joinery.gd"
## Authored in local metres. Assemble once offline. The playable school only
## needs the same static meshes, portal metadata and collision as other sites.
const PARTS := "res://tools/verbove/school/"
var stock := {}

func build() -> void:
    interior(26., 12., 2.30, "wood")
    _make(["shell", "identity"])
    batch("Masonry")
    _make(["interior_wear", "facade", "roof", "stairs", "approach"])
    batch("Exterior")
    # The village rain overlay draws only the front side. Keep a separate
    # inside face so beads sit on the existing pane, never across a hole.
    mat("glass").cull_mode = BaseMaterial3D.CULL_BACK
    _make(["entries", "windows"])
    batch("Windows", 235.)
    _make(["floor", "ceiling", "trim"])
    batch("Interior", 153.)
    var ceiling: ShaderMaterial = patina.cache[str(root.name) + "ceiling"]
    ceiling.set_shader_parameter("colour", Color("b3ab97"))
    ceiling.set_shader_parameter("failures", PackedVector4Array([
        Vector4(10.94, 3.61, 4.33, 1.77), Vector4(9.5, 3.4, 2.9, 1.2),
        Vector4(7.59, 3.5, -5.04, 2.32), Vector4(-11.91, 3.42, -4.99, 1.65),
        Vector4(-2.8, 3.6, -.3, .88)]))
    _make(["classrooms", "staff"])
    batch("Furnishings", 98.)
    # Keep some warm grain visible on the worn writing surfaces in deep shade.
    for key in ["oak", "walnut", "washed"]:
        var finish: ShaderMaterial = patina.cache[key]
        finish.set_shader_parameter("exposure", 1.37 if key == "washed" else 1.48)
    preload("res://tools/verbove/school/shade.gd").new().apply(root)
    for child in root.get_children():
        if child is StaticBody3D:
            child.input_ray_pickable = false

func _make(pieces: Array) -> void:
    for piece: String in pieces:
        rng.seed = hash("School/" + piece)
        wash()
        load(PARTS + piece + ".gd").new().build(self)

# Table and chair proportions come from the Studio. Use the existing public
# building finishes and a single static batch for the furnished rooms.
func reuse(id: String, at: Vector3, yaw: float, scale := Vector3.ONE, solid_item := true) -> AABB:
    if not stock.has(id):
        stock[id] = load("res://scenes/props/" + id + ".tscn")
    var source: Node3D = stock[id].instantiate()
    var bounds := AABB()
    for child in source.get_children():
        if child is MeshInstance3D:
            var part: AABB = child.transform * child.mesh.get_aabb()
            bounds = bounds.merge(part) if bounds.has_volume() else part
    var pivot := bounds.get_center()
    pivot.y = bounds.position.y
    var turn := Basis(Vector3.UP, yaw)
    var pose := Transform3D(turn * Basis.from_scale(scale), at - turn * (pivot * scale))
    wash(.91, 1.)
    for child in source.get_children():
        if not child is MeshInstance3D:
            continue
        var mesh: Mesh = child.mesh
        var xf: Transform3D = pose * child.transform
        if mesh is BoxMesh:
            var key := "oak" if mesh.material.albedo_color.r > .87 else "walnut"
            var size: Vector3 = mesh.size
            # Recess the shelf ends against their uprights instead of doubling faces.
            if id == "bookshelf" and size.y < .05:
                size.x = .86
            box(key, xf.origin, size * scale, Vector3(0, yaw, 0))
        else:
            _fixture(mesh, xf, "oil" if child.name == &"Trim" else "enamel")
    if solid_item:
        solid(id.to_pascal_case(), pose * bounds.get_center(), bounds.size * scale, Vector3(0, yaw, 0))
    wash()
    source.free()
    return pose * bounds

func _fixture(mesh: Mesh, xf: Transform3D, key: String) -> void:
    var surfaces := mesh.surface_get_arrays(0)
    var points: PackedVector3Array = surfaces[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = surfaces[Mesh.ARRAY_NORMAL]
    var indices: PackedInt32Array = surfaces[Mesh.ARRAY_INDEX]
    var basis := xf.basis.inverse().transposed()
    var target := _batch(key)
    for i in range(0, indices.size(), 3):
        var a := points[indices[i]]
        var b := points[indices[i+1]]
        var c := points[indices[i+2]]
        var frame := _axes((basis * (c-a).cross(b-a)).normalized())
        for j in 3:
            var k := indices[i+j]
            _vertex(target, xf * points[k], (basis * normals[k]).normalized(), frame)

# Preserve metric UVs on large plaster spans while providing a modest grid
# of samples for the light falloff near floors, returns, corners and sills.
func quad(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
    if key == "glass":
        var gauge := normal.normalized() * .003
        super.quad(key, a, b, c, d, normal)
        super.quad(key, a-gauge, b-gauge, c-gauge, d-gauge, -normal)
        return
    if key not in ["lime", "coat", "jade", "ceiling", "washed"] or (a + c).distance_to(b + d) > .0001:
        super.quad(key, a, b, c, d, normal)
        return
    var pitch := .42 if key != "washed" else .84
    var u := maxi(1, ceili(a.distance_to(b) / pitch))
    var v := maxi(1, ceili(a.distance_to(d) / pitch))
    var du := (b - a) / u
    var dv := (d - a) / v
    for i in u:
        for j in v:
            var p := a + du * i + dv * j
            super.quad(key, p, p + du, p + du + dv, p + dv, normal)

func tri(key: String, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
    super.tri(key, a, b, c, normal)
    if key == "glass":
        var gauge := normal.normalized() * .003
        super.tri(key, a-gauge, b-gauge, c-gauge, -normal)
