@tool
extends RefCounted
## The dawn kitchen. Freestanding washstand facing the rear gate.
## The Rev 05 reservation is U -2.65, V -5.40, 1.12 by 0.52 m.

const BOWL := Vector3(0.85, 0.0, -0.93)
const TANK := Vector3(0.85, 0.0, -0.90)
const SECTORS: int = 24


static func build(kit) -> void:
    _stand(kit)
    _sink(kit)
    _dispenser(kit)
    _pail(kit)
    _washcloth(kit)
    # Keep the unused space above the draining boards open to sightlines.
    kit.solid("YardWashstand", Vector3(0.85, 0.03, -0.90), Vector3(1.12, 0.84, 0.52))
    kit.solid("WashstandCistern", Vector3(0.85, 0.815, -0.848), Vector3(0.56, 0.73, 0.386))


static func _stand(kit) -> void:
    # The four stone feet bed into the surveyed soil at local Y -0.37.
    for x: float in [0.365, 1.335]:
        for z: float in [-1.085, -0.71]:
            kit.round_box("stone", Vector3(x, -0.358, z), Vector3(0.124, 0.068, 0.11), 0.008)
            kit.box("plank", Vector3(x, 0.031, z), Vector3(0.064, 0.71, 0.064))
        kit.box("oak", Vector3(x, -0.211, -0.898), Vector3(0.058, 0.06, 0.42))
        kit.box("walnut", Vector3(x, 0.338, -0.898), Vector3(0.057, 0.096, 0.32))
        kit.rod("iron", Vector3(x, 0.34, -1.134), Vector3(x, 0.34, -1.144), 0.009)
    for z: float in [-1.126, -0.677]:
        kit.box("blue", Vector3(0.85, 0.339, z), Vector3(1.054, 0.094, 0.026))
    for i in range(4):
        var z_mid: float = -1.051 + 0.103 * i
        kit.box("plank", Vector3(0.85, -0.173, z_mid), Vector3(0.90, 0.022, 0.091))
    # Cleats under the open slats, with a diagonal brace across the back.
    for x: float in [0.419, 1.281]:
        kit.box("oak", Vector3(x, -0.205, -0.898), Vector3(0.05, 0.042, 0.396))
    kit.box("plank", Vector3(0.85, 0.052, -0.673), Vector3(1.054, 0.054, 0.027), Vector3(0, 0, 0.46))
    for x: float in [0.464, 1.236]:
        for i in range(4):
            var z_top: float = -1.0875 + 0.105 * i
            kit.round_box("oak" if i != 1 else "plank", Vector3(x, 0.403, z_top), Vector3(0.347, 0.034, 0.102), 0.003)
            var nail_x: float = x + signf(x - BOWL.x) * 0.10
            kit.cylinder("iron", Vector3(nail_x, 0.42, z_top), 0.0045, 0.002, Vector3.ZERO, 6)
    # Thin patches of exposed timber where wet hands catch the apron edge.
    for scar: Vector3 in [Vector3(0.673, 0.065, 0.004), Vector3(0.748, 0.029, 0.007),
            Vector3(1.049, 0.071, 0.008), Vector3(1.176, 0.034, 0.003)]:
        var lip := Vector3(scar.x, 0.385, -1.1405)
        kit.quad("plank", lip, lip + Vector3(scar.y, 0, 0),
                lip + Vector3(scar.y * 0.76, -scar.z * 0.58, 0),
                lip + Vector3(scar.y * 0.27, -scar.z, 0), Vector3.FORWARD)
    kit.round_box("plank", Vector3(0.85, 0.403, -0.682), Vector3(1.12, 0.034, 0.073), 0.003)
    for x: float in [0.625, 1.075]:
        kit.box("oak", Vector3(x, 0.363, -0.93), Vector3(0.045, 0.046, 0.372))
        kit.box("blue", Vector3(x, 0.789, -0.682), Vector3(0.053, 0.738, 0.052))
    for i in range(5):
        var x_board: float = 0.63 + 0.11 * i
        var height: float = 0.691 + 0.014 * sin(1.37 * i)
        kit.round_box("sky", Vector3(x_board, 0.45 + height * 0.5, -0.72), Vector3(0.107, height, 0.024), 0.003)
    for x: float in [0.625, 1.075]:
        for y: float in [0.496, 1.105]:
            kit.rod("iron", Vector3(x, y, -0.73), Vector3(x, y, -0.736), 0.006)


