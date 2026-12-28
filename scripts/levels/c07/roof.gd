@tool
extends RefCounted
## C07, the dawn kitchen. All coordinates are local metres from the finished floor.
## Keep the short ridge parallel to the street, as in the front elevation.

const LEFT := -0.50
const RIGHT := 7.50
const REAR := -0.50
const FRONT := 8.65
const EAVE := 2.734
const PEAK := 4.9525
const RIDGE_L := 2.525
const RIDGE_R := 4.475
const RIDGE_Z := 4.075
const HOOD_X := 5.91
const HOOD_Z := 9.50
const HOOD_RUN := HOOD_Z - 8.40
const POST_Z := HOOD_Z - 0.095
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK


static func build(kit) -> void:
    kit.tint("c07_fold", "roof", Color("535f62"))
    kit.tint("c07_overlap", "roof", Color("768280"))
    kit.tint("c07_pipe", "tin", Color("9ca49f"))
    _hip_roof(kit)
    _drainage(kit)
    _kitchen_stack(kit)
    _porch(kit)


static func _hip_roof(kit) -> void:
    var fl := Vector3(LEFT, EAVE, FRONT)
    var fr := Vector3(RIGHT, EAVE, FRONT)
    var bl := Vector3(LEFT, EAVE, REAR)
    var br := Vector3(RIGHT, EAVE, REAR)
    var ridge_a := Vector3(RIDGE_L, PEAK, RIDGE_Z)
    var ridge_b := Vector3(RIDGE_R, PEAK, RIDGE_Z)
    var width := RIGHT - LEFT
    var depth := FRONT - REAR
    var hip := RIDGE_L - LEFT
    var run := FRONT - RIDGE_Z
    var rise := PEAK - EAVE
    # 53 and 60 corrugations across the long and short falls respectively.
    _sheets(kit, fl, X, -Z, width, run, rise, hip, 53)
    _sheets(kit, bl, X, Z, width, run, rise, hip, 53)
    _sheets(kit, bl, Z, X, depth, hip, rise, run, 60)
    _sheets(kit, br, Z, -X, depth, hip, rise, run, 60)
    var front_n := (UP + Z * (rise / run)).normalized()
    var rear_n := (UP - Z * (rise / run)).normalized()
    var left_n := (UP - X * (rise / hip)).normalized()
    var right_n := (UP + X * (rise / hip)).normalized()
    _cap(kit, fl, ridge_a, front_n, left_n)
    _cap(kit, fr, ridge_b, front_n, right_n)
    _cap(kit, bl, ridge_a, rear_n, left_n)
    _cap(kit, br, ridge_b, rear_n, right_n)
    _cap(kit, ridge_a, ridge_b, front_n, rear_n)
    _eaves(kit, fl, X, -Z, width, true)
    _eaves(kit, bl, X, Z, width, true)
    _eaves(kit, bl, Z, X, depth, false)
    _eaves(kit, br, Z, -X, depth, false)


# Each rib follows the true direction of fall, ending exactly at the hips.
# Breaking strips at the two ridge ends avoids tiny notches in the roof line.
static func _sheets(kit, edge: Vector3, across: Vector3, inward: Vector3,
        span: float, run: float, rise: float, hip: float, waves: int) -> void:
    var incline := inward + UP * (rise / run)
    var cuts: Array[float] = [hip]
    if span - hip > hip + 0.00001:
        cuts.append(span - hip)
    var subdivisions := waves * 6
    for i in range(subdivisions + 1):
        var u := span * float(i) / float(subdivisions)
        if absf(u - hip) > 0.00001 and absf(u - span + hip) > 0.00001:
            cuts.append(u)
    cuts.sort()
    var pitch := span / float(waves)
    var base := edge - UP * 0.013
    var inside_n := (inward * (rise / run) - UP).normalized()
    var end_a := base + across * hip + incline * run
    if span - hip < hip + 0.00001:
        kit.tri("darkwood", base, base + across * span, end_a, inside_n)
    else:
        kit.quad("darkwood", base, base + across * span,
                end_a + across * (span - 2.0 * hip), end_a, inside_n)
    for i in range(cuts.size() - 1):
        var a := cuts[i]
        var b := cuts[i + 1]
        var da := run * clampf(minf(a, span - a) / hip, 0.0, 1.0)
        var db := run * clampf(minf(b, span - b) / hip, 0.0, 1.0)
        var lo_a := base + across * a
        var lo_b := base + across * b
        var pa := lo_a + UP * (0.013 + 0.010 * (1.0 - cos(TAU * a / pitch)))
        var pb := lo_b + UP * (0.013 + 0.010 * (1.0 - cos(TAU * b / pitch)))
        var na := (pb - pa).cross(incline).normalized()
        if na.y < 0.0:
            na = -na
        var panel := floori((a + b) / (pitch * 12.0))
        var skin := "c07_overlap" if panel % 4 == 1 else "roof"
        if da <= 0.00001:
            kit.tri(skin, pa, pb, pb + incline * db, na)
        elif db <= 0.00001:
            kit.tri(skin, pa, pb, pa + incline * da, na)
        else:
            kit.quad(skin, pa, pb, pb + incline * db, pa + incline * da, na)
        kit.quad("c07_fold", lo_a, lo_b, pb, pa, -inward)


