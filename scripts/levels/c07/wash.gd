@tool
extends RefCounted
## C07, The dawn kitchen. All dimensions relative to the finished floor.
## The parent owns the four full-footprint colliders and their metadata.


static func build(kit) -> void:
    kit.tint("c07_wash_glaze", "tile", Color("82a6a1"))
    _shower(kit)       # 03, 800 x 800
    _basin(kit)        # 04, 430 x 550
    _closet(kit)       # 05, 670 x 400
    _boot_bench(kit)   # 11, 800 x 340


# Each row is height, X and Z radii, then an X offset for the neck or lip.
# Returning down the inside of a rim makes a genuinely hollow section.
static func _skin(kit, finish: String, x: float, z: float, rows: Array[Vector4], count: int = 16, power: float = 1.0) -> void:
    var outline: PackedVector2Array = PackedVector2Array()
    for i in range(count):
        var angle: float = TAU * float(i) / float(count)
        var u: float = cos(angle)
        var v: float = sin(angle)
        outline.append(Vector2(signf(u) * pow(absf(u), power), signf(v) * pow(absf(v), power)))
    var prior: PackedVector3Array = PackedVector3Array()
    for row: Vector4 in rows:
        var ring: PackedVector3Array = PackedVector3Array()
        for point: Vector2 in outline:
            ring.append(Vector3(x + row.w + point.x * row.y, row.x, z + point.y * row.z))
        if not prior.is_empty():
            for i in range(count):
                var j: int = (i + 1) % count
                var normal: Vector3 = (ring[i] - prior[i]).cross(prior[j] - prior[i]).normalized()
                kit.quad(finish, prior[i], prior[j], ring[j], ring[i], normal)
        prior = ring


static func _pipe(kit, finish: String, points: PackedVector3Array, radius: float) -> void:
    for i in range(1, points.size()):
        kit.rod(finish, points[i - 1], points[i], radius)


# Side-lit folds on both faces. Each course describes height, width,
# pleat depth and lateral drift. A narrow coloured course is a woven stripe.
static func _linen(kit, origin: Vector3, along: Vector3, rows: Array[Vector4], dyes: Array[String], pleats: int) -> void:
    var fold_axis: Vector3 = along.cross(Vector3.UP)
    var previous: PackedVector3Array = PackedVector3Array()
    for j in range(rows.size()):
        var row: Vector4 = rows[j]
        var edge: PackedVector3Array = PackedVector3Array()
        for i in range(pleats * 2 + 1):
            var u: float = float(i) / float(pleats * 2)
            var fold: float = row.z * (1.0 if i % 2 == 0 else -1.0)
            var hem: float = 0.004 * sin(9.0 * u) if j > 0 else 0.0
            edge.append(origin + along * (row.w + (u - 0.5) * row.y) + fold_axis * fold + Vector3.UP * (row.x + hem))
            if i > 0 and j > 0:
                var a: Vector3 = previous[i - 1]
                var b: Vector3 = previous[i]
                var c: Vector3 = edge[i]
                var d: Vector3 = edge[i - 1]
                var n: Vector3 = (b - a).cross(d - a).normalized()
                kit.quad(dyes[j - 1], a, b, c, d, n)
                kit.quad(dyes[j - 1], a, b, c, d, -n)
        previous = edge


# Glazed courses run only behind plumbing. The thin backing closes the
# perimeter and the exposed cement between adjacent faces is the joint.
static func _splash(kit, corner: Vector3, along: Vector3, width: float, columns: int, rows: int) -> void:
    var normal: Vector3 = along.cross(Vector3.UP)
    var height: float = 0.149 * rows
    var span: float = width / columns
    var middle: Vector3 = corner + along * (width * 0.5) + Vector3.UP * (height * 0.5)
    var size: Vector3 = along * width + Vector3.UP * height + normal.abs() * 0.010
    kit.box("concrete", middle - normal * 0.006, size)
    for tier in range(rows):
        var glaze: String = "c07_wash_glaze" if tier == rows - 2 else "tile"
        for i in range(columns):
            var a: Vector3 = corner + along * (i * span + 0.0015) + Vector3.UP * (tier * 0.149 + 0.0015)
            var b: Vector3 = a + along * (span - 0.003)
            kit.quad(glaze, a, b, b + Vector3.UP * 0.146, a + Vector3.UP * 0.146, normal)


