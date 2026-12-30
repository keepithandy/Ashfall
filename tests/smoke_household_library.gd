extends SceneTree
## Drop each piece into an empty world. Nothing in this test instantiates
## Crossroads. Confirm floor pivots, scene independence and movable parts.
const Library = preload("res://tools/art/household/collection.gd")
const Meta = preload("res://scripts/levels/crossroads_metadata.gd")
const SLIDERS := ["washbasin","dresser","wardrobe","chest","shelf_drawer","boot_bench","hall_drawer"]
var errors: Array[String] = []
var count := 0
var physics := 0
var slides := 0

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool,message: String) -> bool:
    if not ok:
        errors.append(message)
        push_error(message)
    return ok

func _run() -> void:
    var lot := Node3D.new()
    root.add_child(lot)
    for id: String in Library.CUTS:
        var scene := ResourceLoader.load(Library.FOLDER+id+".scn") as PackedScene
        if not _check(scene!=null,id+" scene missing"):
            continue
        var piece := scene.instantiate() as Node3D
        piece.position = Vector3(count%7,0,count/7)*4.
        piece.rotation.y = count*.437
        lot.add_child(piece)
        for n: Node in piece.find_children("*","",true,false):
            _check(n.get_script()==null and not Meta.has_target(n),id+" inherited a gameplay binding")
        var visible_faces := 0
        var bounds := AABB()
        for part: MeshInstance3D in piece.find_children("*","MeshInstance3D",true,false):
            if part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
                continue
            var t := piece.global_transform.affine_inverse()*part.global_transform
            var box := t*part.get_aabb()
            bounds = box if bounds.size.is_zero_approx() else bounds.merge(box)
            visible_faces += part.mesh.get_faces().size()/3
            for i in part.mesh.get_surface_count():
                var mat := part.mesh.surface_get_material(i) as StandardMaterial3D
                _check(mat!=null and not mat.ao_on_uv2,id+" retains a room lightmap")
        _check(visible_faces>0 and bounds.size.is_finite() and bounds.size.length()<4.5,id+" empty or escaped bounds "+str(bounds))
        if id=="coat_rail":
            _check(bounds.position.y> -1.32 and bounds.size.y<1.54,"Coat rail retains bench debris")
        var foot: Vector3 = piece.get_meta("footprint")
        var solid := foot.y>0
        _check(piece.has_node("Contact")==solid,id+" collision role")
        if solid:
            if id=="double_bed":
                _check(is_equal_approx(foot.x,1.5) and absf(bounds.size.x-foot.x)<.027,"Double bed width")
            # The basin's trap returns to the wall above the tiles. Its
            # placement origin is the floor directly below the basin.
            var bottom := .376 if id=="washbasin" else 0.0
            _check(absf(bounds.position.y-bottom)<.048 and absf(bounds.get_center().x)<.27 and absf(bounds.get_center().z)<.27,
                id+" off-centre floor pivot "+str(bounds))
        if _check(piece.has_node("Slide")==SLIDERS.has(id),id+" wrong cabinet rig") and piece.has_node("Slide"):
            var other := scene.instantiate() as Node3D
            var delta: Vector3 = piece.get_meta("travel")
            var slot: Vector3 = piece.get_meta("clearance")
            var slide := piece.get_node("Slide") as Node3D
            _check(delta.length()>.1 and slot.x>0 and slot.y>0 and slot.z>0 and slide.get_child_count()>0,id+" unusable travel")
            slide.position += delta
            _check(other.get_node("Slide").position.is_zero_approx(),id+" shared motion state")
            slide.position -= delta
            other.free()
            slides += 1
        count += 1
    await physics_frame
    await physics_frame
    for piece: Node3D in lot.get_children():
        if not piece.has_node("Contact"):
            continue
        var contact := piece.get_node("Contact") as StaticBody3D
        for hit: CollisionShape3D in contact.get_children():
            var point := PhysicsPointQueryParameters3D.new()
            point.position = hit.global_position
            point.collision_mask = 1
            var matches := false
            for record in piece.get_world_3d().direct_space_state.intersect_point(point,16):
                if record.collider==contact and contact.shape_owner_get_owner(contact.shape_find_owner(record.shape))==hit:
                    matches = true
                    break
            _check(matches,str(piece.name)+" missing "+str(hit.name))
            physics += 1
    _check(count==Library.CUTS.size() and slides==SLIDERS.size() and physics>25,"Incomplete collection")
    print("HOUSEHOLD_LIBRARY pieces=",count," contacts=",physics," moving=",slides)
    lot.queue_free()
    await process_frame
    await physics_frame
    print("HOUSEHOLD_LIBRARY: ","PASS" if errors.is_empty() else "FAIL")
    quit(0 if errors.is_empty() else 1)
