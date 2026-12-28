@tool
extends RefCounted
## C07 · The dawn kitchen. Dimensions below are millimetres in the finished plan.
## Every field, joint and inlay shares edges at Y = 0. The shell supplies the slab
## and collision. No second surface sits behind the decorative floor pattern.

const SILLS: Array = [
    Rect2(5030, 8150, 1760, 250), Rect2(4280, -250, 1760, 250),
    Rect2(4140, 3010, 1210, 120), Rect2(5790, 5780, 900, 120),
    Rect2(2870, 3200, 960, 120), Rect2(4000, 3430, 120, 1220),
]
const BOARD_ENDS: Array = [1840, 2880, 940, 2210, 3430, 1400, 2460, 1210, 3140, 2050, 770, 2670, 1590]
const SAWN_WIDTHS: Array = [0, 5, -3, -6, 1, 8, -2, 3, -4]
const STAINS: Array = [
    "plank", "c07_honey", "plank", "c07_amber", "c07_honey", "plank",
    "plank", "c07_amber", "plank", "c07_honey", "c07_amber",
]
# Profiles are (projection from plaster, height). The cove is a small hollow
# moulding. Start and end precisely on the wall and ceiling respectively.
const COVE: Array = [
    Vector2(0, 2550), Vector2(6, 2552), Vector2(9, 2568), Vector2(16, 2580),
    Vector2(27, 2589), Vector2(41, 2594), Vector2(47, 2594), Vector2(47, 2600),
]
const TIMBER_BASE: Array = [Vector2(9, 0), Vector2(9, 54), Vector2(7, 59), Vector2(3, 64), Vector2(0, 65)]
const TILE_BASE: Array = [Vector2(8, 0), Vector2(8, 76), Vector2(6, 79), Vector2(0, 81)]


static func build(kit) -> void:
    kit.tint("c07_honey", "plank", Color("b88c65"))
    kit.tint("c07_amber", "plank", Color("a37552"))
    kit.tint("c07_biscuit", "tile", Color("ceb28a"))
    kit.tint("c07_straw", "tile", Color("d9c19d"))
    kit.tint("c07_oxide", "tile", Color("995d3e"))
    kit.tint("c07_sage", "tile", Color("789c96"))
    kit.tint("c07_mist", "tile", Color("bfd1c4"))

    _boards(kit, Rect2(0, 0, 4000, 3200), 28, 3)
    _boards(kit, Rect2(0, 3320, 4000, 4830), 28, 7)
    # The passage continues uninterrupted through the entry to the front wall.
    _boards(kit, Rect2(4120, 3130, 1250, 5020), 9, 1)
    _boards(kit, Rect2(5370, 5900, 1630, 2250), 11, 5, true)
    _linoleum(kit)
    _ceramic(kit)
    _thresholds(kit)

    var keep_out: Array[Rect2] = [Rect2(6199, 3129, 802, 802)]  # Shower tray.
    for opening: Rect2 in SILLS:
        # Casing projection and width plus a millimetre at the saw cut.
        var padding: Vector2 = Vector2(69, 23) if opening.size.x > opening.size.y else Vector2(23, 69)
        if opening == SILLS[2]:
            padding = Vector2(18, 13)
        keep_out.append(Rect2(opening.position - padding, opening.size + padding * 2.0))
    _trim(kit, [Vector2(0, 0), Vector2(4000, 0), Vector2(4000, 3200), Vector2(0, 3200)], keep_out)
    _trim(kit, [Vector2(0, 3320), Vector2(4000, 3320), Vector2(4000, 8150), Vector2(0, 8150)], keep_out)
    _trim(kit, [Vector2(4120, 3130), Vector2(5370, 3130), Vector2(5370, 5900),
            Vector2(7000, 5900), Vector2(7000, 8150), Vector2(4120, 8150)], keep_out)
    _trim(kit, [Vector2(4120, 0), Vector2(7000, 0), Vector2(7000, 3010), Vector2(4120, 3010)], keep_out, true)
    _trim(kit, [Vector2(5490, 3130), Vector2(7000, 3130), Vector2(7000, 5780), Vector2(5490, 5780)], keep_out, true)


static func _panel(kit, finish: String, x: float, z: float, right: float, front: float) -> void:
    kit.quad(finish, Vector3(x, 0, z) * 0.001, Vector3(right, 0, z) * 0.001,
            Vector3(right, 0, front) * 0.001, Vector3(x, 0, front) * 0.001, Vector3.UP)


