@tool
extends RefCounted
## C07. The sink faces the kitchen window. All dimensions are local metres.
## The work surface at 0.860 is reserved for the early shift's milk can and towel.

const AXIS_X := Vector3(0, 0, PI * 0.5)


static func build(kit) -> void:
    _fridge(kit)
    _sink(kit)
    _worktop(kit)
    _range(kit)
    _pantry(kit)


static func _fridge(kit) -> void:
    # One magnetic door, standing clear of the floor on four levelling feet.
    for x: float in [6.512, 6.902]:
        for z: float in [0.210, 0.650]:
            kit.cylinder("iron", Vector3(x, 0.032, z), 0.029, 0.064)
    kit.box("iron", Vector3(6.706, 0.108, 0.43), Vector3(0.463, 0.09, 0.530))
    kit.round_box("enamel", Vector3(6.719, 0.805, 0.43), Vector3(0.508, 1.31, 0.586), 0.031)
    kit.round_box("shadow", Vector3(6.460, 0.805, 0.43), Vector3(0.016, 1.25, 0.549), 0.006)
    kit.round_box("porcelain", Vector3(6.435, 0.805, 0.43), Vector3(0.042, 1.284, 0.577), 0.019)
    kit.round_box("tin", Vector3(6.461, 0.117, 0.43), Vector3(0.032, 0.087, 0.551), 0.006)
    for vent in range(11):
        var z: float = 0.213 + float(vent) * 0.0434
        kit.box("shadow", Vector3(6.444, 0.117, z), Vector3(0.004, 0.047, 0.012))
    for y: float in [0.216, 1.390]:
        kit.cylinder("tin", Vector3(6.46, y, 0.152), 0.010, 0.064)
    for y: float in [0.852, 1.087]:
        kit.round_box("tin", Vector3(6.403, y, 0.637), Vector3(0.044, 0.030, 0.042), 0.008)
    kit.cylinder("iron", Vector3(6.386, 0.9695, 0.637), 0.012, 0.230)
    kit.cylinder("tin", Vector3(6.382, 0.9695, 0.637), 0.010, 0.211)
    # Small enamel badge with swept chrome wings above the handle.
    kit.round_box("tin", Vector3(6.412, 1.268, 0.430), Vector3(0.007, 0.032, 0.046), 0.003)
    kit.box("blue", Vector3(6.408, 1.268, 0.430), Vector3(0.004, 0.022, 0.034))
    for side: float in [-1.0, 1.0]:
        kit.rod("tin", Vector3(6.413, 1.268, 0.430 + side * 0.022),
                Vector3(6.413, 1.281, 0.430 + side * 0.092), 0.004)


static func _base(kit, z: float, width: float) -> void:
    # Shallow toe recess and independent end boards leave room for the sink.
    kit.box("darkwood", Vector3(6.727, 0.05, z), Vector3(0.437, 0.10, width - 0.04))
    kit.box("walnut", Vector3(6.696, 0.385, z), Vector3(0.514, 0.570, width - 0.037))
    kit.box("darkwood", Vector3(6.438, 0.459, z), Vector3(0.009, 0.714, width - 0.035))
    for side: float in [-1.0, 1.0]:
        kit.box("sky", Vector3(6.687, 0.461, z + side * (width * 0.5 - 0.011)),
                Vector3(0.545, 0.723, 0.016))
    kit.round_box("tin", Vector3(6.975, 0.878, z), Vector3(0.028, 0.038, width - 0.003), 0.005)


static func _front(kit, z: float, y: float, width: float, height: float, pull_z: float) -> void:
    kit.round_box("sky", Vector3(6.424, y, z), Vector3(0.025, height, width), 0.004)
    var pull_y: float = y + maxf(0.0, height * 0.5 - 0.083)
    for side: float in [-1.0, 1.0]:
        kit.box("tin", Vector3(6.399, pull_y, pull_z + side * 0.054), Vector3(0.031, 0.021, 0.013))
    kit.round_box("porcelain", Vector3(6.385, pull_y, pull_z), Vector3(0.016, 0.019, 0.122), 0.006)


