extends SceneTree
## Import the self-contained Verbove height survey.
const Grid = preload("res://scripts/terrain/verbove_relief.gd")
const FILE = "res://scenes/terrain/verbove_relief.res"

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size()!=2 or args[0]!="install":
        push_error("Use -- install <file>")
        quit(1)
        return
    var data := Grid.new()
    var source := FileAccess.open(args[1],FileAccess.READ)
    if source==null:
        push_error("Missing Verbove grid")
        quit(1)
        return
    var width := source.get_32()
    var depth := source.get_32()
    if width!=701 or depth!=751 or source.get_length()!=8+4*(width+depth+width*depth):
        push_error("Invalid survey size")
        quit(1)
        return
    data.eastings = source.get_buffer(4*width).to_float32_array()
    data.southings = source.get_buffer(4*depth).to_float32_array()
    data.heights = source.get_buffer(4*width*depth).to_float32_array()
    if ResourceSaver.save(data,FILE,ResourceSaver.FLAG_COMPRESS)!=OK:
        quit(1)
        return
    print("VERBOVE RELIEF ",data.eastings.size()," x ",data.southings.size()," vertices ",data.heights.size())
    quit()
