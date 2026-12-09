extends SceneTree
## Explicit authoring command; writes only to user://natural_authoring_preview.
const BUILDER = preload("res://scripts/authoring/natural_prop_builder.gd")
const OUTPUT := "user://natural_authoring_preview/"

func _initialize() -> void:
    var builder = BUILDER.new()
    builder.prepare_natural_materials()
    var err := DirAccess.make_dir_recursive_absolute(OUTPUT)
    if err != OK:
        push_error("Could not create authoring preview directory")
        quit(1)
        return
    for id: String in builder.NATURAL_CATALOG:
        var prop: Node3D = builder.build_natural(id)
        set_owners(prop, prop)
        var scene := PackedScene.new()
        if scene.pack(prop) != OK or ResourceSaver.save(scene, OUTPUT + id + ".tscn") != OK:
            prop.free()
            push_error("Failed to save preview " + id)
            quit(1)
            return
        prop.free()
    print("Natural previews saved at ", ProjectSettings.globalize_path(OUTPUT))
    quit(0)

func set_owners(node: Node, scene: Node) -> void:
    for child in node.get_children():
        child.owner = scene
        set_owners(child, scene)