static func _worktop(kit) -> void:
    _base(kit, 1.805, 0.950)
    _front(kit, 1.491, 0.380, 0.275, 0.524, 1.538)
    _front(kit, 1.772, 0.380, 0.275, 0.524, 1.725)
    _front(kit, 1.6315, 0.727, 0.556, 0.157, 1.6315)
    for drawer in range(4):
        _front(kit, 2.091, 0.202 + float(drawer) * 0.173, 0.331, 0.167, 2.091)
    # A pale laminate slab edged in timber and a thin aluminium binding.
    kit.round_box("oak", Vector3(6.680, 0.834, 1.805), Vector3(0.615, 0.036, 0.946), 0.005)
    kit.round_box("tile", Vector3(6.68, 0.854, 1.805), Vector3(0.620, 0.012, 0.948), 0.004)
    kit.box("tin", Vector3(6.373, 0.838, 1.805), Vector3(0.006, 0.005, 0.932))


static func _sink(kit) -> void:
    _base(kit, 1.030, 0.600)
    _front(kit, 0.890, 0.460, 0.274, 0.687, 0.938)
    _front(kit, 1.170, 0.460, 0.274, 0.687, 1.122)
    # Pressed sink and deck form a single open well. The timber carcase
    # stops below its underside, so even a low angle sees the drain.
    var outer: Array[Vector3] = _rim(6.680, 0.860, 0.310, 0.299, 0.005)
    var ledge: Array[Vector3] = _rim(6.680, 0.816, 0.243, 0.263, 0.006)
    for i in range(outer.size()):
        var next: int = (i + 1) % outer.size()
        var edge: Vector3 = outer[next]
        var skirt: Vector3 = Vector3.DOWN * 0.044
        var normal: Vector3 = Vector3.UP.cross(edge - outer[i]).normalized()
        kit.quad("tin", outer[i], edge, edge + skirt, outer[i] + skirt, normal)
        kit.quad("tin", outer[i] + skirt, edge + skirt, ledge[next], ledge[i], Vector3.DOWN)
    var folds: Array[Vector4] = [
        Vector4(0.198, 0.238, 0.860, 0.048),
        Vector4(0.184, 0.224, 0.854, 0.045),
        Vector4(0.174, 0.214, 0.841, 0.044),
        Vector4(0.154, 0.194, 0.717, 0.051),
        Vector4(0.133, 0.173, 0.696, 0.047),
    ]
    for fold: Vector4 in folds:
        var inner: Array[Vector3] = _rim(6.625, fold.z, fold.x, fold.y, fold.w)
        for i in range(outer.size()):
            var j: int = (i + 1) % outer.size()
            var normal: Vector3 = (inner[i] - outer[i]).cross(outer[j] - outer[i]).normalized()
            kit.quad("tin", outer[i], outer[j], inner[j], inner[i], normal)
        outer = inner
    var drain := Vector3(6.694, 0.692, 1.030)
    for i in range(outer.size()):
        kit.tri("tin", outer[i], outer[(i + 1) % outer.size()], drain, Vector3.UP)
    kit.cylinder("iron", drain + Vector3.UP * 0.002, 0.034, 0.005, Vector3.ZERO, 16)
    kit.cylinder("tin", drain + Vector3.UP * 0.005, 0.027, 0.003, Vector3.ZERO, 16)
    for hole in range(6):
        var theta: float = TAU * float(hole) / 6.0
        kit.cylinder("shadow", drain + Vector3(cos(theta) * 0.016, 0.007, sin(theta) * 0.016),
                0.004, 0.002, Vector3.ZERO, 6)
    _tap(kit)


static func _rim(x: float, y: float, half_x: float, half_z: float, radius: float) -> Array[Vector3]:
    var ring: Array[Vector3] = []
    for corner in range(4):
        var sx: float = 1.0 if corner == 0 or corner == 3 else -1.0
        var sz: float = 1.0 if corner < 2 else -1.0
        var origin := Vector3(x + sx * (half_x - radius), y, 1.030 + sz * (half_z - radius))
        for step in range(5):
            var theta: float = (float(corner) + float(step) * 0.25) * PI * 0.5
            ring.append(origin + Vector3(cos(theta), 0, sin(theta)) * radius)
    return ring


