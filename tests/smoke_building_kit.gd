extends SceneTree
## Load the actual scene files, check all measured placements and cast
## interaction rays from clear player positions. No campaign or save access.
const Fittings = preload("res://tools/art/reclamation/fittings.gd")
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Layouts = preload("res://tools/art/household/layouts.gd")
const Schedule = preload("res://tools/art/household/schedule.gd")
const Catalog = preload("res://scripts/levels/reclamation/storage_catalog.gd")
const Store = preload("res://scripts/levels/reclamation/container.gd")
const Meta = preload("res://scripts/levels/crossroads_metadata.gd")
const Sites = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const State = preload("res://scripts/levels/crossroads_expedition_state.gd")
const Destinations = preload("res://scripts/levels/crossroads_destinations.gd")
const Station = preload("res://tools/art/bake_station_props.gd")
const Garden = preload("res://tools/art/bake_yard_props.gd")
var errors: Array[String] = []
var levels := 0
var placements := 0
var searches := 0
var reached := 0
var exercised := {}
var kinds := {}
var registration := {}
var photos := {}
var capsule := CapsuleShape3D.new()
var samples := 0
var plant_count := 0

func _initialize() -> void:
    capsule.radius = .32
    capsule.height = 1.78
    call_deferred("_run")

func _check(ok: bool,context: String) -> bool:
    if not ok:
        errors.append(context)
        if errors.size()<21:
            push_error(context)
    return ok

func _run() -> void:
    var plans := Layouts.blueprints()
    for site in Destinations.SITES:
        _check(Layouts.CIVIC_SETS.has(site.name),"Missing site "+site.name)
    for id: String in plans.keys()+Layouts.CIVIC_SETS.keys():
        var layout := load(Layouts.DIR+id+".tscn") as PackedScene
        if not _check(layout!=null,"No set "+id):
            continue
        var room := layout.instantiate() as Node3D
        root.add_child(room)
        await physics_frame
        await physics_frame
        var data: Dictionary = plans.get(id,{})
        _room(room,id,data)
        if not data.is_empty():
            _check_baked(room,id,data)
        room.free()
    _check(plans.size()==30 and levels==33 and placements==678 and kinds.size()==31,"Plan coverage")
    _check(exercised.has_all(Catalog.ROLES.keys()),"Missing working roles")
    _check(reached==searches and searches>170,"Search coverage")
    var bookcase := (load(Catalog.DIR+"bookshelf.scn") as PackedScene).instantiate()
    _check(not bookcase.has_node("Slide") and not Meta.has_target(bookcase),"Bookcases must be fixed")
    bookcase.free()
    _check_art()
    _check_duplicates()
    _check_stock()
    await process_frame
    if OS.get_cmdline_user_args().size()>0:
        var out := FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
        out.store_string(JSON.stringify(photos))
        out.close()
    print("BUILDING_KIT houses=",plans.size()," levels=",levels," measured=",placements,
        " kinds=",kinds.size()," reserved=",Layouts.CIVIC_SETS.size()," rays=",reached,
        "/",searches," samples=",samples," plants=",plant_count," civic=",Station.CUTS.size())
    print("BUILDING_KIT: ","PASS" if errors.is_empty() else "FAIL "+str(errors))
    quit(0 if errors.is_empty() else 1)

