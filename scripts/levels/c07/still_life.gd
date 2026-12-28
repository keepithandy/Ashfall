@tool
extends RefCounted
## C07, The dawn kitchen. All pieces are part of the static furniture finish.

const TABLE_TOP: float = 0.760
const DESK_TOP: float = 0.730
const LOW_TOP: float = 0.460
const COUNTER_TOP: float = 0.860


static func build(kit) -> void:
    _breakfast(kit)
    _milk_can(kit, Vector3(6.701, COUNTER_TOP, 1.540))
    _folded_towel(kit, Vector3(6.627, COUNTER_TOP, 1.969))
    _homework(kit)
    _reader(kit)


# Profile pairs are radius and height in mm. Walk up the outside, then back
# down the inside. Separate runs let the rolled edges take a different glaze.
static func _turned(kit, finish: String, at: Vector3, profile: Array[Vector2], sides: int, factor: float = 1.0) -> void:
    var first: Vector3 = Vector3.RIGHT
    for step: int in range(1, sides + 1):
        var angle: float = TAU * float(step) / float(sides)
        var second: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
        var radial: Vector3 = (first + second).normalized()
        for band: int in range(1, profile.size()):
            var start: Vector2 = profile[band - 1] * (0.001 * factor)
            var end: Vector2 = profile[band] * (0.001 * factor)
            var normal: Vector3 = (radial * (end.y - start.y) + Vector3.UP * (start.x - end.x)).normalized()
            var a: Vector3 = at + first * start.x + Vector3.UP * start.y
            var b: Vector3 = at + second * start.x + Vector3.UP * start.y
            var c: Vector3 = at + second * end.x + Vector3.UP * end.y
            var d: Vector3 = at + first * end.x + Vector3.UP * end.y
            if end.x == 0.0:
                kit.tri(finish, a, b, c, normal)
            else:
                kit.quad(finish, a, b, c, d, normal)
        first = second


# Woven bands, pencil strokes and cover tooling use the furniture's local XZ.
static func _stroke(kit, pose: Transform3D, finish: String, a: Vector2, b: Vector2, width: float) -> void:
    var across: Vector2 = (b - a).orthogonal().normalized() * (width * 0.5)
    var u: Vector3 = Vector3(across.x, 0, across.y)
    var start: Vector3 = Vector3(a.x, 0, a.y)
    var end: Vector3 = Vector3(b.x, 0, b.y)
    kit.quad(finish, pose * (start - u), pose * (start + u), pose * (end + u), pose * (end - u), Vector3.UP)


static func _breakfast(kit) -> void:
    # The two places face one another. The smaller mug is within reach of
    # the north chair. Both handles point out, away from the hot dish.
    var center: Vector3 = Vector3(1.30, TABLE_TOP, 4.82)
    kit.box("flax", center + Vector3.UP * 0.002, Vector3(0.956, 0.004, 0.472))
    var cloth: Transform3D = Transform3D(Basis.IDENTITY, center + Vector3.UP * 0.005)
    for hand: float in [-1.0, 1.0]:
        for stripe: float in [0.401, 0.449]:
            _stroke(kit, cloth, "wine", Vector2(stripe * hand, -0.236), Vector2(stripe * hand, 0.236), 0.008)
        for row: int in range(-5, 6):
            var point: Vector3 = cloth * Vector3(hand * 0.425, 0, float(row) * 0.041)
            var dx: Vector3 = Vector3.RIGHT * 0.014
            var dz: Vector3 = Vector3.BACK * 0.017
            kit.quad("wine", point + dx, point + dz, point - dx, point - dz, Vector3.UP)
    var place: Vector3 = center + Vector3.UP * 0.004
    _mug(kit, place + Vector3(-0.204, 0, -0.151), Vector3(-0.94, 0, -0.342), "sky", 0.83)
    _mug(kit, place + Vector3(0.216, 0, 0.139), Vector3(0.89, 0, 0.456), "enamel", 1.0)
    _spoon(kit, place + Vector3(0.068, 0, -0.181), Vector3(0.995, 0, -0.10))
    _spoon(kit, place + Vector3(-0.081, 0, 0.168), Vector3(-0.986, 0, 0.166))
    _turned(kit, "porcelain", place, [
        Vector2(59, 0), Vector2(60, 7), Vector2(78, 14), Vector2(101, 36),
        Vector2(115, 63), Vector2(120, 84)], 24)
    _turned(kit, "navy", place, [Vector2(120, 84), Vector2(124, 86), Vector2(124, 91), Vector2(116, 92)], 24)
    _turned(kit, "enamel", place, [Vector2(116, 92), Vector2(112, 98), Vector2(98, 103)], 24)
    _turned(kit, "teal", place, [Vector2(98, 103), Vector2(89, 106)], 24)
    _turned(kit, "enamel", place, [Vector2(89, 106), Vector2(61, 114), Vector2(29, 117), Vector2(0, 117)], 24)
    _turned(kit, "navy", place, [Vector2(16, 116), Vector2(13, 124), Vector2(24, 134), Vector2(22, 141), Vector2(0, 143)], 16)


