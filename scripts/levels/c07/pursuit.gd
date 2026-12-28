extends RefCounted
## C07 only. The controller supplies an evidence or patrol destination, never
## a hidden player's position. Coordinates are local X/Z from the inner floor.
## The exterior circuit also handles a return whose straight line cuts the lot.

const DOORS = preload("res://scripts/levels/c07/doors.gd")
const LOT := AABB(Vector3(-2.4, -1.0, -3.4), Vector3(11.8, 2.0, 16.3))
const ARRIVAL := 0.13

const STREET := Vector2(3.50, 13.40)
const STREET_LEFT := Vector2(-2.90, 13.40)
const STREET_RIGHT := Vector2(9.90, 13.40)
const RIGHT_FLANK := Vector2(9.90, 4.75)
const REAR_LEFT := Vector2(-2.90, -3.95)
const REAR_RIGHT := Vector2(9.90, -3.95)
const REAR_GATE := Vector2(2.87, -3.95)
const LOWER := Vector2(3.50, 11.61)
const UPPER := Vector2(5.91, 11.61)
const PORCH := Vector2(5.91, 9.32)
const LEFT_FRONT := Vector2(-1.10, 10.40)
const LEFT_BACK := Vector2(-1.10, -1.79)
const REAR_FOOT := Vector2(2.87, -1.79)
const REAR_DECK := Vector2(5.16, -1.79)

const ENTRY := Vector2(6.12, 7.03)
const HALL := Vector2(4.74, 6.47)
const CROSSING := Vector2(4.74, 4.04)
const KITCHEN_IN := Vector2(4.74, 2.44)
const KITCHEN := Vector2(5.20, 1.76)
const KITCHEN_BACK := Vector2(5.16, 0.62)
const WASH_IN := Vector2(6.19, 5.33)
const WASH_TURN := Vector2(5.93, 5.13)
const WASH := Vector2(5.84, 3.72)
const BED_OUT := Vector2(3.32, 4.04)
const BED_IN := Vector2(3.32, 1.94)
const TWIN := Vector2(2.57, 1.60)
const BEDS := Vector2(0.90, 1.60)
const DINING := Vector2(2.49, 4.04)
const DAY := Vector2(2.49, 6.22)
const SOFA := Vector2(1.23, 6.22)
const SOFA_BACK := Vector2(1.235, 7.36)
const DESK := Vector2(3.44, 6.22)

# D02 remains a player escape. No link joins the kitchen to the rear deck.
const RUNS := [
    [STREET, LOWER, UPPER, PORCH, ENTRY, HALL, CROSSING, KITCHEN_IN, KITCHEN, KITCHEN_BACK],
    [ENTRY, WASH_IN, WASH_TURN, WASH],
    [CROSSING, BED_OUT, BED_IN, TWIN, BEDS],
    [BED_OUT, DINING, DAY, SOFA, SOFA_BACK],
    [DAY, DESK],
    [STREET, STREET_LEFT, REAR_LEFT, REAR_GATE, REAR_RIGHT, RIGHT_FLANK, STREET_RIGHT, STREET],
    [LOWER, LEFT_FRONT, LEFT_BACK, REAR_FOOT, REAR_GATE],
    [REAR_FOOT, REAR_DECK],
]

var active := false
var _graph := AStar2D.new()
var _ids: Dictionary = {}
var _last_from := Vector2.INF
var _last_to := Vector2.INF
var _next := Vector2.ZERO

func _build() -> void:
    for run: Array in RUNS:
        var previous := -1
        for point: Vector2 in run:
            if not _ids.has(point):
                var id := _ids.size()
                _ids[point] = id
                _graph.add_point(id, point)
            var index: int = _ids[point]
            if previous >= 0:
                _graph.connect_points(previous, index)
            previous = index

static func _nearest(at: Vector2, choices: Array) -> Vector2:
    var best := INF
    var result := Vector2.ZERO
    for point: Vector2 in choices:
        var distance := at.distance_squared_to(point)
        if distance < best:
            result = point
            best = distance
    return result

