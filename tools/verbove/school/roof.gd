extends RefCounted
## Old profiled sheets on a continuous boarded roof. The village material
## projects its flutes along Z, so both falls run from the long central ridge.
const END := 13.40
const RUN := 6.42
const CROWN := 6.458
const FALL := (CROWN - 3.84) / RUN
const SIDES := [-1., 1.]

func build(k) -> void:
    for s: float in SIDES:
        _sheets(k, s)
        _gable(k, s)
        _gutter(k, s)
    k.wash(.86, .93)
    k.rod("oil", Vector3(-13.45, 6.448, 0), Vector3(13.45, 6.448, 0), .072, 8)
    _stack(k)
    k.wash()

func _point(x: float, run: float, s: float, lift := 0.) -> Vector3:
    return Vector3(x, CROWN - FALL * run + lift, s * run)

func _sheets(k, s: float) -> void:
    var normal := Vector3(0, 1, s * FALL)
    k.wash(.73, .79)
    k.quad("oak", _point(-END, 0, s, -.034), _point(END, 0, s, -.034),
        _point(END, RUN, s, -.034), _point(-END, RUN, s, -.034), -normal)
    # Four courses. A small return at the low edge of each lap catches
    # light across the roof without opening the loft up to the sky.
    for row in 4:
        var a := RUN * row * .25
        var b := RUN * (row + 1) * .25
        for i in range(-13, 14):
            var left := maxf(-END, i - .5)
            var right := minf(END, i + .5)
            k.wash(.91, 1.02)
            if s > 0 and i >= 10 and row == 3:
                k.pigment *= Color(.91, .88, .81)
            k.quad("roof", _point(left, a, s), _point(right, a, s),
                _point(right, b, s, .014), _point(left, b, s, .014), normal)
        k.wash(.74, .82)
        var drop := -.034 if row == 3 else 0.
        k.quad("oil", _point(-END, b, s, .014), _point(END, b, s, .014),
            _point(END, b, s, drop), _point(-END, b, s, drop), Vector3.BACK * s)
    # The side lap sits over every fifth rib of the scanned profile.
    for i in range(-13, 13):
        var x := i + .5
        k.wash(.84, .98)
        for edge: float in SIDES:
            var foot := x + .025 * edge
            k.quad("roof", _point(foot, 0, s), _point(x, 0, s, .028),
                _point(x, RUN, s, .028), _point(foot, RUN, s),
                normal + Vector3.RIGHT * edge * .77)
        k.tri("oil", _point(x - .0125, RUN, s, .014), _point(x, RUN, s, .028),
            _point(x + .0125, RUN, s, .014), Vector3.BACK * s)
    k.wash(.87, .94)
    k.box("oil", _point(0, .095, s, .032), Vector3(26.89, .027, .243), Vector3(s * atan(FALL), 0, 0))
    k.box("trim", Vector3(0, 3.895, s * 6.016), Vector3(26.02, .16, .08))
    k.box("washed", Vector3(0, 3.815, s * 6.17), Vector3(26.76, .044, .378))
    k.box("teal", Vector3(0, 3.807, s * 6.34), Vector3(26.78, .125, .079))

