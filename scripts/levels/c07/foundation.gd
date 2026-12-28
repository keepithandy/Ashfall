@tool
extends RefCounted
## C07. Plan-right is +X and the street is +Z. All Y values are relative
## to the finished floor. The saved terrain and the public walk stay intact.

# Hard surfaces only, also used for footstep classification. The two short
# gravel tapers outside the gates are deliberately absent.
const PAVING: Array[Rect2] = [
    Rect2(4.86, 8.40, 2.10, 1.85),       # Street porch
    Rect2(2.84, 10.95, 1.32, 1.55),      # Gate
    Rect2(4.16, 10.95, 0.395, 1.32),     # Lower turn
    Rect2(4.855, 10.95, 1.715, 1.32),    # Upper turn
    Rect2(5.25, 10.25, 1.32, 0.70),      # Link
    Rect2(4.555, 10.95, 0.30, 1.32),     # Street tread
    Rect2(4.04, -2.45, 2.24, 2.20),      # Yard landing
    Rect2(3.9545, -2.45, 0.0855, 1.32),  # Landing return
    Rect2(3.6345, -2.45, 0.32, 1.32),    # Yard tread
    Rect2(2.21, -2.45, 1.4245, 1.32),    # Foot turn
    Rect2(2.21, -3.66, 1.32, 1.21),      # Rear link
]

# Concrete finish above nominal beds. At the highest point existing ground
# misses the street bed by just 0.2 mm and crosses the yard bed by 12.2 mm.
const STREET: float = -0.280 + 0.006
const YARD: float = -0.350 + 0.018
const TOE: float = -0.40
const JOINT: float = 0.003


static func build(kit) -> void:
    kit.tint("bedding", "concrete", Color("504e47"))
    kit.tint("cast", "concrete", Color("96948c"))
    kit.tint("aggregate", "stone", Color("bcb29e"))
    _plinth(kit)
    _pavement(kit)
    _supports(kit)

    # The street grit already fades through this join 55 mm above raw
    # terrain. Our thin bedding stays below it and only fills the last fade.
    _taper(kit, "StreetGrade", 3.50, 12.50, 13.40, STREET, -0.29821, -0.28834, 0.49)
    _taper(kit, "YardGrade", 2.87, -3.66, -4.32, YARD, -0.35233, -0.33655, 0.09)
    _rainwater(kit)


# A milled edge catches light at grazing angles. Leave a 6 mm exposed joint
# between neighbours. The same profile works for upright plinth blocks.
static func _dressed(kit, mat: String, origin: Vector3, u: Vector3, v: Vector3,
        normal: Vector3, relief: float) -> void:
    var du: Vector3 = u.normalized()
    var dv: Vector3 = v.normalized()
    var a: Vector3 = origin + (du + dv) * JOINT
    var b: Vector3 = origin + u + (dv - du) * JOINT
    var c: Vector3 = origin + u + v - (du + dv) * JOINT
    var d: Vector3 = origin + v + (du - dv) * JOINT
    var lift: Vector3 = normal * relief
    var aa: Vector3 = a + lift + (du + dv) * 0.005
    var bb: Vector3 = b + lift + (dv - du) * 0.005
    var cc: Vector3 = c + lift - (du + dv) * 0.005
    var dd: Vector3 = d + lift + (du - dv) * 0.005
    kit.quad(mat, aa, bb, cc, dd, normal)
    kit.quad(mat, a, b, bb, aa, (normal * 0.005 - dv * relief).normalized())
    kit.quad(mat, b, c, cc, bb, (normal * 0.005 + du * relief).normalized())
    kit.quad(mat, c, d, dd, cc, (normal * 0.005 + dv * relief).normalized())
    kit.quad(mat, d, a, aa, dd, (normal * 0.005 - du * relief).normalized())


