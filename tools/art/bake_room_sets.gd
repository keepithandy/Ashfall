extends SceneTree
## Build reusable local-coordinate furniture arrangements from the 30
## measured blueprints. Only scene references and fitted transforms are saved.
const Layouts = preload("res://tools/art/household/layouts.gd")

func _initialize() -> void:
    var plans := Layouts.blueprints()
    var args := OS.get_cmdline_user_args()
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Layouts.DIR))!=OK:
        quit(1)
        return
    var count := 0
    var furniture := 0
    var searches := 0
    for id: String in plans.keys()+Layouts.CIVIC_SETS.keys():
        if not args.is_empty() and not id in args:
            continue
        var room := Layouts.home(id,plans[id]) if plans.has(id) else Layouts.civic(id)
        var packed := PackedScene.new()
        if packed.pack(room)!=OK or ResourceSaver.save(packed,Layouts.DIR+id+".tscn")!=OK:
            push_error("Cannot write furniture layout "+id)
            room.free()
            quit(1)
            return
        count += 1
        furniture += room.get_node("Furniture").get_child_count()
        searches += room.get_node("Storage").get_child_count()
        room.free()
    print("FURNITURE LAYOUTS ",count," pieces=",furniture+searches," working=",searches)
    quit(0 if count else 1)
