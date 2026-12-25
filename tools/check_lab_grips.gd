extends SceneTree
## Run with --headless --path . --script res://tools/check_lab_grips.gd after import.
## Uses the actual imported meshes and solved wrist transforms. No save data.
var errors: Array[String] = []
var lab
var model
var checks := 0

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, reason: String) -> void:
    checks += 1
    if not ok:
        errors.append(reason)

func _press(key: Key) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = key
    event.pressed = true
    lab._unhandled_key_input(event)

func _settle(frames := 25) -> void:
    for i in frames:
        await physics_frame

func _check_grip(label: String, left: bool) -> void:
    var root_prop: Node3D = model.equipment_prop
    var prop := root_prop.get_child(0) as Node3D
    var glove := root_prop.get_child(1) as Node3D
    var torch := label == "flashlight"
    _check(root_prop.is_visible_in_tree(), "Prop missing: "+label)
    _check(prop.scene_file_path == ("res://scenes/equipment/flashlight.tscn" if torch else "res://scenes/food/canned_beans.tscn"), "Incorrect prop")
    _check(glove.basis.determinant() < 0.0 if left else glove.basis.determinant() > 0.0, "Wrong handedness")
    _check(prop.global_basis.determinant() > 0.99, "Mirrored prop")
    var mesh := glove.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
    var verts: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var into_prop := prop.global_transform.affine_inverse()*mesh.global_transform
    var pad_hits := [0,0,0,0,0]
    var deepest := 0.0
    var switch_hits := 0
    var body_mesh: CylinderMesh = prop.get_node("Geometry/Body" if torch else "PaperSleeve").mesh
    var radius := body_mesh.top_radius
    var ring: MeshInstance3D = prop.get_node("Geometry/GripRing0") if torch else null
    for vertex in verts:
        var pt := into_prop*vertex
        var axis := pt.z if torch else pt.y
        if absf(axis) > (0.057 if torch else 0.045):
            continue
        var radial := Vector2(pt.x,pt.y if torch else pt.z).length()
        var surface := radius
        if torch:
            if absf(wrapf(axis-ring.position.z,-0.007,0.007)) <= ring.mesh.height*0.5:
                surface = ring.mesh.top_radius
            if absf(pt.x)<0.0095 and absf(axis+0.035)<0.013 and pt.y>0.02:
                surface = 0.0315
                radial = pt.y
                if absf(radial-surface)<0.001:
                    switch_hits += 1
        deepest = maxf(deepest,surface-radial)
        if absf(radial-surface)>0.0008:
            continue
        # Four separated bands along the wrapping side and opposing thumb pad.
        if vertex.x < 0 and vertex.z < 0:
            for i in 4:
                if absf(vertex.y-(0.030-0.020*i)) < 0.009:
                    pad_hits[i] += 1
        if vertex.z>0.015 and vertex.x<0 and vertex.y>0.012:
            pad_hits[4] += 1
    print(label, " left=",left," contact samples ", pad_hits, " deepest mm ",deepest*1000," switch samples ",switch_hits)
    _check(pad_hits.min()>0,"Missing finger contact: "+label)
    _check(deepest < 0.001,"Excess penetration: "+label)
    if torch:
        _check(switch_hits>0,"Thumb does not touch switch")
        var emitter := prop.get_node("Emitter") as SpotLight3D
        _check(emitter.is_visible_in_tree() and emitter.light_energy>0,"Beam disabled")
        _check(emitter.global_basis.z.dot(prop.global_basis.z)>0.999,"Beam misaligned")
        _check(prop.get_node("WorldCollision").collision_layer==0,"Held collision active")
    else:
        _check(root_prop.find_children("*","SpotLight3D",true,false).is_empty(),"Unexpected light on tin")

func _run() -> void:
    lab = load("res://dev/labs/equipment/equipment.tscn").instantiate()
    root.add_child(lab)
    model = lab.presentation
    await _settle()
    lab.player.toggle_flashlight()
    await _settle(2)
    for left in [false,true]:
        if left:
            _press(KEY_H)
            await _settle()
        for label in ["flashlight","canned_beans"]:
            _check(model.equipment.item()==label,"Cycle mismatch")
            _check_grip(label,left)
            _check(lab.beam.light_energy==0.0,"Controller beam leaked")
            lab.set_physics_process(false)
            var initial: Transform3D = model.equipment_prop.get_child(1).transform
            for i in 64:
                await physics_frame
                model.inspect_item = i < 20
                model.update_pose(1.0/60,lab.camera,lab.beam,Vector3(0,0,-4),i<34 or i>42,i>=48,false,i>=20 and i<34)
                var rig: Skeleton3D = model.rig
                var hand := rig.find_bone("hand_l" if left else "hand_r")
                var at := rig.to_global(rig.get_bone_global_pose(hand).origin)
                _check(at.distance_to(model.cuff.global_position)<0.0002,"Wrist detached")
                _check(model.equipment_prop.get_child(1).transform.is_equal_approx(initial),"Grip slipped")
            lab.set_physics_process(true)
            _press(KEY_G)
            await _settle()
    _press(KEY_J)
    await _settle(2)
    _check(not model.equipment_prop.visible and model.equipment_prop.get_child_count()==0,"Detach retained equipment")
    _press(KEY_G)
    await _settle()
    _check(model.equipment.item()=="flashlight","Reattach failed")
    var spawn: Vector3 = lab.player.position
    _press(KEY_2)
    await _settle(8)
    _check(model.left_clearance<0.95,"No wall retraction")
    _press(KEY_1)
    _check(lab.player.position.distance_to(spawn)<0.1,"Bench reset missed start")
    await _settle(45)
    _check(model.left_clearance>0.99,"Clearance did not recover")
    print("Grip checks: ",checks,", failures: ",errors.size())
    for message in errors.slice(0,10):
        push_error(message)
    quit(0 if errors.is_empty() else 1)