static func _mug(kit, at: Vector3, direction: Vector3, glaze: String, factor: float) -> void:
    _turned(kit, glaze, at, [Vector2(35, 0), Vector2(40, 4), Vector2(45, 83)], 18, factor)
    _turned(kit, "navy", at, [Vector2(45, 83), Vector2(48, 85), Vector2(47, 89), Vector2(42, 89), Vector2(41, 85)], 18, factor)
    _turned(kit, "enamel", at, [Vector2(41, 85), Vector2(36, 10), Vector2(31, 6), Vector2(0, 6)], 18, factor)
    var points: Array[Vector2] = [
        Vector2(40, 70), Vector2(56, 73), Vector2(68, 68), Vector2(73, 58),
        Vector2(71, 43), Vector2(61, 30), Vector2(49, 22), Vector2(38, 22)]
    var previous: Vector3 = at + (direction * points[0].x + Vector3.UP * points[0].y) * (factor * 0.001)
    for step: int in range(1, points.size()):
        var point: Vector3 = at + (direction * points[step].x + Vector3.UP * points[step].y) * (factor * 0.001)
        var overlap: Vector3 = (point - previous).normalized() * 0.0018
        kit.rod(glaze, previous - overlap, point + overlap, 0.005 * factor, 7)
        previous = point


static func _spoon(kit, at: Vector3, direction: Vector3) -> void:
    var turn: Vector3 = Vector3(0, atan2(-direction.z, direction.x), 0)
    kit.ellipsoid("tin", at + Vector3.UP * 0.005, Vector3(0.027, 0.005, 0.017), turn, 10)
    kit.rod("tin", at + direction * 0.021 + Vector3.UP * 0.006, at + direction * 0.122 + Vector3.UP * 0.003, 0.003, 6)
    kit.ellipsoid("tin", at + direction * 0.125 + Vector3.UP * 0.003, Vector3(0.020, 0.003, 0.007), turn, 8)


static func _milk_can(kit, at: Vector3) -> void:
    # Rolled foot, shoulder, inset lid and a bent wire bail with a timber grip.
    _turned(kit, "iron", at, [Vector2(83, 0), Vector2(87, 3), Vector2(87, 10), Vector2(84, 13)], 20)
    _turned(kit, "tin", at, [
        Vector2(84, 13), Vector2(84, 149), Vector2(86, 152), Vector2(86, 157),
        Vector2(83, 161), Vector2(77, 174), Vector2(55, 191), Vector2(52, 197),
        Vector2(52, 212), Vector2(58, 214), Vector2(58, 218)], 20)
    _turned(kit, "iron", at, [Vector2(58, 218), Vector2(58, 222)], 20)
    _turned(kit, "tin", at, [Vector2(58, 222), Vector2(60, 225), Vector2(58, 229), Vector2(41, 231), Vector2(0, 231)], 20)
    for hand: float in [-1.0, 1.0]:
        var pin: Vector3 = at + Vector3(0, 0.148, hand * 0.090)
        var bend: Vector3 = at + Vector3(-0.021, 0.269, hand * 0.091)
        kit.rod("iron", pin + Vector3(0, 0, -hand * 0.010), pin + Vector3(0, 0, hand * 0.007), 0.012, 10)
        kit.rod("iron", pin, bend, 0.0034, 7)
        kit.rod("iron", bend, at + Vector3(-0.031, 0.309, hand * 0.043), 0.0034, 7)
    kit.rod("walnut", at + Vector3(-0.031, 0.309, -0.050), at + Vector3(-0.031, 0.309, 0.050), 0.012, 10)


static func _folded_towel(kit, at: Vector3) -> void:
    kit.round_box("flax", at + Vector3.UP * 0.006, Vector3(0.315, 0.012, 0.245), 0.005)
    var top: Transform3D = Transform3D(Basis(Vector3.UP, -0.068), at + Vector3(0.007, 0.012, -0.005))
    kit.round_box("cream", top * Vector3(0, 0.006, 0), Vector3(0.307, 0.012, 0.238), 0.005, Vector3(0, -0.068, 0))
    for edge: float in [-1.0, 1.0]:
        for stripe: float in [0.076, 0.096]:
            var z: float = stripe * edge
            kit.box("blue", top * Vector3(0, 0.0126, z), Vector3(0.296, 0.0012, 0.007), Vector3(0, -0.068, 0))


