extends SceneTree
## Check actual terrain, trunk contacts, route reservations and visibility at
## the same time as the ordinary houses, story landmarks and street dressing.
const Level = preload("res://scenes/levels/crossroads.tscn")
const Planting = preload("res://tools/art/reclamation/planting.gd")
const Land = preload("res://scripts/terrain/crossroads_profile.gd")
var failures: Array[String] = []
var templates := {}
var tally := [0,0,0]
var locations := PackedVector2Array()
var survey := Planting.new()
var root_layer: Node3D
var stories: Node3D
var closest := INF
var drift := 0.0
var ground_cover := 0
var world: PhysicsDirectSpaceState3D

func _initialize() -> void:
    call_deferred("_run")

func _require(ok: bool, reason: String) -> void:
    if not ok and failures.size()<16:
        failures.append(reason)
        push_error(reason)

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    var level := Level.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    var end := Time.get_ticks_msec()+120000
    while not bool(level.get_meta("play_ready",false)) and Time.get_ticks_msec()<end:
        await process_frame
    _require(bool(level.get_meta("play_ready",false)),"World timed out")
    root_layer = level.get_node("LocalNature/FieldGroves")
    stories = level.get_node("WoodlandStories")
    _require(stories.sites.size()==4,"A woodland landmark was lost")
    _require(Land.plot_layout_matches(level.get_node("Houses"),level.get_node("ResidentialPlotStakes")),"Changed reservations")
    await physics_frame
    await physics_frame
    world = level.get_world_3d().direct_space_state
    for group: StaticBody3D in root_layer.get_children():
        _group(group)
    _require(locations.size()==root_layer.get_meta("trees") and locations.size()>120,"Incomplete planting")
    _require(ground_cover>locations.size()*60,"Thin ground cover")
    _require(templates.size()==6,"Unshared tree models")
    _require(tally.min()>=30,"A species is missing")
    for site: Dictionary in Land.HOMES:
        var center := Vector2(site.x,site.z)
        var near := 0
        for p in locations:
            if center.distance_to(p)<25:
                near += 1
        _require(near==0 if site.name=="C07" else near>=2,site.name+" local grove")
    print("GROVES groups=",root_layer.get_child_count()," trees=",locations.size()," pear/birch/aspen=",tally,
        " closest to C07=",closest," max ground error=",drift," shared forms=",templates.size()," verge plants=",ground_cover)
    survey.close()
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    var field := level.get_node("FieldExpedition")
    field.cues.shutdown()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    await _drain()
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    await _drain()
    print("CROSSROADS_GROVES: ","PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)

func _drain() -> void:
    var until := Time.get_ticks_msec()+450
    while Time.get_ticks_msec()<until:
        await process_frame

func _group(group: StaticBody3D) -> void:
    var stems: PackedVector4Array = group.get_meta("stems")
    var proxy := group.get_node("Outline") as MeshInstance3D
    _require(proxy.mesh.get_surface_count()==1 and proxy.visibility_range_begin>=65,"Invalid far group")
    _require(group.get_shape_owners().size()==stems.size(),"Wrong trunk count")
    for layer in ["Tufts","Regrowth","BentGrass"]:
        var node := group.get_node_or_null(layer) as MultiMeshInstance3D
        if node==null and layer=="BentGrass":
            continue
        _require(node!=null and node.multimesh!=null and node.multimesh.instance_count>0,"No ground detail")
        if node==null or node.multimesh==null:
            continue
        var data: PackedFloat32Array = node.get("placements")
        _require(data.size()==12*node.multimesh.instance_count,"Incorrect instance count")
        ground_cover += node.multimesh.instance_count
        for j in range(0,data.size(),12):
            var point := node.to_global(Vector3(data[j+3],data[j+7],data[j+11]))
            var at := Vector2(point.x,point.z)
            if survey.land.is_thoroughfare(at.x,at.y) or survey.land.plot_reserved(at) or at.distance_squared_to(Planting.C07)<400:
                _require(false,str(group.name," ",layer," overlaps a route, house or stake at ",at))
    for i in stems.size():
        var row := stems[i]
        var at := Vector3(row.x,row.y,row.z)
        var p := Vector2(row.x,row.z)
        var tag := str(group.name)+" "+str(p)
        var species := int(row.w)/2
        tally[species] += 1
        closest = minf(closest,p.distance_to(Planting.C07))
        _require(survey.clear(p),tag+" violates a field or lane reservation")
        for a in locations:
            _require(a.distance_to(p)>1.95,tag+" repeated tree")
        locations.append(p)
        for site: Dictionary in stories.sites:
            _require(p.distance_to(site.at)>6 and survey.land.distance_to_line(p,site.trail)>2,tag+" touches story")
        var near := group.get_node("Leaves%02d"%i) as MeshInstance3D
        var mid := group.get_node("Boughs%02d"%i) as MeshInstance3D
        _require(near.get_node(near.visibility_parent)==mid and mid.get_node(mid.visibility_parent)==proxy,tag+" detail switch")
        _require(near.mesh==templates.get(row.w,near.mesh),tag+" duplicated mesh")
        templates[row.w] = near.mesh
        _require(near.global_position.distance_to(at)<.05,tag+" roots displaced")
        var ground := world.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.66,at-Vector3.UP*.77,1,[group.get_rid()]))
        if ground.is_empty():
            _require(false,tag+" no terrain")
        else:
            var error := at.distance_to(ground.position)
            drift = maxf(drift,error)
            _require(error<.054,tag+" terrain or obstacle "+str(ground.collider.name)+" error="+str(error))
        var trunk := group.get_node("Stem%02d"%i) as CollisionShape3D
        var q := trunk.global_position
        var transverse := trunk.global_basis.x*.58
        var test := world.intersect_ray(PhysicsRayQueryParameters3D.create(q-transverse,q+transverse,1))
        _require(test.get("collider")==group,tag+" missing trunk contact")
