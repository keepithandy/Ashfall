extends RefCounted
## The school name, one hinged teaching board and the paint sheltered by its twin.
const FACE := Vector3(0., 3.237, 6.034)
const RETURN := Vector3(0., 0., -.039)
const CENTRE := -1.675

func build(k) -> void:
    _school_name(k)
    _blackboard(k)
    _old_paint(k)
    k.wash()

# ШКОЛА. Folded steel letters bedded in the plaster, with dull red enamel
# on the fronts only. The outlines are in millimetres from the baseline.
func _school_name(k) -> void:
    _letter(k, -1.30, [0,0, 448,0, 448,440, 372,440, 372,70, 262,70,
        262,440, 186,440, 186,70, 76,70, 76,440, 0,440])
    _letter(k, -.673, [0,0, 76,0, 76,188, 129,188, 272,0, 367,0, 191,226,
        355,440, 265,440, 126,258, 76,258, 76,440, 0,440])

    # The round letter extends just past the baseline and cap height.
    var centre := FACE + Vector3(.027, .220, 0)
    var outer := Vector3(.193, .226, 0)
    var inner := Vector3(.117, .156, 0)
    k.wash(.81, .93)
    for i in 24:
        var a := Vector3.RIGHT.rotated(Vector3.BACK, TAU * i / 24.)
        var b := Vector3.RIGHT.rotated(Vector3.BACK, TAU * (i + 1) / 24.)
        k.quad("red", centre + a*outer, centre + b*outer, centre + b*inner, centre + a*inner, Vector3.BACK)
        _fold(k, centre + a*outer, centre + b*outer)
        _fold(k, centre + b*inner, centre + a*inner)

    _letter(k, .337, [0,0, 37,0, 77,9, 115,46, 134,106, 159,371, 310,371,
        310,0, 386,0, 386,440, 90,440, 56,100, 43,78, 0,68])
    _letter(k, .880, [0,0, 84,0, 210,336, 336,0, 420,0, 254,440, 166,440])
    # Fit the А crossbar exactly between the two slopes.
    var left := FACE + Vector3(1.006, .112, 0)
    var right := FACE + Vector3(1.174, .112, 0)
    var rise := Vector3(.021, .056, 0)
    var fall := Vector3(-.021, .056, 0)
    k.quad("red", left, right, right + fall, left + rise, Vector3.BACK)
    _fold(k, left, right)
    _fold(k, right + fall, left + rise)

func _letter(k, x: float, outline: Array) -> void:
    var path := PackedVector2Array()
    var points := PackedVector3Array()
    for i in range(0, outline.size(), 2):
        var p := Vector2(outline[i], outline[i+1]) * .001
        path.append(p)
        points.append(FACE + Vector3(x+p.x, p.y, 0))
    var indices := Geometry2D.triangulate_polygon(path)
    k.wash(.81, .93)
    for i in range(0, indices.size(), 3):
        k.tri("red", points[indices[i]], points[indices[i+1]], points[indices[i+2]], Vector3.BACK)
    for i in points.size():
        _fold(k, points[i-1], points[i])

func _fold(k, a: Vector3, b: Vector3) -> void:
    k.quad("rust", a, b, b + RETURN, a + RETURN, (b-a).cross(Vector3.BACK))

func _blackboard(k) -> void:
    # Two wall battens carry all three leaves clear of the dado rail.
    k.wash(.75, .82)
    for y: float in [.93, 2.05]:
        k.box("walnut", Vector3(-12.64, y, CENTRE), Vector3(.062, .084, 3.38))
    _leaf(k, CENTRE, 1.764)
    for side: float in [-1., 1.]:
        _leaf(k, CENTRE + side * 1.3375, .875)
        var seam := CENTRE + side * .891
        k.wash(.86, .94)
        for y: float in [1.025, 1.955]:
            k.box("oil", Vector3(-12.557, y, seam), Vector3(.01, .056, .072))
            k.cylinder("copper", Vector3(-12.552, y, seam), .008, .064, Vector3.ZERO, 6)
    # Empty chalk trough below the fixed leaf.
    k.wash(.87, .95)
    k.box("oak", Vector3(-12.512, .843, CENTRE), Vector3(.108, .023, 1.752))
    k.box("walnut", Vector3(-12.456, .852, CENTRE), Vector3(.014, .041, 1.756))

func _leaf(k, z: float, width: float) -> void:
    k.pigment = Color(.81, .98, .72)
    k.box("ink", Vector3(-12.59, 1.49, z), Vector3(.035, 1.25, width - .068))
    k.wash(.81, .96)
    for side: float in [-1., 1.]:
        k.box("oak", Vector3(-12.586, 1.49, z + side*(width-.038)*.5), Vector3(.05, 1.32, .038))
        k.box("oak", Vector3(-12.584, 1.49 + side*.641, z), Vector3(.049, .038, width-.076))

func _old_paint(k) -> void:
    # Same plaster and metric UVs as the wall. Protected paint changes shade
    # at the old edges, with a narrow dust line and four exposed fixings.
    k.pigment = Color(.86, .95, .92)
    _patch(k, "jade", .83, 1.24)
    k.pigment = Color(.95, .944, .89)
    _patch(k, "coat", 1.24, 2.133)
    k.pigment = Color(.76, .74, .68)
    _patch(k, "coat", 2.133, 2.15)
    k.wash(.60, .72)
    for z: float in [-3.23, -.12]:
        for y: float in [.93, 2.05]:
            k.rod("rust", Vector3(12.671, y, z), Vector3(12.659, y, z), .010, 6)

func _patch(k, key: String, low: float, high: float) -> void:
    var a := Vector3(12.664, low, -3.45)
    var span := Vector3.BACK * 3.55
    var rise := Vector3.UP * (high-low)
    k.quad(key, a, a+span, a+span+rise, a+rise, Vector3.LEFT)
