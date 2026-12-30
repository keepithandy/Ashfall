extends SceneTree
## Live Crossroads player, E event, camera ray, contact audio and doors.
## --headless --fixed-fps 60 --script res://tests/smoke_reclamation.gd
const World = preload("res://scenes/levels/crossroads.tscn")
const Player = preload("res://scripts/levels/exploration_player.gd")
const Field = preload("res://scripts/levels/crossroads_expedition.gd")
const House = preload("res://scripts/levels/reclamation/house.gd")
const Doors = preload("res://scripts/levels/c07/doors.gd")
const Plans = preload("res://tools/art/reclamation/plans.gd")
const Land = preload("res://scripts/terrain/crossroads_profile.gd")
const Metadata = preload("res://scripts/levels/crossroads_metadata.gd")
var level: Node3D
var home: House
var actor: Player
var field: Field
var errors: Array[String] = []
var previous := Vector3.ZERO
var distance := 0.0
var worst := 0.0
var resets := 0
var air := 0
var longest_air := 0
var turns := 0
var toggles := 0
var examined := 0
var live_ticks := 0
var deadzone := 0.0
var level_data := Land.new()

func _initialize() -> void:
    call_deferred("_run")

func _check(ok: bool, why: String) -> bool:
    if not ok and errors.size()<32:
        errors.append(why)
        push_error("AF06 "+why)
    return ok

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST","0")
    level = World.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    actor = level.get_node("Player") as Player
    field = level.get_node("FieldExpedition") as Field
    var end := Time.get_ticks_msec()+120000
    while not bool(level.get_meta("play_ready",false)) and not field.installation_failed and Time.get_ticks_msec()<end:
        await process_frame
    if not _check(bool(level.get_meta("play_ready",false)) and field.ready_for_play and field.profile.ephemeral and not field.threat_enabled,"Isolated game not ready"):
        quit(1)
        return
    for action in [&"ashfall_left",&"ashfall_right",&"ashfall_forward",&"ashfall_back"]:
        deadzone += InputMap.action_get_deadzone(action)*.25
    _check(Land.plot_layout_matches(level.get_node("Houses"),level.get_node("ResidentialPlotStakes")),"Survey mismatch")
    _check(get_nodes_in_group("af06_ruin").size()==29 and get_nodes_in_group("af05_c07").size()==1,"Expected 29 ruins and the pilot")
    _check(level.has_node("Houses/C07") and level.get_node("Houses/C07").get_node("Doors").get_child_count()==4,"Pilot changed")
    field._open("briefing")
    field._accept()
    level.set("sky_cycle_minutes",0.0)
    level.set("sky_hour",10.25)
    for i in 18:
        await physics_frame
    _check(field.ledger.weight_g()==0 and field.profile.data.get("active",false),"Field run did not start")
    for data: Dictionary in Plans.HOUSES:
        home = level.get_node_or_null("Houses/"+data.id) as House
        if not _check(home!=null,"Missing "+data.id):
            continue
        _inspect(data)
        await _traverse(data)
        await _doors(data)
        await _trace(data)
        print("AF06_PLOT ",data.id," walked=",turns," doors=",toggles," clues=",examined," errors=",errors.size())
    _check(turns==6 and resets==0,"Incomplete return trips")
    _check(toggles==28 and examined==3,"Incomplete interaction coverage")
    _check(field.ledger.weight_g()==0 and field.profile.data.get("active",false),"Changed cargo or expedition")
    print("AF06_REPORT ",JSON.stringify({"legs":turns,"toggles":toggles,"examine":examined,
        "metres":distance,"max_lateral":worst,"air_ticks":longest_air,"resets":resets,"walk_ticks":live_ticks,"errors":errors}))
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    if is_instance_valid(field.cues):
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
    print("AF06_RECLAMATION: ","PASS" if errors.is_empty() else "FAIL")
    quit(0 if errors.is_empty() else 1)

func _drain() -> void:
    var end := Time.get_ticks_msec()+500
    while Time.get_ticks_msec()<end:
        await process_frame