static func _shower(kit) -> void:
    _splash(kit, Vector3(6.218, 0.131, 3.142), Vector3.RIGHT, 0.769, 5, 13)
    _splash(kit, Vector3(6.988, 0.131, 3.144), Vector3.BACK, 0.769, 5, 13)
    # Cast tray on a tiled plinth. Raised nonslip ribs stop short of the waste.
    kit.round_box("concrete", Vector3(6.60, 0.047, 3.53), Vector3(0.758, 0.094, 0.754), 0.016)
    kit.round_box("enamel", Vector3(6.60, 0.100, 3.53), Vector3(0.784, 0.060, 0.782), 0.018)
    for sign_side: float in [-1.0, 1.0]:
        var side: float = float(sign_side)
        kit.round_box("porcelain", Vector3(6.60 + side * 0.365, 0.149, 3.53), Vector3(0.050, 0.068, 0.774), 0.012)
        kit.round_box("porcelain", Vector3(6.60, 0.149, 3.53 + side * 0.361), Vector3(0.681, 0.068, 0.052), 0.012)
    for i in range(7):
        kit.round_box("porcelain", Vector3(6.55, 0.132, 3.298 + i * 0.078), Vector3(0.446, 0.009, 0.022), 0.004)
    kit.cylinder("tin", Vector3(6.85, 0.132, 3.270), 0.052, 0.006)
    for i in range(5):
        kit.box("shadow", Vector3(6.850, 0.1355, 3.242 + 0.014 * i), Vector3(0.061 - 0.008 * absi(i - 2), 0.002, 0.006))

    # Exposed twin feed and two cross taps below the bent riser.
    for side: int in [-1, 1]:
        var x: float = 6.555 + side * 0.085
        kit.rod("tin", Vector3(x, 1.100, 3.134), Vector3(x, 1.100, 3.215), 0.020)
        kit.rod("iron", Vector3(x, 1.100, 3.140), Vector3(x, 1.100, 3.161), 0.038)
        kit.rod("brass", Vector3(x, 1.100, 3.216), Vector3(x, 1.100, 3.258), 0.015)
        kit.rod("tin", Vector3(x - 0.030, 1.085, 3.255), Vector3(x + 0.030, 1.115, 3.255), 0.008)
        kit.rod("tin", Vector3(x - 0.015, 1.130, 3.255), Vector3(x + 0.015, 1.070, 3.255), 0.008)
        kit.rod("wine" if side < 0 else "blue", Vector3(x, 1.100, 3.258), Vector3(x, 1.100, 3.268), 0.011)
    kit.rod("tin", Vector3(6.452, 1.100, 3.215), Vector3(6.658, 1.100, 3.215), 0.026)
    _pipe(kit, "tin", PackedVector3Array([
        Vector3(6.555, 1.117, 3.215), Vector3(6.555, 2.031, 3.215),
        Vector3(6.555, 2.068, 3.239), Vector3(6.555, 2.084, 3.283),
        Vector3(6.555, 2.084, 3.424), Vector3(6.555, 2.048, 3.464)
    ]), 0.013)
    kit.rod("iron", Vector3(6.555, 1.911, 3.133), Vector3(6.555, 1.911, 3.215), 0.012)
    kit.cylinder("brass", Vector3(6.555, 1.911, 3.215), 0.018, 0.028)
    kit.rod("tin", Vector3(6.555, 2.058, 3.454), Vector3(6.555, 2.022, 3.479), 0.032)
    kit.rod("tin", Vector3(6.555, 2.032, 3.472), Vector3(6.555, 2.013, 3.486), 0.061)
    kit.rod("iron", Vector3(6.555, 2.014, 3.486), Vector3(6.555, 2.009, 3.490), 0.053)

    # A bent rail runs along the open edges. The curtain is tied to one side
    # so both the tray lip and the taps can be read from the doorway.
    _pipe(kit, "tin", PackedVector3Array([
        Vector3(6.240, 2.141, 3.132), Vector3(6.240, 2.141, 3.812),
        Vector3(6.258, 2.141, 3.856), Vector3(6.302, 2.141, 3.874),
        Vector3(6.990, 2.141, 3.874)
    ]), 0.011)
    kit.rod("iron", Vector3(6.240, 2.141, 3.132), Vector3(6.240, 2.141, 3.161), 0.030)
    kit.rod("iron", Vector3(6.956, 2.141, 3.874), Vector3(6.995, 2.141, 3.874), 0.030)
    for i in range(6):
        var x: float = 6.695 + i * 0.049
        var loop: PackedVector3Array = PackedVector3Array()
        for j in range(9):
            var angle: float = float(j) * PI * 0.25
            loop.append(Vector3(x, 2.129 + 0.031 * cos(angle), 3.874 + 0.022 * sin(angle)))
        _pipe(kit, "brass", loop, 0.0035)
    _linen(kit, Vector3(6.815, 0, 3.872), Vector3.RIGHT, [
        Vector4(2.115, 0.283, 0.015, 0.000), Vector4(2.061, 0.292, 0.023, -0.004),
        Vector4(1.747, 0.279, 0.028, 0.012), Vector4(1.224, 0.124, 0.016, 0.077),
        Vector4(1.173, 0.116, 0.012, 0.082), Vector4(0.386, 0.328, 0.032, -0.010),
        Vector4(0.350, 0.337, 0.032, -0.014), Vector4(0.331, 0.341, 0.031, -0.016),
        Vector4(0.318, 0.343, 0.031, -0.016), Vector4(0.212, 0.350, 0.033, -0.017)
    ], ["cream", "teal", "teal", "flax", "teal", "cream", "teal", "cream", "teal"], 5)
    kit.rod("flax", Vector3(6.944, 1.199, 3.873), Vector3(6.991, 1.210, 3.839), 0.010)


