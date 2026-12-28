@tool
extends RefCounted
## C07 · The dawn kitchen. Local metres, with mattress heads against the west wall.
## The adult sleeps closest to D05. The child's bed is beside W01.
## The house builder owns the three footprint colliders and wardrobe interaction.

# Station spacing is tighter at the folded sheet, blanket borders and bound hems.
const LENGTHS = [
    0.0, 0.010, 0.035, 0.045, 0.083, 0.098, 0.111,
    0.155, 0.202, 0.251, 0.302, 0.353, 0.405, 0.458, 0.511,
    0.562, 0.613, 0.664, 0.714, 0.727, 0.747, 0.806, 0.826,
    0.839, 0.890, 0.937, 0.975, 0.990, 1.0
]
# Across the bed, each pair gives the offset and drop from the centre of the quilt.
const SECTION = [
    Vector2(0.0, 0.0), Vector2(0.062, 0.0), Vector2(0.124, 0.0),
    Vector2(0.186, 0.0), Vector2(0.248, 0.0), Vector2(0.310, 0.0),
    Vector2(0.372, 0.001), Vector2(0.386, 0.002), Vector2(0.411, 0.006),
    Vector2(0.438, 0.017), Vector2(0.455, 0.039), Vector2(0.465, 0.080),
    Vector2(0.468, 0.124), Vector2(0.468, 0.135)
]
const PILLOW_U = [-1.0, -0.92, -0.72, -0.4, 0.0, 0.4, 0.72, 0.92, 1.0]
const PILLOW_V = [-1.0, -0.94, -0.86, -0.82, -0.63, -0.32, 0.0, 0.32, 0.63, 0.82, 0.86, 0.94, 1.0]


static func build(kit) -> void:
    _bed(kit, 2.68, false)
    _bed(kit, 0.52, true)
    _wardrobe(kit)


static func _bed(kit, z: float, child: bool) -> void:
    # Both beds occupy X .03 to 2.03. Leave the clear 1.20 m aisle between them.
    for side: float in [-1.0, 1.0]:
        var rail_z: float = z + 0.423 * side
        if child:
            kit.box("iron", Vector3(1.03, 0.314, rail_z), Vector3(1.924, 0.068, 0.030))
            kit.box("blue", Vector3(1.03, 0.332, rail_z), Vector3(1.924, 0.025, 0.036))
        else:
            kit.box("walnut", Vector3(1.03, 0.278, rail_z), Vector3(1.876, 0.140, 0.045))
            kit.box("oak", Vector3(1.03, 0.229, rail_z + 0.023 * side), Vector3(1.862, 0.010, 0.005))
        kit.rod("flax", Vector3(0.133, 0.386, rail_z + side * 0.006),
                Vector3(1.927, 0.386, rail_z + side * 0.006), 0.004, 6)
    for slat: int in range(9):
        kit.box("pine", Vector3(0.19 + float(slat) * 0.21, 0.333, z), Vector3(0.090, 0.030, 0.822))
    if child:
        _tube_end(kit, 0.065, 0.92, z)
        _tube_end(kit, 1.995, 0.68, z)
    else:
        _timber_end(kit, 0.070, 0.92, z, true)
        _timber_end(kit, 1.990, 0.68, z, false)
    kit.round_box("sand", Vector3(1.03, 0.424, z), Vector3(1.848, 0.152, 0.862), 0.031)
    kit.round_box("flax", Vector3(1.03, 0.492, z), Vector3(1.854, 0.066, 0.866), 0.027)
    _pillow(kit, z, child)
    _cover(kit, z, child)


static func _timber_end(kit, x: float, height: float, z: float, head: bool) -> void:
    var front: float = 1.0 if head else -1.0
    var low: float = 0.405 if head else 0.290
    var field_h: float = height - low - 0.074
    for side: float in [-1.0, 1.0]:
        var post_z: float = z + 0.433 * side
        kit.round_box("walnut", Vector3(x, (height - 0.022) * 0.5, post_z),
                Vector3(0.064, height - 0.022, 0.070), 0.005)
        kit.round_box("oak", Vector3(x, height - 0.011, post_z), Vector3(0.074, 0.022, 0.082), 0.004)
        for peg_y: float in [0.247, 0.314]:
            kit.rod("brass", Vector3(x, peg_y, post_z + side * 0.033),
                    Vector3(x, peg_y, post_z + side * 0.038), 0.007, 6)
    # Planted rails and a central stile stand proud on both faces of the panel.
    kit.box("oak", Vector3(x, low + field_h * 0.5, z), Vector3(0.030, field_h, 0.802))
    kit.box("walnut", Vector3(x, low - 0.036, z), Vector3(0.050, 0.074, 0.798))
    kit.round_box("walnut", Vector3(x, height - 0.054, z), Vector3(0.056, 0.065, 0.808), 0.006)
    kit.box("walnut", Vector3(x, low + field_h * 0.5, z), Vector3(0.046, field_h, 0.045))
    kit.box("pine", Vector3(x + front * 0.017, height - 0.096, z), Vector3(0.006, 0.008, 0.796))