# The two folded wings sit on different roof slopes. A downturned hem covers
# the clipped iron at each edge, with short laps along long runs.
static func _cap(kit, a: Vector3, b: Vector3, n1: Vector3, n2: Vector3,
        scale_factor: float = 1.0) -> void:
    var line := b - a
    var tangent := line.normalized()
    var crown := UP * (0.024 + 0.044 * scale_factor)
    var rim: Array[Vector3] = []
    for normal: Vector3 in [n1, n2]:
        var wing := tangent.cross(normal).normalized()
        if wing.y > 0.0:
            wing = -wing
        var foot := wing * (0.123 * scale_factor) + UP * 0.025
        var lip := foot - UP * 0.033
        rim.append(foot)
        var facing := tangent.cross(foot - crown).normalized()
        if facing.y < 0.0:
            facing = -facing
        kit.quad("c07_fold", a + crown, b + crown, b + foot, a + foot, facing)
        kit.quad("c07_fold", a + foot, b + foot, b + lip, a + lip, wing)
        var laps := ceili(line.length() / 1.45)
        for k in range(1, laps):
            var p := a + line * float(k) / float(laps) + UP * 0.003
            var q := p + tangent * 0.024
            kit.quad("c07_pipe", p + crown, q + crown, q + foot, p + foot, facing)
    kit.tri("c07_fold", a + crown, a + rim[0], a + rim[1], -tangent)
    kit.tri("c07_fold", b + crown, b + rim[0], b + rim[1], tangent)


static func _eaves(kit, start: Vector3, along: Vector3, inward: Vector3, span: float, full: bool) -> void:
    var centre := start + along * (0.5 * span)
    var w := span - (0.046 if full else 0.110)
    var axis := inward.abs()
    kit.box("blue", centre + inward * 0.039 - UP * 0.058,
            along * w + UP * 0.130 + axis * 0.032)
    kit.box("sky", centre + inward * 0.021 - UP * 0.111,
            along * w + UP * 0.016 + axis * 0.012)
    # Two rebated soffit boards. No underside surface spans across the room.
    for j in range(2):
        var inset := 0.104 + 0.098 * j
        var soffit_width := span - (0.110 if full else 0.50)
        kit.box("pine", centre + inward * inset - UP * 0.088,
                along * soffit_width + UP * 0.025 + axis * 0.098)
    var count := floori(span / 0.73)
    for j in range(count):
        var at := start + along * (span * (float(j) + 0.5) / float(count))
        kit.box("darkwood", at + inward * 0.154 - UP * 0.113,
                along * 0.040 + UP * 0.026 + axis * 0.195)


