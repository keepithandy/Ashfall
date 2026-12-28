@tool
extends RefCounted
## C07, the dairy worker's sitting room. Local metres from the inside rear-left
## corner. The three flat tops meet the breakfast and school articles in still_life.gd.

const SIDES: Array[float] = [-1.0, 1.0]
const CHAMFER: Array[Vector2] = [
    Vector2(-0.76, -1.0), Vector2(0.76, -1.0), Vector2(1.0, -0.76), Vector2(1.0, 0.76),
    Vector2(0.76, 1.0), Vector2(-0.76, 1.0), Vector2(-1.0, 0.76), Vector2(-1.0, -0.76),
]


static func build(kit) -> void:
    kit.tint("c07_welt", "teal", Color(0.66, 0.72, 0.71))
    kit.tint("c07_beech", "pine", Color(0.88, 0.74, 0.56))
    _breakfast_table(kit)
    _meal_chair(kit, 4.16, 1.0)
    _meal_chair(kit, 5.48, -1.0)
    _divan(kit)
    _writing_desk(kit)
    _pupil_chair(kit)
    _magazine_table(kit)


# Raked posts have level cut ends even where the feet spread beyond the frame.
static func _post(kit, wood: String, foot: Vector3, head: Vector3, bottom: float, top: float) -> void:
    var low: PackedVector3Array = PackedVector3Array()
    var high: PackedVector3Array = PackedVector3Array()
    for corner: Vector2 in CHAMFER:
        var direction: Vector3 = Vector3(corner.x, 0.0, corner.y)
        low.append(foot + direction * (bottom * 0.5))
        high.append(head + direction * (top * 0.5))
    for i: int in range(8):
        var j: int = (i + 1) % 8
        var normal: Vector3 = (high[i] - low[i]).cross(low[j] - low[i]).normalized()
        kit.quad(wood, low[i], high[i], high[j], low[j], normal)
        kit.tri(wood, head, high[i], high[j], Vector3.UP)
        kit.tri(wood, foot, low[j], low[i], Vector3.DOWN)


static func _breakfast_table(kit) -> void:
    # 12. A pale scrubbed top, walnut lipping and pegged oak underframe.
    kit.round_box("pine", Vector3(1.30, 0.742, 4.82), Vector3(1.12, 0.036, 0.76), 0.007)
    kit.round_box("walnut", Vector3(1.30, 0.716, 4.82), Vector3(1.104, 0.016, 0.744), 0.004)
    for sx: float in SIDES:
        var x: float = 1.30 + sx * 0.472
        kit.box("oak", Vector3(x, 0.662, 4.82), Vector3(0.034, 0.092, 0.574))
        kit.round_box("oak", Vector3(x, 0.196, 4.82), Vector3(0.035, 0.045, 0.582), 0.004)
        for sz: float in SIDES:
            var z: float = 4.82 + sz * 0.292
            _post(kit, "oak", Vector3(x, 0.0, z), Vector3(x, 0.604, z), 0.041, 0.058)
            kit.round_box("oak", Vector3(x, 0.656, z), Vector3(0.067, 0.104, 0.067), 0.004)
            kit.cylinder("walnut", Vector3(x, 0.591, z), 0.043, 0.024, Vector3.ZERO, 12)
            kit.cylinder("darkwood", Vector3(x, 0.570, z), 0.041, 0.006, Vector3.ZERO, 12)
            kit.rod("pine", Vector3(x, 0.659, z), Vector3(x + sx * 0.035, 0.659, z), 0.007)
    for sz: float in SIDES:
        kit.box("oak", Vector3(1.30, 0.662, 4.82 + sz * 0.292), Vector3(0.936, 0.092, 0.034))
    kit.round_box("oak", Vector3(1.30, 0.196, 4.82), Vector3(0.946, 0.039, 0.032), 0.004)
    # The front corner joint has been strapped once. The screw heads face the passage.
    kit.box("iron", Vector3(1.791, 0.657, 5.010), Vector3(0.006, 0.033, 0.123))
    for z: float in [4.963, 5.055]:
        kit.rod("tin", Vector3(1.793, 0.657, z), Vector3(1.797, 0.657, z), 0.006)