static func _plinth(kit) -> void:
    # The shell owns the concrete slab down to -0.12. The embedded toe
    # extends 27 mm below even the low rear corner. Leave both decks open.
    kit.solid("C07Plinth", Vector3(3.50, -0.26, 4.075), Vector3(7.50, 0.28, 8.65))
    _course(kit, Vector3(-0.25, TOE, -0.25), Vector3.BACK * 8.65, Vector3.LEFT)
    _course(kit, Vector3(7.25, TOE, -0.25), Vector3.BACK * 8.65, Vector3.RIGHT)
    _course(kit, Vector3(-0.25, TOE, -0.25), Vector3.RIGHT * 4.29, Vector3.FORWARD)
    _course(kit, Vector3(6.28, TOE, -0.25), Vector3.RIGHT * 0.97, Vector3.FORWARD)
    _course(kit, Vector3(-0.25, TOE, 8.40), Vector3.RIGHT * 5.11, Vector3.BACK)
    _course(kit, Vector3(6.96, TOE, 8.40), Vector3.RIGHT * 0.29, Vector3.BACK)


static func _course(kit, origin: Vector3, span: Vector3, outward: Vector3) -> void:
    var height: Vector3 = Vector3.UP * 0.262
    kit.quad("bedding", origin, origin + span, origin + span + height, origin + height, outward)
    # A projecting dark strip below the slab sheds water beyond the joints.
    kit.box("stone", origin + span * 0.5 + Vector3.UP * 0.271 + outward * 0.008,
            span.abs() + Vector3.UP * 0.018 + outward.abs() * 0.016)
    var count: int = maxi(1, roundi(span.length() / 0.50))
    var start: float = 0.0
    for i: int in range(count):
        var end: float = float(i + 1) / count
        if i + 1 < count:
            end += 0.07 * sin(2.21 * i + 0.34) / span.length()
        var skin: String = "aggregate" if i % 5 == 1 else "stone"
        _dressed(kit, skin, origin + span * start, span * (end - start),
                Vector3.UP * 0.262, outward, 0.009)
        start = end


static func _pavement(kit) -> void:
    _flags(kit, PAVING[0], 0.0, 3, 3)
    _flags(kit, PAVING[1], STREET, 2, 2)
    _flags(kit, PAVING[2], STREET, 1, 2)
    _flags(kit, PAVING[3], 0.0, 3, 2)
    _flags(kit, PAVING[4], 0.0, 2, 1)
    _flags(kit, PAVING[5], STREET * 0.5, 1, 1)
    _flags(kit, PAVING[6], 0.0, 3, 3)
    _flags(kit, PAVING[7], 0.0, 1, 1)
    _flags(kit, PAVING[8], YARD * 0.5, 1, 1)
    _flags(kit, PAVING[9], YARD, 2, 2)
    _flags(kit, PAVING[10], YARD, 2, 2)

    # Trace only exposed sides. No coincident internal walls at tile
    # boundaries, the slab or the upper and lower ends of the two flights.
    _edge(kit, [Vector2(4.86, 8.40), Vector2(4.86, 10.25), Vector2(5.25, 10.25),
            Vector2(5.25, 10.95), Vector2(4.855, 10.95)], 0.0)
    _edge(kit, [Vector2(4.855, 12.27), Vector2(6.57, 12.27), Vector2(6.57, 10.25),
            Vector2(6.96, 10.25), Vector2(6.96, 8.40)], 0.0)
    _edge(kit, [Vector2(4.555, 10.95), Vector2(2.84, 10.95), Vector2(2.84, 12.50)], STREET)
    _edge(kit, [Vector2(4.16, 12.50), Vector2(4.16, 12.27), Vector2(4.555, 12.27)], STREET)
    _flight(kit, PAVING[5], STREET)

    _edge(kit, [Vector2(3.9545, -1.13), Vector2(4.04, -1.13), Vector2(4.04, -0.25)], 0.0)
    _edge(kit, [Vector2(6.28, -0.25), Vector2(6.28, -2.45), Vector2(3.9545, -2.45)], 0.0)
    _edge(kit, [Vector2(2.21, -3.66), Vector2(2.21, -1.13), Vector2(3.6345, -1.13)], YARD)
    _edge(kit, [Vector2(3.6345, -2.45), Vector2(3.53, -2.45), Vector2(3.53, -3.66)], YARD)
    _flight(kit, PAVING[8], YARD)


