extends SceneTree
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    level.get_node("AshfallGrassCoverage").set_process(false)
    var field = level.get_node("FieldExpedition")
    var deadline := Time.get_ticks_msec()+90000
    while (not field.ready_for_play or not bool(level.get_meta("construction_ready",false))) and Time.get_ticks_msec()<deadline:
        await process_frame
    if not field.ready_for_play or not bool(level.get_meta("construction_ready",false)):
        push_error("World did not finish construction")
        quit(1)
        return
    for i in range(5): await physics_frame
    var land = PROFILE.new()
    var space := level.get_world_3d().direct_space_state
    var sphere := SphereShape3D.new()
    sphere.radius = 0.35
    var result := {"sites": [], "plots": [], "routes": {}}
    for source in SITES.SOURCES:
        var building := level.find_child(source.building,true,false) as Node3D
        if building == null:
            result.sites.append({"id":source.id,"building":source.building,"status":"missing"})
        else:
            var pos: Vector3 = building.to_global(source.position)
            result.sites.append({"id":source.id,"building":source.building,"position":[pos.x,pos.y,pos.z]})
    for plot in PROFILE.BUILD_PLOTS:
        var hits := []
        for x in [-1,0,1]:
            for z in [-1,0,1]:
                var at: Vector2 = plot.at + Vector2(plot.half.x*0.8*x,plot.half.y*0.8*z)
                var found := _probe(space,sphere,land,at)
                if not found.is_empty(): hits.append({"at":[at.x,at.y],"colliders":found})
        result.plots.append({"id":plot.id,"samples":9,"blockers":hits})
    var routes := {"main_road": PROFILE.MAIN_ROAD,"west_track": PROFILE.WEST_CART_TRACK,"east_lane": PROFILE.EAST_FARM_LANE,"creek_bank":land.creek_bank_trail(),"farm_crossing":land.farm_crossing_path(),"footbridge":PROFILE.CREEK_TRAIL}
    for i in range(PROFILE.DISTRICT_LANES.size()): routes[PROFILE.DISTRICT_LANES[i].id] = land.district_lane_path(i)
    for i in range(PROFILE.DISTRICT_WALKS.size()): routes[PROFILE.DISTRICT_WALKS[i].id] = land.district_walk_path(i)
    for name in routes:
        var path: Array = routes[name]
        var samples := 0
        var blockers := []
        for i in range(path.size()-1):
            var a: Vector2 = path[i]
            var b: Vector2 = path[i+1]
            var steps := maxi(1,ceili(a.distance_to(b)/5.0))
            for j in range(steps):
                var at := a.lerp(b,float(j)/steps)
                var found := _probe(space,sphere,land,at)
                samples += 1
                if not found.is_empty(): blockers.append({"at":[at.x,at.y],"colliders":found})
        result.routes[name] = {"samples":samples,"blockers":blockers}
    var f := FileAccess.open("res://docs/production/af04_world_survey.json",FileAccess.WRITE)
    if f == null:
        push_error("Cannot write world survey")
        quit(1)
        return
    f.store_string(JSON.stringify(result,"  "))
    f.close()
    print("AF04_WORLD_SURVEY: sites=",result.sites.size()," plots=",result.plots.size()," routes=",result.routes.size())
    quit(0)

func _probe(space: PhysicsDirectSpaceState3D, shape: SphereShape3D, land, at: Vector2) -> Array:
    var q := PhysicsShapeQueryParameters3D.new()
    q.shape = shape
    q.transform = Transform3D(Basis.IDENTITY,Vector3(at.x,land.surface_height_at(at.x,at.y)+0.9,at.y))
    q.collision_mask = 1
    var found := []
    for hit in space.intersect_shape(q,32):
        var node = hit.collider
        found.append(str(node.get_path()))
    return found