static func _meal_chair(kit, center_z: float, facing: float) -> void:
    # 13–14. The same frame, with one darker replacement seat. The back rails
    # bow away from the sitter and the stile rake continues above the seat.
    var seat: String = "c07_beech" if facing > 0.0 else "oak"
    var rear: float = center_z - facing * 0.157
    var fore: float = center_z + facing * 0.162
    kit.round_box(seat, Vector3(1.30, 0.434, center_z + facing * 0.041), Vector3(0.440, 0.038, 0.358), 0.014)
    for side: float in SIDES:
        var x: float = 1.30 + side * 0.176
        var foot_x: float = 1.30 + side * 0.193
        _post(kit, "oak", Vector3(foot_x, 0.0, center_z + facing * 0.191), Vector3(x, 0.416, fore), 0.025, 0.038)
        _post(kit, "oak", Vector3(foot_x, 0.0, center_z - facing * 0.198), Vector3(x, 0.416, rear), 0.026, 0.039)
        _post(kit, "oak", Vector3(x, 0.416, rear), Vector3(x, 0.856, center_z - facing * 0.196), 0.039, 0.033)
        kit.box("oak", Vector3(x, 0.389, center_z), Vector3(0.023, 0.052, 0.320))
        kit.rod("walnut", Vector3(foot_x - side * 0.006, 0.180, rear - facing * 0.022),
                Vector3(foot_x - side * 0.006, 0.180, fore + facing * 0.016), 0.012)
        kit.box("oak", Vector3(1.30, 0.391, center_z + side * 0.157), Vector3(0.354, 0.048, 0.022))
    kit.rod("oak", Vector3(1.113, 0.180, center_z), Vector3(1.487, 0.180, center_z), 0.013)
    kit.round_box("oak", Vector3(1.30, 0.541, center_z - facing * 0.168), Vector3(0.351, 0.040, 0.023), 0.004)
    for x: float in [1.213, 1.300, 1.387]:
        var back_z: float = center_z - facing * (0.186 if x == 1.300 else 0.183)
        kit.round_box("c07_beech", Vector3(x, 0.668, back_z), Vector3(0.045, 0.228, 0.016), 0.004, Vector3(-facing * 0.125, 0.0, 0.0))
    _back_rail(kit, 1.30, center_z, facing, 0.766, 0.860, "oak")


static func _back_rail(kit, center_x: float, center_z: float, facing: float, bottom: float, top: float, wood: String) -> void:
    # A shallow bow in plan and a slightly raised centre at the top.
    for i: int in range(8):
        var u: float = float(i) * 0.25 - 1.0
        var v: float = u + 0.25
        var a: Vector3 = Vector3(center_x + u * 0.178, bottom, center_z - facing * (0.197 - 0.014 * u * u))
        var b: Vector3 = Vector3(center_x + v * 0.178, bottom, center_z - facing * (0.197 - 0.014 * v * v))
        var c: Vector3 = Vector3(b.x, top - 0.013 * v * v, b.z - facing * 0.004)
        var d: Vector3 = Vector3(a.x, top - 0.013 * u * u, a.z - facing * 0.004)
        var thickness: Vector3 = Vector3(0.0, 0.0, -facing * 0.019)
        var normal: Vector3 = (b-a).cross(d-a).normalized() * facing
        kit.quad(wood, a, b, c, d, normal)
        kit.quad(wood, a + thickness, b + thickness, c + thickness, d + thickness, -normal)
        kit.quad("c07_beech", d, c, c + thickness, d + thickness, Vector3.UP)
        kit.quad(wood, a, b, b + thickness, a + thickness, Vector3.DOWN)
        if i == 0:
            kit.quad(wood, a, d, d + thickness, a + thickness, Vector3.LEFT)
        if i == 7:
            kit.quad(wood, b, c, c + thickness, b + thickness, Vector3.RIGHT)