func _gable(k, s: float) -> void:
    var x := s * 13.
    var out := Vector3.RIGHT * s
    var top := Vector3(x, CROWN - .03, 0)
    var base := Vector3(x, 3.84, 0)
    var head := top.y - .46 * FALL
    k.wash()
    # Return the lime around a small, recessed attic louvre.
    for t: float in SIDES:
        k.quad("lime", base + Vector3.BACK * t * .46, base + Vector3.BACK * t * 6.,
            _point(x, 6., t, -.03), _point(x, .46, t, -.03), out)
    for band: Vector2 in [Vector2(3.84, 4.65), Vector2(5.45, head)]:
        k.quad("lime", Vector3(x, band.x, -.46), Vector3(x, band.y, -.46),
            Vector3(x, band.y, .46), Vector3(x, band.x, .46), out)
    k.tri("lime", Vector3(x, head, -.46), Vector3(x, head, .46), top, out)
    k.wash(.57, .62)
    k.box("walnut", Vector3(s * 12.855, 5.05, 0), Vector3(.039, .86, .96))
    for t: float in SIDES:
        k.wash(.84, .95)
        k.box("teal", Vector3(s * 12.96, 5.05, t * .46), Vector3(.218, .86, .073))
        k.box("trim", Vector3(s * 12.97, 5.05 + t * .40, 0), Vector3(.235, .074, 1.052))
        k.beam("washed", _point(s * 13.375, 0, t, -.055),
            _point(s * 13.375, RUN, t, -.055), .088, .155)
    for i in 7:
        k.wash(.72, .94)
        k.box("teal", Vector3(s * 12.976, 4.747 + i * .101, 0),
            Vector3(.15, .028, .878), Vector3(0, 0, -s * .625))

func _gutter(k, s: float) -> void:
    # Half-round gutter with a failed bracket over the wet north corner.
    var start := Vector3.ZERO
    for i in 17:
        var x := lerpf(-13.34, 13.34, i / 16.)
        var drain := absf(x) if s > 0 else (x + 13.34) * .5
        var p := Vector3(x, 3.824 - drain * .002, s * 6.465)
        var loose := s > 0 and i == 16
        if loose:
            p += Vector3(-.075, -.387, .133)
        else:
            k.beam("oil", p + Vector3(0, -.038, -.117 * s),
                p + Vector3(0, -.093, .012 * s), .033, .028)
        if i > 0:
            k.wash(.71, .91)
            for j in 5:
                var a := Vector3(0, -sin(j * PI / 5.), cos(j * PI / 5.)) * .084
                var b := Vector3(0, -sin((j + 1) * PI / 5.), cos((j + 1) * PI / 5.)) * .084
                k.quad("rust" if loose else "steel", start + a, start + b, p + b, p + a, a + b)
                if i == 1:
                    k.tri("oil", start, start + a, start + b, Vector3.LEFT)
                if i == 16 and not loose:
                    k.tri("oil", p, p + a, p + b, Vector3.RIGHT)
            var lip := Vector3.BACK * s * .084
            k.beam("oil", start + lip, p + lip, .015, .016)
        start = p
    var outlet := Vector3(-s * 12.48, 3.735, s * 6.465)
    var elbow := outlet + Vector3(0, -.19, 0)
    var wall := Vector3(outlet.x, 3.26, s * 6.109)
    var foot := Vector3(wall.x, k.grade(wall.x, wall.z) + .375, wall.z)
    k.wash(.78, .88)
    k.rod("oil", outlet, elbow, .074, 8)
    k.rod("steel", elbow, wall, .063, 8)
    k.rod("steel", wall, foot, .064, 8)
    k.rod("oil", foot, foot + Vector3(0, -.12, s * .195), .065, 8)
    for y: float in [foot.y + .55, 2.94]:
        k.box("oil", Vector3(wall.x, y, s * 6.041), Vector3(.146, .048, .102))
        k.cylinder("oil", Vector3(wall.x, y, wall.z), .073, .058, Vector3.ZERO, 8)

func _stack(k) -> void:
    # Short masonry flue above the south classroom partition, with folded
    # flashing at the roof and a darkened, slightly projecting brick head.
    var base := _point(-4.90, .91, 1.)
    k.wash(.77, .84)
    k.box("oil", base + Vector3.UP * .031, Vector3(1.05, .074, .913), Vector3(atan(FALL), 0, 0))
    k.box("brick", base + Vector3.UP * .368, Vector3(.766, 1.34, .511))
    k.wash(.63, .72)
    k.box("brick", base + Vector3.UP * 1.075, Vector3(.844, .119, .59))
    for s: float in SIDES:
        k.box("brick", base + Vector3(s * .302, 1.196, 0), Vector3(.137, .15, .481))
    k.box("grit", base + Vector3.UP * 1.304, Vector3(.901, .081, .646))