static func _basin(kit) -> void:
    _splash(kit, Vector3(6.978, 0.445, 4.829), Vector3.BACK, 0.532, 4, 5)
    # Wall-hung bowl on two folded brackets. The round return is the trap,
    # separate from the thin supply pipes rising to the tap body.
    for side: int in [-1, 1]:
        var z: float = 5.095 + side * 0.156
        kit.box("iron", Vector3(6.964, 0.652, z), Vector3(0.026, 0.239, 0.026))
        kit.rod("iron", Vector3(6.963, 0.544, z), Vector3(6.727, 0.773, z), 0.013)
        kit.rod("tin", Vector3(6.928, 0.526, 5.095 + side * 0.076), Vector3(6.928, 0.804, 5.095 + side * 0.076), 0.010)
        kit.rod("tin", Vector3(6.928, 0.526, 5.095 + side * 0.076), Vector3(6.986, 0.526, 5.095 + side * 0.076), 0.011)
    _pipe(kit, "tin", PackedVector3Array([
        Vector3(6.772, 0.674, 5.095), Vector3(6.772, 0.429, 5.095),
        Vector3(6.793, 0.398, 5.095), Vector3(6.834, 0.398, 5.095),
        Vector3(6.854, 0.428, 5.095), Vector3(6.854, 0.477, 5.095),
        Vector3(6.874, 0.490, 5.095), Vector3(6.986, 0.490, 5.095)
    ]), 0.022)
    kit.cylinder("iron", Vector3(6.772, 0.555, 5.095), 0.029, 0.033)
    kit.rod("iron", Vector3(6.963, 0.490, 5.095), Vector3(6.989, 0.490, 5.095), 0.045)
    kit.round_box("porcelain", Vector3(6.931, 0.806, 5.095), Vector3(0.112, 0.060, 0.524), 0.015)
    _skin(kit, "porcelain", 6.752, 5.095, [
        Vector4(0.643, 0.022, 0.022, 0.020), Vector4(0.660, 0.104, 0.143, 0.015),
        Vector4(0.721, 0.164, 0.222, 0.008), Vector4(0.768, 0.181, 0.253, 0.000),
        Vector4(0.826, 0.185, 0.260, 0.000), Vector4(0.840, 0.175, 0.250, 0.000),
        Vector4(0.840, 0.150, 0.216, -0.009), Vector4(0.827, 0.144, 0.210, -0.009),
        Vector4(0.754, 0.126, 0.183, -0.004), Vector4(0.698, 0.073, 0.107, 0.014),
        Vector4(0.685, 0.023, 0.023, 0.020)
    ], 20, 0.73)
    kit.cylinder("tin", Vector3(6.772, 0.684, 5.095), 0.031, 0.009)
    kit.cylinder("shadow", Vector3(6.772, 0.689, 5.095), 0.016, 0.003)
    kit.rod("tin", Vector3(6.927, 0.867, 4.999), Vector3(6.927, 0.867, 5.191), 0.020)
    for side: int in [-1, 1]:
        var z: float = 5.095 + side * 0.077
        kit.cylinder("tin", Vector3(6.927, 0.875, z), 0.019, 0.082)
        kit.cylinder("porcelain", Vector3(6.927, 0.918, z), 0.029, 0.029, Vector3.ZERO, 8)
        kit.cylinder("wine" if side < 0 else "blue", Vector3(6.927, 0.935, z), 0.009, 0.005)
    _pipe(kit, "tin", PackedVector3Array([
        Vector3(6.927, 0.865, 5.095), Vector3(6.927, 0.937, 5.095),
        Vector3(6.904, 0.960, 5.095), Vector3(6.811, 0.960, 5.095),
        Vector3(6.793, 0.941, 5.095), Vector3(6.793, 0.919, 5.095)
    ]), 0.014)
    kit.cylinder("brass", Vector3(6.793, 0.918, 5.095), 0.017, 0.019)
    _mirror_and_towel(kit)