# Half-round channels are mitred at each outside corner. The high front
# right corner feeds the front-left and rear-right outlets.
static func _drainage(kit) -> void:
    var fl := Vector3(LEFT - 0.027, 2.674, FRONT + 0.027)
    var fr := Vector3(RIGHT + 0.027, 2.696, FRONT + 0.027)
    var bl := Vector3(LEFT - 0.027, 2.674, REAR - 0.027)
    var br := Vector3(RIGHT + 0.027, 2.674, REAR - 0.027)
    var rear_high := Vector3(3.5, 2.690, bl.z)
    var left_high := Vector3(fl.x, 2.690, RIDGE_Z)
    var a := Vector3(bl.x, 2.671, 0.10)
    var b := Vector3(fl.x, 2.671, 8.06)
    var c := Vector3(br.x, 2.671, 0.10)
    _channel(kit, fl, fr, Z, Z - X, Z + X)
    _channel(kit, bl, rear_high, -Z, -Z - X, -Z)
    _channel(kit, rear_high, br, -Z, -Z, -Z + X)
    _channel(kit, bl, a, -X, -X - Z, -X)
    _channel(kit, a, left_high, -X, -X, -X)
    _channel(kit, left_high, b, -X, -X, -X)
    _channel(kit, b, fl, -X, -X, -X + Z)
    _channel(kit, br, c, X, X - Z, X)
    _channel(kit, c, fr, X, X, X + Z)
    _downpipe(kit, a, -1.0)
    _downpipe(kit, b, -1.0)
    _downpipe(kit, c, 1.0)


static func _channel(kit, a: Vector3, b: Vector3, outward: Vector3,
        start_mitre: Vector3, end_mitre: Vector3) -> void:
    const SEGMENTS := 8
    for i in range(SEGMENTS):
        var p := PI * float(i) / float(SEGMENTS)
        var q := PI * float(i + 1) / float(SEGMENTS)
        var a0 := start_mitre * cos(p) - UP * sin(p)
        var a1 := start_mitre * cos(q) - UP * sin(q)
        var b0 := end_mitre * cos(p) - UP * sin(p)
        var b1 := end_mitre * cos(q) - UP * sin(q)
        var n := outward * cos((p+q) * 0.5) - UP * sin((p+q) * 0.5)
        kit.quad("c07_pipe", a + a0 * 0.057, b + b0 * 0.057,
                b + b1 * 0.057, a + a1 * 0.057, n)
        kit.quad("iron", a + a0 * 0.053, b + b0 * 0.053,
                b + b1 * 0.053, a + a1 * 0.053, -n)
    kit.rod("c07_pipe", a + start_mitre * 0.057, b + end_mitre * 0.057, 0.008)
    var count := ceili(a.distance_to(b) / 0.94)
    var strap := outward.abs() * 0.122 + Vector3(0.026, 0.012, 0.026)
    for i in range(count):
        var spot := a.lerp(b, (float(i) + 0.5) / float(count))
        var support := spot - outward * 0.017 - UP * 0.058
        kit.box("iron", support, strap)
        kit.box("iron", spot + outward * 0.053 - UP * 0.030, Vector3(0.024, 0.054, 0.024))


static func _downpipe(kit, drain: Vector3, side: float) -> void:
    var outward := X * side
    var stem := Vector3(drain.x - side * 0.212, 0, drain.z)
    kit.cylinder("c07_pipe", drain - UP * 0.079, 0.055, 0.083)
    kit.cylinder("iron", drain - UP * 0.122, 0.049, 0.018)
    var route: Array[Vector3] = [
        drain - UP * 0.112, drain - UP * 0.170,
        stem + UP * 2.276, stem + UP * 0.037,
        stem + outward * 0.039 - UP * 0.049,
        stem + outward * 0.215 - UP * 0.14
    ]
    # A continuous folded-metal pipe, including a dark open shoe above the stone.
    const SIDES := 12
    var previous: Array[Vector3] = []
    for j in range(route.size()):
        var tangent := Vector3.ZERO
        if j > 0:
            tangent += (route[j] - route[j - 1]).normalized()
        if j < route.size() - 1:
            tangent += (route[j + 1] - route[j]).normalized()
        tangent = tangent.normalized()
        var radial := tangent.cross(Z)
        var ring: Array[Vector3] = []
        for i in range(SIDES):
            var phi := TAU * float(i) / float(SIDES)
            ring.append(route[j] + 0.043 * (radial * cos(phi) + Z * sin(phi)))
        if j > 0:
            for i in range(SIDES):
                var k := (i + 1) % SIDES
                var n := (ring[i] + ring[k] - route[j] * 2.0).normalized()
                kit.quad("c07_pipe", previous[i], previous[k], ring[k], ring[i], n)
                if j == route.size() - 1:
                    kit.tri("shadow", ring[i], ring[k], route[j], tangent)
        previous = ring
    for y: float in [0.26, 1.30, 2.125]:
        kit.cylinder("iron", stem + UP * y, 0.048, 0.024)
        kit.box("iron", stem + UP * y - outward * 0.052, Vector3(0.031, 0.033, 0.040))
    kit.cylinder("c07_pipe", stem + UP * 1.36, 0.045, 0.046)


