extends SceneTree
## Rebuild independent Godot scenes for the existing household pieces.
## Asset paths are local. No level is loaded or modified.
const Library = preload("res://tools/art/household/collection.gd")

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var count := 0
    var bytes := 0
    var tr := 0
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Library.FOLDER))!=OK:
        quit(1)
        return
    for id: String in Library.CUTS:
        if not args.is_empty() and not args.has(id):
            continue
        var piece := Library.build(id)
        var scene := PackedScene.new()
        for child: Node in piece.find_children("*","",true,false):
            child.owner = piece
            if child is MeshInstance3D and child.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
                tr += child.mesh.get_faces().size()/3
        var file := Library.FOLDER+id+".scn"
        if scene.pack(piece)!=OK or ResourceSaver.save(scene,file,ResourceSaver.FLAG_COMPRESS)!=OK:
            push_error("Could not save "+file)
            piece.free()
            quit(1)
            return
        bytes += FileAccess.get_file_as_bytes(file).size()
        print("HOUSEHOLD ",id," parts=",piece.get_child_count()," movable=",piece.has_node("Slide"))
        piece.free()
        count += 1
    print("HOUSEHOLD_LIBRARY pieces=",count," triangles=",tr," bytes=",bytes)
    quit(0 if count>0 else 1)
