extends SceneTree
## Run from the project with Godot --headless --path . --script
## res://tools/verbove/clutter/bake.gd. Pass -- --library-only to rebuild
## only props, or -- --map-only after changing the placement rules.
const Groups = preload("res://tools/verbove/clutter/groups.gd")
const Stock = preload("res://tools/verbove/clutter/stock.gd")
const Cluster = preload("res://scenes/props/ground_clutter/cluster.gd")
func _initialize() -> void:
    var flags := OS.get_cmdline_user_args()
    if not "--map-only" in flags:
        var stock := Stock.new()
        if not "--keep-stock" in flags:
            stock.bake()
        stock.read()
        for key in Groups.GROUPS:
            var holder := Node3D.new()
            holder.set_script(Cluster)
            var parts := Groups.new(holder,stock,key.hash())
            parts.compose(key)
            var scene := PackedScene.new()
            if scene.pack(holder)!=OK or ResourceSaver.save(scene,Stock.OUT+key+".scn",ResourceSaver.FLAG_COMPRESS)!=OK:
                push_error("Failed to write "+key)
                holder.free()
                quit(1)
                return
            print(key," • ",parts.objects," objects • radius ",holder.get_meta("radius")," m")
            holder.free()
    if not "--library-only" in flags:
        var layout = load("res://tools/verbove/clutter/layout.gd").new()
        if not layout.bake():
            quit(1)
            return
    quit()