# A 38 x 51 cm brick flue begins on the ceiling over the kitchen partition.
# All four flashing aprons follow the steeper, right-hand slope.
static func _on_roof(x: float, z: float) -> Vector3:
    return Vector3(x, EAVE + (RIGHT - x) * (PEAK - EAVE) / (RIGHT - RIDGE_R), z)


static func _kitchen_stack(kit) -> void:
    var centre := Vector3(6.14, 0, 3.07)
    kit.box("brick", centre + UP * 3.89, Vector3(0.38, 2.34, 0.51))
    var walk: Array[Vector3] = [-X, -Z, X, Z]
    for side in walk:
        var span := side.cross(UP)
        var half_width := 0.255 if side.x != 0.0 else 0.19
        var depth := 0.19 if side.x != 0.0 else 0.255
        var p := centre + side * (depth + 0.007)
        var q := p + side * 0.125
        var low := p - span * (half_width + 0.007)
        var high := p + span * (half_width + 0.007)
        var start := q - span * (half_width + 0.132)
        var finish := q + span * (half_width + 0.132)
        var inner_l := _on_roof(low.x, low.z) + UP * 0.041
        var inner_r := _on_roof(high.x, high.z) + UP * 0.041
        var outer_l := _on_roof(start.x, start.z) + UP * 0.023
        var outer_r := _on_roof(finish.x, finish.z) + UP * 0.023
        var apron := (outer_r - outer_l).cross(inner_l - outer_l).normalized()
        var fold := UP * 0.018 - side * 0.012
        var fold_n := (inner_r - inner_l).cross(fold).normalized()
        kit.quad("c07_pipe", outer_l, outer_r, inner_r, inner_l, apron if apron.y > 0.0 else -apron)
        kit.quad("iron", outer_l, outer_r, outer_r - UP * 0.026, outer_l - UP * 0.026, side)
        kit.quad("iron", inner_l, inner_r, inner_r + UP * 0.156, inner_l + UP * 0.156, side)
        kit.quad("c07_pipe", inner_l + UP * 0.156, inner_r + UP * 0.156,
                inner_r + UP * 0.156 + fold, inner_l + UP * 0.156 + fold, fold_n if fold_n.y > 0.0 else -fold_n)
    # Corbelled crown, soot-dark mouth and a simple folded rain cover.
    kit.box("brick", centre + UP * 5.095, Vector3(0.425, 0.07, 0.555))
    kit.box("brick", centre + UP * 5.166, Vector3(0.47, 0.072, 0.60))
    kit.box("concrete", centre + UP * 5.229, Vector3(0.52, 0.054, 0.65))
    kit.box("shadow", centre + UP * 5.258, Vector3(0.216, 0.005, 0.33))
    for sx: float in [-1.0, 1.0]:
        for sz: float in [-1.0, 1.0]:
            kit.box("iron", centre + Vector3(0.179 * sx, 5.358, 0.228 * sz),
                    Vector3(0.021, 0.206, 0.032))
        kit.box("c07_fold", centre + Vector3(0.147 * sx, 5.462, 0),
                Vector3(0.311, 0.018, 0.714), Z * (-sx * 0.30))
        kit.box("iron", centre + Vector3(0.291 * sx, 5.399, 0), Vector3(0.012, 0.044, 0.714))