func _inspect(data: Dictionary) -> void:
    var tag: String = data.id+" "
    _check(home.global_position.distance_to(data.origin)<.002 and absf(home.rotation.y-data.yaw)<.001,tag+"placement")
    var homes := level.get_node("Houses")
    _check(not level.has_node("ResidentialPlotStakes/"+data.id) and homes.get_child_count()==Land.BUILD_PLOTS.size(),tag+"stale marker")
    var count := home.get_node("Structure").find_children("Fixture*","CollisionShape3D",false,false).size()
    _check(count==data.fixtures.size(),tag+"fixture schedule")
    for i in Land.HOMES.size():
        var site := Land.HOMES[i]
        if site.name!=data.id:
            continue
        var yard := level_data.yard_layout(site,i)
        var origin := _flat(home.to_global(Vector3(data.size.x*.5,0,data.size.y*.5)))
        _check(origin.distance_to(Vector2(site.x,site.z))<.003,tag+"registry")
        var gate: Vector2 = data.path.front()
        _check(_flat(home.to_global(Vector3(gate.x,0,gate.y))).distance_to(yard.gate)<.012,tag+"gate misses access")
        var exit: Vector2 = data.path[data.path.size()-2]
        _check(_flat(home.to_global(Vector3(exit.x,0,exit.y))).distance_to(yard.rear_gate)<.012,tag+"yard exit")
    for row: Array in data.rooms:
        var pt := Vector3(row[1]*.01+row[3]*.005,.035,row[2]*.01+row[4]*.005)
        var sound: String = level.get_node("EnvironmentalAudio").surface_at(home.to_global(pt))
        _check(sound==("concrete" if row[0] in ["wash","kitchen"] else "wood"),tag+"surface "+row[0])
    for row: Array in data.doors:
        var across: bool = row[2] in ["N","S"]
        var span: float = row[5 if across else 6]*.01
        var deep: float = row[6 if across else 5]*.01
        var center := Vector3((row[3]+.5*row[5])*.01,1.123,(row[4]+.5*row[6])*.01)
        var through := (Vector3.BACK if across else Vector3.RIGHT)*(deep*.5+.026)
        var along := Vector3.RIGHT if across else Vector3.BACK
        var door := home.get_node_or_null("Doors/"+row[0]) as Doors.DoorController
        _check((door==null)==(row[1]=="open"),tag+row[0]+" wrong door type")
        if door!=null and not door.opened:
            continue
        for t: float in [-.36,0,.36]:
            var p := center+along*(span*t)
            var hit := _ray(p-through,p+through)
            _check(hit.is_empty(),tag+row[0]+" blocked at "+str(p))
    var cover: Vector2 = {"S04":Vector2(1.14,4.2),"C05":Vector2(1.14,7.55),"N04":Vector2(.81,8.061)}[data.id]
    var sky: Vector2 = {"S04":Vector2(6.54,7.75),"C05":Vector2(5.56,6.92),"N04":Vector2(4.16,5.4)}[data.id]
    for p: Vector2 in [cover,sky]:
        var eye := Vector3(p.x,1.868,p.y)
        var hit := _ray(eye,eye+Vector3.UP*4.0)
        _check(home.has_roof(eye)==(p==cover),tag+"shelter mismatch")
        _check(hit.is_empty()==(p==sky),tag+"ceiling contact mismatch")
        if p==cover:
            _check(hit.get("collider")==home.get_node("RoofContact"),tag+"wrong ceiling contact")
    var distant := home.get_node("Distant") as MeshInstance3D
    _check(distant.mesh.get_surface_count()==1 and distant.visibility_range_begin>80,tag+"distant view")
    for part in ["Shell","Trunks","Roof"]:
        var node := home.get_node(part) as MeshInstance3D
        _check(node.get_node_or_null(node.visibility_parent)==distant,tag+"disconnected visibility "+part)
    for tree: Vector3 in data.trunks:
        var p := Vector3(tree.x,.71,tree.y)
        var result := _ray(p+Vector3.LEFT*.381,p+Vector3.RIGHT*.381)
        _check(not result.is_empty() and _owner(result).begins_with("RoomTree"),tag+"trunk contact")
        _check(not home.has_roof(p),tag+"tree under roof")
    if data.id=="S04":
        _check(home.has_roof(Vector3(1,1,4)) and not home.has_roof(Vector3(6,1,8)),tag+"roof opening")
    if data.id=="C05":
        _check(_ray(Vector3(5.281,1.37,7.951),Vector3(5.281,1.37,8.853)).is_empty(),tag+"invisible wall at bedroom")
    if data.id=="N04":
        for x: float in [4.4,6.39]:
            _check(_ray(Vector3(x,1.64,8.06),Vector3(x,1.64,9.04)).is_empty(),tag+"sill blocked")
            _check(not _ray(Vector3(x,.59,8.24),Vector3(x,.59,9.09)).is_empty(),tag+"sill has no contact")
    for node in home.find_children("*","MultiMeshInstance3D",false,false):
        _check(node.multimesh!=null and node.multimesh.instance_count>0 and node.placements.size()==12*node.multimesh.instance_count,tag+"leaf buffer "+str(node.name))
        if DisplayServer.get_name()!="headless":
            _check(node.multimesh.get_aabb().size.length()<47.0 and node.multimesh.get_aabb().size.length()>.1,tag+"foliage bounds")

