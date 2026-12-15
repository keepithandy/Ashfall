extends RefCounted
## Visual-only bounded world-space disturbance history. No scene/collider
## ownership. Future actors may supply the same sample contract; V6 tracks
## one source at a time, with a fixed-size trail shared across all chunks.
const MAX_TRAIL := 32
const UPDATE_INTERVAL := 1.0/30.0
const STAMP_INTERVAL := 0.40
const RADIUS := 3.0
const TELEPORT_DISTANCE := 3.0
const MAX_SEGMENT_LENGTH := 2.5
const TURN_DOT := 0.65
enum Gait { WALK, SPRINT, CROUCH }

var _trail: Array[Dictionary] = []
var _previous := Vector3.INF
var _anchor := Vector3.INF
var _stamp_age := 0.0
var _moving := false
var _strength := 0.0
var _direction := Vector2.ZERO
var _center := Vector3.ZERO
var _gait := Gait.WALK
var _segment_strength := 0.0
var _segment_radius := 0.0
var _segment_flatten := 0.0
var _peak := 0
var _evictions := 0

func clear() -> void:
    _trail.clear()
    _previous = Vector3.INF
    _anchor = Vector3.INF
    _stamp_age = 0.0
    _moving = false
    _strength = 0.0
    _direction = Vector2.ZERO
    _center = Vector3.ZERO
    _gait = Gait.WALK
    _segment_strength = 0.0
    _segment_radius = 0.0
    _segment_flatten = 0.0
    _peak = 0
    _evictions = 0

static func gait_strength(gait: int) -> float:
    match gait:
        Gait.SPRINT: return 1.0
        Gait.CROUCH: return 0.40
        _: return 0.68

static func gait_radius(gait: int) -> float:
    match gait:
        Gait.SPRINT: return 0.92
        Gait.CROUCH: return 0.54
        _: return 0.70

static func gait_flatten(gait: int) -> float:
    match gait:
        Gait.SPRINT: return 0.74
        Gait.CROUCH: return 0.24
        _: return 0.47

func _finish_segment(end: Vector3) -> void:
    if _anchor.is_finite() and end.is_finite() and _anchor.distance_to(end)>0.08 and _anchor.distance_to(end)<=MAX_SEGMENT_LENGTH and _segment_strength>0.01:
        var phase := fposmod(sin(_anchor.x*12.9898+_anchor.z*78.233)*43758.5453,1.0)
        if _trail.size()>=MAX_TRAIL:
            _trail.pop_front()
            _evictions += 1
        _trail.append({"a":_anchor,"b":end,"radius":_segment_radius,
            "strength":_segment_strength,"flatten":_segment_flatten,"age":0.0,
            "bend_time":lerpf(2.0,5.0,phase),"flat_time":lerpf(8.0,15.0,phase)})
        _peak = maxi(_peak,_trail.size())
    _anchor = end
    _stamp_age = 0.0
    _segment_strength = 0.0
    _segment_radius = 0.0
    _segment_flatten = 0.0