static func _mirror_and_towel(kit) -> void:
    # The darkened silver edge and stand-off clips sit beyond the high window.
    kit.round_box("darkwood", Vector3(6.967, 1.578, 5.044), Vector3(0.042, 0.719, 0.319), 0.013)
    kit.round_box("tin", Vector3(6.944, 1.578, 5.044), Vector3(0.011, 0.691, 0.294), 0.005)
    for side: int in [-1, 1]:
        var y: float = 1.578 + side * 0.342
        kit.box("brass", Vector3(6.936, y, 5.044), Vector3(0.013, 0.032, 0.048))
    kit.round_box("sky", Vector3(6.901, 1.186, 5.041), Vector3(0.171, 0.024, 0.335), 0.005)
    kit.round_box("enamel", Vector3(6.898, 1.207, 5.102), Vector3(0.090, 0.020, 0.126), 0.009)
    kit.round_box("ochre", Vector3(6.897, 1.228, 5.099), Vector3(0.066, 0.032, 0.094), 0.014, Vector3(0, 0.09, 0))
    kit.cylinder("cream", Vector3(6.888, 1.243, 4.946), 0.037, 0.090)
    kit.cylinder("blue", Vector3(6.888, 1.285, 4.946), 0.039, 0.008)
    kit.cylinder("shadow", Vector3(6.888, 1.289, 4.946), 0.032, 0.002)
    for side: int in [-1, 1]:
        var tip: Vector3 = Vector3(6.888, 1.380 + 0.018 * side, 4.946 + 0.032 * side)
        kit.rod("wine" if side > 0 else "teal", Vector3(6.888, 1.279, 4.946 + 0.009 * side), tip, 0.006)
        kit.box("flax", tip + Vector3(-0.004, -0.009, 0), Vector3(0.014, 0.023, 0.011), Vector3(0.19 * side, 0, 0))

    # Narrow hand towel with a double woven red border.
    _pipe(kit, "tin", PackedVector3Array([
        Vector3(6.985, 1.562, 5.221), Vector3(6.880, 1.562, 5.221),
        Vector3(6.880, 1.562, 5.354), Vector3(6.985, 1.562, 5.354)
    ]), 0.008)
    _linen(kit, Vector3(6.875, 0, 5.286), Vector3.BACK, [
        Vector4(1.567, 0.112, 0.006, 0), Vector4(1.408, 0.132, 0.012, 0.002),
        Vector4(1.095, 0.149, 0.013, 0), Vector4(1.075, 0.149, 0.013, 0),
        Vector4(1.057, 0.149, 0.013, 0), Vector4(1.048, 0.149, 0.013, 0),
        Vector4(1.012, 0.149, 0.013, 0)
    ], ["flax", "flax", "wine", "flax", "wine", "flax"], 3)