static func _homework(kit) -> void:
    var turn: Vector3 = Vector3(0, -0.096, 0)
    var book: Transform3D = Transform3D(Basis(Vector3.UP, turn.y), Vector3(3.137, DESK_TOP, 7.767))
    kit.box("teal", book * Vector3(0, 0.0015, 0), Vector3(0.338, 0.003, 0.220), turn)
    # The two leaves bulge gently at the sewn fold.
    for side: float in [-1.0, 1.0]:
        kit.box("paper", book * Vector3(0.095 * side, 0.007, 0), Vector3(0.140, 0.008, 0.212), turn)
        var fold: Vector3 = book * Vector3(0, 0.007, 0)
        var crest: Vector3 = book * Vector3(0.011 * side, 0.016, 0)
        var flat: Vector3 = book * Vector3(0.025 * side, 0.011, 0)
        var depth: Vector3 = book.basis.z * 0.106
        kit.quad("paper", fold - depth, crest - depth, crest + depth, fold + depth, Vector3.UP)
        kit.quad("paper", crest - depth, flat - depth, flat + depth, crest + depth, Vector3.UP)
        for edge: float in [-1.0, 1.0]:
            var off: Vector3 = depth * edge
            var normal: Vector3 = book.basis.z * edge
            var base: Vector3 = book * Vector3(0, 0.003, 0)
            kit.quad("cream", base + off, fold + off, crest + off, book * Vector3(0.011 * side, 0.003, 0) + off, normal)
            kit.quad("cream", crest + off, flat + off, book * Vector3(0.025 * side, 0.003, 0) + off, book * Vector3(0.011 * side, 0.003, 0) + off, normal)
    var sheet: Transform3D = book.translated_local(Vector3.UP * 0.012)
    for row: int in range(-7, 8):
        var z: float = float(row) * 0.012
        _stroke(kit, sheet, "sky", Vector2(0.031, z), Vector2(0.141, z), 0.0013)
    _stroke(kit, sheet, "wine", Vector2(0.144, -0.10), Vector2(0.144, 0.10), 0.0015)
    # The child's side-by-side sketches of a roof and a four-pane window.
    var house: Array[Vector2] = [
        Vector2(-0.14, 0.019), Vector2(-0.092, 0.066), Vector2(-0.043, 0.018),
        Vector2(-0.14, 0.019), Vector2(-0.14, -0.052), Vector2(-0.043, -0.052), Vector2(-0.043, 0.018)]
    for step: int in range(1, house.size()):
        _stroke(kit, sheet, "wine", house[step - 1], house[step], 0.003)
    for line: int in range(3):
        var shift: float = float(line) * 0.017
        _stroke(kit, sheet, "blue", Vector2(-0.109 + shift, -0.033), Vector2(-0.109 + shift, 0.001), 0.002)
        _stroke(kit, sheet, "blue", Vector2(-0.109, -0.033 + shift), Vector2(-0.075, -0.033 + shift), 0.002)
    _pencil_case(kit, Vector3(3.507, DESK_TOP, 7.902))
    _breakfast_note(kit)
    var tip: Vector3 = Vector3(2.872, DESK_TOP + 0.004, 7.805)
    var axis: Vector3 = Vector3(-0.31, 0, -0.951)
    kit.rod("black", tip, tip + axis * 0.004, 0.0015, 6)
    kit.rod("pine", tip + axis * 0.004, tip + axis * 0.014, 0.003, 6)
    kit.rod("ochre", tip + axis * 0.014, tip + axis * 0.159, 0.004, 6)


