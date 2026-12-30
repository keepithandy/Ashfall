extends SceneTree
## Drive the production patrol body against the packed houses and live terrain.
## The evidence target is supplied to the brain once; the player stays far away.
const World = preload("res://scenes/levels/crossroads.tscn")
const Terrain = preload("res://scripts/terrain/crossroads_terrain.gd")
const Plans = preload("res://tools/art/reclamation/plans.gd")
const Threat = preload("res://scripts/levels/crossroads_threat.gd")
const Doors = preload("res://scripts/levels/c07/doors.gd")
const Land = preload("res://scripts/terrain/crossroads_profile.gd")
var land := Land.new()
var patrol: Threat
var error := 0
var home: Node3D
var origin: Vector2
var front: Doors.DoorController
var data: Dictionary
class Witness extends CharacterBody3D:
    var crouched := false
var player := Witness.new()

func _initialize() -> void:
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    call_deferred("_run")

func _run() -> void:
    var map := Node3D.new()
    root.add_child(map)
    map.add_child(Terrain.new())
    var scene := World.instantiate()
    var houses := scene.get_node("Houses")
    scene.remove_child(houses)
    scene.free()
    map.add_child(houses)
    var field := Node3D.new()
    map.add_child(field)
    map.add_child(player)
    player.global_position = Vector3(137,3,-55)
    patrol = Threat.new()
    field.add_child(patrol)
    await physics_frame
    await physics_frame
    for plan: Dictionary in Plans.HOUSES:
        data = plan
        home = houses.get_node(plan.id)
        origin = plan.path.front()+Vector2.DOWN*(plan.street_run+.81)
        front = home.get_node("Doors/D01")
        var kitchen := Vector2(plan.doors[1][3]*.01+.88,1.178)
        var trace: Vector2 = {"S04":Vector2(6.016,7.71),"C05":Vector2(3.717,1.681),"N04":Vector2(4.629,7.746)}[plan.id]
        await _drive(origin,kitchen,"kitchen")
        await _drive(origin,trace,"trace")
        await _drive(kitchen,origin,"return")
        front._settle(false)
        await physics_frame
        await _drive(origin,kitchen,"closed")
        front._settle(true)
        await physics_frame
        await _drive(plan.path.back()+Vector2.UP*.547,kitchen,"escape")
        _patrol_clearance()
    patrol.stop_patrol()
    map.queue_free()
    await process_frame
    await physics_frame
    var end := Time.get_ticks_msec()+450
    while Time.get_ticks_msec()<end:
        await process_frame
    print("AF06_PATROL: ","PASS" if not error else "FAIL")
    quit(0 if not error else 1)

func _check(test: bool,why: String) -> void:
    if test:
        return
    error += 1
    push_error(data.id+" "+why)

func _pos(p: Vector2,y := .0) -> Vector3:
    return home.to_global(Vector3(p.x,y,p.y))

func _drive(from: Vector2,to: Vector2,label: String) -> void:
    patrol.start_patrol(1)
    var at := _pos(from)
    if from.y>data.size.y or from.y<0:
        at.y = land.height_at(at.x,at.z)
    patrol.global_position = at+Vector3.UP*.022
    var target := _pos(to)
    patrol.brain.reset(at)
    patrol.brain.hear(target)
    var tick := 0
    var best := INF
    var entered := false
    var used_back := false
    var passed_gate := false
    var last := Vector3.ZERO
    var final := Vector3.ZERO
    var before := home.to_local(patrol.global_position)
    for i in 535:
        await physics_frame
        patrol.tick(1.0/60.0,player)
        var point := home.to_local(patrol.global_position)
        var p := Vector2(point.x,point.z)
        if Rect2(Vector2.ZERO,data.size).has_point(p):
            entered = true
        if point.z>0.0 and before.z<0 and point.x>0 and point.x<data.size.x:
            used_back = true
        if absf(point.z-data.size.y)<.072 and absf(point.x-front.position.x)<.899:
            passed_gate = true
        if i%30==0:
            last = point
        best = minf(best,p.distance_to(to))
        final = point
        before = point
        tick = i
        if best<1.251 or ((label=="escape" or label=="closed") and i>=171):
            break
    var desc := "%s min=%.3f tick=%d last=%s final=%s enter=%s gate=%s rear=%s"%[label,best,tick,last,final,entered,passed_gate,used_back]
    print("AF06_AI ",data.id," ",desc)
    if label in ["escape","closed"]:
        _check(not used_back and not entered,desc)
    else:
        _check(best<1.251 and passed_gate and not used_back,desc)
    patrol.stop_patrol()
    await physics_frame

func _patrol_clearance() -> void:
    var capsule := CapsuleShape3D.new()
    capsule.height = 1.94
    capsule.radius = .29
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = capsule
    var space := home.get_world_3d().direct_space_state
    var count := 0
    for route in Threat.DISTRICT_ROUTES:
        for i in range(1,route.size()):
            var a: Vector2 = route[i-1]
            var b: Vector2 = route[i]
            var n := ceili(a.distance_to(b)/.17)
            for j in n:
                var p := a.lerp(b,float(j)/n)
                var at := Vector3(p.x,land.height_at(p.x,p.y)+1.13,p.y)
                if at.distance_to(home.global_position)>17.0:
                    continue
                query.transform = Transform3D(Basis.IDENTITY,at)
                count += 1
                for hit in space.intersect_shape(query,8):
                    if home.is_ancestor_of(hit.collider):
                        _check(false,"patrol obstruction at "+str(at))
                        return
    print("AF06_PATROL_LINE ",data.id," samples=",count)
    _check(count>0,"missed nearby patrol route")
