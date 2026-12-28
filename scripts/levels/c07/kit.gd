@tool
extends RefCounted
## C07 geometry in finished floor metres. Each rigid assembly has one opaque
## mesh and, if present, a separate glass mesh. Details never become nodes.
const MAP = preload("res://scripts/levels/c07/occlusion.gd")
const PALETTE = preload("res://scripts/levels/c07/palette.gd")

var root: Node3D
var windows: Array
var _materials: Dictionary
var _batches: Dictionary = {}
var _charts: Dictionary = {}
var _mapped := false
var _solid_body: StaticBody3D

func _init(parent: Node3D, lights: Array = [], materials: Dictionary = {}) -> void:
    root = parent
    windows = lights
    if materials.is_empty():
        _charts = MAP.charts()
        _materials = PALETTE.create()
    else:
        _materials = materials

func moving(parent: Node3D):
    return get_script().new(parent, windows, _materials)

func mat(key: String) -> StandardMaterial3D:
    return _materials[key]

func tint(key: String, base: String, color: Color) -> void:
    if not _materials.has(key):
        var custom := mat(base).duplicate() as StandardMaterial3D
        custom.albedo_color = color
        _materials[key] = custom

func solid(label: String, center: Vector3, size: Vector3, rotation := Vector3.ZERO) -> void:
    if not is_instance_valid(_solid_body):
        _solid_body = StaticBody3D.new()
        _solid_body.name = "Structure"
        _solid_body.collision_layer = 1
        _solid_body.collision_mask = 0
        root.add_child(_solid_body)
    var part := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    part.shape = shape
    part.name = label
    part.transform = Transform3D(Basis.from_euler(rotation), center)
    _solid_body.add_child(part, true)

func _batch(key: String) -> SurfaceTool:
    _mapped = mat(key).ao_on_uv2
    if not _batches.has(key):
        var batch := SurfaceTool.new()
        batch.begin(Mesh.PRIMITIVE_TRIANGLES)
        batch.set_material(mat(key))
        _batches[key] = batch
    return _batches[key]

# Use the same metric projection on neighbouring cuts in a wall. On pitched
# faces align the texture with the eave so the profile follows the fall.
func _axes(n: Vector3) -> Basis:
    var u := Vector3.RIGHT
    var v := Vector3.BACK
    if absf(n.y) < 0.99999:
        u = Vector3.UP.cross(n).normalized()
        v = u.cross(n)
    return Basis(u, v, n)

func _vertex(batch: SurfaceTool, p: Vector3, n: Vector3, frame: Basis, chart: MAP.Chart = null) -> void:
    if _mapped:
        batch.set_uv2(chart.map(p) if chart else MAP.CLEAR)
    batch.set_uv(Vector2(p.dot(frame.x), p.dot(frame.y)))
    batch.set_normal(n)
    batch.add_vertex(p)

func _face(batch: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, frame: Basis) -> void:
    var sign_value := (b - a).cross(c - a).dot(n)
    if absf(sign_value) < 0.0000000001:
        return
    var chart: MAP.Chart
    if _mapped and not _charts.is_empty():
        chart = MAP.lookup((a+b+c)/3.0, n, _charts)
    _vertex(batch, a, n, frame, chart)
    _vertex(batch, b if sign_value < 0 else c, n, frame, chart)
    _vertex(batch, c if sign_value < 0 else b, n, frame, chart)

