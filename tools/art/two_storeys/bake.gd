extends "res://tools/art/bake_village.gd"
## Bake just these unplaced assets. Does not enumerate or write any level.
const Designs = preload("plans.gd")
const TwoFloors = preload("shell.gd")
const PorchRoof = preload("porches.gd")
const GalleryHouse = preload("res://scripts/levels/reclamation/gallery_house.gd")
const OUT := "res://scenes/buildings/houses/"

class FlatKit extends Kit:
    func grade(_x: float,_z: float) -> float:
        return Designs.GRADE

class Climbers extends Vines:
    func _runners() -> void:
        # The front root follows intact masonry into the failed eave.
        var pier := .38 if k.plot=="T02" else k.width-.21
        var dir := 1. if k.plot=="T02" else -1.
        var path := [k.at(pier-dir*.24,z+.34),Vector3(pier,.64,z+.05),
            Vector3(pier+.079,1.52,z+.085),Vector3(pier-.061,2.28,z+.082),
            Vector3(pier+.14,2.64,z+.112),Vector3(pier+.064,3.24,z+.113),
            Vector3(pier+.31*dir,3.67,z+.064)]
        vines._trail(path,.024,1.19)
        var tip: Vector3 = path[-1]
        vines._trail([path[4],Vector3(pier+dir*.761,2.84,z+.102),tip,
            tip+Vector3(.69*dir,-.034,.079),tip+Vector3(.94*dir,-.382,.18)],.016,.983)
        var peak := 4.35 if k.plot=="T02" else 5.31
        var end := Vector3(pier+.175*dir,peak,z+.095)
        vines._trail([tip,Vector3(pier-.017,3.89,z+.094),end,
            end+Vector3(.71*dir,.06 if k.plot=="T01" else -.38,.084)],.013,.86)
        if k.plot=="T01":
            var p := Vector3(.116,2.27,k.depth+1.98)
            vines._trail([k.at(-.276,p.z+.138),p+Vector3(-.121,-1.37,.072),
                p+Vector3(.079,-.812,.103),p,p+Vector3(.45,.29,.19),
                p+Vector3(.91,.49,.187)],.016,.901)

    func _porch() -> void:
        var u := Vector3(8.64,2.75,k.depth+2.1)
        var vine := [k.at(9.,u.z+.24),u+Vector3(.07,-2.32,.024),
            u+Vector3(-.11,-1.42,-.081),u+Vector3(.093,-.75,-.057),u,
            u+Vector3(-.16,.48,-.083),u+Vector3(-.036,1.062,-.079)]
        vines._trail(vine,.021,1.12)
        var end: Vector3 = vine[-1]
        vines._trail([end,end+Vector3(-.89,-.113,.08),end+Vector3(-1.28,-.18,.09),
            end+Vector3(-1.41,-.847,.036)],.014,1.07)
        vines._trail([u,u+Vector3(-1.,-.035,.08),u+Vector3(-1.45,-.194,.081),
            u+Vector3(-2.2,-.045,.126),u+Vector3(-2.356,-.407,.193)],.013,.98)

func _initialize() -> void:
    var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    if error!=OK:
        push_error(error_string(error))
        quit(1)
        return
    for plan: Dictionary in Designs.homes():
        var home: House = GalleryHouse.new() if plan.id=="T02" else House.new()
        home.name = plan.id
        home.add_to_group(&"af06_ruin",true)
        home.set_meta("abandoned_title",plan.title)
        home.set_meta("condition",plan.rank)
        home.set_meta("yard_grade",Designs.GRADE)
        var k := FlatKit.new(home,plan)
        var distant := FlatKit.new(home,plan,true)
        for builder: Kit in [k,distant]:
            Plans.finish_palette(builder)
            TwoFloors.new(builder).build()
            PorchRoof.new(builder).build()
        Access.new(k).build()
        var fit := Fittings.new(k)
        fit.arrange(plan.layers)
        Details.new(k,fit).build()
        Planting.new(k).build(distant)
        Climbers.new(k).build()
        Weather.new(k).run(OS.get_cmdline_user_args().has("--quick"))
        distant.finish("Distant")
        home.guidance = Clearance.bake(k)
        home.plot = plan.id
        home.bounds = Rect2(Vector2.ZERO,plan.size)
        home.tiled = k.tile_zones
        home.exterior = k.pads
        home.exposed = plan.exposure
        home.windows = k.cases
        home.openings = k.leaf_bank
        home.upper = true
        for r: Array in plan.layers[1].rooms:
            if r[0]=="wash":
                home.upper_tiled.append(Rect2(.01*r[1],.01*r[2],.01*r[3],.01*r[4]))
        for d: Array in plan.doors:
            if d[1]=="pair":
                home.exterior.append(Rect2(.01*d[3],.01*d[4],.01*d[5],.01*d[6]))
        for n: Node in home.find_children("*","",true,false):
            n.owner = home
        var path := OUT+home.plot.to_lower()+".scn"
        var scene := PackedScene.new()
        error = scene.pack(home)
        if error==OK:
            error = ResourceSaver.save(scene,path,ResourceSaver.FLAG_COMPRESS)
        print(path," ",error_string(error)," | doors ",home.openings.size()," | furniture ",
            k.fixtures.size()," | drawers ",home.get_node("Storage").get_child_count())
        home.free()
        if error!=OK:
            quit(1)
            return
    quit()