static func _tube_end(kit, x: float, height: float, z: float) -> void:
    # Bent blue enamel tube with a continuous radius around the upper corners.
    var rail_y: float = height - 0.0185
    var spring_y: float = rail_y - 0.081
    for side: float in [-1.0, 1.0]:
        var post_z: float = z + 0.438 * side
        kit.cylinder("iron", Vector3(x, 0.016, post_z), 0.024, 0.032, Vector3.ZERO, 8)
        kit.cylinder("blue", Vector3(x, 0.016 + spring_y * 0.5, post_z), 0.018, spring_y - 0.032, Vector3.ZERO, 8)
        kit.cylinder("brass", Vector3(x, 0.325, post_z), 0.023, 0.034, Vector3.ZERO, 8)
        var last: Vector3 = Vector3(x, spring_y, post_z)
        for j: int in range(1, 5):
            var bend: float = float(j) * PI / 8.0
            var point: Vector3 = Vector3(x, spring_y + sin(bend) * 0.081,
                    z + side * (0.357 + cos(bend) * 0.081))
            var tangent: Vector3 = (point - last).normalized() * 0.0038
            kit.rod("blue", last - tangent, point + tangent, 0.018)
            last = point
    kit.rod("blue", Vector3(x, rail_y, z - 0.358), Vector3(x, rail_y, z + 0.358), 0.018)
    kit.rod("blue", Vector3(x, 0.351, z - 0.438), Vector3(x, 0.351, z + 0.438), 0.015)
    for j: int in range(-2, 3):
        var at_z: float = z + 0.139 * float(j)
        kit.rod("sky", Vector3(x, 0.351, at_z), Vector3(x, rail_y, at_z), 0.008, 6)
        kit.cylinder("blue", Vector3(x, rail_y - 0.040, at_z), 0.012, 0.024, Vector3.ZERO, 6)


