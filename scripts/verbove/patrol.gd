extends "res://scripts/levels/crossroads_threat.gd"
## Preserve the existing hearing, vision, melee and interior navigation.
## The approach network and safe-zone boundary come from the new map.
const Roads = preload("res://scripts/terrain/verbove_streets.gd")
const SAFE := Rect2(-12.,151.,41.,51.)
const EXTENT := Vector2(689.,734.)
const CIRCUITS := [
    [Vector2(-56,-44),Vector2(-87,-103),Vector2(85,-70),Vector2(68,-37),
        Vector2(147,-16),Vector2(114,36),Vector2(75,33),Vector2(-2,29)],
    [Vector2(156,-87),Vector2(216,-125),Vector2(307,24),Vector2(219,90),
        Vector2(147,122),Vector2(82,115),Vector2(36,112),Vector2(75,33),
        Vector2(147,-16),Vector2(133,-48)],
    [Vector2(-37,-176),Vector2(-226,-132),Vector2(-319,-166),Vector2(-290,-87),
        Vector2(-219,7),Vector2(-52,41),Vector2(-56,-44)],
    [Vector2(-52,41),Vector2(-47,145),Vector2(-135,139),Vector2(-121,293),
        Vector2(3,220),Vector2(63,201),Vector2(48,141),Vector2(36,112),Vector2(42,74),Vector2(-2,29)],
    [Vector2(57,-156),Vector2(153,-202),Vector2(225,-283),Vector2(297,-129),
        Vector2(156,-87),Vector2(85,-70),Vector2(37,-94),Vector2(-17,-102),Vector2(8,-174)]]
var graph := AStar2D.new()

func _road_network() -> void:
    var lookup := {}
    for key: String in Roads.Plan.STREETS:
        var previous := -1
        for point in Roads.path(key):
            if SAFE.grow(1.).has_point(point):
                previous=-1
                continue
            if not lookup.has(point):
                var id:=graph.get_available_point_id()
                graph.add_point(id,point,1.36 if Roads.Plan.STREETS[key].kind==2 else 1.)
                lookup[point]=id
            if previous>=0 and previous!=lookup[point]:
                graph.connect_points(previous,lookup[point])
            previous=lookup[point]

func _build_patrol(run_number: int) -> void:
    if graph.get_point_count()==0: _road_network()
    patrol_route.clear()
    var stops: Array = CIRCUITS[posmod(run_number-1,CIRCUITS.size())]
    for i in stops.size():
        var leg:=graph.get_point_path(graph.get_closest_point(stops[i]),graph.get_closest_point(stops[(i+1)%stops.size()]))
        for j in range(leg.size()-1):
            if patrol_route.is_empty() or leg[j].distance_squared_to(patrol_route[-1])>5.76:
                patrol_route.append(leg[j])

func _in_bounds(at: Vector3) -> bool:
    return at.is_finite() and absf(at.x)<EXTENT.x and absf(at.z)<EXTENT.y and not land.refuge(at)

func _clamped(at: Vector3) -> Vector3:
    var bound:=EXTENT-Vector2.ONE*BODY_RADIUS
    var p:=Vector2(at.x,at.z).clamp(-bound,bound)
    var zone:=SAFE.grow(BODY_RADIUS+.03)
    if zone.has_point(p):
        var corners: Array[Vector2]=[Vector2(zone.position.x-.1,p.y),Vector2(zone.end.x+.1,p.y),
            Vector2(p.x,zone.position.y-.1),Vector2(p.x,zone.end.y+.1)]
        var best:=1000.
        var q:=p
        for step in corners:
            var d:=step.distance_squared_to(p)
            if d<best:
                best=d
                q=step
        p=q
    return land.here(p)

func _cuts(zone: Rect2,a: Vector2,b: Vector2) -> bool:
    if zone.has_point(a) or zone.has_point(b): return true
    var corners: Array[Vector2]=[zone.position,Vector2(zone.end.x,zone.position.y),zone.end,Vector2(zone.position.x,zone.end.y)]
    for i in 4:
        if Geometry2D.segment_intersects_segment(a,b,corners[i],corners[(i+1)%4])!=null: return true
    return false

func _around_south(destination: Vector3) -> Vector3:
    var p:=Vector2(global_position.x,global_position.z)
    var q:=Vector2(destination.x,destination.z)
    var zone:=SAFE.grow(BODY_RADIUS)
    if not _cuts(zone,p,q): return destination
    var skirt:=zone.grow(1.65)
    var nearest:=q
    var best:=INF
    for corner: Vector2 in [skirt.position,skirt.end,Vector2(skirt.position.x,skirt.end.y),Vector2(skirt.end.x,skirt.position.y)]:
        if _cuts(zone,p,corner) or p.distance_squared_to(corner)<.85: continue
        var score:=corner.distance_to(p)+corner.distance_to(q)
        if _cuts(zone,corner,q): score+=18.
        if score<best:
            best=score
            nearest=corner
    return land.here(nearest)

func _bounded_horizontal_velocity(at: Vector3,requested: Vector3,delta: float) -> Vector3:
    if delta<=0.: return Vector3.ZERO
    var p:=Vector2(at.x,at.z)
    var bound:=EXTENT-Vector2.ONE*BODY_RADIUS
    var target:=(p+Vector2(requested.x,requested.z)*delta).clamp(-bound,bound)
    var shield:=SAFE.grow(BODY_RADIUS)
    if _cuts(shield,p,target) or shield.has_point(target):
        if p.x<=shield.position.x or p.x>=shield.end.x: target.x=p.x
        if p.y<=shield.position.y or p.y>=shield.end.y: target.y=p.y
    var v:=(target-p)/delta
    return Vector3(clampf(v.x,minf(0.,requested.x),maxf(0.,requested.x)),0.,clampf(v.y,minf(0.,requested.z),maxf(0.,requested.z)))
