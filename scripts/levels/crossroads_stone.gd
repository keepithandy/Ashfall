extends CharacterBody3D
## A thrown field stone. The same mesh travels from the left grip into the
## world, then settles after contact. Only the first impact attracts attention.
const ARMS = preload("res://scripts/player/crossroads_arms.gd")
const RADIUS := 0.038
const RELEASE := 0.19
const FOLLOW_THROUGH := 0.18
const HAND_TIME := RELEASE + FOLLOW_THROUGH
const GRAVITY := Vector3.DOWN * 9.8
const SPEED := 12.0

signal landed(at: Vector3)
var _arm: Node3D
var _cuff: MeshInstance3D
var _rock: MeshInstance3D
var _target: Vector3
var _camera: Camera3D
var _elapsed := 0.0
var _resting := false
var _released := false
var _contact := false
var _follow := false
var _probe := PhysicsShapeQueryParameters3D.new()

func setup(view: Camera3D, target: Vector3, actor: CharacterBody3D, enemy: CharacterBody3D, reduced: bool) -> void:
    name = "ThrownStone"
    _camera = view
    _target = target
    # Sweep against the world without blocking actors or interaction rays.
    collision_layer = 0
    collision_mask = 1
    add_collision_exception_with(enemy)
    var sphere := SphereShape3D.new()
    sphere.radius = RADIUS
    var collider := CollisionShape3D.new()
    collider.shape = sphere
    add_child(collider)
    _probe.shape = sphere
    _probe.collision_mask = 1
    _probe.exclude = [actor.get_rid(), enemy.get_rid()]
    _rock = MeshInstance3D.new()
    _rock.name = "Pebble"
    _rock.mesh = _pebble()
    add_child(_rock)
    # The hand follows the eye through the release, independently of the
    # projectile. The reusable food grip fits the 76 mm field stone.
    _arm = Node3D.new()
    _arm.top_level = true
    add_child(_arm)
    var glove := ARMS.GRIP.hand(1)
    glove.basis = Basis.FLIP_X
    _arm.add_child(glove)
    _cuff = ARMS.GRIP.sleeve()
    _cuff.position = glove.transform * ARMS.GRIP.Equipment.WRISTS[1]
    _arm.add_child(_cuff)
    ARMS.prepare_visual(_arm)
    _follow = not reduced
    _elapsed = RELEASE if reduced else 0.0
    _pose(0.0)

# A faceted, uneven river stone with a lighter quartz seam.
func _pebble() -> ArrayMesh:
    var sphere := SphereMesh.new()
    sphere.radial_segments = 12
    sphere.rings = 7
    var arrays := sphere.get_mesh_arrays()
    var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    var mesh := SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    mesh.set_smooth_group(-1)
    for index in indices:
        var p := points[index].normalized()
        var grain := sin(9.0*p.x + 5.0*p.y)*cos(6.0*p.z)
        var tone := Color("#aaa08b").lightened(0.09*grain)
        if absf(p.y + p.x*0.4 + 0.2)<0.12:
            tone = Color("#dbceaf")
        mesh.set_color(tone)
        mesh.add_vertex(p * Vector3(1.10,0.84,0.96) * RADIUS * (1.0 + grain*0.09))
    mesh.generate_normals()
    var stone := StandardMaterial3D.new()
    stone.vertex_color_use_as_albedo = true
    stone.vertex_color_is_srgb = true
    stone.roughness = 0.96
    mesh.set_material(stone)
    return mesh.commit()

func _pose(t: float) -> void:
    var lens := tan(deg_to_rad(_camera.fov*0.5))/tan(deg_to_rad(39.0))
    var grip := Vector3(-0.30,-0.31,-0.28).bezier_interpolate(
        Vector3(-0.31,-0.012,-0.31), Vector3(-0.19,0.045,-0.33), Vector3(-0.12,-0.04,-0.47),t)
    var after := clampf((_elapsed-RELEASE)/FOLLOW_THROUGH,0.0,1.0)
    grip += Vector3(0.045,-0.41,0.12)*after*after
    var hand := _camera.to_global(grip*Vector3(lens,lens,1.0))
    # Retract the release point beside a jamb instead of throwing through it.
    _probe.transform = Transform3D(Basis.IDENTITY,_camera.global_position)
    _probe.motion = hand-_camera.global_position
    var sweep := get_world_3d().direct_space_state.cast_motion(_probe)
    var room := sweep[0] if not sweep.is_empty() else 1.0
    hand = _camera.global_position + _probe.motion*room
    _arm.global_transform = Transform3D(_camera.global_basis*Basis(Vector3.RIGHT,0.24-0.46*t),hand)
    var axis := (_camera.to_global(Vector3(-0.38*lens,-0.42*lens,-0.08))-_cuff.global_position).normalized()
    _arm.visible = _follow and room>0.65 and after<1.0
    _cuff.global_basis = Basis(Quaternion(Vector3.UP,axis))
    if not _released:
        global_position = hand
        _rock.visible = room>0.65
        _rock.layers = ARMS.ARM_LAYER

func advance(delta: float) -> void:
    _elapsed += delta
    if _elapsed >= 6.0:
        queue_free()
        return
    if _resting:
        return
    if not _released or _arm.visible:
        _pose(minf(1.0,_elapsed/RELEASE))
    if not _released:
        if _elapsed < RELEASE:
            return
        _released = true
        _rock.layers = 1
        _rock.visible = true
        var offset := _target-global_position
        var duration := clampf(offset.length()/SPEED,0.12,1.05)
        velocity = offset/duration-GRAVITY*(duration*0.5)
    _rock.rotate_object_local(Vector3(1,0.3,0.7).normalized(),delta*minf(17.0,velocity.length()*2.0))
    var hit := move_and_collide(velocity*delta + GRAVITY*(delta*delta*0.5))
    velocity += GRAVITY*delta
    if hit == null:
        return
    if not _contact:
        _contact = true
        landed.emit(hit.get_position())
    velocity = velocity.bounce(hit.get_normal())*0.24
    if velocity.length()<0.6 and hit.get_normal().y>0.55:
        _resting = true
        _arm.hide()