static func _cloth(kit, mat: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
    var normal: Vector3 = (c - a).cross(d - b).normalized()
    kit.quad(mat, a, b, c, d, normal)


static func _pillow(kit, z: float, child: bool) -> void:
    # The two faces converge to a knife-edge seam around a slightly skewed case.
    var tilt: float = -0.025 if child else 0.010
    for face: float in [1.0, -1.0]:
        var previous: Array[Vector3] = []
        for u: float in PILLOW_U:
            var row: Array[Vector3] = []
            for v: float in PILLOW_V:
                var loft: float = sqrt(maxf(0.0, (1.0 - u * u) * (1.0 - v * v)))
                var wrinkle: float = 0.004 * sin(14.0 * v + u * 4.5) - 0.007 * loft
                var y: float = 0.590 + loft * (0.080 * face + wrinkle)
                row.append(Vector3(0.352 + u * (0.210 - 0.012 * pow(v, 6.0)) + tilt * v, y,
                        z + v * (0.324 - 0.010 * pow(u, 6.0)) - tilt * u))
            if not previous.is_empty():
                for k: int in range(row.size() - 1):
                    var thread: String = "flax"
                    if k == 2 or k == 9:
                        thread = "teal" if child else "sand"
                    if face > 0.0:
                        _cloth(kit, thread, previous[k], previous[k + 1], row[k + 1], row[k])
                    else:
                        _cloth(kit, thread, row[k], row[k + 1], previous[k + 1], previous[k])
            previous = row


static func _fold(u: float, span: Vector2, z: float, child: bool) -> Vector3:
    var v: float = span.x
    var phase: float = 2.1 if child else 0.2
    var loose: float = 1.0 - smoothstep(0.0, 0.30, u)
    var start_x: float = 0.598 if child else 0.563
    var skew: float = (0.094 if child else -0.028) * v + 0.016 * sin(11.0 * v + phase)
    var x: float = lerpf(start_x, 1.940, u) + loose * skew
    var edge_weight: float = 1.0 - smoothstep(0.36, 0.455, absf(v))
    var loft: float = 0.010 * sin(u * PI * 10.0) * sin(v * 25.0 + phase)
    var turn: float = 0.013 * sin(PI * clampf(u / 0.098, 0.0, 1.0))
    var wave: float = 0.005 * sin(29.0 * u + 9.5 * v + phase)
    var down: float = 0.018 * smoothstep(0.94, 1.0, u) + span.y
    var y: float = 0.554 + edge_weight * loft + turn + wave - down
    var ripple: float = (1.0 - edge_weight) * 0.005 * sin(47.0 * u + phase)
    return Vector3(x, y, z + v + ripple)


static func _motif(kit, mat: String, inset: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
    # Weave the lozenges into the foot border instead of layering a decal.
    var ab: Vector3 = (a + b) * 0.5
    var bc: Vector3 = (b + c) * 0.5
    var cd: Vector3 = (c + d) * 0.5
    var da: Vector3 = (d + a) * 0.5
    var normal: Vector3 = (c - a).cross(d - b).normalized()
    kit.tri(mat, a, ab, da, normal)
    kit.tri(mat, ab, b, bc, normal)
    kit.tri(mat, bc, c, cd, normal)
    kit.tri(mat, cd, d, da, normal)
    kit.quad(inset, ab, bc, cd, da, normal)


static func _cover(kit, z: float, child: bool) -> void:
    var main: String = "teal" if child else "wine"
    var stripe: String = "navy" if child else "sand"
    var previous: Array[Vector3] = []
    var half: int = SECTION.size() - 1
    for index: int in range(LENGTHS.size()):
        var u: float = LENGTHS[index]
        var row: Array[Vector3] = []
        for k: int in range(-half, half + 1):
            var span: Vector2 = SECTION[absi(k)]
            row.append(_fold(u, Vector2(-span.x if k < 0 else span.x, span.y), z, child))
        if not previous.is_empty():
            for col: int in range(row.size() - 1):
                var lane: int = mini(absi(col - half), absi(col + 1 - half))
                var cloth: String = main
                if index <= 5:
                    cloth = stripe if index == 3 else "flax"
                elif index == 6 or index == 19 or index == 23 or index == 28 or lane == 12:
                    cloth = stripe
                elif index == 20 or index == 22 or lane == 6:
                    cloth = "sand"
                elif child and (index == 10 or index == 15 or index == 25):
                    cloth = "navy"
                if index == 21 and lane < 6:
                    _motif(kit, main, "flax" if child else "sand", previous[col],
                            previous[col + 1], row[col + 1], row[col])
                else:
                    _cloth(kit, cloth, previous[col], previous[col + 1], row[col + 1], row[col])
            for edge: int in [0, half * 2]:
                var drop: Vector3 = Vector3(0.0, 0.006, 0.044 if edge == 0 else -0.044)
                kit.quad(stripe, previous[edge], row[edge], row[edge] + drop, previous[edge] + drop, Vector3.DOWN)
        if index == 0 or index == LENGTHS.size() - 1:
            var inward: float = 0.009 if index == 0 else -0.009
            var facing: Vector3 = Vector3.LEFT if index == 0 else Vector3.RIGHT
            for col: int in range(row.size() - 1):
                var a: Vector3 = row[col]
                var b: Vector3 = row[col + 1]
                var c: Vector3 = Vector3(b.x + inward, minf(0.514, b.y - 0.005), z + (b.z - z) * 0.904)
                var d: Vector3 = Vector3(a.x + inward, minf(0.514, a.y - 0.005), z + (a.z - z) * 0.904)
                kit.quad("flax" if index == 0 else main, a, b, c, d, facing)
        previous = row


static func _wardrobe(kit) -> void:
    # X 3.37–3.99, Z 0.07–1.47. Sliding leaves keep the space in front
    # available from the open bedroom door to the window.
    for side: float in [-1.0, 1.0]:
        var cheek: float = 0.77 + 0.676 * side
        for x: float in [3.482, 3.921]:
            kit.box("darkwood", Vector3(x, 0.046, 0.77 + 0.617 * side), Vector3(0.080, 0.092, 0.081))
        kit.box("walnut", Vector3(3.700, 1.025, cheek), Vector3(0.566, 1.79, 0.026))
        kit.box("oak", Vector3(3.421, 1.027, cheek), Vector3(0.024, 1.786, 0.030))
    kit.box("darkwood", Vector3(3.709, 0.113, 0.77), Vector3(0.550, 0.046, 1.363))
    kit.box("oak", Vector3(3.978, 1.023, 0.77), Vector3(0.018, 1.792, 1.320))
    kit.box("darkwood", Vector3(3.691, 1.903, 0.77), Vector3(0.575, 0.034, 1.346))
    kit.round_box("walnut", Vector3(3.689, 1.950, 0.77), Vector3(0.596, 0.060, 1.392), 0.007)
    kit.box("pine", Vector3(3.389, 1.943, 0.77), Vector3(0.005, 0.007, 1.369))
    kit.box("oak", Vector3(3.687, 0.349, 0.77), Vector3(0.580, 0.030, 1.325))
    kit.box("walnut", Vector3(3.731, 1.124, 0.77), Vector3(0.479, 1.520, 0.026))
    for x: float in [3.425, 3.467]:
        kit.box("iron", Vector3(x, 0.366, 0.77), Vector3(0.019, 0.005, 1.321))
    for drawer_z: float in [0.442, 1.098]:
        kit.box("walnut", Vector3(3.442, 0.235, drawer_z), Vector3(0.035, 0.189, 0.646))
        kit.box("darkwood", Vector3(3.421, 0.235, drawer_z), Vector3(0.008, 0.051, 0.174))
        kit.box("brass", Vector3(3.402, 0.242, drawer_z), Vector3(0.036, 0.013, 0.132))
    # The far leaf is recessed so the moving leaf can pass cleanly across it.
    kit.box("walnut", Vector3(3.467, 1.128, 1.090), Vector3(0.028, 1.512, 0.676))
    kit.box("oak", Vector3(3.451, 1.128, 1.090), Vector3(0.005, 1.397, 0.573))
    kit.box("darkwood", Vector3(3.446, 1.078, 0.848), Vector3(0.006, 0.17, 0.044))
    kit.box("brass", Vector3(3.442, 1.078, 0.848), Vector3(0.003, 0.145, 0.017))
    _linen(kit)
    var front := Node3D.new()
    front.name = "WardrobeFront"
    front.position = Vector3(3.425, 1.128, 0.450)
    front.set_meta("slide", Vector3(0.0, 0.0, 0.640))
    kit.root.add_child(front)
    var leaf: Variant = kit.moving(front)
    leaf.box("walnut", Vector3.ZERO, Vector3(0.026, 1.512, 0.676))
    leaf.box("oak", Vector3(-0.015, 0.0, 0.0), Vector3(0.005, 1.397, 0.573))
    leaf.box("darkwood", Vector3(-0.021, -0.050, 0.240), Vector3(0.008, 0.196, 0.042))
    for y: float in [-0.123, 0.023]:
        leaf.box("brass", Vector3(-0.032, y, 0.240), Vector3(0.018, 0.012, 0.014))
    leaf.rod("brass", Vector3(-0.042, -0.128, 0.240), Vector3(-0.042, 0.028, 0.240), 0.008, 8)
    leaf.finish()


static func _linen(kit) -> void:
    # Folded household linen and the two sizes of hanging clothes are visible
    # through the open left bay. They have no independent gameplay targets.
    for y: float in [0.659, 1.618]:
        kit.box("oak", Vector3(3.731, y, 0.432), Vector3(0.475, 0.024, 0.65))
    for level: int in range(3):
        var y: float = 0.395 + 0.062 * float(level)
        var fabric: String = "teal" if level == 1 else "flax"
        var x: float = 3.717 - float(level % 2) * 0.018
        kit.box(fabric, Vector3(x, y, 0.37), Vector3(0.318, 0.062, 0.416))
        kit.box("sand", Vector3(x - 0.159, y + 0.011, 0.37), Vector3(0.005, 0.006, 0.390))
    kit.round_box("sand", Vector3(3.733, 1.681, 0.433), Vector3(0.379, 0.102, 0.477), 0.018)
    kit.round_box("flax", Vector3(3.739, 1.774, 0.454), Vector3(0.365, 0.084, 0.48), 0.016)
    kit.rod("tin", Vector3(3.725, 1.548, 0.106), Vector3(3.725, 1.548, 0.758), 0.013)
    for child: bool in [false, true]:
        var z: float = 0.554 if child else 0.263
        var fabric: String = "navy" if child else "teal"
        var shoulder: float = 0.136 if child else 0.17
        var hem: float = 0.922 if child else 0.746
        var sleeve: float = 0.374 if child else 0.464
        var neck := Vector3(3.725, 1.464, z)
        kit.rod("tin", Vector3(3.725, 1.547, z), neck, 0.006, 6)
        for side: float in [-1.0, 1.0]:
            kit.rod("pine", neck, Vector3(3.725 + side * shoulder, 1.374, z), 0.013, 6)
            var tilt := Vector3(0.0, 0.0, 0.065 * side)
            var arm := Vector3(3.725 + side * shoulder, 1.386 - sleeve * 0.5, z)
            var cuff := arm + Vector3(sin(tilt.z), -cos(tilt.z), 0.0) * (sleeve * 0.5 - 0.012)
            kit.box(fabric, arm, Vector3(0.057, sleeve, 0.135), tilt)
            kit.box("teal" if child else "navy", cuff, Vector3(0.061, 0.026, 0.139), tilt)
        kit.box(fabric, Vector3(3.725, 0.5 * (1.399 + hem), z),
                Vector3(shoulder * 1.88, 1.399 - hem, 0.126))
        kit.box("flax", Vector3(3.725, 1.407, z), Vector3(0.130, 0.031, 0.112))