# Rotate a radius/height profile around Y. From the drain outwards, the
# inner face points up and in. Returning under the rolled edge closes the skin.
static func _turn(kit, finish: String, axis: Vector3, profile: Array[Vector2]) -> void:
    for i in range(SECTORS):
        var a: float = TAU * i / SECTORS
        var b: float = TAU * (i + 1) / SECTORS
        var u := Vector3(cos(a), 0, sin(a))
        var v := Vector3(cos(b), 0, sin(b))
        var mid: Vector3 = (u + v).normalized()
        for j in range(profile.size() - 1):
            var p: Vector2 = profile[j]
            var q: Vector2 = profile[j + 1]
            var normal: Vector3 = (mid * (p.y - q.y) + Vector3.UP * (q.x - p.x)).normalized()
            var low: Vector3 = axis + Vector3.UP * p.y
            var high: Vector3 = axis + Vector3.UP * q.y
            kit.quad(finish, low + u * p.x, low + v * p.x, high + v * q.x, high + u * q.x, normal)


static func _sink(kit) -> void:
    # A cut tin sheet carries the enamel bowl. Leave an actual hole below it.
    for i in range(SECTORS):
        var a: float = TAU * i / SECTORS
        var b: float = TAU * (i + 1) / SECTORS
        var u := Vector3(cos(a), 0, sin(a))
        var v := Vector3(cos(b), 0, sin(b))
        var edge_u: Vector3 = u * (0.21 / maxf(absf(u.x), absf(u.z)))
        var edge_v: Vector3 = v * (0.21 / maxf(absf(v.x), absf(v.z)))
        var top := BOWL + Vector3.UP * 0.42
        var bottom := BOWL + Vector3.UP * 0.386
        kit.quad("tin", top + u * 0.186, top + edge_u, top + edge_v, top + v * 0.186, Vector3.UP)
        kit.quad("iron", bottom + u * 0.177, bottom + edge_u, bottom + edge_v, bottom + v * 0.177, Vector3.DOWN)
        kit.quad("tin", top + edge_u, top + edge_v, bottom + edge_v, bottom + edge_u, Vector3.UP.cross(edge_v - edge_u).normalized())
    _turn(kit, "enamel", BOWL, [
        Vector2(0.018, 0.279), Vector2(0.094, 0.282), Vector2(0.132, 0.298),
        Vector2(0.154, 0.318), Vector2(0.181, 0.401), Vector2(0.186, 0.427), Vector2(0.19, 0.432)])
    _turn(kit, "blue", BOWL, [
        Vector2(0.19, 0.432), Vector2(0.198, 0.438), Vector2(0.204, 0.434),
        Vector2(0.204, 0.427), Vector2(0.198, 0.424)])
    _turn(kit, "enamel", BOWL, [
        Vector2(0.198, 0.424), Vector2(0.188, 0.42), Vector2(0.177, 0.383),
        Vector2(0.144, 0.299), Vector2(0.108, 0.275), Vector2(0.018, 0.268)])
    kit.cylinder("tin", BOWL + Vector3.UP * 0.2745, 0.023, 0.014)
    for i in range(6):
        var phi: float = TAU * i / 6.0
        kit.cylinder("shadow", BOWL + Vector3(cos(phi) * 0.013, 0.282, sin(phi) * 0.013), 0.0032, 0.002, Vector3.ZERO, 6)
    kit.cylinder("iron", BOWL + Vector3.UP * 0.22, 0.017, 0.10)
    kit.cylinder("brass", BOWL + Vector3.UP * 0.257, 0.027, 0.019, Vector3.ZERO, 6)
    # Two chips at the working edge expose the steel under the blue glaze.
    for phi: float in [4.36, 5.18]:
        kit.ellipsoid("iron", BOWL + Vector3(cos(phi) * 0.199, 0.437, sin(phi) * 0.199), Vector3(0.008, 0.002, 0.004), Vector3(0, 1.5 * PI - phi, 0), 8)
    kit.round_box("enamel", Vector3(1.225, 0.431, -1.021), Vector3(0.151, 0.022, 0.097), 0.009)
    kit.round_box("ochre", Vector3(1.216, 0.455, -1.016), Vector3(0.084, 0.027, 0.055), 0.012, Vector3(0, -0.17, 0))