static func _breakfast_note(kit) -> void:
    # Face the school chair. The readable text is supplied by the lore UI.
    var note: Transform3D = Transform3D(Basis(Vector3.UP, 0.12), Vector3(3.477, DESK_TOP + 0.002, 7.674))
    var a: Vector3 = note * Vector3(0.0775, 0, 0.0515)
    var b: Vector3 = note * Vector3(-0.0775, 0, 0.0515)
    var c: Vector3 = note * Vector3(-0.0775, 0, -0.0265)
    var d: Vector3 = note * Vector3(-0.0525, 0, -0.0515)
    var e: Vector3 = note * Vector3(0.0775, 0, -0.0515)
    kit.quad("paper", a, b, c, d, Vector3.UP)
    kit.tri("paper", a, d, e, Vector3.UP)
    var outline: Array[Vector3] = [a, b, c, d, e, a]
    for edge: int in range(5):
        var start: Vector3 = outline[edge]
        var end: Vector3 = outline[edge + 1]
        var normal: Vector3 = (end - start).cross(Vector3.DOWN).normalized()
        kit.quad("cream", start, end, end + Vector3.DOWN * 0.002, start + Vector3.DOWN * 0.002, normal)
    var corner: Vector3 = note * Vector3(-0.0555, 0.011, -0.0295)
    kit.tri("cream", c, d, corner, Vector3.UP)
    kit.tri("paper", c, corner, d, Vector3.DOWN)
    var ink: Transform3D = note.translated_local(Vector3.UP * 0.0009)
    _ink_run(kit, ink, [Vector2(59, 29), Vector2(54, 33), Vector2(52, 26), Vector2(45, 29), Vector2(36, 27), Vector2(23, 29)])
    _ink_run(kit, ink, [Vector2(59, 4), Vector2(47, 2), Vector2(42, 6), Vector2(35, 2), Vector2(24, 3)])
    _ink_run(kit, ink, [Vector2(16, 4), Vector2(7, 2), Vector2(3, 9), Vector2(2, 2), Vector2(-12, 4)])
    _ink_run(kit, ink, [Vector2(-19, 5), Vector2(-26, 3), Vector2(-36, 6), Vector2(-38, 2), Vector2(-55, 4)])
    _ink_run(kit, ink, [Vector2(1, -24), Vector2(-7, -18), Vector2(-8, -26), Vector2(-19, -21), Vector2(-36, -23)])


static func _ink_run(kit, pose: Transform3D, points: Array[Vector2]) -> void:
    for i: int in range(1, points.size()):
        _stroke(kit, pose, "navy", points[i - 1] * 0.001, points[i] * 0.001, 0.0016)


static func _pencil_case(kit, at: Vector3) -> void:
    kit.box("oak", at + Vector3.UP * 0.0025, Vector3(0.211, 0.005, 0.072))
    for edge: float in [-1.0, 1.0]:
        kit.box("oak", at + Vector3(0, 0.012, edge * 0.033), Vector3(0.211, 0.014, 0.006))
        kit.box("oak", at + Vector3(edge * 0.103, 0.012, 0), Vector3(0.005, 0.014, 0.060))
    var colors: Array[String] = ["wine", "blue", "teal", "ochre"]
    for i: int in range(colors.size()):
        var start: Vector3 = at + Vector3(-0.084 + float(i % 2) * 0.018, 0.009, float(i) * 0.013 - 0.0195)
        kit.rod(colors[i], start, start + Vector3.RIGHT * 0.150, 0.004, 6)
    # Partially withdrawn sliding lid, still supported by the grooves.
    kit.box("pine", at + Vector3(0.097, 0.021, 0), Vector3(0.209, 0.004, 0.066))
    kit.box("walnut", at + Vector3(0.180, 0.0238, 0), Vector3(0.008, 0.0016, 0.031))


static func _reader(kit) -> void:
    var turn: Vector3 = Vector3(0, -0.224, 0)
    var pose: Transform3D = Transform3D(Basis(Vector3.UP, turn.y), Vector3(1.798, LOW_TOP, 7.068))
    for y: float in [0.002, 0.026]:
        kit.box("wine", pose * Vector3(0, y, 0), Vector3(0.175, 0.004, 0.228), turn)
    kit.box("paper", pose * Vector3(0, 0.014, 0), Vector3(0.165, 0.020, 0.216), turn)
    kit.round_box("wine", pose * Vector3(-0.083, 0.014, 0), Vector3(0.012, 0.027, 0.228), 0.003, turn)
    kit.box("teal", pose * Vector3(0.027, 0.014, 0.130), Vector3(0.012, 0.001, 0.050), turn)
    var cover: Transform3D = pose.translated_local(Vector3.UP * 0.029)
    for sign_x: float in [-1.0, 1.0]:
        _stroke(kit, cover, "ochre", Vector2(-0.060, sign_x * 0.093), Vector2(0.068, sign_x * 0.093), 0.003)
        _stroke(kit, cover, "ochre", Vector2(0.004, 0.036 * sign_x), Vector2(0.039, 0), 0.005)
        _stroke(kit, cover, "ochre", Vector2(0.004, 0.036 * sign_x), Vector2(-0.031, 0), 0.005)
