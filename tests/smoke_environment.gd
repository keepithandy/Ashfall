extends SceneTree
## Load and instantiate every reusable scene, including environment generators.
var failures: Array[String] = []
var checked := 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    await _scan("res://scenes")
    _scan_resources("res://assets")
    _check_ground_dressing()
    if checked != 40:
        failures.append("Expected 40 reusable scenes, got " + str(checked))
    print("Environment assets checked: ", checked)
    for failure in failures:
        push_error(failure)
    quit(0 if failures.is_empty() and checked > 0 else 1)

func _scan(folder: String) -> void:
    var dir := DirAccess.open(folder)
    if dir == null:
        failures.append("Missing directory: " + folder)
        return
    for child in dir.get_directories():
        if folder == "res://scenes" and child == "levels":
            continue
        await _scan(folder.path_join(child))
    for file in dir.get_files():
        if not file.ends_with(".tscn"):
            continue
        var path := folder.path_join(file)
        print("Checking scene: ", path)
        var packed := load(path) as PackedScene
        if packed == null:
            failures.append("Unable to load: " + path)
            continue
        var instance := packed.instantiate()
        if instance == null:
            failures.append("Unable to instantiate: " + path)
            continue
        root.add_child(instance)
        if not (instance is MeshInstance3D or instance is MultiMeshInstance3D) and instance.find_children("*", "MeshInstance3D", true, false).is_empty() and instance.find_children("*", "MultiMeshInstance3D", true, false).is_empty():
            failures.append("No generated or authored meshes: " + path)
        await process_frame
        if path=="res://scenes/nature/ashfall_grass_clump.tscn":
            var grass := instance as MeshInstance3D
            for variant in range(4):
                grass.set("variant",variant)
                if grass.mesh==null or grass.mesh.get_aabb().size.y<0.07:
                    failures.append("Grass variant has no valid geometry: "+str(variant))
        if path.get_file() == "ashfall_ground_detail.tscn":
            _check_ground_detail(instance as Node3D)
        root.remove_child(instance)
        await process_frame
        instance.queue_free()
        await process_frame
        checked += 1

func _scan_resources(folder: String) -> void:
    var dir := DirAccess.open(folder)
    if dir == null:
        failures.append("Missing asset directory: " + folder)
        return
    for child in dir.get_directories():
        if child != "source":
            _scan_resources(folder.path_join(child))
    for file in dir.get_files():
        if not file.ends_with(".res"):
            continue
        var path := folder.path_join(file)
        if ResourceLoader.load(path) == null:
            failures.append("Unable to load binary resource: " + path)

func _check_ground_detail(detail: Node3D) -> void:
    for preset in range(14):
        detail.set("preset",preset)
        var visual := detail.get_node_or_null("GroundDetailVisual") as MeshInstance3D
        if visual == null or visual.mesh == null or visual.mesh.get_surface_count() == 0:
            failures.append("Ground detail preset missing geometry: "+str(preset))
        if not detail.find_children("*","CollisionObject3D",true,false).is_empty():
            failures.append("Ground detail unexpectedly added collision")
    for preset in [4,6,7,8,9,10,11,12,13]:
        detail.set("preset",preset)
        var first := detail.get_node_or_null("GroundDetailVisual") as MeshInstance3D
        if first == null:
            continue
        var original: PackedVector3Array = first.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        var seed_value: int = detail.get("placement_seed")
        detail.set("placement_seed",seed_value+1)
        var changed := detail.get_node_or_null("GroundDetailVisual") as MeshInstance3D
        if changed == null or changed.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] == original:
            failures.append("Ground fragment seed did not change geometry")
        detail.set("placement_seed",seed_value)
        var restored := detail.get_node_or_null("GroundDetailVisual") as MeshInstance3D
        if restored == null or restored.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] != original:
            failures.append("Ground fragment seed is not repeatable")
    detail.set("preset",13)
    var mixed := detail.get_node_or_null("GroundDetailVisual") as MeshInstance3D
    if mixed == null or mixed.mesh.get_surface_count() != 5:
        failures.append("Mixed property debris missing material groups")
    detail.set("preset",0)
    detail.position = Vector3(75.0,0.0,120.0)
    detail.set("terrain_mode",1)
    var visual := detail.get_node_or_null("GroundDetailVisual") as MeshInstance3D
    if visual == null:
        failures.append("Crossroads ground detail missing")
        return
    var profile = preload("res://scripts/terrain/crossroads_profile.gd").new()
    var arrays := visual.mesh.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    for vertex in vertices:
        var at := visual.to_global(vertex)
        if absf(at.y-float(profile.surface_height_at(at.x,at.z))-0.025)>0.002:
            failures.append("Ground detail terrain vertex mismatch")
            break
    detail.position = Vector3(300.0,0.0,0.0)
    detail.set("placement_seed",17)
    if detail.has_node("GroundDetailVisual"):
        failures.append("Out-of-bounds terrain detail was generated")

func _check_ground_dressing() -> void:
    var dressing = preload("res://scripts/levels/crossroads_ground_dressing.gd")
    var profile = preload("res://scripts/terrain/crossroads_profile.gd").new()
    var holder := Node3D.new()
    root.add_child(holder)
    var reject := func(_x: float,_z: float,_radius: float) -> bool: return false
    if dressing.build(holder,profile,reject) != 0:
        failures.append("ER-02 dressing ignored clearance callback")
    var layer := holder.get_node("ER02GroundDressing")
    holder.remove_child(layer)
    layer.queue_free()
    var accept := func(_x: float,_z: float,_radius: float) -> bool: return true
    var count: int = dressing.build(holder,profile,accept)
    if count != 20:
        failures.append("ER-02 dressing pilot expected 20 candidates, got "+str(count))
    if dressing.build(holder,profile,accept) != count:
        failures.append("ER-02 dressing is not idempotent")
    if not holder.find_children("*","CollisionObject3D",true,false).is_empty():
        failures.append("ER-02 dressing added gameplay collision")
    root.remove_child(holder)
    holder.queue_free()