static func _flags(kit, piece: Rect2, level: float, columns: int, rows: int) -> void:
    var origin: Vector3 = Vector3(piece.position.x, level - JOINT, piece.position.y)
    var across: Vector3 = Vector3.RIGHT * piece.size.x
    var along: Vector3 = Vector3.BACK * piece.size.y
    kit.quad("bedding", origin, origin + across, origin + across + along, origin + along, Vector3.UP)
    var u: Vector3 = across / columns
    var v: Vector3 = along / rows
    for i: int in range(columns):
        for j: int in range(rows):
            var mat: String = "cast" if (i + 3 * j) % 5 == 2 else "concrete"
            _dressed(kit, mat, origin + u * i + v * j, u, v, Vector3.UP, JOINT)


static func _flight(kit, tread: Rect2, foot: float) -> void:
    var low: Vector2 = tread.position
    var high: Vector2 = tread.end
    var far_corner: Vector2 = Vector2(high.x, low.y)
    var near_corner: Vector2 = Vector2(low.x, high.y)
    _edge(kit, [far_corner, low], foot * 0.5)
    _edge(kit, [near_corner, high], foot * 0.5)
    _edge(kit, [low, near_corner], foot * 0.5, foot - JOINT)
    _edge(kit, [far_corner, high], 0.0, foot * 0.5 - JOINT)


static func _edge(kit, outline: Array[Vector2], top: float, bottom: float = TOE) -> void:
    var cap: Vector3 = Vector3.UP * (top - JOINT - bottom)
    var stem: Vector3 = cap - Vector3.UP * 0.043
    for i: int in range(1, outline.size()):
        var a: Vector3 = Vector3(outline[i - 1].x, bottom, outline[i - 1].y)
        var b: Vector3 = Vector3(outline[i].x, bottom, outline[i].y)
        var normal: Vector3 = (b - a).cross(Vector3.UP).normalized()
        kit.quad("stone", a, b, b + stem, a + stem, normal)
        kit.quad("cast", a + stem, b + stem, b + cap, a + cap, normal)


static func _supports(kit) -> void:
    _flat(kit, "StreetPorch", PAVING[0], 0.0)
    _flat(kit, "StreetGate", PAVING[1], STREET)
    _flat(kit, "StreetFoot", Rect2(4.16, 10.95, 0.295, 1.32), STREET)
    _flat(kit, "StreetTurn", Rect2(4.93, 10.95, 1.64, 1.32), 0.0)
    _flat(kit, "StreetLink", PAVING[4], 0.0)
    _slope(kit, "StreetSteps", Vector3(4.455, STREET, 11.61), Vector3(4.93, 0, 11.61))

    # Merge the small return into the landing instead of leaving a 10.5 mm
    # sliver of collision at the head of the yard flight.
    _flat(kit, "YardPorch", Rect2(4.04, -1.13, 2.24, 0.88), 0.0)
    _flat(kit, "YardTurn", Rect2(4.0295, -2.45, 2.2505, 1.32), 0.0)
    _flat(kit, "YardFoot", Rect2(2.21, -2.45, 1.3245, 1.32), YARD)
    _flat(kit, "YardLink", PAVING[10], YARD)
    _slope(kit, "YardSteps", Vector3(3.5345, YARD, -1.79), Vector3(4.0295, 0, -1.79))


static func _flat(kit, label: String, bounds: Rect2, level: float) -> void:
    var mid: Vector2 = bounds.get_center()
    kit.solid(label, Vector3(mid.x, (TOE + level) * 0.5, mid.y),
            Vector3(bounds.size.x, level - TOE, bounds.size.y))