func _room(room: Node3D,id: String,data: Dictionary) -> void:
    var entries := {}
    var summary := {}
    var floor_rows := {}
    var identities := {}
    var shot := {"roles":{},"floors":[]}
    photos[id] = shot
    for layer: Dictionary in data.get("floors",[]):
        levels += 1
        var draw := []
        shot.floors.append({"level":layer.level,"size":layer.size_cm,"rooms":layer.rooms,"items":draw})
        for r: Array in layer.rooms:
            floor_rows[layer.id+":"+r[0]] = Rect2(r[1]*.01,r[2]*.01,r[3]*.01,r[4]*.01)
        for run: Array in layer.fixtures:
            placements += 1
            for row: Array in Schedule.modules(run):
                var use := Schedule.choose(id,row)
                var tag := "%s_%s_%d_%d"%[layer.id,row[1],row[3],row[4]]
                _check(not entries.has(tag),tag+" duplicate blueprint location")
                var floor_y: float = layer.floor_cm*.01
                var area: Rect2 = floor_rows[layer.id+":"+row[1]]
                entries[tag] = {"spec":use,"bounds":area,"y":floor_y}
                kinds[row[0]] = true
                draw.append([use.model,use.role,row[1],row[2],row[3],row[4],row[5],row[6]])
                _check(row[0]!="bookcase" or (use.model=="bookshelf" and use.role==""),tag+" bookcase search")
    for bank: String in ["Furniture","Storage"]:
        for node: Node3D in room.get_node(bank).get_children():
            var unit := node.get_node_or_null("Search") as Store
            var model := node.get_node("Piece") as Node3D if unit else node
            var bounds := Rect2()
            var y := .0
            if node.has_meta("blueprint"):
                var tag: String = node.get_meta("blueprint")
                if not _check(entries.has(tag),id+" unexpected "+tag):
                    continue
                var row: Dictionary = entries[tag]
                var spec: Dictionary = row.spec
                identities[tag] = true
                bounds = row.bounds
                y = row.y
                var expected: Transform3D = spec.pose
                expected.origin.y += y
                _check(node.transform.is_equal_approx(expected),tag+" rotation, position or level")
                _check(model.scene_file_path==Catalog.DIR+spec.model+".scn",tag+" wrong scene")
                _check((unit!=null)==(spec.role!=""),tag+" invalid search binding")
                if model.has_node("Contact"):
                    var hit := model.get_node("Contact/Footprint") as CollisionShape3D
                    var dims := (hit.shape as BoxShape3D).size
                    var foot: Vector3 = model.get_meta("footprint")
                    _check(absf(dims.x-spec.width*(foot.x-.008)/foot.x)<.0002 and absf(dims.z-spec.depth*(foot.z-.008)/foot.z)<.0002,tag+" footprint")
                    _check(hit.global_basis.get_scale().is_equal_approx(Vector3.ONE),tag+" scaled physics")
            if bank!="Storage":
                _check(unit==null and not Meta.has_target(node),id+" unexpected loot")
                continue
            if not _check(unit!=null and unit.valid_for(id),str(node.name)+" no search in "+id):
                continue
            _check(not registration.has(unit.key),unit.key+" duplicate ID")
            registration[unit.key] = unit.loot_site()
            exercised[unit.role] = true
            summary[unit.role] = int(summary.get(unit.role,0))+1
            _check(unit.source_scene==model.scene_file_path and unit.source_scene==Catalog.model_path(unit.role),unit.key+" model")
            _check(unit.models.has_all(unit.loot_site().choices),unit.key+" missing goods")
            searches += 1
            var point := _approach(unit,bounds,y)
            if _check(point.is_finite(),unit.key+" unreachable"):
                reached += 1
            for item: String in unit.loot_site().choices:
                _check(State.ITEMS.has(item) and not State.ITEMS[item].get("craft_only",false),unit.key+" unknown good")
                unit.unseal({item:1},true)
                _check(unit.sample!=null and unit.sample.get_meta(Meta.ITEM_ID)==item,unit.key+" no display "+item)
                _check(unit.get_node("Slide").position.is_equal_approx(unit.travel),unit.key+" failed movement")
                unit.shut(true)
                _check(unit.sample==null and not unit.opened and unit.get_node("Slide").position.is_zero_approx(),unit.key+" failed close")
                samples += 1
            unit.unseal({},true)
            _check(unit.sample==null,unit.key+" ghost item in empty search")
            unit.shut(true)
    _check(identities.size()==entries.size(),id+" layout incomplete")
    if not data.is_empty():
        for plant: String in data.yard:
            _check(ResourceLoader.exists(Layouts.YARD+plant+".scn"),id+" unknown plant")
        _check(data.yard.size()==(0 if id=="C07" else 2),id+" yard assignment")
    shot.roles = summary

func _approach(unit: Store,area: Rect2,floor_y: float) -> Vector3:
    var space := unit.get_world_3d().direct_space_state
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = capsule
    query.collision_mask = 1
    var face := unit.global_position
    for delta: float in [.73,.51,1.02,1.43,.396,1.85]:
        # Narrow aisles need a finer sample than a quarter of a metre.
        # Keep the same capsule, wall margin, camera and reach at each step.
        for i in range(49):
            var off := ceilf(i*.5)*.04*(1. if i%2 else -1.)
            var p: Vector3 = unit.to_global(Vector3(off,0,delta))
            if area.has_area() and not area.grow(-capsule.radius-.005).has_point(Vector2(p.x,p.z)):
                continue
            p.y = floor_y+.905
            query.transform = Transform3D(Basis.IDENTITY,p)
            if not space.intersect_shape(query,1).is_empty():
                continue
            p.y = floor_y+1.62
            if p.distance_to(face)>Sites.INTERACT_DISTANCE:
                continue
            var ray := PhysicsRayQueryParameters3D.create(p,face,1)
            if space.intersect_ray(ray).get("collider")==unit:
                return p
    return Vector3.INF

