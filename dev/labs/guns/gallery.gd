extends Node3D
## The paper faces and gongs are the colliders used by every round, including buckshot.
const Paper = preload("res://dev/labs/guns/paper.gdshader")
const CARDS := [Vector3(-2.45, 1.66, -7), Vector3(0, 1.66, -12), Vector3(6, 1.66, -24)]
const PLATE := Vector3(4.8, 1.5, -8)
const MAX_MARKS := 160

var marks: Array[MeshInstance3D] = []
var gong := AnimatableBody3D.new()
var swing_speed := 0.0
var paper := ShaderMaterial.new()
var dark := _paint("222c2b")
var orange := _paint("dc5726")
var mark_mesh := CylinderMesh.new()

func _paint(tint: String) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(tint)
    mat.roughness = 0.83
    return mat

func _ready() -> void:
    paper.shader = Paper
    mark_mesh.top_radius = 0.013
    mark_mesh.bottom_radius = 0.018
    mark_mesh.height = 0.004
    mark_mesh.radial_segments = 9
    mark_mesh.material = _paint("16120e")
    mark_mesh.rings = 1
    var wall := _paint("383f43")
    var floor_body := StaticBody3D.new()
    var floor_shape := CollisionShape3D.new()
    floor_shape.shape = WorldBoundaryShape3D.new()
    floor_body.add_child(floor_shape)
    add_child(floor_body)
    _box(Vector3(0, 4, -27), Vector3(18, 8, 0.2), wall, false)
    _box(Vector3(0, 4, 5), Vector3(18, 8, 0.2), wall, false)
    for x in [-9, 9]:
        _box(Vector3(x, 4, -11), Vector3(0.2, 8, 32), wall, false)
    for pos in CARDS:
        _card(pos)
    _gong(PLATE)

func _mesh(parent: Node3D, shape: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    item.mesh = shape
    item.material_override = mat
    parent.add_child(item)
    item.position = pos
    return item

func _box(pos: Vector3, size: Vector3, mat: Material, casts_shadow := true) -> Node3D:
    var box := BoxMesh.new()
    box.size = size
    var body := StaticBody3D.new()
    add_child(body)
    body.position = pos
    var surface := _mesh(body, box, Vector3.ZERO, mat)
    if not casts_shadow:
        surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var collider := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collider.shape = shape
    body.add_child(collider)
    return body

func _card(pos: Vector3) -> void:
    var board := _box(pos + Vector3.FORWARD * 0.021, Vector3(1, 1.18, 0.042), dark)
    board.set_meta("paper", int(-pos.z))
    var face := QuadMesh.new()
    face.size = Vector2(1, 1.18)
    _mesh(board, face, Vector3.BACK * 0.028, paper)
    _box(Vector3(pos.x, 0.55, pos.z - 0.04), Vector3(0.075, 1.1, 0.075), dark)
    var label := Label3D.new()
    label.text = "%d m" % int(-pos.z)
    label.font_size = 72
    label.pixel_size = 0.0038 * (-pos.z / 7.0)
    label.modulate = Color("dddcd1")
    label.outline_size = 3
    add_child(label)
    label.position = pos + Vector3.UP * (0.59 + 56.0 * label.pixel_size)

func _gong(pos: Vector3) -> void:
    # Swing the collider, face and impact marks together around the stand.
    _box(Vector3(pos.x - 0.48, 1.2, pos.z), Vector3(0.055, 2.4, 0.055), dark)
    _box(Vector3(pos.x - 0.17, 2.4, pos.z), Vector3(0.68, 0.055, 0.055), dark)
    gong.sync_to_physics = false
    add_child(gong)
    gong.position = Vector3(pos.x, 2.4, pos.z)
    var drop := pos - gong.position
    gong.set_meta("steel", true)
    var strap := BoxMesh.new()
    strap.size = Vector3(0.044, -drop.y, 0.015)
    _mesh(gong, strap, drop * 0.5, dark)
    var disc := CylinderMesh.new()
    disc.top_radius = 0.34
    disc.bottom_radius = 0.34
    disc.height = 0.04
    _mesh(gong, disc, drop, orange).rotation.x = PI / 2
    var shape := CylinderShape3D.new()
    shape.radius = disc.top_radius
    shape.height = disc.height
    var collision := CollisionShape3D.new()
    collision.shape = shape
    gong.add_child(collision)
    collision.rotation.x = PI / 2
    collision.position = drop

func _physics_process(delta: float) -> void:
    swing_speed += (-gong.rotation.x * 45.0 - swing_speed * 3.4) * delta
    gong.rotation.x += swing_speed * delta

func mark(hit: Dictionary) -> void:
    var body: Node3D = hit.collider
    if body == gong:
        swing_speed = minf(6.0, swing_speed + 3.6)
    if marks.size() >= MAX_MARKS:
        marks.pop_front().queue_free()
    var dot_mark := MeshInstance3D.new()
    dot_mark.mesh = mark_mesh
    dot_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    body.add_child(dot_mark)
    dot_mark.global_position = hit.position + hit.normal * (0.009 if body.has_meta("paper") else 0.003)
    dot_mark.global_basis = Basis(Quaternion(Vector3.UP, hit.normal))
    marks.append(dot_mark)

func clear_marks() -> void:
    for dot_mark in marks:
        dot_mark.queue_free()
    marks.clear()
