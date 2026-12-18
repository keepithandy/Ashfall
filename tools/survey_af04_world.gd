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
    var result := {"sites": [], "plots": [], "routes": {}, "utility_poles": []}
    var poles: Array[Node] = level.find_children("UtilityPole_*","Node3D",true,false)
    for pole in poles:
        var position: Vector3 = (pole as Node3D).global_position
        result.utility_poles.append({"path":str(pole.get_path()),"position":[position.x,position.y,position.z]})
    var drain_vertices: Array[Vector2] = []
    var runoff := level.find_child("RoadsideRunoff",true,false)
    if runoff != null:
        for child in runoff.get_children():
            var mesh := child as MeshInstance3D
            if mesh == null or mesh.mesh == null: continue
            for surface in range(mesh.mesh.get_surface_count()):
                var arrays := mesh.mesh.surface_get_arrays(surface)
                var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
                for vertex in vertices:
                    var point: Vector3 = mesh.to_global(vertex)
                    drain_vertices.append(Vector2(point.x,point.z))
    result["drain_vertex_count"] = drain_vertices.size()
    if poles.is_empty() or drain_vertices.is_empty():
        push_error("Expected assembled power poles and roadside runoff geometry")
        quit(1)
        return
    for source in SITES.SOURCES:
        var case_node := level.find_child("RecoveryCase_"+str(source.id),true,false) as Node3D
        if case_node == null:
            push_error("Missing assembled mission case: "+str(source.id))
            quit(1)
            return
        var pos: Vector3 = case_node.global_position
        result.sites.append({"id":source.id,"building":source.building,"position":[pos.x,pos.y,pos.z]})
    for plot in PROFILE.BUILD_PLOTS:
        var hits := []
        var drainage_max := 0.0
        for x in range(-2,3):
            for z in range(-2,3):
                var at: Vector2 = plot.at + Vector2(plot.half.x*0.45*x,plot.half.y*0.45*z)
                var found := _probe(space,sphere,land,at)
                if not found.is_empty(): hits.append({"at":[at.x,at.y],"colliders":found})
                drainage_max = maxf(drainage_max,land.road_civil_drain_weight(at,land.main_road_x(at.y)))
        var access: Array[Vector2] = [plot.road]
        access.append_array(land.plot_access_path(plot))
        var access_hits := []
        var access_samples := 0
        for segment in range(access.size()-1):
            var access_steps := maxi(1,ceili(access[segment].distance_to(access[segment+1])))
            for i in range(access_steps+1):
                if segment>0 and i==0: continue
                var at := access[segment].lerp(access[segment+1],float(i)/access_steps)
                var found := _probe(space,sphere,land,at)
                access_samples += 1
                if not found.is_empty(): access_hits.append({"at":[at.x,at.y],"colliders":found})
                drainage_max = maxf(drainage_max,land.road_civil_drain_weight(at,land.main_road_x(at.y)))
        var nearest_pole := INF
        var nearest_path := ""
        for pole in poles:
            var position: Vector3 = (pole as Node3D).global_position
            var pos := Vector2(position.x,position.z)
            var d: Vector2 = (pos-plot.at).abs()-plot.half
            var footprint_distance := Vector2(maxf(d.x,0.0),maxf(d.y,0.0)).length()
            var distance: float = minf(footprint_distance,land.distance_to_line(pos,access))
            if distance<nearest_pole:
                nearest_pole = distance
                nearest_path = str(pole.get_path())
        var nearest_drain := INF
        for pos in drain_vertices:
            var d: Vector2 = (pos-plot.at).abs()-plot.half
            var footprint_distance := Vector2(maxf(d.x,0.0),maxf(d.y,0.0)).length()
            nearest_drain = minf(nearest_drain,minf(footprint_distance,land.distance_to_line(pos,access)))
        result.plots.append({"id":plot.id,"samples":25,"blockers":hits,"access_samples":access_samples,"access_blockers":access_hits,"max_drain_mask":drainage_max,"nearest_pole_m":nearest_pole,"nearest_pole":nearest_path,"nearest_runoff_vertex_m":nearest_drain if not drain_vertices.is_empty() else null})
    var bridge_x: float = land.creek_x(PROFILE.CREEK_BRIDGE_Z)
    var routes := {"main_road": PROFILE.MAIN_ROAD,"west_track": PROFILE.WEST_CART_TRACK,"east_lane": PROFILE.EAST_FARM_LANE,"creek_bank":land.creek_bank_trail(),"farm_crossing":land.farm_crossing_path(),"creek_trail":PROFILE.CREEK_TRAIL,"creek_overlook":PROFILE.CREEK_OVERLOOK,"footbridge":[PROFILE.CREEK_TRAIL[-1],Vector2(bridge_x,PROFILE.CREEK_BRIDGE_Z),PROFILE.CREEK_OVERLOOK[0]]}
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
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    if field.cues != null:
        field.cues.silence()
        for voice in field.cues.voices: voice.stream = null
        field.cues.clips.clear()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    await _drain_audio()
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    await _drain_audio()
    quit(0)

func _drain_audio() -> void:
    var until := Time.get_ticks_msec()+500
    while Time.get_ticks_msec()<until: await process_frame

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