static func _closet(kit) -> void:
    # Low cistern beneath the narrow washroom window. Leave the sill clear.
    kit.rod("enamel", Vector3(6.712, 0.156, 4.370), Vector3(6.989, 0.156, 4.370), 0.057)
    kit.rod("iron", Vector3(6.939, 0.156, 4.370), Vector3(6.970, 0.156, 4.370), 0.068)
    kit.round_box("porcelain", Vector3(6.897, 0.405, 4.370), Vector3(0.161, 0.078, 0.264), 0.019)
    kit.round_box("porcelain", Vector3(6.899, 0.595, 4.370), Vector3(0.165, 0.322, 0.328), 0.026)
    kit.round_box("enamel", Vector3(6.895, 0.763, 4.370), Vector3(0.178, 0.038, 0.351), 0.015)
    kit.cylinder("brass", Vector3(6.890, 0.796, 4.370), 0.008, 0.035)
    kit.ellipsoid("black", Vector3(6.890, 0.808, 4.370), Vector3(0.021, 0.011, 0.021))
    _pipe(kit, "iron", PackedVector3Array([
        Vector3(6.984, 0.308, 4.544), Vector3(6.905, 0.308, 4.544),
        Vector3(6.905, 0.519, 4.544), Vector3(6.905, 0.519, 4.514)
    ]), 0.010)
    kit.cylinder("brass", Vector3(6.905, 0.350, 4.544), 0.017, 0.037)

    _skin(kit, "porcelain", 6.576, 4.370, [
        Vector4(0.002, 0.182, 0.113, 0.053), Vector4(0.035, 0.179, 0.111, 0.054),
        Vector4(0.062, 0.147, 0.094, 0.056), Vector4(0.170, 0.143, 0.092, 0.055),
        Vector4(0.216, 0.185, 0.124, 0.031), Vector4(0.288, 0.219, 0.157, 0.009),
        Vector4(0.373, 0.242, 0.178, 0), Vector4(0.404, 0.244, 0.177, 0),
        Vector4(0.413, 0.236, 0.168, 0), Vector4(0.413, 0.179, 0.114, 0),
        Vector4(0.393, 0.174, 0.109, 0), Vector4(0.336, 0.158, 0.098, 0.002),
        Vector4(0.247, 0.095, 0.068, 0.044), Vector4(0.217, 0.072, 0.051, 0.060)
    ], 20)
    kit.ellipsoid("tin", Vector3(6.630, 0.219, 4.370), Vector3(0.082, 0.008, 0.058))
    _skin(kit, "walnut", 6.573, 4.370, [
        Vector4(0.421, 0.221, 0.161, 0), Vector4(0.425, 0.232, 0.171, 0),
        Vector4(0.442, 0.233, 0.170, 0), Vector4(0.449, 0.223, 0.162, 0),
        Vector4(0.449, 0.165, 0.107, 0), Vector4(0.443, 0.157, 0.099, 0),
        Vector4(0.425, 0.157, 0.099, 0), Vector4(0.421, 0.221, 0.161, 0)
    ], 20)
    for side: int in [-1, 1]:
        var z: float = 4.370 + side * 0.070
        kit.round_box("tin", Vector3(6.796, 0.439, z), Vector3(0.063, 0.023, 0.030), 0.006)
        kit.box("black", Vector3(6.411, 0.417, z), Vector3(0.021, 0.009, 0.016))


