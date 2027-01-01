extends RefCounted
## Both porches are cast into the hillside. The street has three broad treads
## before the landing, the yard eleven ordinary ones over the steeper drop.

func build(k) -> void:
    var base := -.3
    for x in range(-13, 14):
        for z: float in [-6., 6.]:
            base = minf(base, k.grade(x, z) - .16)
    for z in range(-5, 6):
        for x: float in [-13., 13.]:
            base = minf(base, k.grade(x, z) - .16)
    var center := Vector3(0, (base - .13) * .5, 0)
    var size := Vector3(26.072, -.13 - base, 12.072)
    k.wash(.72, .77)
    k.box("grit", center, size)
    k.solid("SchoolPlinth", center, size)
    _porch(k, "Street", 0., 4.56, 7.82, 9.2, 4)
    _porch(k, "Yard", 2.5, 2.56, -7.2, -10., 12)
    k.wash()


func _porch(k, label: String, x: float, w: float, edge: float, toe: float, rises: int) -> void:
    var out := signf(toe)
    var wall := out * 6.
    var grade := 0.
    var bottom := 0.
    for i in 13:
        var u := x + w * (i / 12. - .5)
        grade = minf(grade, k.grade(u, toe))
        bottom = minf(bottom, minf(k.grade(u, wall), k.grade(u, edge)))
    bottom = minf(bottom, grade) - .14
    var pitch := (toe - edge) / (rises - 1)
    var rise := -grade / rises
    for i in rises:
        var start := wall if i == 0 else edge + pitch * (i - 1)
        var finish := edge + pitch * i
        var next := bottom if i == rises - 1 else -(i + 1) * rise
        _course(k, Vector3(x, -i * rise, start), w, finish, next, bottom)

    k.solid(label + "Landing", Vector3(x, bottom * .5, (edge + wall) * .5),
        Vector3(w, -bottom, absf(edge - wall)))
    # The upper face meets the landing exactly and ends just inside the
    # lowest patch of ground. Give the ramp a solid flank below the steps.
    var high := Vector3(x, 0, edge)
    var low := Vector3(x, grade - .008, toe)
    _slope(k, label + "Steps", high, low, w, -bottom)
    for side: float in [-1., 1.]:
        var rail := label + ("South" if side < 0. else "North")
        var rx := x + side * (w * .5 - .096)
        var a := Vector3(rx, 0, wall + out * .09)
        var b := Vector3(rx, 0, edge - out * .095)
        var c := Vector3(rx, grade + rise, toe - out * .134)
        _guard(k, rail + "LandingRail", a, b, 2 if out > 0. else 1, rises > 3)
        _guard(k, rail + "StepRail", b, c, 3 if out < 0. else 1, rises > 3)


# Open-backed strips share their side edges. A small bevel on each nosing
# catches the remaining daylight even in the shadow of the canopy.
func _course(k, a: Vector3, width: float, z: float, next: float, base: float) -> void:
    var half := Vector3.RIGHT * width * .5
    var out := Vector3.BACK * signf(z - a.z)
    var nose := Vector3(a.x, a.y, z) - out * .014
    var lip := Vector3(a.x, a.y - .014, z)
    var foot := Vector3(a.x, next, z)
    k.wash(1.03, 1.09)
    k.quad("grit", a - half, a + half, nose + half, nose - half, Vector3.UP)
    k.quad("grit", nose - half, nose + half, lip + half, lip - half, Vector3.UP + out)
    k.wash(.87, .92)
    k.quad("grit", lip - half, lip + half, foot + half, foot - half, out)
    k.wash(.76, .8)
    for side: Vector3 in [-half, half]:
        var heel := Vector3(a.x, base, a.z) + side
        var end := Vector3(a.x, base, z) + side
        k.quad("grit", heel, a + side, nose + side, end, side)
        k.tri("grit", nose + side, lip + side, end, side)


func _slope(k, label: String, a: Vector3, b: Vector3, w: float, depth: float) -> void:
    var angle := atan((a.y - b.y) / (b.z - a.z))
    var normal := Vector3.UP.rotated(Vector3.RIGHT, angle)
    var thickness := depth * cos(angle)
    k.solid(label, (a + b) * .5 - normal * (thickness * .5),
        Vector3(w, thickness, a.distance_to(b)), Vector3(angle, 0, 0))


# A dark welded frame with a lower grip for children. The high yard stair
# also has narrow square bars between its posts.
func _guard(k, label: String, a: Vector3, b: Vector3, bays: int, bars: bool) -> void:
    var top := Vector3.UP * .93
    var grip := Vector3.UP * .59
    k.wash(.91, 1.)
    k.rod("copper", a + top, b + top, .026)
    k.rod("oil", a + grip, b + grip, .017, 6)
    var level := is_equal_approx(a.y, b.y)
    for i in range(0 if level else 1, bays + 1):
        var p := a.lerp(b, float(i) / bays)
        k.box("oil", p + Vector3.UP * .375, Vector3(.043, 1.11, .043))
    if bars:
        var low := Vector3.UP * .19
        k.beam("oil", a + low, b + low, .023, .024)
        var n := ceili(absf(b.z - a.z) / (bays * .165))
        for i in range(1, n * bays):
            if i % n == 0:
                continue
            var p := a.lerp(b, float(i) / (n * bays))
            k.box("oil", p + (low + top) * .5, Vector3(.016, .74, .016))
    _slope(k, label, a + top, b + top, .052, 1.08)
