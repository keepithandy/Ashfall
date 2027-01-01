extends SceneTree
## Exercise the packed houses in the standalone review scene at 60 physics Hz.
const Stage = preload("walk.tscn")
const Plans = preload("res://tools/art/two_storeys/plans.gd")
const Player = preload("res://scripts/levels/natural_player.gd")
const House = preload("res://scripts/levels/reclamation/house.gd")
const Store = preload("res://scripts/levels/reclamation/container.gd")
const Doors = preload("res://scripts/levels/c07/doors.gd")
const Library = preload("res://tools/art/household/collection.gd")
const Schedule = preload("res://tools/art/household/schedule.gd")
const PITCH := .08
var actor: Player
var home: House
var space: PhysicsDirectSpaceState3D
var errors := 0
var keys := {}
var distances := 0.
var grid: AStarGrid2D
var query := PhysicsShapeQueryParameters3D.new()

func _initialize() -> void:
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    _run.call_deferred()

func _check(ok: bool,what: String) -> bool:
    if not ok:
        push_error(home.plot+" "+what)
        errors += 1
    return ok

func _run() -> void:
    var yard := Stage.instantiate()
    root.add_child(yard)
    actor = yard.get_node("Player")
    query.shape = actor.capsule
    query.margin = .009
    query.collision_mask = 1
    space = actor.get_world_3d().direct_space_state
    await _ticks(8)
    for plan in Plans.homes():
        home = yard.get_node(plan.id)
        _check(home.upper and home.plot==plan.id and not home.guidance.is_empty(),"house metadata")
        _check(home.bounds.size.is_equal_approx(plan.size),"footprint")
        _check(home.has_node("Distant") and home.has_node("Garden"),"missing garden or distant mesh")
        var stock := PackedStringArray()
        for entry in Schedule.sequence(plan.id,plan.layers):
            var model: String = entry.model
            _check(Library.CUTS.has(model) and ResourceLoader.exists(Library.FOLDER+model+".scn"),"unknown furniture "+model)
            stock.append(model)
        _check(home.get_meta("household_assets",PackedStringArray())==stock,"furniture differs from the shared schedule")
        var point: Vector2 = plan.exposure[2].lerp(plan.exposure[0],.382)
        _check(not home.has_roof(Vector3(point.x,2.88,point.y)),"upper exposure")
        _check(home.has_roof(Vector3(1.,.01,5.)),"ground shelter")
        await _doors()
        var x: float = plan.stair
        var f: float = plan.path[0].x
        var d: float = plan.size.y
        var route: Array = plan.path.duplicate()
        route.push_front(Vector2(f,d+5.7))
        await _place(route.front(),Plans.GRADE)
        await _walk(route,Plans.GRADE)
        route.reverse()
        await _walk(route,Plans.GRADE)
        var stairs := [Vector2(x+.5,4.04),Vector2(x+.5,.62),Vector2(x+1.62,.62),Vector2(x+1.62,4.04)]
        await _place(stairs[0],0.)
        await _walk(stairs,2.8)
        if plan.id=="T02":
            var gallery := [stairs[-1],Vector2(f,5.52),Vector2(f,d+1.08),Vector2(8.03,d+1.08)]
            await _walk(gallery,2.8)
            _check(home.surface_at(Vector3(8.,2.8,d+1.))=="wood" and not home.has_roof(Vector3(8.,2.8,d+1.)),"open gallery")
            _check(home.has_roof(Vector3(8.,0.,d+1.)),"covered porch")
            gallery.reverse()
            await _walk(gallery,2.8)
        stairs.reverse()
        await _walk(stairs,0.)
        var n := keys.size()
        await _rooms(plan.layers[0],Vector2(f,d-.99),x)
        await _rooms(plan.layers[1],Vector2(x+1.62,3.81),x)
        _check(keys.size()-n==home.get_node("Storage").get_child_count(),"unvisited drawers")
        print(home.plot," open/close ",home.openings.size()," doors / ",keys.size()-n," drawers | errors ",errors)
    print("Walked %.1f m, %d unique searches, %d errors"%[distances,keys.size(),errors])
    yard.queue_free()
    await _ticks(4)
    quit(1 if errors else 0)

func _doors() -> void:
    for door: Doors.DoorController in home.get_node("Doors").get_children():
        # The motor protects characters. Check static fittings along the arc too.
        for leaf in door.leaves:
            var clearance := PhysicsShapeQueryParameters3D.new()
            var slab := BoxShape3D.new()
            slab.size = leaf.get_node("CollisionShape3D").shape.size-Vector3(.012,.016,.012)
            clearance.shape = slab
            clearance.collision_mask = 1
            clearance.exclude = [leaf.get_rid()]
            for step in 25:
                clearance.transform = door.global_transform*leaf.pose(step/24.)
                if not _check(space.intersect_shape(clearance,1).is_empty(),str(door.name)+" clipped at step "+str(step)):
                    break
        for i in 2:
            var before := door.opened
            door.request_toggle()
            await _ticks(45)
            _check(not door.moving and door.opened!=before,str(door.name)+" failed to swing")
        _check(door.opened,str(door.name)+" closed at rest")

func _ticks(n: int) -> void:
    for i in n:
        await physics_frame

func _place(pos: Vector2,floor_y: float) -> void:
    actor.set_arrival(home.to_global(Vector3(pos.x,floor_y+.014,pos.y)),0.)
    await _ticks(12)