func _check_art() -> void:
    for key: String in Station.CUTS:
        var prop := (load(Station.DIR+key+".scn") as PackedScene).instantiate()
        _check(not prop.find_children("*","CollisionShape3D",true,false).is_empty(),key+" missing contacts")
        for n: Node in prop.find_children("*","",true,false):
            _check(not Meta.has_target(n) and n.get_script()==null,key+" leaked station behavior")
        prop.free()
    var yard := Garden.CLUMPS.keys()+["hop","ivy","pear_1","pear_2","birch_1","birch_2","aspen_1","aspen_2"]
    for key: String in yard:
        var plant := (load(Layouts.YARD+key+".scn") as PackedScene).instantiate()
        var tree := plant is StaticBody3D
        _check(tree==plant.has_node("Stem00"),key+" collision")
        if tree:
            _check(plant.get_node("Leaves00").mesh.resource_path.begins_with("res://assets/models/groves/"),key+" missing shared model")
        for part: MeshInstance3D in plant.find_children("*","MeshInstance3D",true,false):
            _check(part.mesh!=null and part.mesh.get_surface_count()>0 and part.get_aabb().size.is_finite(),key+" missing mesh")
        plant_count += 1
        plant.free()

func _check_duplicates() -> void:
    var room := (load(Layouts.DIR+"C04.tscn") as PackedScene).instantiate()
    root.add_child(room)
    var wardrobes := room.get_node("Storage").find_children("Wardrobe*","",false,false)
    _check(wardrobes.size()==3,"Three bedrooms")
    var first := wardrobes[0].get_node("Search") as Store
    var second := wardrobes[1].get_node("Search") as Store
    first.unseal({"scarf":1},true)
    _check(first.source_scene==second.source_scene and first.key!=second.key,"Independent wardrobe IDs")
    _check(not second.opened and second.sample==null and second.get_node("Slide").position.is_zero_approx(),"Shared drawer state")
    var mesh1 := wardrobes[0].get_node("Piece/Frame").find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
    var mesh2 := wardrobes[1].get_node("Piece/Frame").find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
    _check(mesh1.mesh==mesh2.mesh,"Copied wardrobe mesh")
    room.free()

func _check_stock() -> void:
    var prior := {}
    for n in range(12):
        var plan := State.LOOT.layout(n+1,registration,prior)
        _check(prior.get("home")!=plan.home and prior.get("empty")!=plan.empty,"Repeated layout")
        var ledger := State.new()
        _check(ledger.begin_live(n+1,registration,plan,true),"Cannot start expanded layout")
        var files := 0
        for key: String in ledger.remaining:
            var goods: Dictionary = ledger.remaining[key]
            _check(goods.is_empty()==(key in plan.empty),key+" occupancy")
            files += int(goods.get(State.OBJECTIVE,0))
        _check(files==1 and ledger.remaining[plan.records].has(State.OBJECTIVE),"Lost mission record")
        prior = plan

func _check_baked(room: Node3D,id: String,data: Dictionary) -> void:
    # Build furniture into an empty shell, then compare with the drag-in
    # layout. A change in construction method must not change search IDs.
    var blank := Node3D.new()
    var floor_data: Dictionary = data.floors[0]
    var source := {"id":id,"size":Vector2(floor_data.size_cm[0],floor_data.size_cm[1])*.01,
        "windows":[],"origin":Vector3.ZERO,"yaw":0.,"paving":[],"wall":.34,
        "rooms":floor_data.rooms,"exposure":PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN])}
    var kit := Kit.new(blank,source)
    var fit := Fittings.new(kit)
    fit.arrange(data.floors)
    var expected := {}
    for entry in room.get_node("Storage").get_children():
        var target := entry.get_node("Search") as Store
        expected[target.key] = target
    _check(expected.size()==fit.stock.bank.get_child_count(),id+" baked storage count")
    for unit: Store in fit.stock.bank.get_children():
        if not _check(expected.has(unit.key),unit.key+" missing in the room"):
            continue
        var target := expected[unit.key] as Store
        var pose: Transform3D = target.get_parent().transform*target.transform
        _check(unit.valid_for(id) and unit.source_scene==target.source_scene,unit.key+" source")
        _check(unit.transform.is_equal_approx(pose) and unit.travel.is_equal_approx(target.travel),unit.key+" moving face")
        _check(unit.space.is_equal_approx(target.space) and unit.loot_site()==target.loot_site(),unit.key+" stock")
        expected.erase(unit.key)
    _check(expected.is_empty(),id+" unbaked search "+str(expected.keys()))
    var model := blank.get_node("Household") as MeshInstance3D
    _check(model.get_aabb().size.is_finite() and model.get_aabb().size.length()<25.,id+" off-plan mesh")
    blank.free()