## Position in world metres, actual world velocity, explicit gait and ground
## contact. Caller supplies elapsed simulation seconds. Invalid/airborne
## samples age the history but never bridge the gap.
func observe(position: Vector3, velocity: Vector3, gait: int, grounded: bool, delta: float) -> void:
    var dt := maxf(delta,0.0) if is_finite(delta) else 0.0
    if dt<=0.0:
        return
    for i in range(_trail.size()-1,-1,-1):
        var entry: Dictionary = _trail[i]
        entry["age"] = float(entry["age"])+dt
        if float(entry["age"])>=float(entry["flat_time"]):
            _trail.remove_at(i)
    var valid := position.is_finite() and velocity.is_finite()
    var teleported := valid and _previous.is_finite() and position.distance_to(_previous)>TELEPORT_DISTANCE
    var horizontal := Vector2(velocity.x,velocity.z) if valid else Vector2.ZERO
    var speed := horizontal.length()
    var moving := valid and grounded and speed>0.15 and not teleported
    if not moving:
        if _moving:
            _finish_segment(_previous)
        _anchor = Vector3.INF
        _moving = false
        _strength = move_toward(_strength,0.0,dt*3.0)
        if teleported or not valid:
            _strength = 0.0
        _previous = position if valid else Vector3.INF
        return
    var next_gait := clampi(gait,Gait.WALK,Gait.CROUCH) as Gait
    var next_direction := horizontal.normalized()
    # Close at the last grounded sample before a sharp turn or gait change.
    # Avoid painting a chord across a corner or assigning sprint pressure to
    # a previously crouched portion of the path.
    if _moving and _previous.is_finite() and (_gait!=next_gait or _direction.dot(next_direction)<TURN_DOT):
        _finish_segment(_previous)
    _center = position
    _gait = next_gait
    var target := gait_strength(_gait)*clampf(speed/0.9,0.0,1.0)
    _strength = move_toward(_strength,target,dt*7.0)
    _direction = next_direction
    if not _moving or not _anchor.is_finite():
        _anchor = position
        _stamp_age = 0.0
    # A long sample gap must never generate a broad artificial trail.
    if _anchor.distance_to(position)>MAX_SEGMENT_LENGTH:
        _finish_segment(_previous)
        if not _anchor.is_finite() or _anchor.distance_to(position)>MAX_SEGMENT_LENGTH:
            _anchor = position
    _moving = true
    _stamp_age += dt
    _segment_strength = maxf(_segment_strength,target)
    _segment_radius = maxf(_segment_radius,gait_radius(_gait))
    _segment_flatten = maxf(_segment_flatten,gait_flatten(_gait)*target)
    if _stamp_age>=STAMP_INTERVAL or _anchor.distance_to(position)>=MAX_SEGMENT_LENGTH-0.25:
        _finish_segment(position)
    _previous = position

## Upload fixed-size arrays; unused slots are zero. The shader additionally
## rejects roots beyond a local viewer distance and the history bounds.
func has_effect() -> bool:
    return _strength>0.001 or not _trail.is_empty()

# The current uncommitted segment is not included in the 32-entry history.
# Active influence covers it until the next stamp; never allocate more slots.

# Cull remote segments for upload only; full history continues aging.
func payload(focus: Vector2 = Vector2.INF, reach: float = 32.0) -> Dictionary:
    var starts := PackedVector4Array()
    var ends := PackedVector4Array()
    var weights := PackedVector4Array()
    starts.resize(MAX_TRAIL)
    ends.resize(MAX_TRAIL)
    weights.resize(MAX_TRAIL)
    var lo := Vector2(INF,INF)
    var hi := Vector2(-INF,-INF)
    var count := 0
    for entry in _trail:
        var a: Vector3 = entry["a"]
        var b: Vector3 = entry["b"]
        var radius := float(entry["radius"])
        var aa := Vector2(a.x,a.z)
        var bb := Vector2(b.x,b.z)
        if focus.is_finite():
            var ab := bb-aa
            var t := clampf((focus-aa).dot(ab)/maxf(ab.length_squared(),0.0001),0.0,1.0)
            if focus.distance_squared_to(aa+ab*t)>pow(maxf(reach,0.0)+radius,2.0):
                continue
        var age := float(entry["age"])
        var bend := float(entry["strength"])*(1.0-smoothstep(0.0,float(entry["bend_time"]),age))
        var flat := float(entry["flatten"])*(1.0-smoothstep(0.0,float(entry["flat_time"]),age))
        starts[count] = Vector4(a.x,a.y,a.z,radius)
        ends[count] = Vector4(b.x,b.y,b.z,0.0)
        weights[count] = Vector4(bend,flat,0.0,0.0)
        count += 1
        lo = lo.min(Vector2(a.x,a.z).min(Vector2(b.x,b.z))-Vector2.ONE*radius)
        hi = hi.max(Vector2(a.x,a.z).max(Vector2(b.x,b.z))+Vector2.ONE*radius)
    var bounds := Vector4.ZERO if count==0 else Vector4(lo.x,lo.y,hi.x,hi.y)
    return {"count":count,"starts":starts,"ends":ends,"weights":weights,"bounds":bounds,
        "active":Vector4(_center.x,_center.y,_center.z,_strength),
        "motion":Vector4(_direction.x,_direction.y,gait_radius(_gait),gait_flatten(_gait))}

func stats() -> Dictionary:
    return {"active":_strength>0.01,"strength":_strength,"trail_count":_trail.size(),
        "trail_peak":_peak,"trail_evictions":_evictions,"max_trail":MAX_TRAIL}