static func _divan(kit) -> void:
    # 15. Three spring seats on a walnut show frame. The middle seat has
    # settled a little more than the end seats under the window.
    for x: float in [0.154, 0.783]:
        for z: float in [6.176, 7.924]:
            var foot: Vector3 = Vector3(x, 0.0, z)
            _post(kit, "darkwood", foot, Vector3(lerpf(x, 0.47, 0.11), 0.139, lerpf(z, 7.05, 0.055)), 0.039, 0.064)
    kit.round_box("walnut", Vector3(0.466, 0.179, 7.05), Vector3(0.821, 0.103, 2.000), 0.014)
    kit.round_box("c07_welt", Vector3(0.470, 0.266, 7.05), Vector3(0.794, 0.090, 1.873), 0.026)
    kit.box("oak", Vector3(0.878, 0.201, 7.05), Vector3(0.006, 0.010, 1.924))
    kit.round_box("darkwood", Vector3(0.084, 0.496, 7.05), Vector3(0.068, 0.584, 1.877), 0.015)
    for z: float in [6.112, 7.988]:
        kit.round_box("walnut", Vector3(0.435, 0.414, z), Vector3(0.748, 0.413, 0.067), 0.019)
        kit.round_box("oak", Vector3(0.468, 0.631, z), Vector3(0.793, 0.052, 0.115), 0.018)
        kit.round_box("walnut", Vector3(0.480, 0.598, z), Vector3(0.729, 0.025, 0.094), 0.010)
        kit.round_box("walnut", Vector3(0.811, 0.405, z), Vector3(0.052, 0.363, 0.084), 0.014)
        kit.rod("brass", Vector3(0.831, 0.542, z), Vector3(0.840, 0.542, z), 0.009)
    for part: int in range(3):
        var z: float = 6.462 + 0.588 * float(part)
        var height: float = 0.127 if part == 1 else 0.137
        kit.round_box("teal", Vector3(0.566, 0.298 + height * 0.5, z), Vector3(0.642, height, 0.584), 0.038)
        kit.rod("c07_welt", Vector3(0.887, 0.359, z - 0.248), Vector3(0.887, 0.359, z + 0.248), 0.003)
        _button_back(kit, z)
    _arm_cover(kit)


# Project a bowed cloth surface over the backing board, with two button wells.
static func _pad_point(center_z: float, u: float, v: float) -> Vector3:
    var offset: float = absf(u) - 0.5
    var dent: float = exp(-31.0 * offset * offset - 21.0 * v * v)
    var crown: float = (1.0 - u*u*u*u) * (1.0 - v*v*v*v)
    var bulge: float = 0.036 + 0.064 * crown - 0.027 * dent
    return Vector3(0.194 + bulge - v * 0.039, 0.605 + v * 0.226, center_z + u * 0.280)


static func _button_back(kit, center_z: float) -> void:
    kit.round_box("c07_welt", Vector3(0.192, 0.600, center_z), Vector3(0.116, 0.467, 0.584), 0.022, Vector3(0.0, 0.0, 0.17))
    var previous: PackedVector3Array = PackedVector3Array()
    for row: int in range(11):
        var v: float = float(row) * 0.2 - 1.0
        var current: PackedVector3Array = PackedVector3Array()
        for col: int in range(13):
            var u: float = float(col) / 6.0 - 1.0
            current.append(_pad_point(center_z, u, v))
            if row > 0 and col > 0:
                var du: Vector3 = current[col] - previous[col - 1]
                var dv: Vector3 = current[col - 1] - previous[col]
                kit.quad("teal", previous[col-1], previous[col], current[col], current[col-1], dv.cross(du).normalized())
        previous = current
    for button: float in SIDES:
        var point: Vector3 = _pad_point(center_z, button * 0.5, 0.0)
        kit.ellipsoid("c07_welt", point + Vector3(0.004, 0.0, 0.0), Vector3(0.010, 0.016, 0.016), Vector3.ZERO, 8)