func tri(key: String, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
    var n := normal.normalized()
    _face(_batch(key), a, b, c, n, _axes(n))

func quad(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3) -> void:
    var n := normal.normalized()
    var frame := _axes(n)
    var surface := _batch(key)
    _face(surface, a, b, c, n, frame)
    _face(surface, a, c, d, n, frame)

func box(key: String, center: Vector3, size: Vector3, rotation := Vector3.ZERO) -> void:
    var basis := Basis.from_euler(rotation)
    for i in 3:
        var j := (i + 1) % 3
        var k := (i + 2) % 3
        var u := basis[j] * size[j] * 0.5
        var v := basis[k] * size[k] * 0.5
        var n := basis[i]
        var p := center + n * size[i] * 0.5
        quad(key, p-u-v, p-u+v, p+u+v, p+u-v, n)
        p = center - n * size[i] * 0.5
        quad(key, p-u-v, p-u+v, p+u+v, p+u-v, -n)

# Short bevels catch light on rails and furniture without 300 triangles per leg.
func round_box(key: String, center: Vector3, size: Vector3, radius: float, rotation := Vector3.ZERO) -> void:
    var basis := Basis.from_euler(rotation)
    var r := minf(radius, minf(minf(size.x, size.y), size.z) * 0.47)
    var core := size * 0.5 - Vector3.ONE * r
    for i in 3:
        var j := (i + 1) % 3
        var k := (i + 2) % 3
        var u := basis[j] * core[j]
        var v := basis[k] * core[k]
        for first in [-1.0, 1.0]:
            var n := basis[i] * float(first)
            var p := center + n * size[i] * 0.5
            quad(key, p-u-v, p-u+v, p+u+v, p+u-v, n)
            for second in [-1.0, 1.0]:
                var m := basis[j] * float(second)
                var edge := center + n * core[i] + m * core[j]
                quad(key, edge+n*r-v, edge+n*r+v, edge+m*r+v, edge+m*r-v, n+m)
                if i == 0:
                    for third in [-1.0, 1.0]:
                        var l := basis[k] * float(third)
                        var corner := edge + l * core[k]
                        tri(key, corner+n*r, corner+m*r, corner+l*r, n+m+l)

func cylinder(key: String, center: Vector3, radius: float, height: float, rotation := Vector3.ZERO, sides := 12) -> void:
    var rise := Basis.from_euler(rotation).y * (height * 0.5)
    rod(key, center-rise, center+rise, radius, sides)

func rod(key: String, a: Vector3, b: Vector3, radius: float, sides := 8) -> void:
    var n := (b-a).normalized()
    if n.is_zero_approx():
        return
    var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD).normalized()
    var v := n.cross(u)
    var previous := u * radius
    for i in range(1, sides+1):
        var angle := TAU*i/sides
        var tip := (cos(angle)*u + sin(angle)*v) * radius
        quad(key, a+previous, a+tip, b+tip, b+previous, previous+tip)
        tri(key, a, a+tip, a+previous, -n)
        tri(key, b, b+tip, b+previous, n)
        previous = tip

func ellipsoid(key: String, center: Vector3, radii: Vector3, rotation := Vector3.ZERO, sides := 12) -> void:
    var basis := Basis.from_euler(rotation)
    var surface := _batch(key)
    var rings := maxi(3, sides >> 1)
    var prior: Array[Vector3] = []
    for row in range(rings+1):
        var phi := PI * (float(row)/rings - 0.5)
        var ring: Array[Vector3] = []
        for i in range(sides+1):
            var angle := TAU * i/sides
            var unit := Vector3(cos(phi)*cos(angle),sin(phi),cos(phi)*sin(angle))
            ring.append(unit)
            if row == 0 or i == 0:
                continue
            var pts := [prior[i-1], prior[i], ring[i], ring[i-1]]
            var normal: Vector3 = basis * ((pts[0]+pts[1]+pts[2]+pts[3])/radii)
            var frame := _axes(normal.normalized())
            var corners := [0, 1, 2, 0, 2, 3]
            if row == 1:
                corners = [0, 2, 3]
            elif row == rings:
                corners = [0, 1, 2]
            for j in corners:
                var dir: Vector3 = pts[j]
                _vertex(surface, center+basis*(dir*radii), (basis*(dir/radii)).normalized(), frame)
        prior = ring

func finish(label := "Joinery") -> void:
    var opaque := ArrayMesh.new()
    var glazing := ArrayMesh.new()
    for key in _batches:
        var surface: SurfaceTool = _batches[key]
        var target := glazing if mat(key).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else opaque
        surface.generate_tangents()
        surface.index()
        surface.commit(target)
        target.surface_set_name(target.get_surface_count()-1, key)
    _batches.clear()
    _attach(opaque, false, label)
    _attach(glazing, true, "Glazing" if label == "Joinery" else label + "Glass")

func _attach(mesh: ArrayMesh, transparent: bool, label: String) -> void:
    if mesh.get_surface_count() == 0:
        return
    var part := MeshInstance3D.new()
    part.name = label
    part.mesh = mesh
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(part, true)
    if root is AnimatableBody3D or root.has_meta("slide"):
        part.visibility_range_end = 100.0
    if transparent:
        return
    # Submit the same triangles once per shadow pass, without re-submitting
    # each wood, cloth and metal finish. No UVs or tangents in this stream.
    var caster := MeshInstance3D.new()
    caster.name = label + "Shadow"
    var shadow := SurfaceTool.new()
    shadow.begin(Mesh.PRIMITIVE_TRIANGLES)
    shadow.set_material(mat("shadow"))
    for point in mesh.get_faces():
        shadow.add_vertex(point)
    shadow.index()
    caster.mesh = shadow.commit()
    caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
    caster.visibility_range_end = part.visibility_range_end
    root.add_child(caster, true)
