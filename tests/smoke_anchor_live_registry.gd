extends SceneTree
## A03 actual assembled Crossroads registry; deliberately not a player walk.
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const DESTINATIONS = preload("res://scripts/levels/crossroads_destinations.gd")
const RECOVERY = preload("res://scripts/levels/crossroads_progress.gd")
const MIX = preload("res://scripts/levels/production_audio_mix.gd")
const RULES = preload("res://scripts/levels/crossroads_run_rules.gd")
const CONDITION = preload("res://scripts/levels/crossroads_field_condition.gd")
const BRAIN = preload("res://scripts/levels/crossroads_threat_brain.gd")
const VARIATION = preload("res://scripts/levels/crossroads_run_variation.gd")
const SAFETY = preload("res://scripts/levels/crossroads_safehouse_contrast.gd")
const EXPECTED_CASES := ["store_counter","store_stock","depot_stock","workshop_tools","equipment_stock","utility_records"]
const DISTRICTS := {"N":8,"C":8,"S":5,"W":4,"E":5}
var failures: Array[String] = []
var land := PROFILE.new()
var checks := 0

func _initialize() -> void:
    call_deferred("_run")

func require(ok: bool,message: String) -> void:
    checks += 1
    if not ok:
        failures.append(message)
        push_error(message)

func _keys(data: Dictionary) -> Array:
    var result := data.keys()
    result.sort()
    return result

func _ids(items: Array) -> Array:
    var result := items.duplicate()
    result.sort()
    return result

func _tag(body: Node) -> String:
    return str(body.get_meta("expedition_target",""))

func _active_shape(body: StaticBody3D) -> CollisionShape3D:
    for child in body.get_children():
        if child is CollisionShape3D and not child.disabled and child.shape!=null:
            return child
    return null

# Same pure validator is used against the real scene and deliberate ID
# mutation. No errors are pushed for the expected negative control.
func case_errors(level: Node3D,caches: Dictionary,source_names: Dictionary) -> Array[String]:
    var errors: Array[String] = []
    var expected := _ids(EXPECTED_CASES)
    if _keys(caches)!=expected or _keys(source_names)!=expected or _keys(STATE.SOURCES)!=expected:
        errors.append("case ID set mismatch")
    var physical: Dictionary = {}
    for node in level.find_children("*","StaticBody3D",true,false):
        var body := node as StaticBody3D
        var id := _tag(body)
        if str(body.name).begins_with("RecoveryCase_") or id in EXPECTED_CASES:
            physical[id] = int(physical.get(id,0))+1
        if id in SITES.LEGACY_RESIDENTIAL_KINDS or id in SITES.LEGACY_SHED_KINDS or id.begins_with("drawer_cabinet_"):
            errors.append("retired physical target: "+id)
    if _keys(physical)!=expected:
        errors.append("physical case ID set mismatch")
    for spec in SITES.SOURCES:
        var id := str(spec["id"])
        var body := caches.get(id) as StaticBody3D
        var building := level.get_node_or_null("VillageDestinations/"+str(spec["building"])) as Node3D
        if not is_instance_valid(body) or building==null:
            errors.append("missing case or building: "+id)
            continue
        if _tag(body)!=id:
            errors.append("case tag mismatch: "+id)
        if int(physical.get(id,0))!=1:
            errors.append("case tag not unique: "+id)
        var local: Vector3 = spec["position"]
        var at := body.global_position
        var grade: float = land.surface_height_at(at.x,at.z)
        if body.get_parent()!=building or not Vector2(body.position.x,body.position.z).is_equal_approx(Vector2(local.x,local.z)) or at.y<grade or at.y-grade>0.6:
            errors.append("case location mismatch: "+id)
        var hit := _active_shape(body)
        if (body.collision_layer & 1)==0 or hit==null or not hit.shape is BoxShape3D:
            errors.append("case collision missing: "+id)
        elif not (hit.shape as BoxShape3D).size.is_equal_approx(spec["size"]):
            errors.append("case shape mismatch: "+id)
        if not body.has_node("HingedLid"):
            errors.append("case lid missing: "+id)
    return errors

func _road_distance(at: Vector2) -> float:
    var distance := minf(land.distance_to_line(at,PROFILE.MAIN_ROAD),land.distance_to_line(at,PROFILE.WEST_CART_TRACK))
    distance = minf(distance,land.distance_to_line(at,PROFILE.EAST_FARM_LANE))
    for i in range(PROFILE.DISTRICT_LANES.size()):
        distance = minf(distance,land.distance_to_line(at,land.district_lane_path(i)))
    return distance

# The access strip is visual, seated on the existing physical terrain.
# Inspect real generated mesh vertices, not only reservation constants.
func _strip(mesh: MeshInstance3D,path: Array[Vector2],half_width: float,lift: float,label: String) -> int:
    if mesh==null or mesh.mesh==null or mesh.mesh.get_surface_count()!=1:
        require(false,"Missing generated strip: "+label)
        return 0
    var arrays := mesh.mesh.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    require(vertices.size()>6,"Empty strip: "+label)
    var direction := (path[-1]-path[0]).normalized()
    var length := path[0].distance_to(path[-1])
    var minimum := INF
    var maximum := -INF
    var left := INF
    var right := -INF
    var across := Vector2(-direction.y,direction.x)
    var valid := true
    for vertex in vertices:
        var world := mesh.to_global(vertex)
        var at := Vector2(world.x,world.z)
        var delta := at-path[0]
        minimum = minf(minimum,delta.dot(direction))
        maximum = maxf(maximum,delta.dot(direction))
        left = minf(left,delta.dot(across))
        right = maxf(right,delta.dot(across))
        valid = valid and world.is_finite() and absf(world.y-land.surface_height_at(at.x,at.y)-lift)<0.012
    require(valid,"Strip not terrain seated: "+label)
    require(absf(minimum)<0.03 and absf(maximum-length)<0.03,"Strip endpoint mismatch: "+label)
    require(absf(left+half_width)<0.03 and absf(right-half_width)<0.03,"Strip width mismatch: "+label)
    return vertices.size()