static func _arm_cover(kit) -> void:
    # Removable woven cover on the heavily used arm nearest the dining table.
    # The stitched border follows the wood, then folds onto the seat.
    var fold: Array[Vector2] = [
        Vector2(6.058, 0.307), Vector2(6.051, 0.484), Vector2(6.052, 0.632),
        Vector2(6.060, 0.653), Vector2(6.076, 0.662), Vector2(6.152, 0.662),
        Vector2(6.169, 0.654), Vector2(6.177, 0.636), Vector2(6.182, 0.483),
        Vector2(6.194, 0.452), Vector2(6.216, 0.438), Vector2(6.270, 0.438),
    ]
    var stripe: Array[float] = [0.320, 0.339, 0.348, 0.355, 0.373, 0.609, 0.627, 0.634, 0.643, 0.662]
    for i: int in range(fold.size() - 1):
        var a: Vector3 = Vector3(0.0, fold[i].y, fold[i].x)
        var b: Vector3 = Vector3(0.0, fold[i+1].y, fold[i+1].x)
        var normal: Vector3 = (b - a).cross(Vector3.RIGHT).normalized()
        for j: int in range(stripe.size() - 1):
            var start: Vector3 = Vector3.RIGHT * stripe[j]
            var end: Vector3 = Vector3.RIGHT * stripe[j+1]
            var cloth: String = "flax" if j % 2 == 0 else "wine"
            kit.quad(cloth, a + start, b + start, b + end, a + end, normal)
    for stitch: int in range(19):
        var x: float = 0.327 + float(stitch) * 0.018
        kit.rod("flax", Vector3(x, 0.309, 6.058), Vector3(x + 0.002, 0.287 + float(stitch % 3) * 0.003, 6.059), 0.003, 5)


static func _writing_desk(kit) -> void:
    # 16. Veneered desktop, open exercise-book shelves to the right, legroom
    # on the axis of the chair. No closed storage or implied interaction.
    kit.round_box("oak", Vector3(3.22, 0.714, 7.83), Vector3(1.18, 0.032, 0.58), 0.006)
    kit.round_box("walnut", Vector3(3.22, 0.690, 7.83), Vector3(1.162, 0.016, 0.563), 0.004)
    for side: float in SIDES:
        _post(kit, "walnut", Vector3(2.672, 0.0, 7.83 + side * 0.244),
                Vector3(2.700, 0.687, 7.83 + side * 0.211), 0.032, 0.052)
    kit.round_box("oak", Vector3(2.700, 0.635, 7.83), Vector3(0.041, 0.096, 0.450), 0.005)
    kit.box("walnut", Vector3(3.082, 0.563, 8.036), Vector3(0.766, 0.239, 0.025))
    kit.box("oak", Vector3(3.082, 0.659, 7.610), Vector3(0.768, 0.048, 0.024))
    kit.box("darkwood", Vector3(3.615, 0.035, 7.84), Vector3(0.270, 0.070, 0.418))
    kit.box("darkwood", Vector3(3.615, 0.379, 8.078), Vector3(0.302, 0.618, 0.018))
    for x: float in [3.460, 3.770]:
        kit.round_box("walnut", Vector3(x, 0.376, 7.836), Vector3(0.021, 0.612, 0.508), 0.003)
    for y: float in [0.080, 0.342, 0.523]:
        kit.box("oak", Vector3(3.615, y, 7.831), Vector3(0.296, 0.020, 0.490))
        kit.box("c07_beech", Vector3(3.615, y, 7.584), Vector3(0.295, 0.019, 0.005))
    for i: int in range(2):
        var x: float = 3.601 + float(i) * 0.011
        var y: float = 0.352 + float(i) * 0.018
        var z: float = 7.712 + float(i) * 0.009
        var cover: String = "navy" if i == 0 else "sky"
        kit.box(cover, Vector3(x, y + 0.009, z), Vector3(0.200, 0.018, 0.215))
        kit.box("paper", Vector3(x, y + 0.009, z - 0.002), Vector3(0.192, 0.012, 0.214))
    # The veneer has worn through on the near edge beneath the writing hand.
    kit.tri("pine", Vector3(3.037, 0.690, 7.5476), Vector3(3.126, 0.694, 7.5476),
            Vector3(3.069, 0.687, 7.5476), Vector3.FORWARD)


