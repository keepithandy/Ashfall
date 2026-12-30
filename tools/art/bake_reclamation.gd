extends SceneTree
## Run --headless --path . --script res://tools/art/bake_reclamation.gd
## Optional user arguments after -- select S04, C05 or N04.
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Masonry = preload("res://tools/art/reclamation/masonry.gd")
const Roofs = preload("res://tools/art/reclamation/roofs.gd")
const Grounds = preload("res://tools/art/reclamation/grounds.gd")
const Fittings = preload("res://tools/art/reclamation/fittings.gd")
const Trees = preload("res://tools/art/reclamation/trees.gd")
const Meadow = preload("res://tools/art/reclamation/meadow.gd")
const Climbers = preload("res://tools/art/reclamation/climbers.gd")
const Debris = preload("res://tools/art/reclamation/debris.gd")
const Weather = preload("res://tools/art/reclamation/weather.gd")
const Clearance = preload("res://tools/art/reclamation/clearance.gd")
const House = preload("res://scripts/levels/reclamation/house.gd")

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var selected := 0
    for plan: Dictionary in Kit.PLANS.HOUSES:
        if args.has("S04") or args.has("C05") or args.has("N04"):
            if not args.has(plan.id):
                continue
        var home := House.new()
        home.name = plan.id
        home.add_to_group(&"af06_ruin",true)
        var k := Kit.new(home,plan)
        Masonry.new(k).build()
        Roofs.new(k).build()
        Grounds.new(k).build()
        Fittings.new(k).build()
        var distant := Kit.new(home,plan,true)
        Masonry.new(distant).build()
        Roofs.new(distant).build()
        Trees.new(k,distant).build()
        Meadow.new(k).build()
        Climbers.new(k).build()
        Debris.new(k).build()
        Weather.new(k).run(args.has("--quick"))
        distant.finish("Distant")
        home.guidance = Clearance.bake(k)
        home.plot = plan.id
        home.bounds = Rect2(Vector2.ZERO,plan.size)
        home.tiled = k.tile_zones
        home.exterior = k.pads
        home.exposed = PackedVector2Array(plan.exposure)
        home.windows = k.cases
        home.openings = k.leaf_bank
        for d: Array in plan.doors:
            if d[1]=="pair":
                home.exterior.append(Rect2(.01*d[3],.01*d[4],.01*d[5],.01*d[6]))
        var count := 0
        for n: Node in home.find_children("*","",true,false):
            n.owner = home
            if n is MeshInstance3D and n.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
                count += n.mesh.get_faces().size()/3
        var path: String = "res://scenes/levels/"+plan.file+".scn"
        var scene := PackedScene.new()
        if scene.pack(home)!=OK or ResourceSaver.save(scene,path,ResourceSaver.FLAG_COMPRESS)!=OK:
            push_error("Failed baking "+plan.id)
            home.free()
            quit(1)
            return
        print("BAKED ",plan.id," doors ",home.openings.size()," fixtures ",k.fixtures.size(),
            " triangles ",count," static shapes ",home.get_node("Structure").get_child_count(),
            " bytes ",FileAccess.get_file_as_bytes(path).size())
        selected += 1
        home.free()
    quit(0 if selected else 1)