func _check_plots(level: Node3D) -> Dictionary:
    var stakes := level.get_node("ResidentialPlotStakes")
    var roads := level.get_node("Roads")
    var audio := level.get_node("EnvironmentalAudio")
    var state := level.get_world_3d().direct_space_state
    var terrain := level.get_node("Terrain")
    var ids: Dictionary = {}
    var counts := DISTRICTS.duplicate()
    for key in counts:
        counts[key] = 0
    var vertices := 0
    var probes := 0
    var accesses: Array[Dictionary] = []
    require(PROFILE.BUILD_PLOTS.size()==30 and PROFILE.plot_layout_matches(level.get_node("Houses"),stakes),
        "Each of the thirty reservations has exactly one stake or registered occupant")
    for site in PROFILE.BUILD_PLOTS:
        var id := str(site["id"])
        var at: Vector2 = site["at"]
        var half: Vector2 = site["half"]
        var road: Vector2 = site["road"]
        var access: Array[Vector2] = land.plot_access_path(site)
        var plot := stakes.get_node_or_null(id) as Node3D
        require(not ids.has(id) and counts.has(id.left(1)),"Unique district plot: "+id)
        ids[id] = true
        if counts.has(id.left(1)):
            counts[id.left(1)] += 1
        if PROFILE.plot_occupied(id):
            require(plot==null and not roads.has_node("PlotPad_"+id) and not roads.has_node("PlotAccess_"+id),"Retired stake and strips: "+id)
            continue
        require(plot!=null and plot.get_meta("reserved_footprint_m",Vector2.ZERO)==half*2.0,"Actual plot footprint: "+id)
        if plot!=null:
            var labels := plot.find_children("*","Label3D",true,false)
            require(labels.size()==1 and (labels[0] as Label3D).text==id,"Actual plot sign: "+id)
        require(land.plot_reserved(at) and not land.agriculture_reserved(at) and not PROFILE.police_station_excludes_planting(at),"Reserved plot protection: "+id)
        require(access.size()==2 and access[1].is_equal_approx(land.plot_front(site)) and _road_distance(road)<0.08,"Access joins existing road network: "+id)
        vertices += _strip(roads.get_node_or_null("PlotAccess_"+id) as MeshInstance3D,access,1.15,0.055,id+" access")
        var forward := (road-at).normalized()
        var pad: Array[Vector2] = [at-forward*half.y,land.plot_front(site)]
        vertices += _strip(roads.get_node_or_null("PlotPad_"+id) as MeshInstance3D,pad,half.x,0.037,id+" pad")
        for j in range(5):
            var p := access[0].lerp(access[1],float(j)/4.0)
            var height := land.surface_height_at(p.x,p.y)
            require(is_finite(height) and land.plot_access_reserved(p,0.01),"Access reservation: "+id)
            var surface := str(audio.call("outdoor_surface",p))
            # Main-road access begins at its edge; the existing asphalt
            # classification intentionally wins at that mouth.
            require(surface=="gravel" or (j==0 and surface=="asphalt"),"Access surface routing: "+id)
            # Sample actual terrain collision, not decorative strip collision.
            var ray := PhysicsRayQueryParameters3D.create(Vector3(p.x,height+0.35,p.y),Vector3(p.x,height-0.30,p.y),1)
            var hit := state.intersect_ray(ray)
            var valid := not hit.is_empty()
            if valid:
                var pos: Vector3 = hit["position"]
                var collider := hit["collider"] as Node
                var sidewalk := collider!=null and collider.get_parent()!=null and str(collider.get_parent().name) in ["WestSidewalk","EastSidewalk"]
                valid = (collider==terrain and absf(pos.y-height)<0.05) or (sidewalk and absf(pos.y-height)<0.12)
            require(valid,"Access physical terrain sample: "+id+" / "+str(j))
            probes += 1
        accesses.append({"id":id,"center":[at.x,at.y],"start":[access[0].x,access[0].y],"front":[access[1].x,access[1].y],"length_m":access[0].distance_to(access[1])})
    require(counts==DISTRICTS,"District plot totals")
    var pads := 0
    var strips := 0
    for child in roads.get_children():
        pads += int(str(child.name).begins_with("PlotPad_"))
        strips += int(str(child.name).begins_with("PlotAccess_"))
    require(pads==stakes.get_child_count() and strips==pads,"One pad and one access strip per unoccupied plot")
    for i in PROFILE.HOMES.size():
        var path := land.residential_approach_path(i)
        var plot := PROFILE.plot_by_id(PROFILE.HOMES[i].plot_id)
        require(not plot.is_empty() and path.size()>=2 and path[0]==plot.start and roads.has_node("HouseApproach%02d" % i),
            "Occupied reservation connects to the surveyed lane")
    return {"districts":counts,"accesses":accesses,"mesh_vertices":vertices,"terrain_probes":probes}

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST","0")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    level.get_node("AshfallGrassCoverage").set_process(false)
    var field = level.get_node("FieldExpedition")
    var deadline := Time.get_ticks_msec()+60000
    while not field.ready_for_play and not field.installation_failed and Time.get_ticks_msec()<deadline:
        await process_frame
    require(field.ready_for_play and field.profile.ephemeral,"Actual isolated field installation")
    var construction_deadline := Time.get_ticks_msec()+60000
    while not bool(level.get_meta("construction_ready",false)) and Time.get_ticks_msec()<construction_deadline:
        await process_frame
    require(bool(level.get_meta("construction_ready",false)),"Actual Crossroads construction completed")
    await physics_frame
    await physics_frame
    _inspect_registry(level,field)
    if field.ready_for_play and bool(level.get_meta("construction_ready",false)):
        _check_dread_clues(level,field)
        _check_vulnerability(field)
        _check_run_variation(field)
        _check_safehouse_contrast(field)
        _check_accessibility(level,field)
    # Let all synchronous probe/query references leave scope before
    # dismantling the physics world. Stop producers before stopping audio.
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    if field.cues!=null:
        field.cues.silence()
        for voice in field.cues.voices:
            voice.stream = null
        field.cues.clips.clear()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    # AudioServer releases stopped playback on its update thread. Allow
    # real elapsed time with the tree and server still alive, not just
    # two potentially back-to-back headless frames.
    await _drain_audio()
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    await _drain_audio()
    require(not is_instance_valid(level),"Live scene released during teardown")
    print("AF00_A03_TEARDOWN: orphan_nodes=",Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    Node.print_orphan_nodes()
    call_deferred("_finish")

func _drain_audio() -> void:
    # A game timer runs faster than the audio thread under --fixed-fps.
    var deadline := Time.get_ticks_msec() + 500
    while Time.get_ticks_msec() < deadline:
        await process_frame

func _finish() -> void:
    print("AF00_A03_ACCEPTANCE: ","PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)

func _inspect_registry(level: Node3D,field: Node) -> void:
    var report: Dictionary = {}
    if field.ready_for_play:
        if not bool(level.get_meta("construction_ready",false)):
            require(false,"Registry inspected before Crossroads construction completed")
            return
        require(PROFILE.RESIDENTIAL_TERRACES.is_empty(),"Retired terrace schedule remains disabled")
        require(SITES.RESIDENTIAL_KINDS.is_empty() and SITES.SHED_KINDS.is_empty(),"No retired source definitions")
        require((level.get_node("InteriorFinishing").get("operable_cabinets") as Dictionary).is_empty(),"No phantom cabinets")
        require((level.get_node("EverydayWorld").get("shed_searchables") as Dictionary).is_empty(),"No phantom sheds")
        report["plots"] = _check_plots(level)
        var destinations := level.get_node("VillageDestinations")
        var civic: Array[String] = []
        require(destinations.get_child_count()==5,"Exactly five civic destinations")
        for spec in DESTINATIONS.SITES:
            var name := str(spec["name"])
            var building := destinations.get_node_or_null(name) as Node3D
            require(building!=null,"Missing civic anchor: "+name)
            if building!=null:
                var at: Vector2 = spec["center"]
                require(Vector2(building.position.x,building.position.z).is_equal_approx(at) and bool(building.get_meta("outdoor_cache_site",false)),"Outdoor civic anchor: "+name)
                for child in building.get_children():
                    require(str(child.name).begins_with("RecoveryCase_"),"Unexpected remaining civic architecture: "+str(child.get_path()))
                civic.append(name)
        require(int(destinations.get("buildings"))==0,"No generated civic buildings")
        var everyday := level.get_node("EverydayWorld")
        require(not everyday.has_node("VillageCommunityHall") and not everyday.has_node("HallEntranceRamp") and int(everyday.get("public_buildings"))==0,"No community hall or foundation ramp")
        report["civic"] = civic
        var props = field.props
        require(props.spawned==6,"Six constructed cases")
        var errors := case_errors(level,props.caches,field.source_names)
        for error in errors:
            require(false,error)
        var cases: Array[Dictionary] = []
        var physics := level.get_world_3d().direct_space_state
        for spec in SITES.SOURCES:
            var id := str(spec["id"])
            var body := props.caches.get(id) as StaticBody3D
            if body==null:
                continue
            var shape := _active_shape(body)
            if shape==null:
                continue
            var probe := SphereShape3D.new()
            probe.radius = 0.015
            var query := PhysicsShapeQueryParameters3D.new()
            query.shape = probe
            query.transform.origin = shape.global_position
            query.collision_mask = 1
            var registered := false
            for overlap in physics.intersect_shape(query,32):
                if overlap["collider"]==body:
                    registered = true
            require(registered,"Actual case collision registered: "+id)
            cases.append({"id":id,"building":str(body.get_parent().name),"path":str(body.get_path()),"registered_collision":registered})
        report["cases"] = cases
        var safehouse = props.safehouse
        require(is_instance_valid(safehouse.station) and _tag(safehouse.desk)=="safehouse_desk" and _tag(safehouse.storage_desk)=="safehouse_storage","Police reception and recovery storage")
        # Actual transformed campaign fixtures, not just the standalone asset.
        # These are standing-cell/ray probes; E04/R13 still own human traversal.
        var services: Node = safehouse.station.get_node("FacilityServices")
        var approaches := {"facility_medical":Vector3(5.7,1.62,-3.4),"facility_maintenance":Vector3(-4.5,1.62,-3.5),"facility_cooking":Vector3(-4.5,1.62,-3.5)}
        for id in approaches:
            var target := services.get("targets").get(id) as StaticBody3D
            require(is_instance_valid(target) and _tag(target)==id,"Live station service registered: "+id)
            if is_instance_valid(target):
                var eye: Vector3 = safehouse.station.to_global(approaches[id])
                var ray := PhysicsRayQueryParameters3D.create(eye,target.global_position,1)
                require(target.get_world_3d().direct_space_state.intersect_ray(ray).get("collider")==target,"Live station service ray clear: "+id)
                require(eye.distance_to(target.global_position)<=SITES.INTERACT_DISTANCE,"Live service within interaction range: "+id)
        print("AF02_R11_LIVE_STATIONS: medical, maintenance and kitchen rays checked")
        _check_live_cooking(field,safehouse.station,services)
        require(Vector2(safehouse.position.x,safehouse.position.z).is_equal_approx(PROFILE.POLICE_STATION_CENTER) and safehouse.has_node("StationApproach"),"Police anchor and approach")
        require(is_instance_valid(props.board) and _tag(props.board)=="field_board" and is_equal_approx(props.board.position.z,SITES.BOARD_Z),"South road extraction board")
        # Break one actual scene ID, rerun the identical validator, then
        # restore it. Must detect both the tag mismatch and duplicate ID.
        var records := props.caches.get("utility_records") as StaticBody3D
        if records!=null:
            var original := _tag(records)
            records.set_meta("expedition_target","store_counter")
            var broken := case_errors(level,props.caches,field.source_names)
            records.set_meta("expedition_target",original)
            require("case tag mismatch: utility_records" in broken and "case tag not unique: store_counter" in broken,"Broken case ID negative control")
            require(case_errors(level,props.caches,field.source_names).is_empty(),"Restored case ID validates")
            report["negative_control"] = broken
            print("AF00_A03_BROKEN_ID: ",JSON.stringify(broken))
        else:
            require(false,"Missing records negative-control target")
        require(field.ledger.phase==STATE.Phase.READY,"Audit did not start owner expedition")
    report["checks"] = checks
    report["failures"] = failures
    print("AF00_A03_LIVE_REGISTRY: ",JSON.stringify(report))

# Actual campaign controller, transformed station and real rays. Fixture stock
# is seeded by a synthetic recovery in a separate memory-only profile, never
# the owner's save. Synchronous checks restore the original scene state.
func _check_live_cooking(field: Node,station: Node3D,services: Node) -> void:
    var hotplate := services.get("targets").get("facility_cooking") as StaticBody3D
    if not is_instance_valid(hotplate):
        require(false,"Campaign cooking fixture missing hotplate")
        return
    var presentation := hotplate.get_node_or_null("CookingPresentation") as Node3D
    var heat := hotplate.get_node_or_null("CookingPresentation/Saucepan/CookingHeat") as Node3D
    require(presentation!=null and heat!=null,"Campaign uses shared cooking presentation")
    if presentation==null or heat==null:
        return
    var camera := field.get("camera") as Camera3D
    if camera==null or not camera.is_current():
        require(false,"Campaign cooking fixture needs active camera")
        return
    var fixture := RECOVERY.new()
    if not (fixture.open_profile("user://unused_live_cooking_fixture",true) and fixture.begin_run({}) and fixture.settle({"service_records":1,"canned_beans":2,"cookware":1})):
        require(false,"Campaign cooking isolated recovery seed")
        return
    var previous_profile = field.profile
    var previous_view: String = field.open_view
    var previous_selection: Dictionary = field.selected_loadout.duplicate(true)
    var previous_protection: Dictionary = field.protected_items.duplicate(true)
    var previous_message: String = field.ledger.last_message
    var previous_camera := camera.global_transform
    var previous_motion: bool = field.options.reduced_motion
    field.profile = fixture
    field.selected_loadout = {}
    field.protected_items = {}
    field.open_view = "facility_cooking"
    field.options.reduced_motion = false
    camera.global_position = station.to_global(Vector3(-4.5,1.62,-3.5))
    camera.look_at(hotplate.global_position)
    var aimed := camera.global_transform
    var opening := fixture.data.duplicate(true)
    require(str(field.call("_ray_target"))=="facility_cooking","Campaign camera ray reaches actual hotplate")
    field.call("_start_cooking","cook_beans")
    require(not fixture.craft_job.is_empty() and presentation.visible,"Campaign accepted job starts shared props")
    field.call("_tick_cooking",6.0)
    require(fixture.data==opening and float(heat.get("heat_level"))>0.9,"Campaign heat follows clock without early stock commit")
    var simmer := heat.get_node("SimmerLoop") as AudioStreamPlayer3D
    require(simmer.bus==MIX.INTERACTIONS and simmer.max_distance<=4.0,"Campaign cooking uses bounded production interaction mix")
    require(camera.global_transform.is_equal_approx(aimed),"No forced camera motion during cooking")
    camera.look_at(camera.global_position+Vector3.UP,Vector3.FORWARD)
    require(str(field.call("_ray_target"))!="facility_cooking","Campaign camera leaves the hotplate")
    field.call("_tick_cooking",1.0)
    require(is_equal_approx(float(fixture.craft_job.get("remaining_ms",-1)),5000.0) and fixture.data==opening and presentation.visible,"Campaign cooking continues unattended without early settlement")
    field.call("_cancel_cooking")
    require(fixture.craft_job.is_empty() and fixture.data==opening and not presentation.visible and not simmer.playing,"Campaign explicit cancellation clears heat and sound without settlement")
    field.call("_start_cooking","cook_beans")
    require(fixture.craft_job.is_empty() and not presentation.visible,"Campaign rejects start without hotplate ray")
    camera.global_transform = aimed
    field.options.reduced_motion = true
    field.call("_start_cooking","cook_beans")
    field.call("_tick_cooking",6.0)
    require(presentation.visible and bool(presentation.get("reduced_motion")) and not (presentation.get_node("Saucepan/StirringSpoon") as Node3D).visible,"Campaign reduced motion retains static cookware without stirring")
    for visual in heat.get_children():
        if visual is MeshInstance3D:
            require(not visual.visible,"Reduced motion suppresses animated steam and bubbles")
    # The hotplate requires local aim to start, but a powered job can finish
    # without an open panel or a camera pointed at the station.
    field.open_view = ""
    camera.look_at(camera.global_position+Vector3.UP,Vector3.FORWARD)
    field.call("_tick_cooking",6.0)
    require(fixture.craft_job.is_empty() and int(fixture.data["stash"].get("prepared_beans",0))==1 and int(fixture.data["stash"].get("canned_beans",0))==1 and int(fixture.data["stash"].get("cookware",0))==1,"Campaign completion commits exactly one meal, retains cookware")
    require(int(fixture.data["revision"])==int(opening["revision"])+1 and int(fixture.data["credits"])==int(opening["credits"]),"Campaign preparation changes stock once, not credits")
    require(str(heat.get("last_cue"))=="complete" and not simmer.playing and not presentation.visible,"Campaign committed completion clears heat and signals success")
    var completed := fixture.data.duplicate(true)
    field.call("_tick_cooking",30.0)
    require(fixture.data==completed,"Campaign repeated tick cannot duplicate output")
    services.call("set_cooking_active",false)
    services.call("set_cooking_reduced_motion",previous_motion)
    field.profile = previous_profile
    field.selected_loadout = previous_selection
    field.protected_items = previous_protection
    field.options.reduced_motion = previous_motion
    field.open_view = previous_view
    field.ledger.last_message = previous_message
    camera.global_transform = previous_camera
    field.call("_ray_target")
    print("AF02_R072_LIVE_COOKING: campaign ray, cancellation, unattended cooking, clock, reduced motion, mix and single settlement checked")

# Actual assembled clue bodies and campaign camera, with reversible fixture
# transforms. Verify both successful read and out-of-range rejection.
func _check_dread_clues(level: Node3D,field: Node) -> void:
    var before_failures := failures.size()
    var camera := field.get("camera") as Camera3D
    var player := level.get_node("Player") as CharacterBody3D
    var original_camera := camera.global_transform
    var original_mouse := Input.mouse_mode
    var original_lock: bool = player.get("controls_locked")
    var original_profile: Dictionary = field.profile.data.duplicate(true)
    var original_pack: Dictionary = field.ledger.pack.duplicate(true)
    var original_phase: int = field.ledger.phase
    var original_sources: Dictionary = field.ledger.remaining.duplicate(true)
    var original_objective: String = str(field.call("_objective_guidance"))
    var original_heard: int = field.threat.brain.heard_count
    var original_sequence: int = field.threat_noise_sequence
    var specs := {
        "clue_dread_departure":"EverydayWorld/NorthBusStop/LastWaitingPassenger/DreadDepartureLog",
        "clue_dread_roll_call":"EverydayWorld/VillageMeetingGreen/PublicBench/DreadRollCall"
    }
    var counts: Dictionary = {}
    for node in level.find_children("*","StaticBody3D",true,false):
        var id := _tag(node)
        if id.begins_with("clue_dread_"):
            counts[id] = int(counts.get(id,0))+1
    require(counts.size()==specs.size(),"D07 exact physical clue set")
    for id in specs:
        var body := level.get_node_or_null(specs[id]) as StaticBody3D
        require(is_instance_valid(body) and counts.get(id,0)==1,"D07 unique existing-site clue: "+id)
        if body==null:
            continue
        require(_active_shape(body)!=null and str(body.get_meta("dread_classification",""))=="cosmetic","D07 thin physical cosmetic document: "+id)
        var title := str(body.get_meta("clue_title",""))
        var words := str(body.get_meta("clue_text",""))
        require(not title.is_empty() and words.length()>30,"D07 authored document content: "+id)
        camera.global_position = body.to_global(Vector3(0,0,0.55))
        camera.look_at(body.global_position)
        require(str(field.call("_ray_target"))==id,"D07 real short-range camera ray: "+id)
        field.call("_interact",id)
        require(field.open_view=="lore_notice" and field.notice_title==title and field.notice_text==words,"D07 optional reading panel displays exact clue: "+id)
        if field.open_view=="lore_notice":
            field.call("_close")
        camera.global_position = body.to_global(Vector3(0,0,SITES.INTERACT_DISTANCE+2.0))
        camera.look_at(body.global_position)
        field.call("_interact",id)
        require(field.open_view.is_empty(),"D07 distant direct interaction rejected: "+id)
        if not field.open_view.is_empty():
            field.call("_close")
    camera.global_transform = original_camera
    player.set("controls_locked",original_lock)
    Input.mouse_mode = original_mouse
    field.call("_ray_target")
    require(field.profile.data==original_profile and field.ledger.pack==original_pack and field.ledger.remaining==original_sources and field.ledger.phase==original_phase,"D07 reading does not alter stock, sources, progression or phase")
    require(str(field.call("_objective_guidance"))==original_objective,"D07 required objective unchanged")
    require(field.threat.brain.heard_count==original_heard and field.threat_noise_sequence==original_sequence,"D07 reading does not generate gameplay threat noise")
    if failures.size()==before_failures:
        print("AF03_D07_STORY: PASS")

# The real campaign adapter is exercised synchronously with isolated ledger
# and condition instances, never touching the player's persistent profile.
func _check_vulnerability(field: Node) -> void:
    var initial := failures.size()
    var player := field.get("player") as CharacterBody3D
    var saved_ledger = field.ledger
    var saved_condition = field.condition
    var saved_profile = field.profile
    var saved_exhausted: bool = player.get("exhausted")
    var saved_profile_data: Dictionary = saved_profile.data.duplicate(true)
    var fixture_profile := RECOVERY.new()
    require(fixture_profile.open_profile("user://unused_d10_fixture",true),"D10 isolated equipment profile")
    var light := STATE.new()
    var heavy := STATE.new()
    require(light.begin(73939) and heavy.begin(73939),"D10 equal-seed ledger pair")
    require(light.remaining==heavy.remaining,"D10 equal seed yields same source stock")
    light.pack = {"bandage":1,"water":1}
    heavy.pack = {"bandage":1,"water":1,"tool_kit":2,"spare_parts":3}
    require(heavy.weight_g()<=STATE.CAPACITY_G,"D10 heavy comparison within capacity")
    var condition := CONDITION.new()
    field.profile = fixture_profile
    field.condition = condition
    field.ledger = light
    player.set("exhausted",false)
    var light_stock := light.pack.duplicate(true)
    var heavy_stock := heavy.pack.duplicate(true)
    var opening_profile := fixture_profile.data.duplicate(true)
    field.call("_apply_encumbrance")
    var light_speed: float = player.get("mobility_scale")
    var light_cost: float = player.get("sprint_cost_scale")
    var light_noise := float(field.call("_dread_noise_radius",BRAIN.WALK_HEARING,"footstep"))
    require(is_equal_approx(float(player.get("stamina_recovery_scale")),1.0),"D10 prepared condition retains full recovery")
    field.ledger = heavy
    field.call("_apply_encumbrance")
    var heavy_noise := float(field.call("_dread_noise_radius",BRAIN.WALK_HEARING,"footstep"))
    require(float(player.get("mobility_scale"))<light_speed and float(player.get("mobility_scale"))>=0.82 and float(player.get("sprint_cost_scale"))>light_cost,"D10 existing mass speed and cost remain authoritative")
    require(heavy_noise>light_noise and heavy_noise<=BRAIN.WALK_HEARING*1.15,"D10 heavy footsteps modestly louder")
    var distance := (light_noise+heavy_noise)*0.5
    require(not BRAIN.audible(distance,light_noise,false) and BRAIN.audible(distance,heavy_noise,false),"D10 paired equal-distance hearing difference")
    player.set("exhausted",true)
    require(float(field.call("_dread_noise_radius",BRAIN.WALK_HEARING,"footstep"))>heavy_noise,"D10 exhausted moving player is louder")
    require(float(field.call("_dread_noise_radius",BRAIN.CROUCH_HEARING,"footstep"))<=BRAIN.CROUCH_HEARING*1.20 and float(field.call("_dread_noise_radius",20.0,"distraction"))==20.0,"D10 bounded crouch and unchanged distraction")
    require(float(field.call("_dread_noise_radius",4.0,"door"))==4.0 and float(field.call("_dread_noise_radius",32.0,"landing"))<=32.0*1.20,"D10 typed noise isolation")
    condition.energy = 10.0
    condition.hydration = 10.0
    condition.health = 10.0
    field.call("_apply_encumbrance")
    var depleted := float(player.get("stamina_recovery_scale"))
    require(is_equal_approx(depleted,0.70),"D10 injury and dehydration have recovery floor")
    require(fixture_profile.data==opening_profile and light.pack==light_stock and heavy.pack==heavy_stock,"D10 adapters are read-only")
    # Existing consumables remain the only authority for restoring condition.
    require(condition.use(heavy,"bandage") and condition.use(heavy,"water"),"D10 existing treatment and hydration are usable")
    condition.energy = 100.0
    field.call("_apply_encumbrance")
    require(float(player.get("stamina_recovery_scale"))>depleted and not heavy.pack.has("bandage") and not heavy.pack.has("water"),"D10 recovery responds to consumed supplies exactly once")
    require(not condition.use(heavy,"bandage"),"D10 no repeated treatment without stock")
    fixture_profile.data["upgrades"]["field_harness"] = true
    fixture_profile.data["equipment"] = {"flashlight_ms":600000,"harness_condition":100}
    field.call("_apply_encumbrance")
    var repaired_cost := float(player.get("sprint_cost_scale"))
    fixture_profile.data["equipment"]["harness_condition"] = 0
    field.call("_apply_encumbrance")
    require(is_equal_approx(repaired_cost,float(player.get("sprint_cost_scale"))*0.85),"D10 functioning harness reduces existing stamina cost; broken harness does not")
    heavy.phase = STATE.Phase.EXTRACTED
    field.call("_apply_encumbrance")
    require(is_equal_approx(float(player.get("mobility_scale")),1.0) and is_equal_approx(float(player.get("sprint_cost_scale")),1.0),"D10 extraction clears pack penalties")
    var recovery := RULES.stamina_recovery(condition.energy,condition.hydration,condition.health)
    require(is_equal_approx(float(player.get("stamina_recovery_scale")),recovery),"D10 condition still affects recovery between runs")
    require(float(field.call("_dread_noise_radius",14.0,"footstep"))==14.0,"D10 non-active noise unchanged")
    field.profile = saved_profile
    field.ledger = saved_ledger
    field.condition = saved_condition
    player.set("exhausted",saved_exhausted)
    field.call("_apply_encumbrance")
    require(saved_profile.data==saved_profile_data,"D10 owner profile untouched")
    if failures.size()==initial:
        print("AF03_D10_VULNERABILITY: PASS")

# Isolated on-disk profile, including existing interrupted-run recovery.
# The accepted run counter alone determines the next variant after restart.
func _check_run_variation(field: Node) -> void:
    var initial := failures.size()
    var saved_profile = field.profile
    var saved_ledger = field.ledger
    var saved_data: Dictionary = saved_profile.data.duplicate(true)
    var prefix := "user://d12_variation_"+str(OS.get_process_id())
    var files := [prefix+".0.json",prefix+".1.json",prefix+".0.json.tmp",prefix+".1.json.tmp"]
    for path in files:
        if FileAccess.file_exists(path):
            require(false,"D12 isolated fixture path already exists")
            return
    var store := RECOVERY.new()
    var ok := store.open_profile(prefix) and store.begin_run({})
    require(ok,"D12 isolated first durable run")
    if ok:
        var first: int = int(store.data["started"])
        var before := VARIATION.ambient_seed(first)
        var reopened := RECOVERY.new()
        require(reopened.open_profile(prefix),"D12 interrupted run reopen")
        require(int(reopened.data["started"])==first and int(reopened.data["abandoned"])==1 and not bool(reopened.data["active"]),"D12 existing interrupted-run loss preserved")
        require(VARIATION.ambient_seed(int(reopened.data["started"]))==before,"D12 durable seed identity survives restart")
        require(reopened.begin_run({}),"D12 next accepted run")
        var second: int = int(reopened.data["started"])
        require(second==first+1 and VARIATION.ambient_seed(second)!=before,"D12 next run has new ambient seed")
        var ledger := STATE.new()
        require(ledger.begin_live(second*73939,false,false),"D12 actual next-run ledger")
        field.profile = reopened
        field.ledger = ledger
        var snapshot: Dictionary = reopened.data.duplicate(true)
        var stock: Dictionary = ledger.remaining.duplicate(true)
        var base := "Original observation."
        var words := str(field.call("_dread_document_text","clue_dread_departure",base))
        require(words!=base and words==str(field.call("_dread_document_text","clue_dread_departure",base)),"D12 optional document remains stable within run")
        require(str(field.call("_dread_document_text","clue_unknown",base))==base,"D12 non-authored document unchanged")
        require(reopened.data==snapshot and ledger.remaining==stock and int(ledger.remaining["utility_records"]["service_records"])==1,"D12 lore does not mutate profile or required case")
        require(ledger.abandon() and reopened.abandon_active(),"D12 existing abandonment authority")
        require(str(field.call("_dread_document_text","clue_dread_departure",base))==base,"D12 non-active document returns original")
        field.profile = saved_profile
        field.ledger = saved_ledger
    for path in files:
        if FileAccess.file_exists(path):
            require(DirAccess.remove_absolute(ProjectSettings.globalize_path(path))==OK,"D12 temporary profile cleanup")
    require(saved_profile.data==saved_data,"D12 owner profile untouched")
    for run_number in range(1,33):
        var seeded := STATE.new()
        require(seeded.begin_live(run_number*73939,run_number==1,false),"D12 seed ledger starts")
        require(int(seeded.remaining["utility_records"]["service_records"])==1,"D12 required records available across seed matrix")
    if failures.size()==initial:
        print("AF03_D12_PERSISTENCE: PASS")

func _check_safehouse_contrast(field: Node) -> void:
    var initial := failures.size()
    var saved_ledger = field.ledger
    var saved_profile = field.profile
    var snapshot: Dictionary = saved_profile.data.duplicate(true)
    var station_at: Vector3 = field.props.safehouse.desk.global_position
    var board_at: Vector3 = field.props.board.global_position
    require(SAFETY.protected_south(station_at) and SAFETY.protected_south(board_at),"D13 actual both extraction targets outside threat territory")
    require(SAFETY.calm_room(station_at,true) and not SAFETY.calm_room(board_at,false),"D13 station interior calm; outdoor board retains ordinary ambience")
    require(not SAFETY.protected_south(Vector3(0,0,118.0)) and SAFETY.protected_south(Vector3(0,0,118.01)),"D13 boundary agrees with inclusive threat limit")
    require(not SAFETY.calm_room(Vector3(0,0,0),true),"D13 northern interiors do not gain protected calm mix")
    var isolated := RECOVERY.new()
    require(isolated.open_profile("user://unused_d13_fixture",true),"D13 isolated preparation profile")
    var ledger := STATE.new()
    field.ledger = ledger
    field.profile = isolated
    var before: Dictionary = isolated.data.duplicate(true)
    require(str(field.call("_south_road_status")).contains("preparation available"),"D13 ready state feedback")
    var preparation := str(field.call("_preparation_summary"))
    require(preparation.contains("Flashlight:") and preparation.contains("Not installed"),"D13 actual equipment preparation summary")
    require(isolated.data==before,"D13 preparation display is read-only")
    require(isolated.begin_run({}) and ledger.begin_live(73939,true,false),"D13 isolated active expedition")
    var active_snapshot: Dictionary = isolated.data.duplicate(true)
    require(str(field.call("_south_road_status")).contains("still active") and not bool(field.call("_facility_available")),"D13 arrival alone grants neither settlement nor preparation")
    require(not bool(field.call("dread_cue_can_finish",station_at,true)) and not bool(field.call("dread_cue_can_finish",board_at,false)),"D13 both recovery targets suppress director playback")
    require(isolated.data==active_snapshot and ledger.phase==STATE.Phase.ACTIVE,"D13 boundary display does not settle or change profile")
    field.ledger = saved_ledger
    field.profile = saved_profile
    require(saved_profile.data==snapshot,"D13 owner profile untouched")
    if failures.size()==initial:
        print("AF03_D13_SAFEHOUSE: PASS")

func _check_accessibility(level: Node3D,field: Node) -> void:
    var initial := failures.size()
    var old_hud: bool = field.show_field_hud
    field.show_field_hud = true
    var options = field.options
    var saved: Dictionary = options.snapshot()
    var old_phase: int = field.ledger.phase
    var old_view: String = field.open_view
    var old_flash: float = field.damage_flash
    var old_injury: float = field.injury_text_seconds
    var old_notice: float = field.notice_seconds
    var old_notice_text: String = field.notice_label.text
    var profile_before: Dictionary = field.profile.data.duplicate(true)
    var stock_before: Dictionary = field.ledger.remaining.duplicate(true)
    var enemy = field.threat
    var heard: int = enemy.brain.heard_count
    var target: Vector3 = enemy.brain.target
    var at := Vector3(0,0,-104)
    var exposure := float(level.call("dread_exposure_at",at))
    var env := (level.get_node("Atmosphere") as WorldEnvironment).environment
    var ambient_energy := env.ambient_light_energy
    var master_before := AudioServer.get_bus_volume_db(0)
    var threat_bus := AudioServer.get_bus_index(MIX.THREAT)
    var world_bus := AudioServer.get_bus_index(MIX.WORLD)
    var threat_gain := AudioServer.get_bus_volume_db(threat_bus)
    var world_gain := AudioServer.get_bus_volume_db(world_bus)
    options.field_brightness = 1.30
    options.quiet_ambience = true
    options.extended_feedback = true
    options.reduced_flash = true
    options.reduced_motion = true
    options.mute = true
    field.call("_apply_options")
    require(env.adjustment_enabled and is_equal_approx(env.adjustment_brightness,1.30) and is_equal_approx(env.ambient_light_energy,ambient_energy),"D14 brightness changes presentation only")
    require(is_equal_approx(AudioServer.get_bus_volume_db(world_bus),float(MIX.TRIMS[MIX.WORLD])-6.0) and is_equal_approx(AudioServer.get_bus_volume_db(threat_bus),threat_gain) and AudioServer.is_bus_mute(0),"D14 quiet ambience and mute preserve threat cue trim")
    require(is_equal_approx(float(level.call("dread_exposure_at",at)),exposure),"D14 brightness does not change sight exposure")
    field.ledger.phase = STATE.Phase.ACTIVE
    field.open_view = ""
    field.damage_flash = 1.0
    field.injury_text_seconds = 2.5
    field.call("_refresh_hud")
    require(field.warning_label.is_visible_in_tree() and field.warning_label.text.contains("INJURED") and is_zero_approx(field.damage_overlay.color.a),"D14 essential injury caption survives mute and reduced flash")
    field.damage_flash = 0.0
    field.call("_refresh_hud")
    require(field.warning_label.is_visible_in_tree(),"D14 caption lifetime independent of visual flash")
    field.injury_text_seconds = 0.0
    require(str(field.call("_critical_feedback",true)).contains("EVADE") and str(field.call("_critical_feedback",false)).is_empty(),"D14 warning only describes actual contact, no hidden target indicator")
    field.call("_notify","D14 local action fixture")
    require(is_equal_approx(field.notice_seconds,4.5),"D14 extended local feedback")
    field.ledger.phase = STATE.Phase.EXTRACTED
    require(str(field.call("_critical_feedback",true)).is_empty(),"D14 recovery has no stale contact warning")
    field.ledger.phase = old_phase
    field.open_view = old_view
    field.damage_flash = old_flash
    field.injury_text_seconds = old_injury
    field.notice_seconds = old_notice
    field.notice_label.text = old_notice_text
    field.show_field_hud = old_hud
    options.assign_values(saved)
    field.call("_apply_options")
    field.call("_refresh_hud")
    require(is_equal_approx(AudioServer.get_bus_volume_db(world_bus),world_gain) and is_equal_approx(AudioServer.get_bus_volume_db(0),master_before) and is_equal_approx(env.adjustment_brightness,float(saved["field_brightness"])),"D14 preferences restore without compounding")
    require(field.profile.data==profile_before and field.ledger.remaining==stock_before and enemy.brain.heard_count==heard and enemy.brain.target==target,"D14 settings leave ledger, profile and threat evidence unchanged")
    if failures.size()==initial:
        print("AF03_D14_ACCESSIBILITY: PASS")
