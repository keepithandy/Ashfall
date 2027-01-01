extends RefCounted
## Plastered masonry only. Openings are ordered along +X or +Z on both faces.
const RENDER := .012
const DADO := 1.24
const OUTER := .32 + RENDER
const HALL := .20 + 2. * RENDER
const PARTITION := .18 + 2. * RENDER

func build(k) -> void:
    var front := []
    for x: float in [-11., -8.25, -5.5, -2.75, 2.75, 5.5, 8.25, 11.]:
        front.append(_window(x, 1.76))
    front.insert(4, _door(0., 2.56, 2.92))
    var rear := [
        _window(-11.18, 1.84), _window(-8.84, 1.84), _window(-6.5, 1.84),
        _window(-2.5, 2.25), _door(2.5, 1.62),
        _window(6.5, 1.84), _window(8.84, 1.84), _window(11.18, 1.84)]
    var end := [_window(4.12, 1.78)]
    _wall(k, "SchoolFront", Vector3.BACK, 6., OUTER, Vector2(-13., 13.), front, true)
    _wall(k, "SchoolRear", Vector3.FORWARD, -6., OUTER, Vector2(-13., 13.), rear, true)
    _wall(k, "SouthGable", Vector3.LEFT, -13., OUTER, Vector2(-6., 6.), end, true)
    _wall(k, "NorthGable", Vector3.RIGHT, 13., OUTER, Vector2(-6., 6.), end, true)

    var doors := []
    for x: float in [-6.6, -2.5, 2.5, 6.6]:
        doors.append(_door(x, 1.38))
    _wall(k, "Corridor", Vector3.BACK, 2.6 + RENDER, HALL, Vector2(-12.68, 12.68), doors)
    var rooms := Vector2(-5.68, 2.4)
    _wall(k, "SouthRoom", Vector3.RIGHT, -4.9 + PARTITION * .5, PARTITION, rooms, [])
    _wall(k, "StaffRoom", Vector3.RIGHT, PARTITION * .5, PARTITION, rooms, [])
    _wall(k, "NorthRoom", Vector3.RIGHT, 4.9 + PARTITION * .5, PARTITION, rooms, [_door(-3.7, 1.44)])
    k.wash()

# Each opening records the two jambs, sill and head in floor metres.
func _window(at: float, width: float) -> Vector4:
    return Vector4(at - width * .5, at + width * .5, .96, 3.13)

func _door(at: float, width: float, head := 2.47) -> Vector4:
    return Vector4(at - width * .5, at + width * .5, 0., head)

func _wall(k, label: String, normal: Vector3, plane: float, thickness: float,
        span: Vector2, cuts: Array, exterior := false) -> void:
    var run := Vector3.RIGHT if normal.z != 0. else Vector3.BACK
    var start := normal.abs() * plane
    var depth := -normal * thickness
    var top := 3.84 if exterior else 3.62
    var inside := span + Vector2(OUTER, -OUTER) if exterior else span
    _face(k, start, run, normal, span, cuts, top, exterior)
    _face(k, start + depth, run, -normal, inside, cuts, top, false)

    # Front and rear take the corners. End walls return between them.
    var limits := inside if exterior and normal.x != 0. else span
    var finish := "lime" if exterior else "coat"
    if exterior:
        _quad(k, finish, start + run * limits.x + Vector3.UP * top,
            run * (limits.y - limits.x), depth, Vector3.UP)

    # Each uninterrupted wall collider includes its transparent window stops.
    # Split only at walkable openings, with a separate lintel over each.
    var cursor := limits.x
    var bay := 1
    for cut: Vector4 in cuts:
        var left := start + run * cut.x
        var right := start + run * cut.y
        _panel(k, left, depth, run, cut.z, cut.w, exterior)
        _panel(k, right, depth, -run, cut.z, cut.w, exterior)
        _quad(k, finish, left + Vector3.UP * cut.w, right - left, depth, Vector3.DOWN)
        if cut.z > 0.:
            _quad(k, finish, left + Vector3.UP * cut.z, right - left, depth, Vector3.UP)
            continue
        _solid(k, label + "Wall" + str(bay), start + run * cursor, left + depth, 0., top)
        _solid(k, label + "Lintel" + str(bay), left, right + depth, cut.w, top)
        cursor = cut.y
        bay += 1
    _solid(k, label + "Wall" + str(bay), start + run * cursor, start + run * limits.y + depth, 0., top)

# Draw just the exposed plaster, with a continuous course above the openings.
func _face(k, base: Vector3, run: Vector3, normal: Vector3, span: Vector2,
        cuts: Array, top: float, exterior: bool) -> void:
    var head := 0.
    for cut: Vector4 in cuts:
        head = maxf(head, cut.w)
    var cursor := span.x
    for cut: Vector4 in cuts:
        _panel(k, base + run * cursor, run * (cut.x - cursor), normal, 0., head, exterior)
        var jamb := base + run * cut.x
        var width := run * (cut.y - cut.x)
        _panel(k, jamb, width, normal, 0., cut.z, exterior)
        _panel(k, jamb, width, normal, cut.w, head, exterior)
        cursor = cut.y
    _panel(k, base + run * cursor, run * (span.y - cursor), normal, 0., head, exterior)
    _panel(k, base + run * span.x, run * (span.y - span.x), normal, head, top, exterior)

func _panel(k, base: Vector3, width: Vector3, normal: Vector3,
        bottom: float, top: float, exterior: bool) -> void:
    if top <= bottom:
        return
    if not exterior and bottom < DADO:
        var line := minf(DADO, top)
        _quad(k, "jade", base + Vector3.UP * bottom, width, Vector3.UP * (line - bottom), normal)
        bottom = line
    if bottom < top:
        _quad(k, "lime" if exterior else "coat", base + Vector3.UP * bottom,
            width, Vector3.UP * (top - bottom), normal)

func _quad(k, finish: String, a: Vector3, u: Vector3, v: Vector3, normal: Vector3) -> void:
    k.quad(finish, a, a + u, a + u + v, a + v, normal)

func _solid(k, label: String, a: Vector3, b: Vector3, low: float, high: float) -> void:
    k.solid(label, (a + b + Vector3.UP * (low + high)) * .5, (a - b).abs() + Vector3.UP * (high - low))
