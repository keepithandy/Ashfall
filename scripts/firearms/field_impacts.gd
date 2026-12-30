extends Node3D
## Trace from the same eye used for world interactions. Physics resolves the
## first surface for each ray. Only the first contact plays a surface sound.
signal practice_hit(target: CharacterBody3D, slot: int, impacts: int)
const Specs = preload("res://scripts/firearms/specs.gd")
const MAX_MARKS := 72
const MAX_POINTS := 32
const RANGE := 90.0
var marks: Array[MeshInstance3D] = []
var _chip := CylinderMesh.new()
var _rng := RandomNumberGenerator.new()
var shots := 0
var contacts := 0
var hits := 0
var pellets := 0
var fired_rays := 0
var struck := 0
var distance := 0.0
var points: Array[Vector2] = []
var diameter := 0.0
var _surface := 0
var _origin := Vector3.ZERO
var _normal := Vector3.UP
var _tangent := Vector3.RIGHT
var _vertical := Vector3.UP

func _ready() -> void:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("151312")
    mat.roughness = 1.0
    _chip.material = mat
    _chip.height = 0.002
    _chip.top_radius = 0.015
    _chip.bottom_radius = 0.018
    _chip.radial_segments = 10

func clear(remove_marks := false) -> void:
    shots = 0
    contacts = 0
    hits = 0
    pellets = 0
    fired_rays = 0
    struck = 0
    distance = 0.0
    points.clear()
    _surface = 0
    diameter = 0.0
    if remove_marks:
        for node in marks:
            if is_instance_valid(node):
                node.queue_free()
        marks.clear()

func trace(slot: int, camera: Camera3D, player: CharacterBody3D, enemy: CharacterBody3D, spread: float) -> Dictionary:
    var origin := camera.global_position
    var space := get_world_3d().direct_space_state
    shots += 1
    contacts = 0
    struck = 0
    distance = 0.0
    pellets = Specs.LOADOUT[slot].pellets
    var first := {}
    var practice := {}
    for i in pellets:
        var offset := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * tan(spread)
        var direction := camera.global_basis * Vector3(offset.x, offset.y, -1).normalized()
        var ray := PhysicsRayQueryParameters3D.create(origin, origin + direction * RANGE, 1, [player.get_rid()])
        ray.hit_from_inside = true
        fired_rays += 1
        var hit := space.intersect_ray(ray)
        if hit.is_empty():
            continue
        var body := hit.collider as Node3D
        var at: Vector3 = hit.position
        var normal: Vector3 = hit.normal
        if body == null:
            continue
        if first.is_empty():
            first = hit
            distance = origin.distance_to(at)
            hits += 1
            var surface_name := String(body.name).to_lower()
            first.steel = body.has_meta("steel") or "metal" in surface_name or "steel" in surface_name
        contacts += 1
        if body == enemy:
            struck += 1
        elif body.is_in_group(&"debug_patrol"):
            practice[body] = practice.get(body,0)+1
        elif not normal.is_zero_approx():
            _mark(body, at, normal)
        if first.collider == body and not normal.is_zero_approx():
            _record(body, at, normal, camera.global_basis.x)
    # Resolve each practice target once, including a spread across several bodies.
    for body in practice: practice_hit.emit(body,slot,practice[body])
    return first

func _mark(body: Node3D, at: Vector3, normal: Vector3) -> void:
    var node: MeshInstance3D
    if marks.size() == MAX_MARKS:
        node = marks.pop_front()
    if not is_instance_valid(node):
        node = MeshInstance3D.new()
        node.mesh = _chip
        node.name = "SurfaceImpact"
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        node.visibility_range_end = 44.0
        body.add_child(node)
    elif node.get_parent() != body:
        node.reparent(body, false)
    node.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, normal.normalized())), at + normal * 0.004)
    marks.append(node)

func _record(body: Node3D, at: Vector3, normal: Vector3, right: Vector3) -> void:
    # A world surface acts as the range paper. Keep the axes fixed until the
    # player switches to another face or starts a group farther along the wall.
    var local := body.to_local(at)
    var face := (body.global_basis.transposed() * normal).normalized()
    var delta := local - _origin
    if _surface != body.get_instance_id() or face.dot(_normal) < 0.94 or absf(delta.dot(_normal)) > 0.09 or delta.length() > 1.0:
        _surface = body.get_instance_id()
        _origin = local
        _normal = face
        var across := body.global_basis.inverse() * right
        _tangent = across.slide(face).normalized()
        if _tangent.is_zero_approx():
            _tangent = Vector3.UP.cross(face).normalized() if absf(face.y) < 0.95 else Vector3.RIGHT
        _vertical = face.cross(_tangent)
        points.clear()
        delta = Vector3.ZERO
    points.append(Vector2(delta.dot(_tangent), -delta.dot(_vertical)))
    if points.size() > MAX_POINTS:
        points.pop_front()
    var longest := 0.0
    for j in points.size():
        for k in j:
            longest = maxf(longest, points[j].distance_squared_to(points[k]))
    diameter = sqrt(longest) * 100.0
