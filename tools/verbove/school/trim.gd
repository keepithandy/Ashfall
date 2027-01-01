extends RefCounted
## Fixed school joinery. All dimensions are in finished-floor metres.

const CASING := .054  # width on the plaster beyond the rough opening
const ROOMS := [
    Vector3(-12.668, -6.6, -5.002),
    Vector3(-4.798, -2.5, -.102),
    Vector3(.102, 2.5, 4.798),
    Vector3(5.002, 6.6, 12.668),
]

func build(k) -> void:
    var hall_doors := []
    for room: Vector3 in ROOMS:
        var opening := _gap(room.y, .69 + CASING)
        hall_doors.append(opening)
        _frame(k, Vector3(room.y, 0, 2.5), 0., .69, .112)
        _wall(k, Vector3.FORWARD, 2.388, room.x, room.z, [opening])
    _wall(k, Vector3.BACK, 2.612, -12.668, 12.668, hall_doors)
    _frame(k, Vector3(4.9, 0, -3.7), -PI / 2., .72, .102, true)

    # Both remaining wide leaves sit back against the classroom side of the wall.
    _leaf(k, -6.6, -1., 10., "SouthClassroomLeaf")
    _leaf(k, -2.5, 1., 6., "StaffRoomLeaf")

    # The waist rail stops at the window reveals and both writing-board positions.
    var front := []
    var rear := [_gap(-2.5, 1.125)]
    for s: float in [-1., 1.]:
        for x: float in [2.75, 5.5, 8.25, 11.]:
            front.append(_gap(s * x, .88))
        for x: float in [6.5, 8.84, 11.18]:
            rear.append(_gap(s * x, .92))
        _wall(k, Vector3.RIGHT * -s, s * 12.668, -5.668, 2.388, [], [Vector2(-3.45, .1)])
        _wall(k, Vector3.RIGHT * -s, s * 12.668, 2.612, 5.668, [], [_gap(4.12, .89)])
        for x: float in [-4.9, 0., 4.9]:
            var gaps := [_gap(-3.7, .72 + CASING)] if x == 4.9 else []
            _wall(k, Vector3.RIGHT * s, x + s * .102, -5.668, 2.388, gaps)
    _wall(k, Vector3.FORWARD, 5.668, -12.668, 12.668, [_gap(0., 1.35)], front)
    for room: Vector3 in ROOMS:
        var back_door := [_gap(2.5, .88)] if room.y == 2.5 else []
        _wall(k, Vector3.BACK, -5.668, room.x, room.z, back_door, rear)
    k.wash()

func _gap(center: float, half_width: float) -> Vector2:
    return Vector2(center - half_width, center + half_width)

func _wall(k, normal: Vector3, plane: float, low: float, high: float,
        doors: Array, breaks: Array = []) -> void:
    var along_x := normal.z != 0.
    for dado: bool in [false, true]:
        var holes := doors + breaks if dado else doors.duplicate()
        holes.sort()
        var depth := .018 if dado else .026
        var height := .038 if dado else .112
        var y := 1.24 if dado else .054
        # Butt the short returns into the full-length boards at the corners.
        var inset := 0. if along_x else depth - .003
        var cursor := low + inset
        var end := high - inset
        holes.append(Vector2(end, end))
        for hole: Vector2 in holes:
            var stop := minf(hole.x, end)
            if stop - cursor > .04:
                var mid := (cursor + stop) * .5
                var center := Vector3(mid, y, plane) if along_x else Vector3(plane, y, mid)
                var size := Vector3(stop - cursor, height, depth)
                if not along_x:
                    size = Vector3(depth, height, stop - cursor)
                k.wash(.81, .98)
                k.box("teal" if dado else "walnut", center + normal * (depth * .5 - .003), size)
            cursor = maxf(cursor, hole.y)
            if cursor >= end:
                break

func _frame(k, p: Vector3, yaw: float, half: float, wall: float, stripped := false) -> void:
    var face := Basis(Vector3.UP, yaw)
    var turn := Vector3(0, yaw, 0)
    var stock := "wood" if stripped else "teal"
    k.wash(.92, 1.)
    # Through linings and inset stops leave 1.236 m between the hall rebates.
    for s: float in [-1., 1.]:
        k.box(stock, p + face * Vector3(s * (half - .027), 1.206, 0),
            Vector3(.058, 2.416, wall * 2. + .008), turn)
        if not stripped:
            k.box("teal", p + face * Vector3(s * (half - .064), 1.197, -.051),
                Vector3(.016, 2.398, .052), turn)
    k.box(stock, p + Vector3.UP * 2.444, Vector3(half * 2. + .006, .06, wall * 2. + .008), turn)
    if not stripped:
        k.box("teal", p + face * Vector3(0, 2.405, -.051),
            Vector3(half * 2. - .112, .018, .052), turn)
    for side: float in [-1., 1.]:
        var at := p + face.z * side * (wall + .011)
        k.wash(.89, 1.)
        for s: float in [-1., 1.]:
            k.box(stock, at + face * Vector3(s * (half + CASING - .05), 1.211, 0),
                Vector3(.1, 2.426, .026), turn)
        k.box(stock, at + Vector3.UP * 2.474, Vector3(half * 2. + .108, .1, .026), turn)

func _leaf(k, x: float, hand: float, angle: float, label: String) -> void:
    var turn := Vector3(0, hand * deg_to_rad(angle), 0)
    var face := Basis.from_euler(turn)
    var pivot := Vector3(x + .637 * hand, 0, 2.364)
    var center := pivot + face * Vector3(.43 * hand, 1.208, -.026)
    k.solid(label, center, Vector3(.86, 2.376, .046), turn)
    k.wash(.89, .98)
    for s: float in [-1., 1.]:
        k.box("teal", center + face.x * s * .372, Vector3(.116, 2.376, .046), turn)
    # Through stiles, a broad kick rail and recessed fields on both faces.
    for rail: Vector2 in [Vector2(.118, .196), Vector2(1.03, .152), Vector2(2.33, .132)]:
        k.box("teal", center + Vector3.UP * (rail.x - center.y), Vector3(.628, rail.y, .046), turn)
    k.wash(.78, .85)
    for panel: Vector2 in [Vector2(.585, .738), Vector2(1.685, 1.158)]:
        k.box("teal", center + Vector3.UP * (panel.x - center.y), Vector3(.628, panel.y, .024), turn)
    k.wash()
    for y: float in [.284, 2.112]:
        k.cylinder("oil", pivot + Vector3.UP * y, .012, .118, Vector3.ZERO, 6)
    # Escutcheon remains where the lever was taken off.
    var plate := center + face * Vector3(hand * .371, 1.03 - center.y, -.026)
    k.box("brass", plate, Vector3(.042, .126, .008), turn)
    k.box("oil", plate + face * Vector3(0, .023, -.005), Vector3(.012, .012, .004), turn)