static func _boards(kit, field: Rect2, count: int, seed_offset: int, edge_joint: bool = false) -> void:
    # Long grain follows V. Stagger cut ends and reuse short lengths in the entry.
    var left: float = field.position.x
    for board: int in range(count):
        var right: float = field.end.x
        if board < count - 1:
            var shift: float = SAWN_WIDTHS[(board + seed_offset) % SAWN_WIDTHS.size()]
            right = field.position.x + roundf(field.size.x * (board + 1) / count) + shift
        if board > 0 or edge_joint:
            _panel(kit, "darkwood", left, field.position.y, left + 2, field.end.y)
            left += 2
        var start: float = field.position.y
        var cut: float = start + float(BOARD_ENDS[(board + seed_offset) % BOARD_ENDS.size()])
        var piece: int = 0
        while start < field.end.y:
            var joint: float = cut if cut < field.end.y - 610 else field.end.y
            var stain: String = STAINS[(board + seed_offset + 5 * piece) % STAINS.size()]
            _panel(kit, stain, left, start, right, joint)
            if joint == field.end.y:
                break
            _panel(kit, "darkwood", left, joint, right, joint + 2)
            start = joint + 2
            cut += 2520
            piece += 1
        left = right


static func _linoleum(kit) -> void:
    # A quiet two-tone sheet print. The small red-oxide lozenges are cut into
    # the print, with clear floor under the cupboards and no raised decal.
    for row: int in range(9):
        var rear: float = 0.0 if row == 0 else 65.0 + 320 * row
        var front: float = 3010.0 if row == 8 else 385.0 + 320 * row
        for column: int in range(9):
            var x: float = 4120.0 + 320 * column
            var tone: String = "c07_biscuit" if (row + column) % 2 == 0 else "c07_straw"
            if row % 2 == 0 or column % 2 == 0:
                _panel(kit, tone, x, rear, x + 320, front)
                continue
            var origin: Vector3 = Vector3(x + 160, 0, rear + 160) * 0.001
            var tips: Array[Vector3] = [origin + Vector3.FORWARD * 0.041, origin + Vector3.RIGHT * 0.041,
                    origin + Vector3.BACK * 0.041, origin + Vector3.LEFT * 0.041]
            var corners: Array[Vector3] = [Vector3(x, 0, rear) * 0.001, Vector3(x + 320, 0, rear) * 0.001,
                    Vector3(x + 320, 0, front) * 0.001, Vector3(x, 0, front) * 0.001]
            for side: int in range(4):
                kit.tri(tone, corners[side], corners[(side + 1) % 4], tips[side], Vector3.UP)
                kit.tri(tone, corners[side], tips[side], tips[side - 1], Vector3.UP)
            kit.quad("c07_oxide", tips[0], tips[1], tips[2], tips[3], Vector3.UP)


static func _ceramic(kit) -> void:
    # Ten 151 mm courses with an even cut against the two short walls.
    # Each mortar joint owns its own 3 mm strip, including the intersections.
    var rear: float = 3130.0
    for row: int in range(18):
        var front: float = 5780.0 if row == 17 else 3247.0 + 151 * row
        if row > 0:
            _panel(kit, "concrete", 5490, rear, 7000, rear + 3)
            rear += 3
        for column: int in range(10):
            var x: float = 5490.0 + 151 * column
            var tone: String = "tile" if (row + column) % 2 == 0 else "c07_mist"
            if column == 0 or column == 9 or row == 0 or row == 17:
                tone = "c07_sage"
            if column > 0:
                _panel(kit, "concrete", x, rear, x + 3, front)
            _panel(kit, tone, x if column == 0 else x + 3, rear, x + 151, front)
        rear = front


static func _thresholds(kit) -> void:
    for cut: Rect2 in SILLS:
        var a: Vector2 = cut.position
        var b: Vector2 = cut.end
        if cut.size.x < cut.size.y:
            _panel(kit, "walnut", a.x, a.y, a.x + 9, b.y)
            _panel(kit, "oak", a.x + 9, a.y, b.x - 9, b.y)
            _panel(kit, "walnut", b.x - 9, a.y, b.x, b.y)
            continue
        var yard: bool = a.y < 0
        var street: bool = b.y > 8150
        var rear: float = a.y + (24 if yard else 9)
        var front: float = b.y - (24 if street else 9)
        _panel(kit, "iron" if yard else "walnut", a.x, a.y, b.x, rear)
        _panel(kit, "oak", a.x, rear, b.x, front)
        _panel(kit, "iron" if street else "walnut", a.x, front, b.x, b.y)
        if yard or street:
            var z: float = b.y if street else a.y
            kit.quad("iron", Vector3(a.x, -12, z) * 0.001, Vector3(b.x, -12, z) * 0.001,
                    Vector3(b.x, 0, z) * 0.001, Vector3(a.x, 0, z) * 0.001,
                    Vector3.BACK if street else Vector3.FORWARD)