static func _tap(kit) -> void:
    # The central swivel bridges a pair of cross-head valves.
    for side: float in [-1.0, 1.0]:
        var z: float = 1.030 + side * 0.085
        kit.cylinder("tin", Vector3(6.861, 0.867, z), 0.031, 0.014)
        kit.cylinder("tin", Vector3(6.861, 0.900, z), 0.017, 0.056)
        kit.cylinder("iron", Vector3(6.861, 0.941, z), 0.010, 0.032)
        kit.rod("tin", Vector3(6.861, 0.957, z - 0.036), Vector3(6.861, 0.957, z + 0.036), 0.007)
        kit.rod("tin", Vector3(6.825, 0.957, z), Vector3(6.897, 0.957, z), 0.007)
        kit.cylinder("porcelain", Vector3(6.861, 0.964, z), 0.014, 0.014)
        kit.cylinder("wine" if side < 0 else "blue", Vector3(6.861, 0.972, z), 0.009, 0.004)
    kit.rod("tin", Vector3(6.861, 0.911, 0.945), Vector3(6.861, 0.911, 1.115), 0.017)
    kit.cylinder("tin", Vector3(6.861, 0.934, 1.030), 0.021, 0.048)
    var last := Vector3(6.861, 1.096, 1.030)
    kit.rod("tin", Vector3(6.861, 0.950, 1.030), last + Vector3.UP * 0.002, 0.012)
    for step in range(1, 11):
        var angle: float = PI * float(step) / 10.0
        var point := Vector3(6.749 + cos(angle) * 0.112, 1.096 + sin(angle) * 0.112, 1.030)
        var extension: Vector3 = (point - last).normalized() * 0.002
        kit.rod("tin", last - extension, point + extension, 0.012)
        last = point
    kit.cylinder("tin", Vector3(6.637, 1.078, 1.030), 0.012, 0.040)
    kit.cylinder("iron", Vector3(6.637, 1.054, 1.030), 0.016, 0.020)


static func _range(kit) -> void:
    # A freestanding gas range with a hinged, upright enamel splash guard.
    for x: float in [6.475, 6.899]:
        for z: float in [2.353, 2.807]:
            kit.cylinder("iron", Vector3(x, 0.034, z), 0.032, 0.068)
    kit.round_box("enamel", Vector3(6.687, 0.1465, 2.580), Vector3(0.540, 0.159, 0.572), 0.008)
    kit.round_box("porcelain", Vector3(6.408, 0.145, 2.580), Vector3(0.026, 0.139, 0.556), 0.007)
    kit.round_box("iron", Vector3(6.395, 0.184, 2.580), Vector3(0.008, 0.018, 0.178), 0.004)
    kit.box("shadow", Vector3(6.935, 0.445, 2.580), Vector3(0.042, 0.440, 0.541))
    for side: float in [-1.0, 1.0]:
        kit.box("enamel", Vector3(6.688, 0.445, 2.580 + side * 0.269),
                Vector3(0.538, 0.438, 0.034))
        kit.box("black", Vector3(6.671, 0.445 + side * 0.215, 2.580), Vector3(0.494, 0.009, 0.496))
        kit.box("iron", Vector3(6.672, 0.445, 2.580 + side * 0.249),
                Vector3(0.494, 0.435, 0.013))
        kit.round_box("porcelain", Vector3(6.407, 0.445, 2.580 + side * 0.249),
                Vector3(0.030, 0.429, 0.069), 0.008)
        kit.round_box("porcelain", Vector3(6.407, 0.445 + side * 0.174, 2.580),
                Vector3(0.031, 0.079, 0.432), 0.007)
        kit.box("iron", Vector3(6.421, 0.445, 2.580 + side * 0.214), Vector3(0.012, 0.274, 0.018))
        kit.box("iron", Vector3(6.421, 0.445 + side * 0.129, 2.580), Vector3(0.013, 0.019, 0.413))
        kit.box("tin", Vector3(6.391, 0.610, 2.580 + side * 0.189), Vector3(0.031, 0.036, 0.026))
    kit.rod("black", Vector3(6.383, 0.610, 2.388), Vector3(6.383, 0.610, 2.772), 0.012)
    for y: float in [0.344, 0.488]:
        kit.box("iron", Vector3(6.675, y, 2.580), Vector3(0.470, 0.013, 0.490))
        kit.rod("tin", Vector3(6.441, y, 2.338), Vector3(6.441, y, 2.822), 0.006)
    kit.quad("glass", Vector3(6.418, 0.312, 2.372), Vector3(6.418, 0.312, 2.788),
            Vector3(6.418, 0.578, 2.788), Vector3(6.418, 0.578, 2.372), Vector3.LEFT)
    kit.round_box("enamel", Vector3(6.685, 0.739, 2.580), Vector3(0.546, 0.151, 0.573), 0.008)
    kit.round_box("tin", Vector3(6.410, 0.741, 2.580), Vector3(0.014, 0.126, 0.540), 0.006)
    # Four gas controls and a separate oven dial, all indexed to off.
    for i in range(5):
        var z: float = 2.375 + 0.098 * float(i) + (0.018 if i > 0 else 0.0)
        var radius: float = 0.032 if i == 0 else 0.026
        kit.cylinder("iron", Vector3(6.402, 0.734, z), radius + 0.006, 0.009, AXIS_X, 16)
        kit.cylinder("black", Vector3(6.388, 0.734, z), radius, 0.023, AXIS_X, 16)
        kit.box("porcelain", Vector3(6.376, 0.748, z), Vector3(0.004, 0.019, 0.005))
        kit.box("shadow", Vector3(6.402, 0.782, z), Vector3(0.004, 0.009, 0.005))
    kit.round_box("porcelain", Vector3(6.691, 0.832, 2.580), Vector3(0.589, 0.042, 0.586), 0.012)
    kit.round_box("enamel", Vector3(6.970, 1.039, 2.580), Vector3(0.020, 0.382, 0.578), 0.008)
    kit.round_box("porcelain", Vector3(6.960, 1.044, 2.580), Vector3(0.010, 0.302, 0.509), 0.005)
    for z: float in [2.354, 2.806]:
        kit.rod("iron", Vector3(6.954, 0.862, z - 0.034), Vector3(6.954, 0.862, z + 0.034), 0.012)
    _burner(kit, 6.537, 2.444, 0.037)
    _burner(kit, 6.537, 2.716, 0.047)
    _burner(kit, 6.810, 2.444, 0.047)
    _burner(kit, 6.810, 2.716, 0.032)


