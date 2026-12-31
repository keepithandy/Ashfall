extends SceneTree
## Load tracked Godot sources without invoking editor tools or SceneTree entry points.
const Exporter = preload("res://dev/blender/ground_clutter/export.gd")

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() != 2 or OS.get_user_data_dir().simplify_path() != args[1].simplify_path():
        push_error("DEBUG-01 needs isolated user data and a resource list")
        quit(1)
        return
    var paths := FileAccess.get_file_as_string(args[0]).split("\n", false)
    var failures := 0
    for path in paths:
        var item := load("res://" + path)
        if item == null or (item is GDScript and not item.can_instantiate() and not item.is_abstract()):
            push_error("Failed to load " + path)
            failures += 1
    # The literal resource audit cannot resolve the Blender exporter's dynamic paths.
    for folder: String in Exporter.SOURCES:
        for key: String in Exporter.SOURCES[folder]:
            var path := Exporter.scene_path(folder, key)
            if not paths.has(path.trim_prefix("res://")) or not load(path) is PackedScene:
                push_error("Missing or invalid export scene " + path)
                failures += 1
    print("DEBUG-01 resources=", paths.size(), " failures=", failures)
    quit(1 if failures or paths.is_empty() else 0)