static func _pupil_chair(kit) -> void:
    # 17. Smaller painted tube frame and pressed beech ply, distinct from
    # the high timber dining chairs. Rubber shoes under all four legs.
    kit.round_box("c07_beech", Vector3(3.13, 0.405, 7.294), Vector3(0.440, 0.024, 0.372), 0.011)
    _back_rail(kit, 3.13, 7.26, 1.0, 0.649, 0.780, "c07_beech")
    for side: float in SIDES:
        var x: float = 3.13 + side * 0.166
        var end_x: float = 3.13 + side * 0.188
        kit.rod("blue", Vector3(x, 0.383, 7.118), Vector3(x, 0.383, 7.452), 0.014)
        for hand: float in SIDES:
            var toe_z: float = 7.26 + hand * 0.189
            kit.cylinder("black", Vector3(end_x, 0.012, toe_z), 0.017, 0.024)
            kit.rod("blue", Vector3(end_x, 0.016, toe_z), Vector3(x, 0.383, 7.279 + hand * 0.141), 0.013)
        kit.rod("blue", Vector3(x, 0.382, 7.136), Vector3(x, 0.749, 7.086), 0.013)
        for y: float in [0.674, 0.733]:
            kit.rod("tin", Vector3(x, y, 7.052), Vector3(x, y, 7.112), 0.006)
    kit.rod("blue", Vector3(2.964, 0.383, 7.424), Vector3(3.296, 0.383, 7.424), 0.013)
    kit.rod("blue", Vector3(2.964, 0.377, 7.144), Vector3(3.296, 0.377, 7.144), 0.013)


static func _magazine_table(kit) -> void:
    # 18. A small veneered table with radiused corners and an open slatted
    # shelf. Each leg spreads towards its own corner, below the shelf.
    var ring: PackedVector3Array = PackedVector3Array()
    for quadrant: int in range(4):
        var base_angle: float = float(quadrant) * PI * 0.5
        var cx: float = 1.84 + (0.206 if quadrant == 0 or quadrant == 3 else -0.206)
        var cz: float = 7.095 + (0.331 if quadrant < 2 else -0.331)
        for step: int in range(5):
            var angle: float = base_angle + float(step) * PI * 0.125
            ring.append(Vector3(cx + 0.054 * cos(angle), 0.460, cz + 0.054 * sin(angle)))
    var crown: Vector3 = Vector3(1.84, 0.460, 7.095)
    var band: Vector3 = Vector3.DOWN * 0.024
    var lip: Vector3 = Vector3.DOWN * 0.032
    for i: int in range(ring.size()):
        var a: Vector3 = ring[i]
        var b: Vector3 = ring[(i + 1) % ring.size()]
        var normal: Vector3 = Vector3.UP.cross(b - a).normalized()
        kit.tri("walnut", crown, a, b, Vector3.UP)
        kit.quad("darkwood", a, b, b + band, a + band, normal)
        kit.quad("c07_beech", a + band, b + band, b + lip, a + lip, normal)
        kit.tri("walnut", crown + lip, b + lip, a + lip, Vector3.DOWN)
    for side: float in SIDES:
        var z: float = 7.095 + side * 0.284
        kit.round_box("walnut", Vector3(1.84, 0.150, z), Vector3(0.384, 0.035, 0.032), 0.003)
        for hand: float in SIDES:
            var heel: Vector3 = Vector3(1.84 + hand * 0.212, 0.0, 7.095 + side * 0.303)
            var top: Vector3 = Vector3(1.84 + hand * 0.160, 0.428, 7.095 + side * 0.256)
            var joint: Vector3 = heel.lerp(top, 0.093)
            _post(kit, "brass", heel, joint, 0.022, 0.025)
            _post(kit, "walnut", joint, top, 0.025, 0.042)
    for rib: int in range(5):
        var x: float = 1.710 + float(rib) * 0.065
        kit.round_box("oak", Vector3(x, 0.176, 7.095), Vector3(0.047, 0.017, 0.604), 0.003)
