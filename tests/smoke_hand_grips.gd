extends SceneTree
## Run headless. The player rig is constructed in memory, never added to a level.
const PlayerRig = preload("res://scripts/player/player_rig.gd")
const Grip = preload("res://scripts/equipment/hand_grip.gd")
const RifleGrips = preload("res://scripts/equipment/rifle_grips.gd")
var errors := 0
var max_error := 0.0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, problem: String) -> void:
    if not ok:
        errors += 1
        if errors<8:
            push_error(problem)

func _test(rig: Skeleton3D, wrist: int, contact: Grip.Contact) -> void:
    var hand := Grip.new()
    if not hand.bind(rig,wrist,contact.left):
        check(false,"unbound hand")
        return
    var pose := hand.prepare(contact)
    var prop := Transform3D(Basis.from_euler(Vector3(0.33,-0.5,0.91)),Vector3(-0.04,1.23,-0.36))
    var socket := contact.target(prop)
    var mesh_wrist := Transform3D(Basis(Vector3.RIGHT,0.36),Vector3(.061,-.042,.023))
    check((contact.mount(prop,mesh_wrist)*mesh_wrist).is_equal_approx(socket),"viewmodel socket")
    rig.set_bone_global_pose(wrist,socket)
    hand.apply(pose,1.0)
    rig.force_update_all_bone_transforms()
    var suffix := "_l" if contact.left else "_r"
    for i in 5:
        for joint in 3:
            var id := rig.find_bone("%s_%d%s"%[Grip.DIGITS[i],joint+1,suffix])
            var current := rig.get_bone_global_pose(id)
            var expected := prop*contact.points[i*4+joint]
            max_error = maxf(max_error,current.origin.distance_to(expected))
            check(current.is_finite() and current.origin.distance_to(expected)<0.0001,"finger off grip")
    var last := rig.find_bone("middle_3"+suffix)
    var wrapped := rig.get_bone_pose_rotation(last)
    hand.apply(pose,0.0,0.0,1.0)
    check(wrapped.angle_to(rig.get_bone_pose_rotation(last))>.065,"fingertip locked during approach")
    hand.apply(null,0.0)
    var before := rig.get_bone_pose(rig.find_bone("index_2"+suffix))
    hand.apply(pose,0.5)
    check(not before.is_equal_approx(rig.get_bone_pose(rig.find_bone("index_2"+suffix))),"no finger flexion")
    hand.apply(pose,1.0)
    hand.apply(pose,0.0)
    check(before.is_equal_approx(rig.get_bone_pose(rig.find_bone("index_2"+suffix))),"release drift")
    hand.unbind()

# Use the existing player solver for reach, leaving bone translations alone.
# Then switch back to a rotation-only item and check all fifteen joints.
func _player_swap(lab: Node3D, player: PlayerRig, grips: RifleGrips) -> void:
    var hand := Grip.new()
    var previous: Grip.Pose
    player.position = Vector3(3.14,.07,-1.4)
    player.rotation.y = .71
    for contact: Grip.Contact in [grips.stock,grips.support,grips.shoulder]:
        var left := contact.left
        var suffix := "_l" if left else "_r"
        var wrist := player.find_bone("hand"+suffix)
        var kit = lab.patrol.kit
        kit.motion.time = .62 if contact==grips.shoulder else kit.motion.DURATION
        lab.patrol.sync_pose(0.0)
        var socket := contact.target(player.global_transform*kit.rifle.transform)
        var pole: Vector3 = player.get_bone_global_pose(player.find_bone("upper_arm"+suffix)).origin
        pole += kit.motion.poles[0 if left else 1]
        var gap := player.solve_hand(left,socket.origin,player.to_global(pole))
        check(gap<.0001,"player reach error in metres %s"%gap)
        player.apply_grip(left,"flashlight")
        var saved: Array[Transform3D] = []
        for i in player.get_bone_count():
            saved.append(player.get_bone_pose(i))
        check(hand.bind(player,wrist,left),"player rebind")
        if previous!=null:
            hand.apply(previous,1.0)
            for i in saved.size():
                check(saved[i].is_equal_approx(player.get_bone_pose(i)),"stale item pose")
        hand.orient_wrist(player.global_transform.affine_inverse()*socket)
        previous = hand.prepare(contact)
        hand.apply(previous,1.0)
        var index := player.find_bone("index_1"+suffix)
        var point := player.to_global(player.get_bone_global_pose(index).origin)
        var desired: Vector3 = player.global_transform*kit.rifle.transform*contact.points[4]
        check(point.distance_to(desired)<.0001,"player knuckle under rotated world transform")
        hand.unbind()
        for i in saved.size():
            check(saved[i].is_equal_approx(player.get_bone_pose(i)),"item swap changed "+player.get_bone_name(i))
    check(not hand.bind(player,-1,false) and not hand.is_bound(),"invalid wrist accepted")
    hand.apply(previous,1.0)