static func _burner(kit, x: float, z: float, radius: float) -> void:
    kit.cylinder("iron", Vector3(x, 0.855, z), 0.086, 0.005, Vector3.ZERO, 20)
    kit.cylinder("tin", Vector3(x, 0.865, z), radius - 0.004, 0.017, Vector3.ZERO, 16)
    kit.cylinder("black", Vector3(x, 0.878, z), radius, 0.010, Vector3.ZERO, 16)
    for i in range(4):
        var angle: float = (float(i) + 0.5) * PI * 0.5
        var axis := Vector3(cos(angle), 0, sin(angle))
        var turn := Vector3(0, -angle, 0)
        kit.box("black", Vector3(x, 0.869, z) + axis * 0.111, Vector3(0.019, 0.033, 0.015), turn)
        kit.box("black", Vector3(x, 0.891, z) + axis * 0.083, Vector3(0.076, 0.018, 0.016), turn)


static func _pantry(kit) -> void:
    # A shallow buffet with two sliding panes above an open serving ledge.
    for z: float in [1.056, 1.704]:
        for x: float in [4.189, 4.419]:
            kit.box("darkwood", Vector3(x, 0.049, z), Vector3(0.049, 0.098, 0.051))
    kit.box("walnut", Vector3(4.303, 0.464, 1.380), Vector3(0.316, 0.740, 0.754))
    kit.box("darkwood", Vector3(4.308, 0.120, 1.380), Vector3(0.332, 0.050, 0.762))
    for side: float in [-1.0, 1.0]:
        var z: float = 1.38 + side * 0.181
        kit.round_box("oak", Vector3(4.468, 0.487, z), Vector3(0.021, 0.664, 0.354), 0.004)
        kit.box("walnut", Vector3(4.480, 0.484, z), Vector3(0.007, 0.571, 0.276))
        kit.box("oak", Vector3(4.483, 0.484, z), Vector3(0.004, 0.553, 0.258))
        var pull_z: float = 1.380 + side * 0.052
        kit.cylinder("darkwood", Vector3(4.488, 0.690, pull_z), 0.010, 0.022, AXIS_X)
        kit.ellipsoid("brass", Vector3(4.502, 0.690, pull_z), Vector3(0.012, 0.018, 0.018))
        kit.box("walnut", Vector3(4.318, 1.333, 1.380 + side * 0.368), Vector3(0.342, 0.946, 0.024))
    kit.round_box("oak", Vector3(4.326, 0.848, 1.380), Vector3(0.384, 0.036, 0.778), 0.006)
    kit.box("pine", Vector3(4.151, 1.334, 1.380), Vector3(0.020, 0.938, 0.713))
    kit.box("oak", Vector3(4.323, 1.043, 1.380), Vector3(0.333, 0.030, 0.712))
    kit.box("oak", Vector3(4.295, 1.411, 1.380), Vector3(0.269, 0.022, 0.712))
    kit.box("walnut", Vector3(4.315, 1.818, 1.380), Vector3(0.355, 0.036, 0.762))
    kit.round_box("oak", Vector3(4.321, 1.846, 1.380), Vector3(0.371, 0.028, 0.778), 0.005)
    for y: float in [1.061, 1.797]:
        kit.box("darkwood", Vector3(4.460, y, 1.380), Vector3(0.057, 0.006, 0.711))
    _pantry_shelves(kit)
    _pane(kit, Vector3(4.442, 1.429, 1.556), "glass")
    # Bypass tracks keep the entire search motion inside the 390 mm carcase.
    var front := Node3D.new()
    front.name = "PantryFront"
    front.position = Vector3(4.470, 1.429, 1.201)
    front.set_meta("slide", Vector3(0, 0, 0.350))
    kit.root.add_child(front)
    var moving: Variant = kit.moving(front)
    _pane(moving, Vector3.ZERO, "frost")
    moving.box("brass", Vector3(0.013, -0.115, -0.157), Vector3(0.010, 0.142, 0.018))
    moving.box("darkwood", Vector3(0.018, -0.115, -0.157), Vector3(0.004, 0.108, 0.009))
    moving.finish()


