extends SceneTree
## Blank-map integration test. Run with --headless --script res://tests/smoke_barns.gd
## or supply a relocated library with -- --library=res://ashfall_barns/
const ASSETS := {
    "threshing_barn": [Vector2(15.8, 9.4), 3.76, "soil"],
    "cattle_byre": [Vector2(18.3, 8.4), 3.24, "concrete"],
    "thatched_barn": [Vector2(13.2, 8.2), 3.32, "soil"],
    "hay_barn": [Vector2(16.4, 10.0), 4.05, "wood"]
}
var passed := 0
var failed := 0
var crossings := 0

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, message: String) -> void:
    if ok:
        passed += 1
    else:
        failed += 1
        push_error(message)

func _run() -> void:
    var folder := "res://scenes/buildings/barns/"
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--library="):
            folder = arg.trim_prefix("--library=")
    var level := Node3D.new()
    level.name = "BlankTestMap"
    root.add_child(level)
    var rows: Array[Array] = []
    for key: String in ASSETS:
        var path := folder.path_join(key + ".scn")
        var model := load(path) as PackedScene
        _check(model != null, key + " resource")
        if not model:
            continue
        var pair := []
        for copy in 2:
            var node := model.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
            _check(node.transform.is_equal_approx(Transform3D.IDENTITY), key + " origin")
            node.name = key + str(copy)
            node.position = Vector3(rows.size()*42.3 - 60.0, 3.4 + copy*1.7, -17.0 + 54.0*copy)
            node.rotation.y = rows.size()*0.88 + copy*1.456
            level.add_child(node)
            node.owner = level
            _check(node.scene_file_path == path and not node.has_node("SiteGrade") and
                not node.has_meta("parcel") and not node.has_meta("farm_name"), key + " independent")
            pair.append(node)
        rows.append(pair)
        var a: Node3D = pair[0]
        var b: Node3D = pair[1]
        _check(a.get_node("StructureMesh").mesh == b.get_node("StructureMesh").mesh, key + " shared geometry")
        _check(a.get_node("Structure/Shell").shape == b.get_node("Structure/Shell").shape, key + " shared collision")
        var far := a.get_node("DistantShell") as MeshInstance3D
        var shell := a.get_node("StructureMesh") as MeshInstance3D
        _check(far.mesh.get_surface_count() == 1 and far.mesh.get_faces().size() < shell.mesh.get_faces().size()*0.25
            and shell.get_node(shell.visibility_parent) == far and far.visibility_range_begin > 140.0, key + " distance model")
        a.set("wall_ivy", false)
        a.set("loose_debris", false)
        a.set("weathering", 0.91)
        a.set("wear_pattern", 37)
        a.set("wetness", 0.83)
        for label: String in ["OldRunners", "UnderTheHoles"]:
            for suffix: String in ["", "Shadow"]:
                var target := NodePath(label + suffix)
                _check(not a.get_node(target).visible and b.get_node(target).visible, key + " local visibility " + str(target))
        _check(b.get("wear_pattern") == 0 and b.get("wetness") == -1.0 and
            is_equal_approx(b.get("weathering"), 0.63), key + " original finish")
        if DisplayServer.get_name() != "headless":
            for i in 2:
                var desired := Vector4(37, 0.91, 0.83, 0) if i==0 else Vector4(0, 0.63, -1.0, 0)
                for part: String in ["StructureMesh", "DistantShell", "Implements"]:
                    var rendered = pair[i].get_node(part).get_instance_shader_parameter(&"barn_variation")
                    _check(rendered is Vector4 and desired.is_equal_approx(rendered), key + " GPU variation on " + part)
    await physics_frame
    await physics_frame
    for i in rows.size():
        var key: String = ASSETS.keys()[i]
        for node: Node3D in rows[i]:
            _probe(node, key)
        print("  ", key, " 2 placements tested")
    # Re-open a packed map as well. Overrides belong on the instance root.
    var packed := PackedScene.new()
    _check(packed.pack(level) == OK, "save map with overrides")
    var reopened := packed.instantiate()
    level.free()
    root.add_child(reopened)
    for key: String in ASSETS:
        var a := reopened.get_node_or_null(NodePath(key + "0"))
        var b := reopened.get_node_or_null(NodePath(key + "1"))
        _check(a != null and b != null and a.get("wear_pattern") == 37 and b.get("wear_pattern") == 0
            and not a.get_node("OldRunners").visible and b.get_node("OldRunners").visible,
            key + " persistence")
    reopened.free()
    print("BARN LIBRARY ", rows.size(), " models / ", 2*rows.size(), " placements / ", crossings,
        " doorway crossings / ", passed, " passed / ", failed, " failed")
    quit(0 if failed == 0 and rows.size() == 4 else 1)

func _probe(node: Node3D, key: String) -> void:
    var label := str(node.name)
    var dims: Vector2 = ASSETS[key][0]
    var door := Vector3.BACK*dims.y*0.5
    _check(node.get_meta("interior_size") == dims and node.get_meta("floor_sound") == ASSETS[key][2]
        and is_equal_approx(node.get_meta("entry_opening"), ASSETS[key][1]), label + " size and floor")
    _check(node.get_node("Doorway").position.is_equal_approx(door) and node.get_meta("entry_local").is_equal_approx(door)
        and node.get_node("Approach").position.z > door.z and node.get_node("Inside").position.z < door.z,
        label + " markers")
    var space := node.get_world_3d().direct_space_state
    var body := node.get_node("Structure") as StaticBody3D
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.31
    capsule.height = 1.84
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = capsule
    query.margin = 0.01
    query.collision_mask = 1
    for offset: float in [-0.62, 0.0, 0.62]:
        var origin := Vector3(offset, 0.977, 0.0)
        var outside: Vector3 = node.get_node("Approach").position + origin
        var inside: Vector3 = node.get_node("Inside").position + origin
        for route: Array in [[outside, inside], [inside, outside]]:
            query.transform = node.global_transform * Transform3D(Basis.IDENTITY, route[0])
            query.motion = node.global_basis * (route[1] - route[0])
            var hit := space.cast_motion(query)
            var clear := hit.size()==2 and hit[0] > 0.999
            if clear:
                crossings += 1
            _check(clear, label + " doorway " + str(offset))
    for local: Vector3 in [door - Vector3.BACK*0.21, Vector3.ZERO]:
        var floor_hit := _ray(node, local + Vector3.UP*0.72, local - Vector3.UP*0.15)
        _check(floor_hit.get("collider") == body and absf(node.to_local(floor_hit.position).y) < 0.016,
            label + " walkable floor")
    var roof_hits := 0
    for x: float in [-0.33, 0.0, 0.33]:
        var point := Vector3(x*dims.x, 0, 0)
        if _ray(node, point + Vector3.UP*10, point + Vector3.UP*2).get("collider") == body:
            roof_hits += 1
    _check(roof_hits >= 2, label + " roof")
    if key == "hay_barn":
        var lift := Vector3(-dims.x*0.5, 5.237, 0.0)
        _check(_ray(node, lift - Vector3.RIGHT*1.1, lift + Vector3.RIGHT*1.4).is_empty(), label + " open loft")

func _ray(node: Node3D, a: Vector3, b: Vector3) -> Dictionary:
    return node.get_world_3d().direct_space_state.intersect_ray(
        PhysicsRayQueryParameters3D.create(node.to_global(a), node.to_global(b), 1))