static func _boot_bench(kit) -> void:
    # Two plank seat, fixed to the wall with a pegged rail above it.
    for x: float in [4.165, 4.895]:
        var post: float = float(x)
        kit.box("oak", Vector3(post, 0.195, 7.968), Vector3(0.039, 0.390, 0.291))
        kit.box("blue", Vector3(post, 1.124, 8.118), Vector3(0.042, 1.466, 0.024))
        kit.rod("darkwood", Vector3(post, 1.694, 8.096), Vector3(post, 1.852, 7.971), 0.013)
    kit.box("walnut", Vector3(4.530, 0.100, 8.107), Vector3(0.696, 0.064, 0.035))
    for z: float in [7.888, 8.050]:
        kit.round_box("oak", Vector3(4.530, 0.404, float(z)), Vector3(0.791, 0.036, 0.158), 0.005)
        for x: float in [4.165, 4.895]:
            kit.cylinder("darkwood", Vector3(float(x), 0.422, float(z)), 0.006, 0.002, Vector3.ZERO, 6)
    kit.round_box("blue", Vector3(4.530, 1.684, 8.083), Vector3(0.780, 0.113, 0.049), 0.005)
    kit.round_box("walnut", Vector3(4.530, 1.879, 8.032), Vector3(0.787, 0.034, 0.208), 0.005)
    for x: float in [4.373, 4.593, 4.756]:
        var peg: float = float(x)
        kit.rod("oak", Vector3(peg, 1.669, 8.071), Vector3(peg, 1.712, 7.973), 0.011)
        kit.ellipsoid("walnut", Vector3(peg, 1.711, 7.972), Vector3(0.019, 0.018, 0.015), Vector3.ZERO, 8)
    _wellies(kit, 4.262)
    _wellies(kit, 4.416)
    _school_shoe(kit, 4.640, 0.000)
    _school_shoe(kit, 4.775, 0.026)
    _chore_coat(kit)
    _school_bag(kit)


static func _wellies(kit, x: float) -> void:
    kit.round_box("darkwood", Vector3(x, 0.017, 7.951), Vector3(0.128, 0.029, 0.277), 0.012)
    kit.ellipsoid("black", Vector3(x, 0.063, 7.955), Vector3(0.065, 0.058, 0.146))
    _skin(kit, "black", x, 8.023, [
        Vector4(0.057, 0.061, 0.074, 0), Vector4(0.114, 0.057, 0.066, 0),
        Vector4(0.157, 0.053, 0.062, 0), Vector4(0.259, 0.062, 0.071, 0),
        Vector4(0.330, 0.067, 0.072, 0), Vector4(0.342, 0.064, 0.070, 0),
        Vector4(0.342, 0.056, 0.061, 0), Vector4(0.272, 0.053, 0.060, 0)
    ], 10)
    kit.ellipsoid("shadow", Vector3(x, 0.273, 8.023), Vector3(0.056, 0.006, 0.061), Vector3.ZERO, 10)
    _skin(kit, "iron", x, 8.023, [
        Vector4(0.306, 0.068, 0.073, 0), Vector4(0.317, 0.068, 0.074, 0)
    ], 10)
    kit.ellipsoid("leather", Vector3(x, 0.049, 7.823), Vector3(0.042, 0.015, 0.012), Vector3.ZERO, 8)


static func _school_shoe(kit, x: float, shift: float) -> void:
    var z: float = 7.936 + shift
    kit.round_box("black", Vector3(x, 0.012, z), Vector3(0.101, 0.022, 0.222), 0.010)
    kit.ellipsoid("leather", Vector3(x, 0.052, z), Vector3(0.053, 0.047, 0.115), Vector3.ZERO, 10)
    kit.ellipsoid("leather", Vector3(x, 0.082, z + 0.042), Vector3(0.051, 0.046, 0.069), Vector3.ZERO, 10)
    kit.ellipsoid("shadow", Vector3(x, 0.119, z + 0.057), Vector3(0.035, 0.011, 0.039), Vector3.ZERO, 8)
    for i in range(3):
        var at: Vector3 = Vector3(x, 0.099 + 0.006 * i, z - 0.042 + 0.015 * i)
        kit.rod("sand", at - Vector3(0.022, 0, 0.004), at + Vector3(0.022, 0, 0.004), 0.003, 5)


