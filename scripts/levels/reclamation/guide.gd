extends RefCounted
## A local detour for the evidence position supplied by the existing brain.
## A closed leaf stops pursuit on the near side. The rear door always remains
## a player exit. No global navmesh, new detection cues or destination lookup.
const CELL := .12
const INVALID := Vector2i(-1,-1)
var grid: AStarGrid2D
var current: Node3D
var footprint: AABB
var path := PackedVector2Array()
var cursor := 0
var approach := Vector2.INF
var goal := Vector2.INF
var stopped := false
var state := 0
var active := false

func _id(p: Vector2) -> Vector2i:
    return Vector2i(((p-grid.offset)/CELL).round())

func _free(id: Vector2i) -> bool:
    return grid.is_in_boundsv(id) and not grid.is_point_solid(id)

func _snap(point: Vector2) -> Vector2i:
    var center := _id(point).clamp(Vector2i.ZERO,grid.region.size-Vector2i.ONE)
    if _free(center):
        return center
    var best := INVALID
    var radius := INF
    for ring in range(1,23):
        for i in range(-ring,ring+1):
            for v: Vector2i in [Vector2i(i,-ring),Vector2i(i,ring),Vector2i(-ring,i),Vector2i(ring,i)]:
                var cell := center+v
                if _free(cell):
                    var d := grid.get_point_position(cell).distance_squared_to(point)
                    if d<radius:
                        best = cell
                        radius = d
        if best!=INVALID:
            break
    return best

func _clear(a: Vector2,b: Vector2) -> bool:
    var n := ceili(a.distance_to(b)/(CELL*.46))
    for j in range(1,n):
        if not _free(_id(a.lerp(b,float(j)/n))):
            return false
    return true

func _configure(home: Node3D, changes: int) -> void:
    current = home
    state = changes
    var data: Dictionary = home.get("guidance")
    var size: Vector2i = data.size
    grid = AStarGrid2D.new()
    grid.region = Rect2i(Vector2i.ZERO,size)
    grid.offset = data.offset
    grid.cell_size = Vector2.ONE*CELL
    grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
    grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
    grid.update()
    var cells: PackedByteArray = data.blocked
    for y in size.y:
        for x in size.x:
            if cells[y*size.x+x]:
                grid.set_point_solid(Vector2i(x,y))
    for code: String in data.closures:
        var door := home.get_node("Doors/"+code)
        if door.opened and not door.moving:
            continue
        var rect: Rect2 = data.closures[code]
        var lo := _id(rect.position)
        var hi := _id(rect.end)
        grid.fill_solid_region(Rect2i(lo,hi-lo+Vector2i.ONE),true)
    path.clear()
    goal = Vector2.INF

func _route(a: Vector2,b: Vector2) -> void:
    approach = a
    goal = b
    cursor = 0
    path.clear()
    var start := _snap(a)
    var end := _snap(b)
    if start==INVALID or end==INVALID:
        return
    var raw := grid.get_point_path(start,end,true)
    if raw.is_empty():
        return
    stopped = raw[-1].distance_squared_to(grid.get_point_position(end))>.001
    var prev := 0
    path.append(raw[0])
    while prev<raw.size()-1:
        var next := prev+1
        for j in range(prev+2,raw.size()):
            if not _clear(raw[prev],raw[j]):
                break
            next = j
        path.append(raw[next])
        prev = next

func next_point(home: Node3D,from: Vector3,to: Vector3) -> Vector3:
    active = false
    var a := home.to_local(from)
    var b := home.to_local(to)
    var origin := Vector2(a.x,a.z)
    var dest := Vector2(b.x,b.z)
    var lot: Rect2 = home.get("guidance").lot
    a.y = 0
    b.y = 0
    footprint = AABB(Vector3(lot.position.x,-1,lot.position.y),Vector3(lot.size.x,2,lot.size.y))
    if not lot.has_point(origin) and not lot.has_point(dest) and footprint.intersects_segment(a,b)==null:
        if current==home:
            path.clear()
        return to
    active = true
    var signature := 0
    for door in home.get_node("Doors").get_children():
        signature = (signature<<1) | int(door.opened and not door.moving)
    if home!=current or signature!=state:
        _configure(home,signature)
    var off_course := path.is_empty()
    if not off_course:
        var last := path[cursor-1] if cursor>0 else approach
        off_course = origin.distance_to(Geometry2D.get_closest_point_to_segment(origin,last,path[cursor]))>.57
    if off_course or dest.distance_squared_to(goal)>.144:
        _route(origin,dest)
    if path.is_empty():
        return from
    while cursor<path.size()-1 and origin.distance_squared_to(path[cursor])<.026:
        cursor += 1
    var waypoint := path[cursor]
    if cursor==path.size()-1 and not stopped:
        if (origin.distance_squared_to(waypoint)<.041 and not lot.has_point(dest)) or waypoint.distance_to(dest)<.224:
            return to
    return home.to_global(Vector3(waypoint.x,0,waypoint.y))