func _walk(points: Array,expected: float) -> bool:
    for p: Vector2 in points:
        var goal := home.to_global(Vector3(p.x,0,p.y))
        for i in 320:
            var delta := goal-actor.global_position
            var range_left := Vector2(delta.x,delta.z).length()
            if range_left<.052:
                break
            actor.rotation.y = atan2(-delta.x,-delta.z)
            var before := actor.global_position
            var strength := lerpf(InputMap.action_get_deadzone("ashfall_forward"),1.,clampf(range_left*1.77,.24,1.))
            Input.action_press("ashfall_forward",strength)
            await physics_frame
            distances += before.distance_to(actor.global_position)
            if i==319:
                Input.action_release("ashfall_forward")
                return _check(false,"blocked going to "+str(p)+" at "+str(home.to_local(actor.global_position)))
    Input.action_release("ashfall_forward")
    await _ticks(10)
    var at := home.to_local(actor.global_position)
    return _check(actor.is_on_floor() and absf(at.y-expected)<.052,"unexpected floor at "+str(at))

func _cell(p: Vector2) -> Vector2i:
    return Vector2i(((p-grid.offset)/PITCH).round())

func _rooms(layer: Dictionary,arrival: Vector2,stair: float) -> void:
    var y: float = layer.y
    grid = AStarGrid2D.new()
    grid.region = Rect2i(Vector2i.ZERO,Vector2i((home.bounds.size/PITCH).ceil()))
    grid.offset = Vector2.ONE*(PITCH*.5)
    grid.cell_size = Vector2.ONE*PITCH
    grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    grid.update()
    var well := Rect2(stair,0,2.12,3.09)
    for j in grid.region.size.y:
        for i in grid.region.size.x:
            var cell := Vector2i(i,j)
            var p := grid.get_point_position(cell)
            query.transform = Transform3D(Basis.IDENTITY,home.to_global(Vector3(p.x,y+.923,p.y)))
            if well.has_point(p) or not space.intersect_shape(query,1).is_empty():
                grid.set_point_solid(cell)
    var start := _cell(arrival)
    if not _check(not grid.is_point_solid(start),layer.id+" obstructed landing"):
        return
    await _place(arrival,y)
    for room: Array in layer.rooms:
        if room[0]=="stair":
            continue
        var area := Rect2(.01*room[1],.01*room[2],.01*room[3],.01*room[4]).grow(-.36)
        var center := area.get_center()
        var path := PackedVector2Array()
        for j in 100:
            var pt := center + Vector2.from_angle(j*2.4)*.019*j
            var cell := _cell(pt)
            if area.has_point(pt) and not grid.is_point_solid(cell):
                path = grid.get_point_path(start,cell)
                if not path.is_empty():
                    break
        if not _check(not path.is_empty(),layer.id+" unreachable "+room[0]):
            continue
        if not await _follow(path,y):
            return
        start = _cell(path[-1])
    for store: Store in home.get_node("Storage").get_children():
        if store.position.y<y or store.position.y>y+2.52:
            continue
        _check(store.valid_for(home.plot) and not keys.has(store.key),store.key+" invalid or duplicated")
        var path := _approach(store,start,y)
        if not _check(not path.is_empty(),store.key+" unreachable"):
            continue
        if not await _follow(path,y):
            return
        start = _cell(path[-1])
        var dir := actor.camera.global_position.direction_to(store.global_position)
        actor.rotation.y = atan2(-dir.x,-dir.z)
        actor.pitch = asin(dir.y)
        actor.head.rotation.x = actor.pitch
        await _ticks(6)
        for i in 2:
            Input.action_press("ashfall_interact")
            await physics_frame
            Input.action_release("ashfall_interact")
            await _ticks(22)
            if not _check(store.opened==(i==0),store.key+" action failed at "+str(path[-1])):
                break
            if i==1:
                keys[store.key] = true

func _approach(store: Store,start: Vector2i,y: float) -> PackedVector2Array:
    for d: float in [.91,1.19,.69,1.47,.46,1.72]:
        for i in 29:
            var off := ceilf(i*.5)*PITCH*(1. if i%2 else -1.)
            var pos := home.to_local(store.to_global(Vector3(off,0,d)))
            var cell := _cell(Vector2(pos.x,pos.z))
            if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell):
                continue
            var p := grid.get_point_position(cell)
            var eye := home.to_global(Vector3(p.x,y+1.66,p.y))
            if eye.distance_to(store.global_position)>2.3:
                continue
            var ray := PhysicsRayQueryParameters3D.create(eye,store.global_position,1)
            if space.intersect_ray(ray).get("collider")!=store:
                continue
            var path := grid.get_point_path(start,cell)
            if not path.is_empty():
                return path
    return PackedVector2Array()

func _follow(path: PackedVector2Array,y: float) -> bool:
    var route := []
    var i := 0
    while i<path.size()-1:
        var last := i+1
        for j in range(i+2,path.size()):
            var safe := true
            var n := ceili(path[i].distance_to(path[j])/.024)
            for step in range(1,n):
                if grid.is_point_solid(_cell(path[i].lerp(path[j],float(step)/n))):
                    safe = false
                    break
            if not safe:
                break
            last = j
        route.append(path[last])
        i = last
    return await _walk(route,y)