func _owner(hit: Dictionary) -> String:
    var b := hit.collider as CollisionObject3D
    return str(b.shape_owner_get_owner(b.shape_find_owner(hit.shape)).name)

func _ray(a: Vector3,b: Vector3) -> Dictionary:
    var space := home.get_world_3d().direct_space_state
    return space.intersect_ray(PhysicsRayQueryParameters3D.create(home.to_global(a),home.to_global(b),1,[actor.get_rid()]))

func _flat(p: Vector3) -> Vector2:
    return Vector2(p.x,p.z)

func _place(p: Vector2,y: float) -> void:
    # A test setup between independent trials. set_arrival() would invoke
    # the game action that abandons the active run. Never reposition mid-walk.
    actor.global_position = home.to_global(Vector3(p.x,y+.085,p.y))
    actor.velocity = Vector3.ZERO
    # Reset the eye follower too when the test changes storeys.
    actor._follow_y = actor.global_position.y
    actor.rotation.y = home.rotation.y
    actor.pitch = 0
    actor.head.rotation.x = 0
    actor.reset_physics_interpolation()
    for i in 28:
        await physics_frame
    previous = home.to_local(actor.global_position)
    _check(actor.is_on_floor() and _flat(previous).distance_to(p)<.109,home.plot+" bad stance "+str(p)+" actual "+str(previous))

func _reset() -> void:
    resets += 1

func _traverse(data: Dictionary) -> void:
    var path: Array = data.path.duplicate()
    var first: Vector2 = path.front()+Vector2.DOWN*(data.street_run+.63)
    var last: Vector2 = path.back()+Vector2.UP*.958
    path.push_front(first)
    path.push_back(last)
    var at := home.to_global(Vector3(first.x,0,first.y))
    var y := level_data.surface_height_at(at.x,at.z)-home.global_position.y
    await _place(first,y)
    actor.arrival_reset.connect(_reset)
    air = 0
    for leg in 2:
        var done := true
        for i in range(1,path.size()):
            if not await _walk(path[i-1],path[i]):
                done = false
                break
        if not done:
            break
        for i in 12:
            await physics_frame
        _check(actor.is_on_floor(),home.plot+" unsupported at end of leg")
        previous = home.to_local(actor.global_position)
        path.reverse()
        turns += 1
    actor.arrival_reset.disconnect(_reset)

func _walk(a: Vector2,b: Vector2) -> bool:
    var goal := home.to_global(Vector3(b.x,0,b.y))
    var reached := false
    for i in 240+ceili(a.distance_to(b)*35):
        var offset := _flat(goal-actor.global_position)
        var remaining := offset.length()
        if remaining<.063:
            reached = true
            break
        actor.rotation.y = atan2(-offset.x,-offset.y)
        Input.action_press("ashfall_forward",lerpf(deadzone,1.0,clampf(remaining*1.46,.212,1.0)))
        await physics_frame
        var here := home.to_local(actor.global_position)
        var pos := _flat(here)
        var error := pos.distance_to(Geometry2D.get_closest_point_to_segment(pos,a,b))
        distance += _flat(previous).distance_to(pos)
        worst = maxf(worst,error)
        live_ticks += 1
        air = 0 if actor.is_on_floor() else air+1
        longest_air = maxi(longest_air,air)
        if not _check(air<11 and error<.239 and previous.distance_to(here)<.45 and actor.field_input_active(),home.plot+" lost route at "+str(here)+" to "+str(b)):
            break
        previous = here
    Input.action_release("ashfall_forward")
    return _check(reached,home.plot+" stalled from "+str(a)+" to "+str(b)+" at "+str(previous))

func _aim(p: Vector3) -> void:
    var direction := actor.camera.global_position.direction_to(p)
    actor.rotation.y = atan2(-direction.x,-direction.z)
    actor.pitch = clampf(asin(direction.y),-1.42,1.42)
    actor.head.rotation.x = actor.pitch
    for i in 5:
        await physics_frame