# A wrist can be perfectly aligned while the palm passes through the wood.
# Skin the actual hand vertices at the catch and release. The inset volumes
# allow a little pressure at the surface without letting fingers pass through.
func _skin_clearance(lab: Node3D) -> void:
    var model: MeshInstance3D = lab.patrol.rig.get_node("Uniform")
    var rig: Skeleton3D = lab.patrol.rig
    var kit = lab.patrol.kit
    var mesh: ArrayMesh = model.mesh
    var surfaces: Array[Array] = []
    for label in ["Face and hands","Wool"]:
        var id := mesh.surface_find_by_name(label)
        if id<0:
            check(false,"missing patrol surface "+label)
            return
        surfaces.append(mesh.surface_get_arrays(id))
    var carrier := rig.get_node_or_null("PatrolVest") as MeshInstance3D
    if carrier == null or carrier.mesh == null:
        check(false,"missing fitted patrol vest")
        return
    check(mesh.surface_find_by_name("Vest") < 0,"legacy vest still equipped")
    check(carrier.skin == model.skin and carrier.get_node(carrier.skeleton) == rig,"vest skin binding")
    check(carrier.mesh.get_surface_count() > 0,"empty patrol vest")
    for i in carrier.mesh.get_surface_count():
        surfaces.append(carrier.mesh.surface_get_arrays(i))
    var skin := model.skin
    var stock := AABB(Vector3(-.015,-.066,.032),Vector3(.030,.039,.027))
    var fore := AABB(Vector3(-.014,-.026,-.373),Vector3(.028,.019,.20))
    var bolt := Vector3(.050,-.032,.010)
    var butt := AABB(Vector3(-.018,-.095,.257),Vector3(.036,.052,.047))
    var frames := [30,34,38,49,55,58,61,64,67,70,75,79,81,82,83,84,86,90,93,97,102,117,120,121,122,123,124,127,131,136,140,145]
    for frame in frames:
        kit.motion.time = frame/60.0
        lab.patrol.sync_pose(0.0)
        rig.force_update_all_bone_transforms()
        var skin_to_prop: Array[Transform3D] = []
        var inv: Transform3D = kit.rifle.transform.affine_inverse()
        for i in skin.get_bind_count():
            var pose := rig.get_bone_global_pose(skin.get_bind_bone(i))
            skin_to_prop.append(inv*pose*skin.get_bind_pose(i))
        for surface in surfaces:
            var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
            var indices: PackedInt32Array = surface[Mesh.ARRAY_BONES]
            var weights: PackedFloat32Array = surface[Mesh.ARRAY_WEIGHTS]
            for i in vertices.size():
                var point := Vector3.ZERO
                for k in range(i*4,i*4+4):
                    if weights[k]>0.0:
                        point += (skin_to_prop[indices[k]]*vertices[i])*weights[k]
                if absf(point.x)>.065:
                    continue
                var barrel := point.z<-.41 and point.z>-.725 and Vector2(point.x,point.y).length_squared()<.006*.006
                if barrel or butt.has_point(point) or stock.has_point(point) or fore.has_point(point) or point.distance_squared_to(bolt)<.009*.009:
                    check(false,"skin inside rifle at frame %s, point %s"%[frame,point])
                    break


func _run() -> void:
    var lab = load("res://dev/labs/threat/threat.tscn").instantiate()
    root.add_child(lab)
    lab.set_physics_process(false)
    _skin_clearance(lab)
    var player := PlayerRig.new()
    root.add_child(player)
    player.build()
    player.force_update_all_bone_transforms()
    var grips := RifleGrips.new()
    _player_swap(lab,player,grips)
    for contact: Grip.Contact in [grips.stock,grips.support,grips.shoulder]:
        _test(lab.patrol.rig,lab.patrol.joints.HandL if contact.left else lab.patrol.joints.HandR,contact)
        _test(player,player.find_bone("hand_l" if contact.left else "hand_r"),contact)
    player.free()
    lab.free()
    print("Hand grips / two rigs / three contacts / max joint error mm ",max_error*1000," / failures ",errors)
    quit(int(errors>0))