static func _runs(a: Vector2, along: Vector2, inward: Vector2, length_mm: float,
        obstacles: Array[Rect2]) -> Array[Vector2]:
    var spans: Array[Vector2] = [Vector2(0, length_mm)]
    for obstacle: Rect2 in obstacles:
        var delta: Vector2 = obstacle.get_center() - a
        if absf(delta.dot(inward)) > 9.0 + 0.5 * absf(obstacle.size.dot(inward)):
            continue
        var centre: float = delta.dot(along)
        var half: float = 0.5 * absf(obstacle.size.dot(along))
        var next_spans: Array[Vector2] = []
        for span: Vector2 in spans:
            if centre + half <= span.x or centre - half >= span.y:
                next_spans.append(span)
                continue
            if centre - half > span.x + 10:
                next_spans.append(Vector2(span.x, centre - half))
            if centre + half < span.y - 10:
                next_spans.append(Vector2(centre + half, span.y))
        spans = next_spans
    return spans


static func _trim(kit, path: Array, obstacles: Array[Rect2], wet: bool = false) -> void:
    # Clockwise inside faces. The sum of adjacent normals forms a 45 degree
    # mitre at each corner, including the re-entrant corner of the passage.
    for index: int in range(path.size()):
        var a: Vector2 = path[index]
        var b: Vector2 = path[(index + 1) % path.size()]
        var prior: Vector2 = path[index - 1]
        var after: Vector2 = path[(index + 2) % path.size()]
        var along: Vector2 = (b - a).normalized()
        var inward: Vector2 = Vector2(-along.y, along.x)
        var incoming: Vector2 = (a - prior).normalized()
        var outgoing: Vector2 = (after - b).normalized()
        var start_join: Vector2 = inward + Vector2(-incoming.y, incoming.x)
        var end_join: Vector2 = inward + Vector2(-outgoing.y, outgoing.x)
        var distance: float = a.distance_to(b)
        _sweep(kit, "ceiling", COVE, a, b, start_join, end_join, inward)
        for span: Vector2 in _runs(a, along, inward, distance, obstacles):
            var start: Vector2 = a + along * span.x
            var finish: Vector2 = a + along * span.y
            var left: Vector2 = start_join if span.x == 0 else inward
            var right: Vector2 = end_join if span.y == distance else inward
            var material: String = "c07_sage" if wet else "walnut"
            var profile: Array = TILE_BASE if wet else TIMBER_BASE
            _sweep(kit, material, profile, start, finish, left, right, inward)
            if span.x > 0:
                _cap(kit, material, profile, start, inward, -along)
            if span.y < distance:
                _cap(kit, material, profile, finish, inward, along)


static func _at(point: Vector2, offset: Vector2, section: Vector2) -> Vector3:
    var xz: Vector2 = point + offset * section.x
    return Vector3(xz.x, section.y, xz.y) * 0.001


static func _sweep(kit, material: String, profile: Array, start: Vector2, finish: Vector2,
        left: Vector2, right: Vector2, inward: Vector2) -> void:
    for index: int in range(1, profile.size()):
        var low: Vector2 = profile[index - 1]
        var high: Vector2 = profile[index]
        var step: Vector2 = high - low
        var normal: Vector3 = Vector3(inward.x * step.y, -step.x, inward.y * step.y).normalized()
        kit.quad(material, _at(start, left, low), _at(finish, right, low),
                _at(finish, right, high), _at(start, left, high), normal)


static func _cap(kit, material: String, profile: Array, end_point: Vector2, inward: Vector2, out: Vector2) -> void:
    var foot: Vector3 = _at(end_point, inward, Vector2.ZERO)
    for index: int in range(1, profile.size()):
        kit.tri(material, foot, _at(end_point, inward, profile[index - 1]),
                _at(end_point, inward, profile[index]), Vector3(out.x, 0, out.y))