# Restrict attachment to the same side of each partition and fence. A closer
# point through a wall must never let an actor skip a closed leaf.
static func _anchor(at: Vector2) -> Vector2:
    if at.y >= 12.50:
        return _nearest(at, [STREET_LEFT, STREET, STREET_RIGHT])
    if at.y <= -3.00:
        return _nearest(at, [REAR_LEFT, REAR_GATE, REAR_RIGHT])
    if at.x <= -2.00:
        return _nearest(at, [STREET_LEFT, REAR_LEFT])
    if at.x >= 9.00:
        return _nearest(at, [STREET_RIGHT, RIGHT_FLANK, REAR_RIGHT])
    if at.x < -0.125:
        return _nearest(at, [LEFT_FRONT, LEFT_BACK])
    if at.x > 7.125:
        return RIGHT_FLANK
    if at.y > 8.275:
        return _nearest(at, [LEFT_FRONT, LOWER, UPPER, PORCH])
    if at.y < -0.125:
        return _nearest(at, [LEFT_BACK, REAR_FOOT, REAR_DECK])
    if at.x < 4.06:
        if at.y < 3.26:
            return _nearest(at, [BED_IN, TWIN, BEDS])
        return _nearest(at, [BED_OUT, DINING, DAY, SOFA, SOFA_BACK, DESK])
    if at.y < 3.07:
        return _nearest(at, [KITCHEN_IN, KITCHEN, KITCHEN_BACK])
    if at.y < 5.84 and at.x > 5.43:
        return _nearest(at, [WASH_IN, WASH_TURN, WASH])
    return _nearest(at, [CROSSING, HALL, ENTRY])

static func _door(a: Vector2, b: Vector2) -> String:
    if (a == PORCH and b == ENTRY) or (a == ENTRY and b == PORCH):
        return "D01"
    if (a == ENTRY and b == WASH_IN) or (a == WASH_IN and b == ENTRY):
        return "D04"
    if (a == BED_OUT and b == BED_IN) or (a == BED_IN and b == BED_OUT):
        return "D05"
    return ""

func _waypoint(home: Node3D, at: Vector2, goal: Vector2) -> Vector2:
    var a := _anchor(at)
    var b := _anchor(goal)
    if a == b:
        return goal
    if a != _last_from or b != _last_to:
        if _ids.is_empty():
            _build()
        var source_id: int = _ids[a]
        var target_id: int = _ids[b]
        var path := _graph.get_id_path(source_id, target_id)
        _next = _graph.get_point_position(path[1])
        _last_from = a
        _last_to = b
    # Hold on the near side, clear of the swing. Re-read the leaf every tick
    # so interrupted movement and a subsequent reopening need no new route.
    var door := _door(a, _next)
    if not door.is_empty() and not DOORS.is_open(home, door):
        return a
    # Align before turning. Once along the intended segment, continue to its
    # far end instead of doubling back toward the closer endpoint.
    var segment := (_next - a).normalized()
    var delta := at - a
    if delta.length() <= ARRIVAL or (delta.dot(segment) > 0.0 and absf(delta.cross(segment)) <= ARRIVAL):
        return _next
    return a

func next_point(home: Node3D, origin: Vector3, destination: Vector3) -> Vector3:
    var a := home.to_local(origin)
    var b := home.to_local(destination)
    a.y = 0.0
    b.y = 0.0
    active = LOT.has_point(a) or LOT.has_point(b) or LOT.intersects_segment(a, b) != null
    if not active:
        return destination
    var goal := Vector2(b.x, b.z)
    var approach := goal
    # No route over the raised deck into the narrow strip between the right
    # wall and the fence. Investigate evidence there from the public side.
    if goal.y > -3.0 and goal.y < 12.5 and goal.x < 9.0:
        if goal.x > 7.125 or (goal.y < -0.25 and goal.x > 6.28) or (goal.y > 8.40 and goal.x > 6.96):
            approach = Vector2(RIGHT_FLANK.x, goal.y)
    var point := _waypoint(home, Vector2(a.x, a.z), approach)
    if point == goal:
        return destination
    return home.to_global(Vector3(point.x, 0.0, point.y))