# Offset the box centre so its top plane joins both flats exactly. Allow
# 100 mm below and 75 mm above each flight to keep the capsule on a single
# surface across both nosings. The four ramps are all 1.32 m wide.
static func _slope(kit, label: String, low: Vector3, high: Vector3) -> void:
    var delta: Vector3 = high - low
    var tilt: Vector3
    var size: Vector3
    if is_zero_approx(delta.z):
        tilt = Vector3(0, 0, atan2(delta.y, delta.x))
        size = Vector3(delta.length(), 0.09, 1.32)
    else:
        tilt = Vector3(atan(-delta.y / delta.z), 0, 0)
        size = Vector3(1.32, 0.09, delta.length())
    var centre: Vector3 = (low + high) * 0.5 - Basis.from_euler(tilt).y * 0.045
    kit.solid(label, centre, size, tilt)


# Thin packed aggregate tapers down to the surveyed crossfall. The supporting
# plane ends just under the low side so both shoulders meet terrain smoothly.
static func _taper(kit, label: String, x: float, at_gate: float, at_soil: float,
        level: float, left_soil: float, right_soil: float, shoulder: float) -> void:
    var a: Vector3 = Vector3(x - 0.66, level - JOINT, at_gate)
    var b: Vector3 = Vector3(x + 0.66, level - JOINT, at_gate)
    var c: Vector3 = Vector3(x + 0.66, right_soil - 0.001, at_soil)
    var d: Vector3 = Vector3(x - 0.66, left_soil - 0.001, at_soil)
    kit.tri("aggregate", a, b, c, Vector3.UP)
    kit.tri("aggregate", a, c, d, Vector3.UP)
    kit.tri("aggregate", a, d, a + Vector3(-shoulder, -0.04, 0), Vector3.UP)
    kit.tri("aggregate", b, c, b + Vector3(shoulder, -0.03, 0), Vector3.UP)
    # Seat the sloped box 18 mm under the pad. If the ends coincide exactly,
    # vertical support rays can hit the near-vertical end face at the seam.
    var overlap := 0.018 * signf(at_gate - at_soil)
    _slope(kit, label, Vector3(x, left_soil - 0.003, at_soil),
            Vector3(x, level - 0.00025, at_gate + overlap))


static func _rainwater(kit) -> void:
    # Three open shoes on the side elevations. Keep these small, sloping
    # splash blocks low enough to step over on the narrow side passage.
    _splash(kit, Vector3(-0.53, -0.370, 0.10), -1.0)
    _splash(kit, Vector3(-0.53, -0.341, 8.06), -1.0)
    _splash(kit, Vector3(7.53, -0.284, 0.10), 1.0)

    # A short stone-lined run. The surveyed fall is only 10.6 mm in 4.2 m
    # and the open end soaks into soil. It has no off-site connection.
    var start: Vector3 = Vector3(-1.30, -0.37031, 2.50)
    var finish: Vector3 = Vector3(-1.30, -0.38089, -1.70)
    for i: int in range(10):
        var centre: Vector3 = start.lerp(finish, (i + 0.5) / 10.0)
        var tilt: Vector3 = Vector3(-0.00252, 0, 0)
        kit.box("aggregate", centre - Vector3.UP * 0.012, Vector3(0.174, 0.041, 0.414), tilt)
        for side: float in [-1.0, 1.0]:
            var lip: Vector3 = centre + Vector3.RIGHT * (0.114 * side)
            kit.box("stone", lip, Vector3(0.05, 0.051, 0.414), tilt)


static func _splash(kit, soil: Vector3, side: float) -> void:
    var tilt: Vector3 = Vector3(0, 0, -side * 0.054)
    var centre: Vector3 = soil + Vector3(side * 0.116, -0.005, 0)
    kit.round_box("concrete", centre, Vector3(0.51, 0.051, 0.226), 0.006, tilt)
    for edge: float in [-1.0, 1.0]:
        var rim: Vector3 = centre + Vector3(0, 0.011, edge * 0.127)
        kit.round_box("cast", rim, Vector3(0.51, 0.06, 0.034), 0.004, tilt)