static func _chore_coat(kit) -> void:
    # A soft shoulder under a turned collar. The hem hangs free above the seat.
    var x: float = 4.373
    _skin(kit, "navy", x, 8.004, [
        Vector4(0.762, 0.138, 0.064, 0.003), Vector4(0.786, 0.144, 0.066, 0.002),
        Vector4(1.070, 0.140, 0.062, 0.011), Vector4(1.253, 0.121, 0.057, 0.012),
        Vector4(1.482, 0.150, 0.068, 0.000), Vector4(1.566, 0.164, 0.059, 0.000),
        Vector4(1.612, 0.134, 0.057, 0.000), Vector4(1.668, 0.060, 0.039, 0.000),
        Vector4(1.669, 0.010, 0.010, 0.000)
    ], 12, 0.75)
    kit.rod("navy", Vector3(x, 1.637, 8.004), Vector3(x, 1.700, 8.004), 0.021)
    for s: int in [-1, 1]:
        var side: float = float(s)
        _skin(kit, "navy", x, 7.988, [
            Vector4(0.985, 0.042, 0.046, side * 0.123),
            Vector4(1.225, 0.053, 0.060, side * 0.158),
            Vector4(1.268, 0.051, 0.063, side * 0.160),
            Vector4(1.501, 0.057, 0.066, side * 0.145),
            Vector4(1.559, 0.044, 0.053, side * 0.145),
            Vector4(1.599, 0.014, 0.022, side * 0.128)
        ], 9)
        kit.round_box("teal", Vector3(x + side * 0.123, 0.987, 7.967), Vector3(0.087, 0.065, 0.092), 0.022, Vector3(0, 0, -0.13 * side))
        kit.tri("teal", Vector3(x + side * 0.052, 1.667, 7.959), Vector3(x + side * 0.094, 1.559, 7.939), Vector3(x, 1.506, 7.927), Vector3.FORWARD)
    _pipe(kit, "navy", PackedVector3Array([
        Vector3(x, 1.508, 7.937), Vector3(x + 0.011, 1.247, 7.947),
        Vector3(x + 0.009, 1.060, 7.941), Vector3(x, 0.782, 7.937)
    ]), 0.008)
    for i in range(6):
        var t: float = float(i) * 0.2
        var y: float = 1.461 - t * 0.608
        var z: float = 7.934 + 0.010 * sin(t * PI)
        kit.rod("darkwood", Vector3(x + 0.008, y, z + 0.011), Vector3(x + 0.008, y, z - 0.009), 0.010)
    kit.round_box("navy", Vector3(4.455, 1.401, 7.953), Vector3(0.088, 0.084, 0.017), 0.006, Vector3(0, -0.21, 0))
    kit.box("teal", Vector3(4.455, 1.437, 7.941), Vector3(0.087, 0.015, 0.008), Vector3(0, -0.21, 0))


static func _school_bag(kit) -> void:
    # Worn leather flap, twin buckles and a small pupil's scarf on the spare peg.
    _pipe(kit, "leather", PackedVector3Array([
        Vector3(4.622, 1.225, 8.033), Vector3(4.745, 1.701, 8.006),
        Vector3(4.767, 1.701, 8.006), Vector3(4.884, 1.225, 8.033)
    ]), 0.009)
    kit.round_box("darkwood", Vector3(4.750, 1.102, 8.020), Vector3(0.288, 0.244, 0.116), 0.017)
    kit.round_box("leather", Vector3(4.750, 1.185, 7.990), Vector3(0.298, 0.130, 0.122), 0.016)
    for side: int in [-1, 1]:
        var x: float = 4.750 + 0.079 * side
        kit.round_box("darkwood", Vector3(x, 1.116, 7.926), Vector3(0.028, 0.123, 0.014), 0.005)
        kit.box("brass", Vector3(x, 1.104, 7.919), Vector3(0.034, 0.032, 0.009))
        kit.box("leather", Vector3(x, 1.104, 7.912), Vector3(0.020, 0.018, 0.006))
    _linen(kit, Vector3(4.594, 0, 7.895), Vector3.RIGHT, [
        Vector4(1.695, 0.045, 0.008, 0), Vector4(1.506, 0.072, 0.013, 0.009),
        Vector4(1.062, 0.085, 0.016, 0.024), Vector4(1.040, 0.085, 0.016, 0.024),
        Vector4(1.020, 0.085, 0.016, 0.024), Vector4(1.010, 0.085, 0.016, 0.024),
        Vector4(0.971, 0.085, 0.016, 0.024)
    ], ["wine", "wine", "sand", "wine", "sand", "wine"], 3)
    kit.ellipsoid("wine", Vector3(4.593, 1.680, 7.937), Vector3(0.038, 0.036, 0.054), Vector3.ZERO, 9)
