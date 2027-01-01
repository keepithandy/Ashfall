extends RefCounted
## The loft deck stays intact above the missing skim at the north end of the hall.
const SOFFIT := 3.62
const X := 12.74
const Z := 5.74
# Across the break, record X, the two torn Z edges, and the drop of the loose edge.
const BREAK := [
    Vector4(9.35, 4.14, 4.14, .0), Vector4(9.62, 4.10, 4.23, .009),
    Vector4(9.67, 3.91, 4.31, .018), Vector4(9.81, 3.94, 4.53, .041),
    Vector4(10.14, 3.84, 4.49, .064), Vector4(10.17, 3.68, 4.74, .071),
    Vector4(10.31, 3.74, 4.78, .114), Vector4(10.48, 3.70, 4.68, .156),
    Vector4(10.58, 3.51, 4.76, .132), Vector4(10.81, 3.56, 4.77, .172),
    Vector4(10.88, 3.75, 4.92, .193), Vector4(11.07, 3.78, 4.87, .167),
    Vector4(11.16, 3.66, 4.82, .118), Vector4(11.45, 3.69, 4.81, .085),
    Vector4(11.52, 3.94, 4.64, .051), Vector4(11.73, 3.97, 4.71, .042),
    Vector4(11.89, 4.12, 4.52, .022), Vector4(11.93, 4.26, 4.49, .009),
    Vector4(12.17, 4.32, 4.32, .0)]

func build(k) -> void:
    k.pigment = Color(.44, .44, .44)
    k.box("walnut", Vector3(0, 3.76, 0), Vector3(X * 2, .08, Z * 2))
    k.solid("SchoolCeiling", Vector3(0, 3.71, 0), Vector3(X * 2, .18, Z * 2))
    k.wash()
    _flat(k, -X, X, -Z, 2.50)
    _flat(k, -X, BREAK[0].x, 2.50, Z)
    _flat(k, BREAK[-1].x, X, 2.50, Z)
    _plaster(k)
    _lath(k)
    k.wash()

    # Unpowered porcelain shades. The north room has lost its second fitting.
    for at: Vector2 in [Vector2(-8, 4.12), Vector2(0, 4.12), Vector2(8, 4.12),
            Vector2(-8.90, -3.20), Vector2(-8.90, -.16), Vector2(8.90, -3.20),
            Vector2(-2.45, -1.64), Vector2(2.45, -1.64)]:
        k.reuse("hanging_ceiling_light", Vector3(at.x, SOFFIT - .742, at.y), 0., Vector3.ONE, false)

func _flat(k, left: float, right: float, rear: float, front: float) -> void:
    k.quad("ceiling", Vector3(left, SOFFIT, rear), Vector3(right, SOFFIT, rear),
        Vector3(right, SOFFIT, front), Vector3(left, SOFFIT, front), Vector3.DOWN)

func _section(p: Vector4) -> PackedVector3Array:
    var root := Vector3(p.x, SOFFIT, 2.50)
    var lip := Vector3(p.x, SOFFIT - p.w, p.y)
    var bend := root.lerp(lip, .58) + Vector3.UP * p.w * .36
    return PackedVector3Array([root, bend, lip, Vector3(p.x, SOFFIT, p.z), Vector3(p.x, SOFFIT, Z)])

func _plaster(k) -> void:
    # Keep the plan projection continuous as the sheet bends away from the keys.
    var a := _section(BREAK[0])
    var core := Vector3.UP * .028
    for i in range(1, BREAK.size()):
        var b := _section(BREAK[i])
        k.pigment = Color.WHITE
        k.quad("ceiling", a[0], b[0], b[1], a[1], Vector3.DOWN)
        k.quad("ceiling", a[3], b[3], b[4], a[4], Vector3.DOWN)
        var sag := (SOFFIT * 2. - a[2].y - b[2].y) / .386
        k.pigment = Color.WHITE.lerp(Color(.93, .905, .865), sag)
        k.quad("ceiling", a[1], b[1], b[2], a[2], Vector3.DOWN)
        # Exposed sand coat on both lips and the back of the drooping plaster.
        k.wash(.72, .86)
        k.quad("grit", a[2], b[2], b[2] + core, a[2] + core, (b[2] - a[2]).cross(core))
        k.quad("grit", a[3], b[3], b[3] + core, a[3] + core, core.cross(b[3] - a[3]))
        k.quad("grit", a[1] + core, b[1] + core, b[2] + core, a[2] + core, Vector3.UP)
        k.quad("grit", a[0] + core, b[0] + core, b[1] + core, a[1] + core, Vector3.UP)
        a = b

func _lath(k) -> void:
    k.pigment = Color(.76, .76, .76)
    for x: float in [9.77, 10.47, 11.17, 11.87]:
        k.box("walnut", Vector3(x, 3.69, 4.21), Vector3(.093, .09, 1.67))
    for i in 21:
        var z := 3.49 + i * .073
        k.wash(.66, .94)
        var width: float = k.rand(.042, .053)
        if i in [8, 9, 10]:
            # The split ends still bear on the two middle joists.
            k.beam("oak", Vector3(9.25, 3.637, z), Vector3(10.47, 3.637, z), width, .018)
            k.beam("oak", Vector3(10.47, 3.637, z),
                Vector3(k.rand(10.55, 10.86), k.rand(3.50, 3.61), z), width, .018)
            k.beam("oak", Vector3(k.rand(10.95, 11.12), 3.637, z), Vector3(12.27, 3.637, z), width, .018)
        else:
            k.box("oak", Vector3(10.76, 3.637, z), Vector3(3.02, .018, width))
