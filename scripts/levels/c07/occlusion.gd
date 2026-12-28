@tool
extends RefCounted
## Local mapping shared with tools/art/bake_c07.gd. UV1 keeps the material's
## physical scale. UV2 locates a point in a static, direction-free contact map.
## No time of day, glass, movable door, player or field lighting is baked in.
const SIZE := 2048
const CLEAR := Vector2(0.974, 0.958)

# Each chart owns its gutters. Coordinates are metres in the C07 floor frame.
class Chart:
    var corner: Vector3
    var u: Vector3
    var v: Vector3
    var normal: Vector3
    var rect: Rect2i
    var density: float

    func _init(origin: Vector3, n: Vector3, offset: Vector2i, size: Vector2i, scale: float) -> void:
        corner = origin
        normal = n
        u = Vector3.BACK if n.x != 0 else Vector3.RIGHT
        v = Vector3.BACK if n.y != 0 else Vector3.UP
        rect = Rect2i(offset, size)
        density = scale

    func map(point: Vector3) -> Vector2:
        var delta := point - corner
        return (Vector2(rect.position) + Vector2(u.dot(delta), v.dot(delta)) * density) / SIZE

# The key is the plane normal and signed offset in millimetres.
static func charts() -> Dictionary:
    var result := {}
    var walls := [
        [Vector3.LEFT,-250], [Vector3.RIGHT,0], [Vector3.LEFT,4000],
        [Vector3.RIGHT,4120], [Vector3.LEFT,5370], [Vector3.RIGHT,5490],
        [Vector3.LEFT,7000], [Vector3.RIGHT,7250], [Vector3.FORWARD,-250],
        [Vector3.BACK,0], [Vector3.FORWARD,3010], [Vector3.BACK,3130],
        [Vector3.FORWARD,3200], [Vector3.BACK,3320], [Vector3.FORWARD,5780],
        [Vector3.BACK,5900], [Vector3.FORWARD,8150], [Vector3.BACK,8400],
    ]
    for i in walls.size():
        var normal: Vector3 = walls[i][0]
        var origin := Vector3(-0.375, -0.125, -0.375)
        var axis := normal.abs().max_axis_index()
        origin[axis] = float(walls[i][1]) * 0.001
        var slot := Vector2i(12 + i % 3 * 648, 12 + floori(i / 3.0) * 204)
        var span := Vector2i(576 if normal.x else 504, 188)
        result[Vector4i(normal.x,normal.y,normal.z,walls[i][1])] = Chart.new(origin,normal,slot,span,64)
    result[Vector4i(0,1,0,0)] = Chart.new(Vector3(-0.4,0,-1.6), Vector3.UP, Vector2i(12,1240), Vector2i(512,734), 64)
    result[Vector4i(0,-1,0,2600)] = Chart.new(Vector3(-0.4,2.6,-0.4), Vector3.DOWN, Vector2i(550,1240), Vector2i(512,584), 64)
    # Allow for the four millimetre thickness of the breakfast cloth.
    result[Vector4i(0,1,0,764)] = Chart.new(Vector3(0.69,0.764,4.39), Vector3.UP, Vector2i(1090,1240), Vector2i(320,232), 256)
    result[Vector4i(0,1,0,730)] = Chart.new(Vector3(2.58,0.730,7.49), Vector3.UP, Vector2i(1440,1240), Vector2i(336,195), 256)
    result[Vector4i(0,1,0,860)] = Chart.new(Vector3(6.32,0.860,0.68), Vector3.UP, Vector2i(1090,1490), Vector2i(190,432), 256)
    result[Vector4i(0,1,0,460)] = Chart.new(Vector3(1.53,0.460,6.62), Vector3.UP, Vector2i(1320,1490), Vector2i(165,244), 256)
    return result

static func lookup(at: Vector3, n: Vector3, atlas: Dictionary) -> Chart:
    var axis := n.abs().max_axis_index()
    if absf(n[axis]) < 0.999999:
        return null
    var height := roundi(at[axis] * 1000)
    if n.y > 0.99:
        if height == 760:
            height = 764
        elif height > 0 and height <= 7:
            height = 0
    var chart := atlas.get(Vector4i(roundi(n.x),roundi(n.y),roundi(n.z),height)) as Chart
    if chart:
        var delta := at - chart.corner
        var offset := Vector2(delta.dot(chart.u),delta.dot(chart.v)) * chart.density
        if not Rect2(Vector2.ZERO,Vector2(chart.rect.size)).has_point(offset):
            return null
    return chart
