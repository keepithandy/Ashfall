extends SceneTree
## Load and instantiate every reusable scene, including environment generators.
var failures: Array[String] = []
var checked := 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    _scan("res://scenes")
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
        _scan(folder.path_join(child))
    for file in dir.get_files():
        if not file.ends_with(".tscn"):
            continue
        var path := folder.path_join(file)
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
        root.remove_child(instance)
        instance.free()
        checked += 1
