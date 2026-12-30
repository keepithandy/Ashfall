extends SceneTree
## Bake all remaining residences or give plot ids after -- to select them.
## --quick omits just the high-frequency offline contact shading.
const Plans = preload("res://tools/art/reclamation/village/plans.gd")
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Shell = preload("res://tools/art/reclamation/village/shell.gd")
const Roof = preload("res://tools/art/reclamation/village/roof.gd")
const Details = preload("res://tools/art/reclamation/village/details.gd")
const Vines = preload("res://tools/art/reclamation/village/vines.gd")
const Planting = preload("res://tools/art/reclamation/village/planting.gd")
const Access = preload("res://tools/art/reclamation/village/access.gd")
const Fittings = preload("res://tools/art/reclamation/fittings.gd")
const Weather = preload("res://tools/art/reclamation/weather.gd")
const Clearance = preload("res://tools/art/reclamation/clearance.gd")
const House = preload("res://scripts/levels/reclamation/house.gd")
const FOLDER := "res://scenes/levels/village/"

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var selected := 0
    var village := args.has("--verbove")
    var folder := "res://scenes/levels/verbove/" if village else FOLDER
    if village:
        args.remove_at(args.find("--verbove"))
    var plans := Plans.load_sites(village)
    var all := args.is_empty() or (args.size()==1 and args.has("--quick"))
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
    for id: String in plans:
        if not all and not args.has(id):
            continue
        var plan: Dictionary = plans[id]
        var home := House.new()
        home.name = id
        home.add_to_group(&"af06_ruin",true)
        home.set_meta("abandoned_title",plan.title)
        home.set_meta("condition",int(plan.rank))
        var k := Kit.new(home,plan)
        var distant := Kit.new(home,plan,true)
        for builder: Kit in [k,distant]:
            Plans.finish_palette(builder)
            Shell.new(builder).build()
            Roof.new(builder).build()
        Access.new(k).build()
        var fit := Fittings.new(k)
        fit.arrange(plan.layers)
        Details.new(k,fit).build()
        Planting.new(k).build(distant)
        Vines.new(k).build()
        Weather.new(k).run(args.has("--quick"))
        distant.finish("Distant")
        home.guidance = Clearance.bake(k)
        home.plot = id
        home.bounds = Rect2(Vector2.ZERO,plan.size)
        home.tiled = k.tile_zones
        home.exterior = k.pads
        home.exposed = plan.exposure
        home.windows = k.cases
        home.openings = k.leaf_bank
        home.upper = plan.layers.size()>1
        for level: Dictionary in plan.layers:
            if level.y<0.0:
                home.cellar = level.outer
            if level.y>0.0:
                for r: Array in level.rooms:
                    if r[0]=="wash":
                        home.upper_tiled.append(Rect2(.01*r[1],.01*r[2],.01*r[3],.01*r[4]))
        for pad: Array in plan.paving:
            home.lowest_step = minf(home.lowest_step,pad[2]-.22)
        for d: Array in plan.doors:
            if d[1]=="pair":
                home.exterior.append(Rect2(.01*d[3],.01*d[4],.01*d[5],.01*d[6]))
        var count := 0
        for n: Node in home.find_children("*","",true,false):
            n.owner = home
            if n is MeshInstance3D and n.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
                count += n.mesh.get_faces().size()/3
        var path := folder+id.to_lower()+".scn"
        var scene := PackedScene.new()
        if scene.pack(home)!=OK or ResourceSaver.save(scene,path,ResourceSaver.FLAG_COMPRESS)!=OK:
            push_error("Failed baking "+id)
            home.free()
            quit(1)
            return
        print("BAKED ",id," doors ",home.openings.size()," fixtures ",k.fixtures.size(),
            " search ",home.get_node("Storage").get_child_count()," triangles ",count,
            " bytes ",FileAccess.get_file_as_bytes(path).size())
        selected+=1
        home.free()
    quit(0 if selected else 1)