static func _pane(kit, at: Vector3, glazing: String) -> void:
    for side: float in [-1.0, 1.0]:
        kit.box("oak", at + Vector3(0, 0, side * 0.157), Vector3(0.022, 0.730, 0.036))
        kit.box("oak", at + Vector3(0, side * 0.345, 0), Vector3(0.021, 0.040, 0.278))
    kit.quad(glazing, at + Vector3(0, -0.326, -0.140), at + Vector3(0, -0.326, 0.140),
            at + Vector3(0, 0.326, 0.140), at + Vector3(0, 0.326, -0.140), Vector3.RIGHT)


static func _pantry_shelves(kit) -> void:
    # Nesting soup plates, a two-tone flour tin and a pair of smaller canisters.
    _plates(kit, Vector3(4.291, 1.058, 1.204))
    _canister(kit, 1.188, 1.422, 0.084, 0.226, "wine")
    _canister(kit, 1.483, 1.058, 0.063, 0.165, "blue")
    _canister(kit, 1.633, 1.058, 0.063, 0.145, "blue")
    for z: float in [1.477, 1.598]:
        kit.cylinder("enamel", Vector3(4.282, 1.500, z), 0.046, 0.156)
        kit.cylinder("tin", Vector3(4.282, 1.582, z), 0.048, 0.009)


static func _plates(kit, foot: Vector3) -> void:
    # Only the top plate exposes its glazed well. Give each nested rim a
    # narrow blue stripe and a sloping underside visible from the doorway.
    kit.cylinder("porcelain", foot + Vector3.UP * 0.004, 0.071, 0.008, Vector3.ZERO, 16)
    var a: Vector3 = Vector3.RIGHT
    for step in range(1, 17):
        var angle: float = TAU * float(step) / 16.0
        var b := Vector3(cos(angle), 0, sin(angle))
        var radial: Vector3 = (a + b).normalized()
        for plate in range(5):
            var base: Vector3 = foot + Vector3.UP * (0.008 + float(plate) * 0.019)
            var rim: Vector3 = base + Vector3.UP * 0.016
            var top: Vector3 = base + Vector3.UP * 0.019
            kit.quad("porcelain", base + a * 0.071, base + b * 0.071, rim + b * 0.107,
                    rim + a * 0.107, radial * 0.016 - Vector3.UP * 0.036)
            kit.quad("blue", rim + a * 0.107, rim + b * 0.107, top + b * 0.107, top + a * 0.107, radial)
            if plate < 4:
                kit.quad("enamel", top + a * 0.107, top + b * 0.107, top + b * 0.071,
                        top + a * 0.071, Vector3.UP)
            else:
                var well: Vector3 = base + Vector3.UP * 0.006
                kit.quad("porcelain", top + a * 0.107, top + b * 0.107, well + b * 0.071,
                        well + a * 0.071, Vector3.UP * 0.036 - radial * 0.013)
                kit.tri("porcelain", well, well + a * 0.071, well + b * 0.071, Vector3.UP)
        a = b


static func _canister(kit, z: float, foot: float, radius: float, height: float, stripe: String) -> void:
    var base := Vector3(4.296, foot, z)
    kit.cylinder("tile", base + Vector3.UP * (height * 0.5), radius, height, Vector3.ZERO, 16)
    kit.cylinder(stripe, base + Vector3.UP * 0.024, radius + 0.001, 0.010, Vector3.ZERO, 16)
    kit.cylinder(stripe, base + Vector3.UP * height, radius + 0.003, 0.022, Vector3.ZERO, 16)
    kit.cylinder("darkwood", base + Vector3.UP * (height + 0.019), 0.016, 0.022)
