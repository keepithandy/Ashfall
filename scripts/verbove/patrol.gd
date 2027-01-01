extends "res://scripts/levels/crossroads_threat.gd"
## Verbove uses the village's street network, refuge and weather.
const Front = preload("res://scripts/verbove/weather/front.gd")
const Rain = preload("res://scripts/verbove/weather/rainfall.gd")
const MudTrail = preload("res://scripts/verbove/weather/mud_trail.gd")
var weather_front:Front
var _trail:MudTrail
var _inspect_at:=0.
var _last_print:=0

# A print is a fixed search point. Real sound and sight still replace it via
# the normal senses, and the usual investigation and search timeouts apply.
class TrailBrain extends BRAIN:
    func follow_print(at:Vector3) -> void:
        if mode!=Mode.INVESTIGATE:_enter(Mode.INVESTIGATE,at)
        target=at
        target_modality="footprint"

    func _choose_evidence() -> bool:
        return target_modality=="footprint" or super._choose_evidence()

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

func _ready() -> void:
    brain=TrailBrain.new()
    super._ready()
    # Both the assignment unit and console spawns live under FieldExpedition.
    var village:=get_node_or_null("../..")
    if village and village.has_method("verbove_arrival"):
        weather_front=village.weather_front
        _trail=village.mud_trail

func tick(delta:float,player:CharacterBody3D) -> float:
    var harm:=super.tick(delta,player)
    if not active or stagger_remaining>0. or not _trail or _trail.marks.is_empty():return harm
    if not is_instance_valid(player) or not is_finite(delta) or delta<=0.:return harm
    if brain.mode not in [BRAIN.Mode.SEARCH,BRAIN.Mode.INVESTIGATE] or brain.visual_exposure>0.:return harm
    if weather_front.rain<=.001 or weather_front.seconds<_inspect_at:return harm
    _inspect_at=weather_front.seconds+.30
    _inspect_trail(player)
    return harm

func _inspect_trail(player:CharacterBody3D) -> void:
    var eye:=global_position+Vector3.UP*1.68
    var village:=_trail.get_parent()
    for i in range(_trail.marks.size()-1,-1,-1):
        var mark:=_trail.marks[i]
        if mark.serial<=_last_print:break
        # Do not turn back to a print left before the last direct contact.
        var age:=weather_front.seconds-mark.created
        if brain.seen_valid and age>brain.seen_age:break
        if brain.target_modality=="auditory" and brain.mode==BRAIN.Mode.INVESTIGATE and age>brain.heard_age:break
        var at:=mark.pose.origin
        var offset:=_flat(at-global_position)
        if offset.length_squared()>49. or not _in_bounds(at):continue
        if (-global_basis.z).dot(offset.normalized())<BRAIN.VIEW_DOT:continue
        var clarity:=_trail.clarity(mark)
        if clarity<.18:continue
        var reach:float=7.*village.dread_exposure_at(at)*_sight_transmission(eye,at)
        if offset.length()>reach*sqrt(clarity):continue
        if not _clear_ray(eye,at+Vector3.UP*.025,player):continue
        _last_print=mark.serial
        (brain as TrailBrain).follow_print(at)
        return

func _footstep_transmission() -> float:
    if not weather_front or weather_front.footstep_mask<=0.:return 1.
    # A roof muffles the rumble at the listener. The normal wall test still
    # applies separately to the path from the boots to the patrol.
    var roof:=Rain.shelter(global_position+Vector3.UP*1.65)
    return 1.-weather_front.footstep_mask*(1.-.55*roof)

func _silhouette_light(target:Vector3) -> float:
    if not weather_front or weather_front.lightning<=0.:return 0.
    # The roof above the player decides whether the flash lights them.
    # A guard in a doorway can still see someone crossing the open road.
    if Rain.ceiling(Vector2(target.x,target.z))>=target.y:return 0.
    return weather_front.lightning

func _sight_transmission(eye:Vector3,target:Vector3) -> float:
    if not weather_front or weather_front.sight_loss<=0.:return 1.
    # Only count rain actually between the actors. Sample the same baked
    # roof survey as the drops, without extra physics rays or camera state.
    var exposed:=0
    const SAMPLES:=12
    for i in SAMPLES:
        var p:=eye.lerp(target,(i+.5)/SAMPLES)
        if Rain.ceiling(Vector2(p.x,p.z))<p.y:exposed+=1
    return 1.-weather_front.sight_loss*exposed/SAMPLES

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