static func _dispenser(kit) -> void:
    # A refillable tin reservoir dispenses by lifting the captive brass pin.
    _turn(kit, "tin", TANK, [
        Vector2(0.133, 1.114), Vector2(0.129, 1.09), Vector2(0.12, 0.873),
        Vector2(0.105, 0.841), Vector2(0.034, 0.809), Vector2(0.013, 0.808)])
    kit.cylinder("iron", TANK + Vector3.UP * 1.111, 0.136, 0.013, Vector3.ZERO, SECTORS)
    kit.cylinder("tin", TANK + Vector3.UP * 1.123, 0.14, 0.014, Vector3.ZERO, SECTORS)
    kit.cylinder("tin", TANK + Vector3.UP * 1.133, 0.118, 0.008, Vector3.ZERO, SECTORS)
    for x: float in [0.804, 0.896]:
        kit.box("iron", Vector3(x, 1.151, -0.9), Vector3(0.007, 0.03, 0.022))
    kit.rod("darkwood", Vector3(0.795, 1.165, -0.9), Vector3(0.905, 1.165, -0.9), 0.012)
    _turn(kit, "iron", TANK, [
        Vector2(0.123, 0.992), Vector2(0.129, 0.991),
        Vector2(0.128, 0.96), Vector2(0.122, 0.959)])
    for x: float in [0.725, 0.975]:
        kit.box("iron", Vector3(x, 0.975, -0.818), Vector3(0.009, 0.03, 0.173))
        kit.box("iron", Vector3(x, 0.975, -0.741), Vector3(0.067, 0.052, 0.017))
        var screw_x: float = x + signf(x - TANK.x) * 0.02
        kit.rod("tin", Vector3(screw_x, 0.975, -0.749), Vector3(screw_x, 0.975, -0.757), 0.007)
    kit.cylinder("brass", TANK + Vector3.UP * 0.8, 0.022, 0.028, Vector3.ZERO, 6)
    kit.cylinder("tin", TANK + Vector3.UP * 0.75, 0.005, 0.076)
    kit.cylinder("brass", TANK + Vector3.UP * 0.709, 0.017, 0.01)


static func _pail(kit) -> void:
    # The visible drain empties into a removable galvanised pail on the shelf.
    kit.cylinder("iron", BOWL - Vector3.UP * 0.155, 0.106, 0.014, Vector3.ZERO, SECTORS)
    _turn(kit, "tin", BOWL, [
        Vector2(0.099, -0.153), Vector2(0.134, 0.125), Vector2(0.14, 0.13),
        Vector2(0.144, 0.124), Vector2(0.139, 0.118), Vector2(0.103, -0.153)])
    for sign_x: float in [-1.0, 1.0]:
        kit.rod("iron", BOWL + Vector3(sign_x * 0.128, 0.08, 0), BOWL + Vector3(sign_x * 0.15, 0.08, 0), 0.014)
    var prev := BOWL + Vector3(0.147, 0.08, 0)
    for i in range(1, 13):
        var a: float = PI * i / 12.0
        var point := BOWL + Vector3(0.147 * cos(a), 0.08 - 0.10 * sin(a), -0.135 * sin(a))
        kit.rod("darkwood" if i == 6 or i == 7 else "iron", prev, point, 0.011 if i == 6 or i == 7 else 0.003)
        prev = point


static func _washcloth(kit) -> void:
    # The striped hem follows the folds instead of floating above a flat decal.
    var previous: Array[Vector3] = []
    for i in range(9):
        var x: float = 0.371 + i * 0.023
        var fold: float = 0.005 * sin(1.78 * i)
        var front_z: float = -1.15 + fold
        var drop: float = 0.20 + i * 0.002 + fold
        var column: Array[Vector3] = [
            Vector3(x, 0.421, -0.969 + fold), Vector3(x, 0.429 + fold, -1.135),
            Vector3(x, 0.411, front_z), Vector3(x, drop + 0.044, front_z),
            Vector3(x, drop + 0.031, front_z), Vector3(x, drop + 0.023, front_z),
            Vector3(x, drop + 0.019, front_z), Vector3(x, drop, front_z)]
        if not previous.is_empty():
            for j in range(7):
                var weave: String = "teal" if j == 3 or j == 5 else "flax"
                var normal: Vector3 = (column[j] - previous[j]).cross(previous[j + 1] - previous[j]).normalized()
                kit.quad(weave, previous[j], column[j], column[j + 1], previous[j + 1], normal)
        previous = column