func _press() -> void:
    for down in [true,false]:
        var event := InputEventKey.new()
        event.keycode = KEY_E
        event.physical_keycode = KEY_E
        event.pressed = down
        root.push_input(event,true)
    for i in 3:
        await physics_frame

func _doors(data: Dictionary) -> void:
    for spec: Array in data.doors:
        if spec[1]=="open":
            continue
        var code: String = spec[0]
        var door := home.get_node("Doors/"+code) as Doors.DoorController
        var stance := Vector2.INF
        for entry: Array in data.poses:
            if entry[0]==code and (spec[1]!="pair" or entry[1]=="out"):
                stance = Vector2(entry[2],entry[3])*.01
                break
        await _place(stance,0)
        var key := ("door_ruin_"+home.plot+"_"+code).to_lower()
        for cycle in 2:
            var initial := door.opened
            var first := door.leaves.front() as Doors.Leaf
            await _aim(first.global_position)
            if field._ray_target()!=key:
                await _aim(first.to_global(first.handle_offset))
            if not _check(field._ray_target()==key,key+" ray from "+str(stance)+" hit "+field._ray_target()):
                break
            var prior := field.interaction_checks
            await _press()
            if not _check(field.interaction_checks==prior+1 and door.moving,key+" failed to respond at "+str(stance)):
                break
            for n in 85:
                if not door.moving:
                    break
                await physics_frame
            if not _check(not door.moving and door.opened!=initial and not actor.crouched,key+" failed to swing"):
                break
            toggles += 1
        _check(door.opened==door.initial_open,key+" did not return")
        door.restore()
    # A player in the right-hand half of the sweep blocks both leaves.
    var front := home.get_node("Doors/D01") as Doors.DoorController
    var p := front.position+Vector3(.561,0,-.395)
    await _place(_flat(p),0)
    _check(front.request_toggle()=="Door blocked." and not front.moving,home.plot+" front swing guard")

func _trace(data: Dictionary) -> void:
    # Also reach the object from the public lane without repositioning the player.
    # Follow the original route as far as the turning point, then leave it.
    var branches := {
        "S04":[9,Vector2(3.68,6.56),Vector2(4.26,6.53),Vector2(5.186,6.51),
            Vector2(5.431,7.259),Vector2(6.013,7.692)],
        "C05":[9,Vector2(2.072,4.45),Vector2(3.546,4.389),Vector2(3.572,2.847),
            Vector2(3.616,1.707)],
        "N04":[14,Vector2(2.647,4.156),Vector2(3.403,4.143),Vector2(4.339,4.199),
            Vector2(4.63,5.483),Vector2(4.192,6.418),Vector2(4.272,6.636)]
    }
    var entry: Array = branches[home.plot]
    var road: Vector2 = Land.plot_by_id(home.plot).start
    var start := home.to_local(Vector3(road.x,level_data.height_at(road.x,road.y),road.y))
    var path := [_flat(start)]
    for j in range(1,4):
        path.append(_flat(start).lerp(data.path[0],j*.25))
    path.append_array(data.path.slice(0,entry[0]))
    path.append_array(entry.slice(1))
    var stance: Vector2 = path.back()
    await _place(path[0],start.y)
    actor.arrival_reset.connect(_reset)
    air = 0
    for i in range(1,path.size()):
        if not await _walk(path[i-1],path[i]):
            actor.arrival_reset.disconnect(_reset)
            return
    actor.arrival_reset.disconnect(_reset)
    for j in 12:
        await physics_frame
    _check(_flat(home.to_local(actor.global_position)).distance_to(stance)<.11,home.plot+" object approach")
    var trace := home.get_node("Trace") as StaticBody3D
    await _aim(trace.global_position)
    var key := "clue_ruin_"+home.plot.to_lower()
    if _check(field._ray_target()==key,key+" not reachable from "+str(stance)):
        await _press()
        if _check(field.open_view=="lore_notice" and not field.notice_text.is_empty() and field.notice_title==trace.get_meta(Metadata.CLUE_TITLE),key+" inspect"):
            examined += 1
        field._close()
        await physics_frame
    var before := field.open_view
    await _aim(actor.camera.global_position+home.global_basis.y)
    field._interact(key)
    _check(field.open_view==before,key+" stale focus accepted")