static func _porch(kit) -> void:
    var front_l := Vector3(HOOD_X - 1.05, 2.37, HOOD_Z)
    var front_r := front_l + X * 2.10
    var sheet_n := (UP + Z * (0.18 / HOOD_RUN)).normalized()
    _sheets(kit, front_l, X, -Z, 2.10, HOOD_RUN, 0.18, 0.19, 14)
    for side: float in [-1.0, 1.0]:
        var a := front_l if side < 0 else front_r
        var b := a - Z * HOOD_RUN
        var c := b - X * (side * 0.19) + UP * 0.18
        var n := (UP + X * (side * 0.18 / 0.19)).normalized()
        kit.tri("roof", a, b, c, n)
        kit.tri("darkwood", a - UP * 0.013, b - UP * 0.013, c - UP * 0.013, -n)
        kit.quad("c07_fold", a, b, b - UP * 0.013, a - UP * 0.013, X * side)
        _cap(kit, a, c, sheet_n, n, 0.45)
        _post(kit, side)
    var pitch := atan2(0.18, HOOD_RUN)
    var roof_centre := Vector3(HOOD_X, 2.46, HOOD_Z - HOOD_RUN * 0.5)
    var board_width := 1.72 / 12.0
    for j in range(12):
        kit.box("pine", roof_centre + X * ((float(j) - 5.5) * board_width) - UP * 0.023,
                Vector3(board_width - 0.002, 0.018, 1.107), X * pitch)
    for i in range(-2, 3):
        kit.box("oak", roof_centre + X * (i * 0.409) - UP * 0.068,
                Vector3(0.058, 0.074, 1.005), X * pitch)
    # The ledger and post beam sit above the fixed casing, which ends at 2.235.
    kit.box("darkwood", Vector3(HOOD_X, 2.415, 8.441), Vector3(1.76, 0.112, 0.082))
    kit.box("iron", Vector3(HOOD_X, 2.574, 8.414), Vector3(1.75, 0.066, 0.026))
    kit.box("blue", Vector3(HOOD_X, 2.304, POST_Z), Vector3(2.09, 0.103, 0.108))
    kit.box("sky", Vector3(HOOD_X, 2.276, HOOD_Z - 0.037), Vector3(2.084, 0.016, 0.015))
    kit.box("blue", Vector3(HOOD_X, 2.338, HOOD_Z - 0.023), Vector3(2.10, 0.052, 0.032))


static func _post(kit, side: float) -> void:
    var x := HOOD_X + side * 0.985
    var base := Vector3(x, 0.0, POST_Z)
    # Outside the 1.64 m pair, with 1.87 m between steel shoes. The 1.32 m
    # approach turn starts beyond the covered portion of the level landing.
    var tag := "C07HoodPostLeft" if side < 0 else "C07HoodPostRight"
    kit.solid(tag, base + UP * 1.126, Vector3(0.10, 2.252, 0.10))
    kit.box("iron", base + UP * 0.06, Vector3(0.10, 0.12, 0.10))
    _dressed_timber(kit, base)
    kit.box("c07_pipe", base + UP * 0.123, Vector3(0.104, 0.016, 0.104))
    kit.box("sky", base + UP * 2.166, Vector3(0.101, 0.021, 0.101))
    kit.box("blue", base + UP * 2.214, Vector3(0.12, 0.078, 0.12))
    kit.box("blue", Vector3(x, 2.304, 8.876), Vector3(0.084, 0.10, 0.952))
    kit.box("blue", base + Vector3(0, 2.113, -0.191),
            Vector3(0.068, 0.47, 0.064), -X * 0.785398)
    kit.box("blue", base + Vector3(-side * 0.114, 2.177, 0),
            Vector3(0.054, 0.326, 0.057), Z * (side * 0.802))
    for height: float in [0.059, 2.209, 2.304]:
        kit.cylinder("iron", base + Vector3(0.0, height, 0.057), 0.010, 0.021, X * (PI / 2.0), 8)


static func _dressed_timber(kit, base: Vector3) -> void:
    # Stop-chamfered shaft, square at the shoe and under the knee braces.
    # The steel shoe and timber capital close the two ends.
    var previous: Array[Vector3] = []
    for section: Vector2 in [Vector2(0.12, 0.002), Vector2(0.28, 0.002),
            Vector2(0.33, 0.011), Vector2(1.86, 0.011), Vector2(1.91, 0.002),
            Vector2(2.20, 0.002)]:
        var ring: Array[Vector3] = []
        var mid := base + UP * section.x
        for face: Vector3 in [X, Z, -X, -Z]:
            var half_edge := face.cross(UP) * (0.044 - section.y)
            ring.append(mid + face * 0.044 - half_edge)
            ring.append(mid + face * 0.044 + half_edge)
        if not previous.is_empty():
            for j in range(8):
                var k := (j + 1) % 8
                var normal := (ring[k] - ring[j]).cross(previous[j] - ring[j]).normalized()
                kit.quad("blue", previous[j], previous[k], ring[k], ring[j], normal)
        previous = ring
