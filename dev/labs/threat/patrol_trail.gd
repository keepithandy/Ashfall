extends MeshInstance3D
## Optional floor guide for the high-speed turn and free steering drills.
## Observe the actual carrier after its step, never steer the actor.
const LIFE := 2.1
const BRASS := Color(.97,.78,.47)
var overshoot := 0.0
var marked := false
var _age := 0.0
var _point := Vector3.ZERO
var _incoming := Vector3.ZERO
var _goal := Vector3.ZERO
var _path := PackedVector3Array()
var _trace := ImmediateMesh.new()
var _paint := StandardMaterial3D.new()

func _ready() -> void:
    name = "TurnGuide"
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    mesh = _trace
    _paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    _paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    _paint.vertex_color_use_as_albedo = true
    _paint.cull_mode = BaseMaterial3D.CULL_DISABLED

func reset() -> void:
    if _path.is_empty():
        return
    marked = false
    _incoming = Vector3.ZERO
    _goal = Vector3.ZERO
    overshoot = 0.0
    _path.clear()
    _trace.clear_surfaces()

func track(dt: float,from: Vector3,to: Vector3,velocity: Vector3,goal: Vector3) -> void:
    _age += dt
    if not _goal.is_zero_approx() and goal.dot(_goal)<.57 and velocity.length()>1.0:
        _point = from
        _age = 0.0
        _incoming = velocity.normalized()
        overshoot = 0.0
    _goal = goal
    marked = not _incoming.is_zero_approx() and _age<LIFE
    if marked:
        overshoot = maxf(overshoot,_incoming.dot(to-_point))
    # Cap both history and work, even in slow motion at a high tick rate.
    if _path.is_empty() or _path[-1].distance_squared_to(to)>.0064:
        _path.append(to)
        if _path.size()>66:
            _path.remove_at(0)
    if visible:
        redraw()

func redraw() -> void:
    _trace.clear_surfaces()
    if _path.size()<2:
        return
    _trace.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,_paint)
    for j in _path.size():
        var u := smoothstep(0.0,46.0,j)
        var side := (_path[mini(j+1,_path.size()-1)]-_path[maxi(0,j-1)]).normalized().cross(Vector3.UP)
        var at := _path[j]+Vector3.UP*.008
        _trace.surface_set_color(Color(BRASS,.68*u))
        _trace.surface_add_vertex(at-side*.021)
        _trace.surface_add_vertex(at+side*.021)
    _trace.surface_end()
    if marked:
        _trace.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,_paint)
        for i in 41:
            var axis := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/40.)
            var at := _point+Vector3.UP*.012
            _trace.surface_set_color(Color(BRASS,1.0-smoothstep(LIFE-.27,LIFE,_age)))
            _trace.surface_add_vertex(at+axis*.159)
            _trace.surface_add_vertex(at+axis*.202)
        _trace.surface_end()
