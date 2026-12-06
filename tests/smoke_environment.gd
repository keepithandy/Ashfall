extends SceneTree
## Load and instantiate every reusable scene, including environment generators.
var failures: Array[String] = []
var checked := 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    await _scan("res://scenes")
    _scan_resources("res://assets")
    if checked != 39:
        failures.append("Expected 39 reusable scenes, got " + str(checked))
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
