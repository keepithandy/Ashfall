extends SceneTree
## Level acceptance: authored layout, terrain collision, controls and actual render receipts.
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const EXPEDITION_STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const EXPEDITION_SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
var failures: Array[String] = []
var terrain = PROFILE.new()

func _initialize() -> void:
    call_deferred("_run")

func require(value: bool, message: String) -> void:
    if not value:
        failures.append(message)

func _settle(frames: int) -> void:
    for i in range(frames):
        await physics_frame

func _capture(name: String) -> void:
    var output := OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if output.is_empty() or DisplayServer.get_name()=="headless":
        return
    await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    require(image != null and not image.is_empty(),"No rendered screenshot: "+name)
    if image != null and not image.is_empty():
        require(image.save_png(output.path_join(name+".png")) == OK,"Screenshot write failed: "+name)

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    # This suite asserts original prefab geometry and exact legacy receipts.
    # The default V2 world has its own integration test and startup gate.
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST","1")
    if DisplayServer.get_name()=="headless":
        OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    var player = level.get_node("Player")
    var houses := level.get_node("Houses")
    var plots := level.get_node("HomesteadBoundaries")
    await _settle(30)
    require(houses.get_child_count()==12,"Expected twelve residences")
    for site in PROFILE.HOMES:
        var house := houses.get_node_or_null(str(site["name"])) as Node3D
        if house == null:
            failures.append("Missing residence: "+str(site["name"]))
            continue
        require(absf(house.position.y-(terrain.site_floor_height(site)+0.04))<0.02,"Ungrounded house: "+str(site["name"]))
        var plot := plots.get_node_or_null("Homesteads/"+str(site["name"])) as Node3D
        if plot == null:
            failures.append("Missing homestead: "+str(site["name"]))
            continue
        for key in ["front_gate","rear_opening"]:
            var gate: Vector3 = plot.get_meta(key)
            var shape := CapsuleShape3D.new()
            shape.radius = 0.32
            shape.height = 1.78
            var query := PhysicsShapeQueryParameters3D.new()
            query.shape = shape
            query.transform = Transform3D(Basis.IDENTITY,gate+Vector3.UP*0.95)
            query.collision_mask = 1
            require(level.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(),"Blocked gate: "+str(site["name"])+" "+key)
    var interiors := level.get_node("InteriorFinishing")
    require(int(interiors.get("houses_finished"))==12,"Expected twelve finished interiors")
    require(int(interiors.get("realistic_houses"))==12 and int(interiors.get("rounded_textiles"))==60,"Missing twelve residence realism passes or rounded textiles")
    require(int(interiors.get("drainage_runs"))==22 and int(interiors.get("aged_wall_faces"))>=48 and int(interiors.get("window_repairs"))>=14,"Architectural weathering incomplete")
    require(int(interiors.get("complete_pbr_assignments"))>=48,"Incomplete matched architectural PBR texture sets")
    require(int(interiors.get("draft_houses"))==3,"Expected three restrained draft-affected households")
    _check_production_finish(level)
    for site in PROFILE.HOMES:
        var finish := level.get_node_or_null("Houses/"+str(site["name"])+"/RealismFinish")
        require(finish!=null and int(finish.get_meta("aged_wall_faces",0))>0,"Missing grounded wall aging: "+str(site["name"]))
        if finish!=null:
            var exposure := float(finish.get_meta("er03_wall_exposure",-1.0))
            require(exposure>=0.55 and exposure<=0.96,"ER-03 wall exposure missing")
            var overlay := finish.get_node_or_null("PlasterDampAndFlaking") as MeshInstance3D
            require(overlay!=null and overlay.mesh.surface_get_material(0) is ShaderMaterial,"ER-03 wall material missing")
        var fence_plot := plots.get_node_or_null("Homesteads/"+str(site["name"]))
        if fence_plot!=null:
            var boards := fence_plot.get_node_or_null("WeatheredBoards") as MultiMeshInstance3D
            require(boards!=null and boards.multimesh.use_colors,"ER-03 fence finish missing")
            # Dummy headless rendering does not provide reliable color
            # readback. Actual instance variation is required in smoke_startup.
            if boards!=null:
                require(boards.multimesh.instance_count>4,"ER-03 fence boards missing instances")
        if str(site["kind"]) not in ["blue_sill","lane_brick"]:
            var trim := level.get_node_or_null("Houses/"+str(site["name"])+"/InteriorFinish/PartitionJoinery")
            require(trim!=null and int(trim.get_meta("pieces",0))==8,"Original partition trim missing")
            if trim!=null:
                require(trim.find_children("*","CollisionObject3D",true,false).is_empty(),"Partition trim added collision")
        var bed := level.get_node_or_null("Houses/"+str(site["name"])+"/InteriorFinish/Furnishings/TimberBed")
        require(bed!=null,"Missing bed for realism inspection")
        if bed!=null:
            require(str(bed.get_meta("bedroom_finish_revision",""))=="woven_quilt_joinery_v1","Missing bedroom realism revision")
            require(bed.get_node("BedroomFinish").find_children("*","CollisionObject3D",true,false).is_empty(),"Bedding added collision")
            for part in ["Mattress","Pillow","FoldedCover"]:
                var textile := bed.get_node_or_null(part) as MeshInstance3D
                require(textile!=null and textile.mesh is ArrayMesh,"Textile shape still a rigid primitive: "+str(site["name"])+"/"+part)
                if textile!=null:
                    var mat := textile.material_override as StandardMaterial3D
                    require(mat!=null and mat.albedo_texture!=null,"Missing woven surface material: "+part)
    require(int(interiors.get("ramps"))==20,"Expected twenty grounded entrance ramps")
    require(int(interiors.get("modular_ceilings"))==4,"Expected four modular ceilings")
    require(int(interiors.get("furniture_count"))==36,"Expected three new furnishings per residence")
    require(int(interiors.get("electrical_fixtures"))==36,"Expected 36 residential electrical fixtures")
    var cabinets: Dictionary = interiors.get("operable_cabinets")
    require(cabinets.size()==12,"Expected 12 operable residential cabinets")
    var compartments: Dictionary = interiors.get("compartment_mechanisms")
    var switches: Dictionary = interiors.get("unpowered_switches")
    require(compartments.size()==24,"Expected two extra compartments per cabinet")
    require(switches.size()==12,"Expected twelve unpowered switches")
    var entry_switch := switches.get("switch_SouthWhiteYard") as StaticBody3D
    if entry_switch!=null:
        require(str(interiors.call("toggle_unpowered_switch","switch_SouthWhiteYard"))=="Switch clicked. No power.","Unpowered switch feedback missing")
        require(bool(entry_switch.get_meta("switch_on")),"Switch did not toggle")
        interiors.call("toggle_unpowered_switch","switch_SouthWhiteYard")
        require(not bool(entry_switch.get_meta("switch_on")),"Switch did not reset")
    else:
        require(false,"Benchmark switch missing")
    require(int(interiors.get("porch_lights"))==3 and int(interiors.get("abandoned_rooms"))==12,"Missing nighttime residential dressing")
    for residential_id in EXPEDITION_SITES.RESIDENTIAL_KINDS:
        require(cabinets.has(residential_id),"Residential loot furniture missing: "+str(residential_id))
    var cabinet := cabinets.get("cabinet_SouthWhiteYard") as StaticBody3D
    if cabinet!=null:
        var response: String = interiors.call("toggle_cabinet","cabinet_SouthWhiteYard")
        await _settle(2)
        var mid_drawer := cabinet.get_node("Drawer2") as Node3D
        require(mid_drawer.position.z>0.0 and mid_drawer.position.z<0.23,"Drawer movement snapped instead of animating")
        await _settle(22)
        require(response.begins_with("Drawer open") and bool(cabinet.get_meta("drawer_open")),"Cabinet drawer did not open")
        var drawer := cabinet.get_node("Drawer2") as Node3D
        var extension := cabinet.get_node("OpenDrawerCollision") as CollisionShape3D
        require(is_equal_approx(drawer.position.z,0.23) and not extension.disabled,"Drawer geometry/collision not synchronized")
        interiors.call("toggle_cabinet","cabinet_SouthWhiteYard")
        await _settle(24)
        require(is_zero_approx(drawer.position.z) and extension.disabled,"Drawer collision not closed")
    else:
        require(false,"Missing south residence cabinet")
    var sound := level.get_node("EnvironmentalAudio")
    if OS.get_environment("ASHFALL_REQUIRE_AUDIO")=="1":
        require(int(sound.get("loaded_clips"))>=11,"Audio review pack failed to load")
    _check_seams(level)
    _check_house_joins_and_road(level)
    require(int(plots.get("gates"))==12,"Expected twelve front gates")
    require(int(plots.get("rear_openings"))==12,"Expected twelve rear openings")
    require(int(plots.get("fence_spans"))>=300,"Homestead boundary generation insufficient")
    require(int(level.get("route_meshes"))==17+PROFILE.DISTRICT_LANES.size()+PROFILE.DISTRICT_WALKS.size(),"Expected legacy routes plus district lanes and walks")
    require(int(level.get("shoulder_meshes"))==2,"Expected both road shoulders")
    require(int(level.get("pedestrian_meshes"))==2,"Expected both terrain-following sidewalks")
    require(int(level.get("sidewalk_joint_meshes"))==2 and int(level.get("crown_variants_used"))==4,"Missing sidewalk slab detail or alternate tree crowns")
    for sidewalk_name in ["WestSidewalk","EastSidewalk"]:
        var sidewalk := level.get_node_or_null("Roads/"+sidewalk_name) as MeshInstance3D
        require(sidewalk!=null and sidewalk.get_child_count()>0 and sidewalk.get_child(0) is StaticBody3D,"Missing sidewalk collision: "+sidewalk_name)
    require(int(level.get("trees_placed"))>=100,"Local woodland generation insufficient")
    _check_living_landscape(level)
    _check_everyday_world(level)
    var everyday := level.get_node("EverydayWorld")
    require(int(everyday.get("abandoned_yards"))>=10 and int(everyday.get("debris_pieces"))>=40,"Abandonment density incomplete")
    require(int(plots.get("damaged_spans"))>0,"Damaged fence treatment missing")
    var shed_boxes: Dictionary = everyday.get("shed_searchables")
    require(shed_boxes.size()==3,"Missing three searchable shed boxes")
    for id in EXPEDITION_SITES.SHED_KINDS:
        var box := shed_boxes.get(id) as StaticBody3D
        require(box!=null and box.get_meta("expedition_target")==id,"Shed box ray target missing")
    var boarded := 0
    require(int(everyday.get("public_story_scenes"))==2,"Public story scenes missing")
    require(int(everyday.get("shaped_bins"))==int(everyday.get("bins")) and int(everyday.get("shaped_bins"))>0,"Waste bins remain primitive bodies")
    require(int(level.get_node("VillageInfrastructure").get("evacuation_landmarks"))==1,"South evacuation scene missing")
    for site in PROFILE.HOMES:
        var detail := level.get_node_or_null("Houses/"+str(site["name"])+"/InteriorFinish/HouseholdDetails")
        require(detail!=null and detail.has_meta("story_note"),"Missing property-specific story note")
        if detail!=null:
            var evacuation := detail.get_node_or_null("EvacuationTrace") as Node3D
            require(evacuation!=null and evacuation.has_meta("scene"),"Missing evacuation dressing: "+str(site["name"]))
            if evacuation!=null:
                require(evacuation.find_children("*","CollisionObject3D",true,false).is_empty(),"Evacuation dressing introduced collision")
                if str(evacuation.get_meta("scene"))=="packed_luggage":
                    var luggage := evacuation.get_node_or_null("HalfPackedCase") as Node3D
                    require(luggage!=null and str(luggage.get_meta("asset_revision",""))=="lined_travel_case_v2","Missing detailed travel case")
                    if luggage!=null:
                        var hinge := luggage.get_node_or_null("RearHingeLid") as Node3D
                        require(hinge!=null and is_equal_approx(hinge.rotation.x,-1.18),"Travel case lid is not hinged")
                        require(not luggage.find_children("LuggageSurfaces*","MeshInstance3D",false,false).is_empty(),"Travel case surfaces not batched")
                        require(luggage.has_node("LinedFloor") and luggage.has_node("CurvedLeatherHandle") and luggage.has_node("FoldedShirt"),"Travel case details missing")
                        require(not luggage.has_meta("expedition_target"),"Decorative case gained a loot target")
        if detail!=null and str(site["name"])!="SouthWhiteYard":
            var letter := detail.get_node_or_null("AbandonedFoldedLetter/LetterTarget") as StaticBody3D
            require(letter!=null and str(letter.get_meta("expedition_target",""))=="clue_home_"+str(site["name"]) and letter.collision_layer==0 and not letter.is_visible_in_tree(),"Village letter should be retained, hidden and not targetable")
            var expanded := detail.get_parent().get_node_or_null("VillageFurnishings") as Node3D
            require(expanded!=null,"Village furniture placement receipt missing")
            if expanded!=null:
                require(int(expanded.get_meta("placed_count",-1))==expanded.get_child_count(),"Village furniture receipt count mismatch")
        if detail!=null:
            var trace := detail.get_node_or_null("DomesticTrace") as Node3D
            require(trace!=null and trace.has_meta("kind"),"Missing domestic tabletop detail")
            if trace!=null:
                require(trace.find_children("*","CollisionObject3D",true,false).is_empty(),"Domestic trace added collision")
        if detail!=null and bool(detail.get_meta("barricaded",false)):
            boarded += 1
    require(boarded==3,"Expected three barricaded residential window treatments")
    _check_photographic_surfaces(level)
    _check_gravel_surfaces(level)
    _check_benchmark(level)
    require(int(level.get("vegetation_placed"))>=500,"Local vegetation generation insufficient")
    var dressing := level.get_node_or_null("LocalNature/ER02GroundDressing")
    require(dressing != null,"ER-02 dressing layer missing")
    if dressing != null:
        var count := dressing.get_child_count()
        require(count > 0 and count <= 20,"ER-02 pilot count out of bounds")
        require(count == int(level.get("er02_ground_stamps")),"ER-02 count mismatch")
        require(dressing.find_children("*","CollisionObject3D",true,false).is_empty(),"ER-02 added collision")
        for stamp in dressing.get_children():
            var item := stamp as Node3D
            var footprint: Vector2 = item.get_meta("er02_footprint")
            var radius := footprint.length()*0.5+0.65
            require(bool(level.call("_clear",item.position.x,item.position.z,radius)),"ER-02 stamp violated clearance")
        print("ASHFALL_ER02_LEVEL: placed=",count," candidates=20")
    var stamp_layer := level.get_node_or_null("LocalNature/ER01VegetationStamps")
    require(stamp_layer!=null,"ER-01 production stamp layer missing")
    if stamp_layer!=null:
        var stamp_count := stamp_layer.get_child_count()
        require(stamp_count>0 and stamp_count<=10,"ER-01 production stamp count outside pilot bounds")
        require(stamp_count==int(level.get("er01_vegetation_stamps")),"ER-01 production stamp count mismatch")
        require(stamp_layer.find_children("*","CollisionObject3D",true,false).is_empty(),"ER-01 stamps added collision")
        for node in stamp_layer.get_children():
            var patch := node as Node3D
            var footprint: Vector2 = patch.get_meta("er01_footprint")
            var radius := footprint.length()*0.5+0.85
            require(bool(level.call("_clear",patch.position.x,patch.position.z,radius)),"ER-01 stamp violated clearance")
            for child in patch.get_children():
                var batch := child as MultiMeshInstance3D
                require(batch!=null and batch.multimesh.instance_count>0,"ER-01 stamp contains empty batch")
                if batch==null:
                    continue
                require(batch.visibility_range_end==65.0,"ER-01 stamp missing range limit")
                for idx in range(batch.multimesh.instance_count):
                    var at := batch.to_global(batch.multimesh.get_instance_transform(idx).origin)
                    require(not terrain.is_thoroughfare(at.x,at.z,0.65),"ER-01 stamp inside road exclusion")
        print("ASHFALL_ER01_LEVEL: placed=",stamp_count," candidates=10")
    require(player.is_on_floor(),"Player did not settle on terrain")
    var expected: float = terrain.surface_height_at(player.position.x,player.position.z)
    require(absf(player.position.y-expected)<0.20,"Player does not match terrain")
    require(root.get_camera_3d()!=null,"First-person camera missing")
    await _capture("01-arrival")
    require(player.set_crouched(true),"Crouch failed")
    require(player.crouched and absf(player.capsule.height-1.14)<0.01,"Crouch capsule did not resize")
    require(player.set_crouched(false),"Standing on open ground failed")
    require(not player.crouched and absf(player.capsule.height-1.78)<0.01,"Standing capsule did not resize")
    player.toggle_flashlight()
    require(player.flashlight.visible,"Flashlight did not activate")
    player.toggle_flashlight()
    require(not player.flashlight.visible,"Flashlight did not deactivate")
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    var start: Vector3 = player.position
    Input.action_press("ashfall_forward")
    Input.action_press("ashfall_sprint")
    await _settle(36)
    Input.action_release("ashfall_forward")
    Input.action_release("ashfall_sprint")
    require(player.position.z<start.z-0.5,"Forward sprint did not move")
    require(player.stamina<99.0,"Sprint did not consume stamina")
    player.reset_arrival()
    await _settle(20)
    require(player.position.distance_to(player.spawn_position)<0.25,"Arrival reset failed")
    print("CROSSROADS_STAGE: player controls and layout checks complete")
    # Walk from arrival to the first residence and return without teleporting.
    await _walkthrough(level,player)
    player.reset_arrival()
    await _settle(20)
    await _walk_hillside(level,player)
    print("CROSSROADS_STAGE: southern walk complete")
    await _inspect_benchmark_doors(level,player)
    await _inspect_modular_doors(level,player)
    await _inspect_benchmark_bathroom(level,player)
    await _inspect_residences(level,player)
    await _inspect_kitchens(level,player)
    print("CROSSROADS_STAGE: residences checked")
    await _inspect_destinations(level,player)
    await _inspect_public_interiors(level,player)
    print("CROSSROADS_STAGE: destinations checked")
    _check_wayfinding(level)
    _check_district_route_clearance(level)
    if OS.get_environment("ASHFALL_REQUIRE_AUDIO")=="1":
        require(int(sound.get("played_steps"))>0,"No recorded footsteps played during traversal")
    require(int(sound.get("indoor_transitions"))>=40,"Expected indoor/outdoor transitions across twenty entrances")
    print("Audio receipts: clips=",sound.get("loaded_clips")," footsteps=",sound.get("played_steps")," zone_transitions=",sound.get("indoor_transitions"))
    player.reset_arrival()
    await _settle(20)
    # Two additional grounded viewpoints. This is not a full traversal or human visual review.
    var site: Dictionary = PROFILE.LEGACY_HOMES[0]
    var door: Vector2 = terrain.door_approach(site)
    var road: Vector2 = terrain.approach_start(site)
    var at := road.lerp(door,0.32)
    player.position = Vector3(at.x,terrain.surface_height_at(at.x,at.y)+0.08,at.y)
    player.rotation.y = PI*0.5
    await _settle(20)
    await _capture("02-homestead")
    player.position = Vector3(-86.0,terrain.surface_height_at(-86.0,75.0)+0.08,75.0)
    player.rotation.y = 0.0
    await _settle(20)
    await _capture("03-back-country")
    print("CROSSROADS_STAGE: expedition interaction checks")
    _check_options(level,player)
    await _inspect_expedition(level,player)
    await _inspect_safehouse(level,player)
    await _inspect_threat_integration(level,player)
    await _inspect_continuous_extraction(level,player)
    print("CROSSROADS_STAGE: threat integration checked")
    print("Crossroads: houses=",houses.get_child_count()," routes=",level.get("route_meshes")," shoulders=",level.get("shoulder_meshes")," gates=",plots.get("gates")," fences=",plots.get("fence_spans")," trees=",level.get("trees_placed")," plants=",level.get("vegetation_placed"))
    for failure in failures:
        push_error(failure)
    if failures.is_empty():
        print("ASHFALL_CROSSROADS_PHYSICS: PASS")
    # Let all queued UI rows and scene-owned resources release before exit.
    var exit_code := 0 if failures.is_empty() else 1
    var environment_audio := level.get_node("EnvironmentalAudio")
    environment_audio.call("shutdown_audio")
    # Fixed-fps headless simulation can outrun the audio mixer. Allow real
    # mixer time before freeing the level; do not suppress leak diagnostics.
    for i in range(4):
        await process_frame
        OS.delay_msec(30)
    current_scene = null
    level.queue_free()
    cabinets.clear()
    terrain = null
    await process_frame
    await process_frame
    call_deferred("quit",exit_code)

func _check_seams(level: Node3D) -> void:
    for p in [Vector2(-180,-40),Vector2(180,40),Vector2(0,-210),Vector2(0,210),Vector2(-180,-210),Vector2(180,210)]:
        for dx in [-0.12,0.12]:
            for dz in [-0.12,0.12]:
                var x: float = p.x+dx
                var z: float = p.y+dz
                var y: float = terrain.surface_height_at(x,z)
                var query := PhysicsRayQueryParameters3D.create(Vector3(x,y+0.8,z),Vector3(x,y-0.8,z),1)
                var hit := level.get_world_3d().direct_space_state.intersect_ray(query)
                require(not hit.is_empty(),"Missing terrain seam collision at "+str(Vector2(x,z)))
                if not hit.is_empty():
                    var pos: Vector3 = hit["position"]
                    require(absf(pos.y-y)<0.045,"Seam height mismatch at "+str(Vector2(x,z)))

func _walk_to(player: CharacterBody3D,target: Vector2,label: String,max_frames: int = 1800) -> bool:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    Input.action_press("ashfall_forward")
    var reached := false
    for i in range(max_frames):
        var delta := target-Vector2(player.position.x,player.position.z)
        if delta.length()<0.42:
            reached = true
            break
        player.rotation.y = atan2(-delta.x,-delta.y)
        await physics_frame
    Input.action_release("ashfall_forward")
    await _settle(14)
    if not reached:
        var hit := player.get_last_slide_collision()
        var contact := str(hit.get_collider()," normal=",hit.get_normal()) if hit!=null else "none"
        require(false,"Walkthrough could not reach %s (%s) from %s; contact %s" % [label,target,player.position,contact])
    return reached

func _walkthrough(level: Node3D,player: CharacterBody3D) -> void:
    var site: Dictionary = PROFILE.LEGACY_HOMES[0]
    var house := level.get_node("Houses/"+str(site["name"])) as Node3D
    var arrival := Vector2(player.position.x,player.position.z)
    var approach: Vector2 = terrain.approach_start(site)
    var entry: Vector2 = terrain.door_approach(site)
    var point3 := house.to_global(Vector3(0,0,terrain.house_dimensions(str(site["kind"])).y*0.5-1.05))
    var room := Vector2(point3.x,point3.z)
    var road := Vector2(terrain.main_road_x(approach.y),approach.y)
    var checkpoints: Array[Vector2] = [road,approach,entry,room,entry,approach,road,arrival]
    for i in range(checkpoints.size()):
        if not await _walk_to(player,checkpoints[i],"checkpoint "+str(i)):
            return
        if i==3:
            require(player.is_on_floor(),"Player not grounded inside residence")
            require(bool(level.get_node("EnvironmentalAudio").get("inside")),"Indoor audio zone not detected")
            player.call("toggle_flashlight")
            await _capture("04-interior")
            player.call("toggle_flashlight")
    print("Walkthrough: southern arrival > first residence > arrival completed.")

func _walk_hillside(level: Node3D,player: CharacterBody3D) -> void:
    var site: Dictionary = PROFILE.LEGACY_HOMES[PROFILE.BLUE_SILL]
    var home := level.get_node("Houses/BlueSillSouth") as Node3D
    var entry: Vector2 = terrain.door_approach(site)
    var gate := Vector2(terrain.plot_front_x(site,PROFILE.BLUE_SILL),entry.y)
    var inside := home.to_global(Vector3(0,0,2.75))
    var return_view := Vector2(terrain.east_lane_x(141.0),141.0)
    var start := Vector2(player.spawn_position.x,player.spawn_position.z)
    var floor_y: float = terrain.surface_height_at(start.x,start.y)
    var return_y: float = terrain.surface_height_at(return_view.x,return_view.y)
    require(return_y-floor_y>6.0,"The East Back Track no longer overlooks South Road")
    var approach := Vector3(terrain.main_road_x(164.0),0,164.0)
    approach.y = terrain.surface_height_at(approach.x,approach.z)+1.66
    var space := level.get_world_3d().direct_space_state
    var roof := home.to_global(Vector3(0,4.02,0))
    var door_top := home.to_global(Vector3(0,1.8,4.12))
    var terrain_body := level.get_node("Terrain")
    var door_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(approach,door_top,1))
    var roof_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(approach,roof,1))
    require(door_hit.get("collider")==terrain_body and roof_hit.get("collider")!=terrain_body,"The bank should conceal the door and leave the roof visible")

    var checkpoints: Array[Vector2] = []
    for i in range(PROFILE.MAIN_ROAD.size()-1,-1,-1):
        var p: Vector2 = PROFILE.MAIN_ROAD[i]
        if p.y<start.y and p.y>=122.0:
            checkpoints.append(p)
    checkpoints.append_array([terrain.approach_start(site),gate,entry,Vector2(inside.x,inside.z),entry])
    checkpoints.append_array(PROFILE.HILL_YARD_WALK)
    checkpoints.append_array([PROFILE.HILL_LANE_JUNCTION,return_view])
    for i in range(PROFILE.EAST_FARM_LANE.size()-1,-1,-1):
        var p: Vector2 = PROFILE.EAST_FARM_LANE[i]
        if p.y>return_view.y:
            checkpoints.append(p)
    checkpoints.append_array([Vector2(terrain.main_road_x(186.0),186.0),start])
    var previous := start
    var distance := 0.0
    for p in checkpoints:
        distance += previous.distance_to(p)
        previous = p
        if not await _walk_to(player,p,"Blue Sill loop at "+str(p),580):
            return
        require(player.is_on_floor(),"Player left the ground at the Blue Sill loop checkpoint "+str(p))
        if p.is_equal_approx(Vector2(inside.x,inside.z)):
            require(bool(level.get_node("EnvironmentalAudio").get("inside")),"Blue Sill loop did not enter the house")
        elif p.is_equal_approx(return_view):
            await _capture("hillside-return-walk")
    print("CROSSROADS_HILLSIDE_LOOP: completed ",checkpoints.size()," checkpoints / ",snappedf(distance,0.1)," m; descent ",snappedf(return_y-floor_y,0.01)," m")

# Localized inspection: reposition OUTSIDE each house between tests, then
# walk through the real doorway and back out with the real player controller.
# This complements, not replaces, the uninterrupted arrival walkthrough.
func _inspect_residences(level: Node3D,player: CharacterBody3D) -> void:
    var doors_passed := 0
    var homes_passed := 0
    var rooms_passed := 0
    var identities := {"kitchen":0,"workshop":0,"quiet_home":0}
    var sound := level.get_node("EnvironmentalAudio")
    for site in PROFILE.HOMES:
        var name := str(site["name"])
        var kind := str(site["kind"])
        var house := level.get_node_or_null("Houses/"+name) as Node3D
        if house == null:
            require(false,"Inspection missing house: "+name)
            continue
        var finish := house.get_node_or_null("InteriorFinish/Furnishings") as Node3D
        require(finish != null and finish.get_child_count()==3,"Incomplete furnishings: "+name)
        if finish != null:
            for piece in finish.get_children():
                var body := piece as StaticBody3D
                require(body != null and body.collision_layer==1,"Missing furniture collision: "+name)
                if body != null:
                    require(body.get_child_count()>1 and body.get_child(0) is CollisionShape3D,"Missing furniture shape: "+name)
        var household := house.get_node_or_null("InteriorFinish/HouseholdDetails") as Node3D
        require(household!=null,"Missing household composition: "+name)
        if household!=null:
            var mode := str(household.get_meta("identity",""))
            require(identities.has(mode),"Unknown household identity: "+name)
            if identities.has(mode):
                identities[mode] = int(identities[mode])+1
            var chair := household.get_node_or_null("KitchenChair") as StaticBody3D
            var cooker := household.get_node_or_null("EnamelCookingRange") as StaticBody3D
            require(chair!=null,"Missing chair: "+name)
            require((cooker!=null)==(mode=="kitchen"),"Incorrect cooking range allocation: "+name)
            for item in household.get_children():
                if item is StaticBody3D:
                    var body := item as StaticBody3D
                    require(body.collision_layer==1 and body.get_child_count()>1 and body.get_child(0) is CollisionShape3D,"Missing household furniture collision: "+name)
        var dimensions: Vector2 = terrain.house_dimensions(kind)
        var modular := kind in ["blue_sill","lane_brick"]
        var sides := [1.0] if modular else [1.0,-1.0]
        var home_ok := true
        for side in sides:
            var direction: float = side
            var entry_x := -2.0 if kind=="lane_brick" else 0.0
            var outside := house.to_global(Vector3(entry_x,0,direction*(dimensions.y*0.5+1.75)))
            var inside := house.to_global(Vector3(entry_x,0,direction*(dimensions.y*0.5-1.15)))
            player.reset_arrival()
            player.global_position = Vector3(outside.x,terrain.surface_height_at(outside.x,outside.z)+0.10,outside.z)
            await _settle(24)
            var label := name+(" front" if direction>0 else " rear")
            var starting_ok: bool = player.is_on_floor() and not bool(sound.get("inside"))
            require(starting_ok,"Inspection did not start grounded outdoors: "+label)
            var entered := await _walk_to(player,Vector2(inside.x,inside.z),label+" entry",360)
            if not entered:
                home_ok = false
                continue
            var indoor_ok: bool = player.is_on_floor() and bool(sound.get("inside"))
            require(indoor_ok,"Inspection failed indoor ground/audio zone: "+label)
            var room_ok := true
            if direction>0:
                # Inspect each original house's actual side-room portals.
                # The modular houses have different partition layouts.
                if not modular:
                    var hall := house.to_global(Vector3(0,0,0))
                    room_ok = await _walk_to(player,Vector2(hall.x,hall.z),name+" central hall",360)
                    if room_ok:
                        for lateral in [-1.0,1.0]:
                            var room_x: float = float(lateral)*(dimensions.x*0.5+1.4)*0.5
                            var room := house.to_global(Vector3(room_x,0,0))
                            var visited := await _walk_to(player,Vector2(room.x,room.z),name+" side room",360)
                            if visited:
                                rooms_passed += 1
                                if lateral < 0:
                                    player.rotation.y = house.global_rotation.y
                                    player.call("toggle_flashlight")
                                    await _capture("house-"+name)
                                    player.call("toggle_flashlight")
                            var returned := await _walk_to(player,Vector2(hall.x,hall.z),name+" hall return",360)
                            room_ok = room_ok and visited and returned
                            if not returned:
                                break
                        if room_ok:
                            room_ok = await _walk_to(player,Vector2(inside.x,inside.z),name+" front interior return",360)
                else:
                    player.rotation.y = house.global_rotation.y
                    player.call("toggle_flashlight")
                    await _capture("house-"+name)
                    player.call("toggle_flashlight")
            var exited := await _walk_to(player,Vector2(outside.x,outside.z),label+" exit",360)
            var outside_ok: bool = player.is_on_floor() and not bool(sound.get("inside"))
            require(outside_ok,"Inspection failed outdoor ground/audio zone: "+label)
            var passed: bool = starting_ok and entered and indoor_ok and exited and outside_ok
            if passed:
                doors_passed += 1
            home_ok = home_ok and passed and room_ok
            print("Residence inspection: ",label," entry=",entered," exit=",exited," indoor=",indoor_ok," outdoor=",outside_ok)
        if home_ok:
            homes_passed += 1
    require(identities["kitchen"]==6 and identities["workshop"]==4 and identities["quiet_home"]==2,"Incorrect household identity distribution")
    require(doors_passed==20,"Expected twenty traversable house entrances; passed "+str(doors_passed))
    require(homes_passed==12,"Expected twelve inspected homes; passed "+str(homes_passed))
    require(rooms_passed==16,"Expected sixteen original side rooms; passed "+str(rooms_passed))
    print("Residence inspection totals: homes=",homes_passed," entrances=",doors_passed," side_rooms=",rooms_passed)


func _inspect_destinations(level: Node3D,player: CharacterBody3D) -> void:
    var destinations := level.get_node_or_null("VillageDestinations")
    require(destinations!=null,"Missing village destinations")
    if destinations==null:
        return
    require(int(destinations.get("buildings"))==5,"Expected five village destinations")
    require(int(destinations.get("entrances"))==5,"Expected five village entrances")
    require(int(destinations.get("shelving_units"))==6,"Expected six stock shelving units")
    var fitted_shelves := 0
    var fitted_crates := 0
    for name in ["VillageGeneralStore","AgriculturalDepot","MotorRepairWorkshop","VillageUtilityStation","FarmEquipmentShed"]:
        var fit := destinations.get_node_or_null(name+"/CommercialInteriorFinish")
        require(fit!=null and str(fit.get_meta("finish_revision",""))=="commercial_fitout_v1","Missing commercial interior finish: "+name)
        if fit!=null:
            require(int(fit.get_meta("detail_parts",0))>10,"Incomplete commercial details: "+name)
            fitted_shelves += int(fit.get_meta("shelves_fitted",0))
            fitted_crates += int(fit.get_meta("crates_fitted",0))
            require(fit.find_children("*","CollisionObject3D",true,false).is_empty(),"Commercial finish added collision: "+name)
            require(fit.find_children("*","Light3D",true,false).is_empty(),"Commercial finish changed lighting: "+name)
    require(int(destinations.get("stock_crates"))==19,"Expected nineteen produce crates")
    require(fitted_shelves==6 and fitted_crates==19,"Not every shelf and crate received its finish")
    require(int(destinations.get("trucks"))==1,"Expected one parked utility truck")
    var truck := destinations.get_node("MotorRepairWorkshop/ParkedFlatbedUtilityTruck") as Node3D
    var glazing := truck.get_node_or_null("ClearTruckGlazing") as MeshInstance3D
    require(glazing!=null and glazing.is_visible_in_tree() and glazing.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Flatbed cab needs separate clear glazing")
    require(truck.has_node("CrownedCabRoof") and truck.has_node("SteeringWheel") and truck.has_node("SplitBenchCushion"),"Flatbed cab furnishings are incomplete")
    require(int(destinations.get("repair_bays"))==1,"Expected one repair bay")
    require(int(destinations.get("utility_cabinets"))==3,"Expected three utility cabinets")
    require(int(destinations.get("equipment_racks"))==2,"Expected two equipment racks")
    for name in ["VillageGeneralStore","AgriculturalDepot","MotorRepairWorkshop","VillageUtilityStation","FarmEquipmentShed"]:
        var building := destinations.get_node_or_null(name) as Node3D
        require(building!=null,"Missing destination: "+name)
        if building==null:
            continue
        var detail := building.get_node_or_null("EverydayLife")
        require(detail!=null and str(detail.get_meta("purpose",""))==name,"Missing authored destination dressing: "+name)
        var edge: float = building.get_meta("entry_edge")
        var outside := building.to_global(Vector3(0,0,edge+4.25))
        var inside_point := building.to_global(Vector3(0,0,edge-1.9))
        player.reset_arrival()
        player.global_position = Vector3(outside.x,terrain.surface_height_at(outside.x,outside.z)+0.10,outside.z)
        await _settle(24)
        if await _walk_to(player,Vector2(inside_point.x,inside_point.z),name+" entry",450):
            require(player.is_on_floor(),name+" interior is not grounded")
            require(bool(level.get_node("EnvironmentalAudio").get("inside")),name+" interior audio zone missing")
            player.rotation.y = building.global_rotation.y
            await _capture("destination-"+name)
            if await _walk_to(player,Vector2(outside.x,outside.z),name+" exit",450):
                require(not bool(level.get_node("EnvironmentalAudio").get("inside")),name+" outdoor audio transition missing")


func _check_wayfinding(level: Node3D) -> void:
    var navigation := level.get_node_or_null("VillageInfrastructure/VillageServices/VillageWayfinding")
    require(navigation!=null,"Missing village wayfinding")
    if navigation==null:
        return
    require(int(navigation.get("direction_posts"))==7,"Expected seven directional posts")
    require(int(navigation.get("sign_panels"))==9,"Expected nine route sign panels")
    require(int(navigation.get("public_boards"))==1,"Expected community information board")
    require(int(navigation.get("map_residences"))==12 and int(navigation.get("map_destinations"))==5,"Community map does not match village")
    var infrastructure := level.get_node("VillageInfrastructure")
    require(int(infrastructure.get("address_plates"))==12,"Missing residential addresses")
    var arched_cases := infrastructure.find_children("ArchedSteelCase","MeshInstance3D",true,false)
    require(arched_cases.size()==6,"Expected six arched rural mailbox cases")
    require(infrastructure.find_children("FoldedSteelCase","MeshInstance3D",true,false).size()==6,"Expected six original mailbox cases")
    for case_node in arched_cases:
        var case_visual := case_node as MeshInstance3D
        require(case_visual.mesh is ArrayMesh,"Arched mailbox must use the modeled mesh")
        var mailbox := case_visual.get_parent()
        require(mailbox.has_node("BoxCollision") and mailbox.has_node("HouseNumber"),"Mailbox variation lost collision or address")
    # Check that sign poles are real collision bodies and that the existing
    # road centerline remains clear at the central community board.
    for node in navigation.get_children():
        var anchor := node as Node3D
        if anchor==null:
            continue
        var at := anchor.global_position
        var expected_y: float = terrain.surface_height_at(at.x,at.z)
        require(absf(at.y-expected_y)<0.02,"Wayfinding anchor not grounded: "+str(anchor.name))
        require(not anchor.find_children("*","StaticBody3D",true,false).is_empty(),"Wayfinding anchor has no physical collision: "+str(anchor.name))
    var road_x: float = terrain.main_road_x(35.0)
    var ground_y: float = terrain.surface_height_at(road_x,35.0)
    var shape := CapsuleShape3D.new()
    shape.height = 1.78
    shape.radius = 0.32
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.collision_mask = 1
    query.transform = Transform3D(Basis.IDENTITY,Vector3(road_x,ground_y+0.95,35.0))
    require(level.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(),"Community board obstructs main road")


# Use the real scene, camera ray, modal transitions, stock and extraction clock.
# Test-only repositioning isolates the interaction checks from the separate
# continuous walking and building entrance tests.
# Camera local rotation now belongs to movement bob/landing feedback. Aim
# the body and head exactly as the real controller does, not the camera.
func _aim_player(player: CharacterBody3D,target: Vector3) -> void:
    var head := player.get_node("Head") as Node3D
    var camera := head.get_node("Camera3D") as Camera3D
    var direction := (target-camera.global_position).normalized()
    player.rotation.y = atan2(-direction.x,-direction.z)
    var pitch := clampf(asin(direction.y),-1.42,1.42)
    player.set("pitch",pitch)
    head.rotation.x = pitch

func _reset_test_look(player: CharacterBody3D) -> void:
    player.set("pitch",0.0)
    (player.get_node("Head") as Node3D).rotation.x = 0.0

func _aim_expedition(player: CharacterBody3D,at: Vector3,target: Vector3) -> void:
    player.velocity = Vector3.ZERO
    player.global_position = at
    await _settle(18)
    _aim_player(player,target)
    await _settle(2)

func _request_expedition(controller,expected: String) -> bool:
    var found: String = controller.call("_ray_target")
    require(found==expected,"Expedition ray: expected "+expected+" got "+found)
    if found!=expected:
        return false
    controller.set("requested",true)
    await _settle(2)
    return true

func _inspect_expedition(level: Node3D,player: CharacterBody3D) -> void:
    var controller := level.get_node_or_null("FieldExpedition")
    require(controller!=null and bool(controller.get("ready_for_play")),"Expedition not installed")
    if controller==null or not bool(controller.get("ready_for_play")):
        return
    var ledger = controller.get("ledger")
    var props = controller.get("props")
    var progress_store = controller.get("profile")
    var field_condition = controller.get("condition")
    require(progress_store.usable and progress_store.ephemeral,"Smoke test must use isolated recovery state")
    require(int(props.get("spawned"))==6 and int(props.get("item_visual_count"))==20,"Expedition props missing")
    var board := props.get("board") as StaticBody3D
    if board==null:
        require(false,"Field station board missing")
        return
    var eye_at := board.to_global(Vector3(0,0,1.65))
    eye_at.y = terrain.surface_height_at(eye_at.x,eye_at.z)+0.05
    var board_center := board.to_global(Vector3(0,1.46,0))
    var old_yaw := player.rotation.y
    var old_pitch: float = player.get("pitch")
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    await _aim_expedition(player,eye_at,board_center)
    if not await _request_expedition(controller,"field_board"):
        player.rotation.y = old_yaw
        player.set("pitch",old_pitch)
        (player.get_node("Head") as Node3D).rotation.x = old_pitch
        return
    require(str(controller.get("open_view"))=="briefing" and bool(player.get("controls_locked")),"Briefing did not open or lock controls")
    await _capture("expedition-briefing")
    controller.call("_accept")
    require(ledger.phase==EXPEDITION_STATE.Phase.ACTIVE,"Field assignment not accepted")
    require(not bool(player.get("controls_locked")),"Controls locked after briefing")
    require(int(controller.get("run_tier"))==1,"Standard difficulty was not retained")
    controller.call("_refresh_hud")
    var survival := controller.get("survival_hud") as PanelContainer
    var meters: Dictionary = controller.get("survival_meters")
    require(survival.visible and meters.size()==5,"Active field condition HUD missing")
    var old_hud_health: float = field_condition.health
    var old_hud_water: float = field_condition.hydration
    field_condition.health = 20.0
    field_condition.hydration = 15.0
    controller.call("_refresh_hud")
    require(is_equal_approx((meters["health"] as ProgressBar).value,20.0) and is_equal_approx((meters["water"] as ProgressBar).value,15.0),"HUD did not reflect actual condition")
    require((controller.get("survival_alert") as Label).text.contains("LOW HEALTH") and (controller.get("survival_alert") as Label).text.contains("LOW WATER"),"Low condition warning missing")
    field_condition.health = old_hud_health
    field_condition.hydration = old_hud_water
    controller.call("_refresh_hud")
    require(not (controller.get("survival_alert") as Label).visible,"Recovered condition warning persisted")
    await _capture("expedition-survival-hud")
    await _check_distractions(player,controller)
    var elapsed_before: float = field_condition.elapsed
    controller.call("_open","pause")
    require(not survival.visible,"Survival HUD overlapped pause menu")
    await _settle(12)
    require(is_equal_approx(float(field_condition.elapsed),elapsed_before),"Field condition advanced in pause menu")
    controller.call("_close")
    require(survival.visible,"Survival HUD did not restore after closing menu")
    # No extraction without the primary record.
    await _aim_expedition(player,eye_at,board_center)
    if await _request_expedition(controller,"field_board"):
        require(not bool(controller.get("extracting")),"Extraction without records began")
        controller.call("_close")
    var cache_nodes: Dictionary = props.get("caches")
    for spec in EXPEDITION_SITES.SOURCES:
        var id := str(spec["id"])
        var body := cache_nodes.get(id) as StaticBody3D
        require(body!=null,"Missing physical expedition case: "+id)
        if body==null:
            continue
        var building := body.get_parent() as Node3D
        var local: Vector3 = spec["position"]
        var size: Vector3 = spec["size"]
        var toward_center := -1.0 if local.x>0.0 else 1.0
        var stand := building.to_global(Vector3(local.x+toward_center*1.30,0.045,local.z))
        var target := body.to_global(Vector3(0,size.y*0.5,0))
        await _aim_expedition(player,stand,target)
        if not await _request_expedition(controller,id):
            continue
        require(str(controller.get("open_view"))=="source","Source modal missing: "+id)
        require(ledger.searched.has(id),"Search ledger missing: "+id)
        var lid := body.get_node("HingedLid") as Node3D
        await _settle(3)
        require(lid.rotation.x<0.0 and lid.rotation.x>-1.70,"Case lid did not animate: "+id)
        await _settle(26)
        require(is_equal_approx(lid.rotation.x,-1.70),"Case lid did not reach open endpoint: "+id)
        if id=="store_counter":
            var before_filter: Dictionary = ledger.remaining.duplicate(true)
            controller.call("_set_inventory_filter",2)
            require(str(controller.get("inventory_filter"))=="medical","Category filter selection failed")
            controller.call("_inspect_inventory_item","food_tin")
            require(str(controller.get("inspected_item")).is_empty(),"Filtered item inspection allowed")
            controller.call("_set_inventory_filter",0)
            controller.call("_inspect_inventory_item","food_tin")
            require(str(controller.get("inspected_item"))=="food_tin" and ledger.remaining==before_filter,"Item inspection mutated source or failed")
            var opened_inspection := 0
            for child in (controller.get("rows") as VBoxContainer).get_children():
                if child.get_meta("inspection_open",false):
                    opened_inspection += 1
                    require(child.get_meta("inspection_id","")=="food_tin","Wrong item inspector opened")
            require(opened_inspection==1,"Item inspection panel missing or duplicated")
            controller.call("_inspect_inventory_item","food_tin")
            require(str(controller.get("inspected_item")).is_empty(),"Inspection did not close")
            controller.call("_inspect_inventory_item","food_tin")
            controller.call("_take","food_tin")
            require(int(ledger.pack.get("food_tin",0))==1 and int(ledger.remaining[id]["food_tin"])==2,"Counter transfer failed")
            require(is_equal_approx(lid.rotation.x,-1.70),"Pickup reset case lid")
            var stock_visuals: Dictionary = props.get("stock_visuals")
            var cans: Array = stock_visuals[id]["food_tin"]
            require((cans[0] as Node3D).visible and not (cans[2] as Node3D).visible,"Case contents did not reflect stock transfer")
            var item_cards := 0
            var source_rows := controller.get("rows") as VBoxContainer
            for child in source_rows.get_children():
                if child.has_meta("item_id"):
                    item_cards += 1
            require(item_cards>=2,"Source item cards missing")
            await _capture("expedition-container")
            controller.call("_set_inventory_query","food")
            require(str(controller.get("inventory_query"))=="food","Inventory search did not update")
            controller.call("_selection_quantity",2.0,"food_tin")
            require((controller.get("source_selection") as Dictionary)=={"food_tin":2},"Exact source selection failed")
            var transfer_strip := controller.get("transfer_strip") as VBoxContainer
            var transfer_button := controller.get("transfer_button") as Button
            require(transfer_strip.visible and not transfer_button.disabled,"Valid selection not available in pinned transfer strip")
            controller.call("_layout_inventory")
            require((controller.get("source_selection") as Dictionary)=={"food_tin":2},"Layout refresh discarded selection")
            controller.call("_set_inventory_query","no_matching_item_987")
            require((controller.get("source_selection") as Dictionary)=={"food_tin":2},"Search discarded pending transfer")
            require((controller.get("transfer_preview") as Label).text.contains("hidden by filters"),"Hidden transfer selection not disclosed")
            controller.call("_reset_inventory_filters")
            require(str(controller.get("inventory_query")).is_empty() and (controller.get("source_selection") as Dictionary)=={"food_tin":2},"Filter reset changed pending transfer")
            controller.call("_set_inventory_sort",2)
            require((controller.get("inventory_sort_control") as OptionButton).selected==2,"Sort selector not synchronized")
            var transfer_key := InputEventKey.new()
            transfer_key.physical_keycode = KEY_ENTER
            transfer_key.pressed = true
            transfer_key.ctrl_pressed = true
            (controller.get("inventory_search") as LineEdit).release_focus()
            require(bool(controller.call("_inventory_shortcut",transfer_key)),"Transfer shortcut not handled")
            require((controller.get("source_selection") as Dictionary).is_empty(),"Successful transfer retained stale selection")
            var after_transfer: Dictionary = ledger.pack.duplicate(true)
            transfer_key.echo = true
            require(not bool(controller.call("_inventory_shortcut",transfer_key)) and ledger.pack==after_transfer,"Repeated shortcut transferred stock")
            transfer_key.echo = false
            require(bool(controller.call("_inventory_shortcut",transfer_key)) and ledger.pack==after_transfer,"Empty transfer shortcut mutated pack")
            require(int(ledger.pack.get("food_tin",0))==3 and not ledger.remaining[id].has("food_tin"),"Selected counter transfer failed")
            require(not (cans[0] as Node3D).visible and not (cans[1] as Node3D).visible,"Bulk pickup left modeled stock visible")
            controller.call("_show_pack")
            require(not transfer_strip.visible,"Transfer strip leaked into pack")
            require((controller.get("companion_scroll") as ScrollContainer).visible,"Equipment pane not visible")
            var ready_slots := 0
            var fitted_slots := 0
            for child in (controller.get("companion_rows") as VBoxContainer).get_children():
                if child.has_meta("ready_use_id"):
                    ready_slots += 1
                if child.has_meta("equipment_slot"):
                    fitted_slots += 1
            require(ready_slots==3 and fitted_slots==4,"Equipment or ready-use slot layout incorrect")
            require(ledger.pack.get("food_tin",0)==3,"Equipment presentation changed carried stock")
            require(str(controller.get("inspected_item")).is_empty() and str(controller.get("inventory_filter"))=="all","Source presentation state leaked into pack")
            var before_bulk: Dictionary = ledger.pack.duplicate(true)
            controller.call("_take_fitting")
            controller.call("_take_valuable")
            require(ledger.pack==before_bulk,"Bulk pickup escaped source modal")
            controller.call("_toggle_item_protection","food_tin")
            controller.call("_discard","food_tin")
            require(ledger.pack==before_bulk,"Protected item discarded")
            controller.call("_toggle_item_protection","food_tin")
            controller.call("_discard","food_tin")
            controller.call("_discard","food_tin")
            controller.call("_show_source")
            require(int(ledger.pack.get("food_tin",0))==1 and not ledger.remaining[id].has("food_tin"),"Bulk discard restored source stock")
        if id=="utility_records":
            controller.call("_take_valuable")
            require(ledger.objective_carried(),"Records case value transfer failed")
        if not str(controller.get("open_view")).is_empty():
            controller.call("_close")
    require(ledger.searched.size()==6,"Not all six cases are reachable")
    # Exercise one actual drawer interaction with the same ray and modal path.
    var drawers: Dictionary = level.get_node("InteriorFinishing").get("operable_cabinets")
    var residential := drawers.get("cabinet_SouthWhiteYard") as StaticBody3D
    if residential!=null:
        var stand := residential.to_global(Vector3(0,0.03,1.10))
        var target := residential.to_global(Vector3(0,1.16,0.26))
        await _aim_expedition(player,stand,target)
        if await _request_expedition(controller,"cabinet_SouthWhiteYard"):
            require(str(controller.get("open_view"))=="source" and ledger.searched.has("cabinet_SouthWhiteYard"),"Residential search did not open")
            var before: Dictionary = ledger.remaining["cabinet_SouthWhiteYard"].duplicate(true)
            controller.call("_close")
            await _settle(24)
            if await _request_expedition(controller,"cabinet_SouthWhiteYard"):
                require(ledger.remaining["cabinet_SouthWhiteYard"]==before,"Physical drawer reopened with different stock")
                controller.call("_close")
    if residential!=null:
        await _settle(24)
        var target := residential.to_global(Vector3(0,0.74,0.26))
        var stand := residential.to_global(Vector3(0,0.03,1.10))
        await _aim_expedition(player,stand,target)
        var stock_before: Dictionary = ledger.remaining.duplicate(true)
        var pack_before: Dictionary = ledger.pack.duplicate(true)
        if await _request_expedition(controller,"drawer_cabinet_SouthWhiteYard_1"):
            await _settle(24)
            require(is_equal_approx((residential.get_node("Drawer1") as Node3D).position.z,0.23),"Middle drawer did not open from ray")
            require(str(controller.get("open_view")).is_empty(),"Non-stock drawer opened a loot modal")
            require(ledger.remaining==stock_before and ledger.pack==pack_before,"Non-stock drawer changed ledger")
            level.get_node("InteriorFinishing").call("toggle_compartment","drawer_cabinet_SouthWhiteYard_1")
            await _settle(24)
    require(ledger.weight_g()==1350 and ledger.objective_carried(),"Expected 1.35 kg with records and one food tin")
    await _settle(2)
    require(is_equal_approx(float(player.get("mobility_scale")),1.0-0.18*1350.0/8000.0),"Carried weight did not change actual player mobility")
    if ledger.objective_carried():
        await _aim_expedition(player,eye_at,board_center)
        if await _request_expedition(controller,"field_board"):
            require(bool(controller.get("extracting")),"Return did not start extraction")
            _aim_player(player,board_center+Vector3(0,5,0))
            await _settle(3)
            require(not bool(controller.get("extracting")) and ledger.phase==EXPEDITION_STATE.Phase.ACTIVE,"Look-away did not cancel extraction")
        await _aim_expedition(player,eye_at,board_center)
        if await _request_expedition(controller,"field_board"):
            await _settle(ceili(EXPEDITION_SITES.EXTRACT_SECONDS*60.0)+10)
            require(ledger.phase==EXPEDITION_STATE.Phase.EXTRACTED,"Valid timed extraction did not complete")
            require(ledger.recovered_grams==1350 and int(controller.get("successful_extractions"))==1,"Extraction report mismatch")
            require(int(progress_store.data["completed"])==1 and int(progress_store.data["stash"].get("food_tin",0))==1,"Recovery was not settled into stash")
            require(not progress_store.data["stash"].has(EXPEDITION_STATE.OBJECTIVE),"Objective entered reusable stash")
            require(int(controller.get("recovery_commits"))==1,"Expected exactly one recovery commit")
            await _capture("expedition-extracted")
            if not str(controller.get("open_view")).is_empty():
                controller.call("_close")
    # A new run begins only at the field board. R abandons it and clears stock.
    await _aim_expedition(player,eye_at,board_center)
    if await _request_expedition(controller,"field_board"):
        if str(controller.get("open_view"))=="briefing":
            controller.call("_show_history")
            require(str(controller.get("open_view"))=="history","Saved recovery report unavailable")
            controller.call("_show_briefing")
            controller.call("_show_stash")
            require(str(controller.get("open_view"))=="stash","Recovery stash panel did not open")
            var before_staging: Dictionary = progress_store.data.duplicate(true)
            controller.call("_set_exact_loadout","food_tin",1)
            require((controller.get("selected_loadout") as Dictionary)=={"food_tin":1},"Exact live storage staging failed")
            require(progress_store.data==before_staging,"Staging wrote the recovery ledger")
            require((controller.get("companion_scroll") as ScrollContainer).visible,"Staged loadout pane hidden")
            controller.call("_set_inventory_query","no_matching_item_987")
            require((controller.get("companion_rows") as VBoxContainer).get_child_count()>=5,"Storage filter hid staged supplies")
            controller.call("_set_inventory_query","")
            controller.call("_set_exact_loadout","food_tin",2)
            require((controller.get("selected_loadout") as Dictionary)=={"food_tin":1},"Exact quantity above stock accepted")
            controller.call("_clear_loadout")
            require((controller.get("selected_loadout") as Dictionary).is_empty() and int(progress_store.data["stash"].get("food_tin",0))==1,"Clearing loadout mutated persistent stash")
            controller.call("_select_preset","light")
            require((controller.get("selected_loadout") as Dictionary)=={"food_tin":1},"Owned-only light kit selection failed")
            require(int(progress_store.data["stash"].get("food_tin",0))==1,"Preset withdrew stash before deployment")
            controller.call("_select_loadout","food_tin",2)
            require((controller.get("selected_loadout") as Dictionary)=={"food_tin":1},"Invalid batch loadout edited selection")
            var previous_sort: int = int(controller.get("inventory_sort"))
            controller.call("_cycle_inventory_sort")
            require(int(controller.get("inventory_sort"))!=(previous_sort),"Inventory sort did not cycle")
            controller.call("_show_safehouse")
            controller.call("_show_market")
            var pre_sale: Dictionary = progress_store.data.duplicate(true)
            controller.call("_market","sell","food_tin",1)
            require(progress_store.data==pre_sale,"Market sold a loadout-protected item")
            controller.call("_show_safehouse")
            controller.call("_show_stash")
            await _capture("expedition-loadout")
            controller.call("_show_briefing")
            controller.call("_cycle_difficulty")
            require(int(controller.get("selected_tier"))==2,"Difficulty selector did not choose Survivor")
            controller.call("_accept")
            require(int(controller.get("run_tier"))==2,"Selected difficulty not bound to active run")
            require(int(controller.get("distractions"))==3,"New run did not replenish distractions")
            require(int(ledger.pack.get("food_tin",0))==1 and not progress_store.data["stash"].has("food_tin"),"Selected loadout not transferred exactly once")
            field_condition.advance(100.0,false)
            controller.call("_open","pack")
            var food_key := InputEventKey.new()
            food_key.physical_keycode = KEY_1
            food_key.pressed = true
            food_key.ctrl_pressed = true
            (controller.get("inventory_search") as LineEdit).release_focus()
            require(bool(controller.call("_inventory_shortcut",food_key)),"Ready-use shortcut not handled")
            require(not ledger.pack.has("food_tin") and is_equal_approx(field_condition.energy,100.0),"Pack consumable use failed")
            require(bool(controller.call("_inventory_shortcut",food_key)) and not ledger.pack.has("food_tin"),"Empty ready-use slot changed inventory")
            controller.call("_close")
            controller.call("_open","abandon_confirm")
            require(ledger.phase==EXPEDITION_STATE.Phase.ACTIVE and bool(progress_store.data["active"]),"Opening confirmation forfeited run prematurely")
            controller.call("_close")
            require(ledger.phase==EXPEDITION_STATE.Phase.ACTIVE,"Canceling confirmation forfeited run")
            controller.call("_open","abandon_confirm")
            controller.call("_confirm_abandon")
            await _settle(2)
            controller.set("selected_tier",1)
            require(ledger.phase==EXPEDITION_STATE.Phase.ABANDONED and ledger.pack.is_empty(),"Arrival reset did not abandon new run")
            require(int(progress_store.data["abandoned"])==1 and int(progress_store.data["completed"])==1 and not bool(progress_store.data["active"]),"Abandonment did not preserve completed recovery")
            require(progress_store.data["stash"].is_empty(),"Abandonment restored expended loadout")
    player.rotation.y = old_yaw
    player.set("pitch",old_pitch)
    (player.get_node("Head") as Node3D).rotation.x = old_pitch
    print("CROSSROADS_EXPEDITION_WALKTHROUGH: phase=",ledger.phase," extractions=",controller.get("successful_extractions")," interactions=",controller.get("interaction_checks"))


# Existing mission test is threat-free for repeatability. This separate
# real-scene encounter enables the actual threat and exercises failure.
func _inspect_threat_integration(level: Node3D,player: CharacterBody3D) -> void:
    var controller := level.get_node_or_null("FieldExpedition")
    if controller==null or not bool(controller.get("ready_for_play")):
        require(false,"Threat integration: expedition controller unavailable")
        return
    var ledger = controller.get("ledger")
    var profile = controller.get("profile")
    var condition = controller.get("condition")
    var enemy = controller.get("threat")
    if enemy==null or ledger.phase==EXPEDITION_STATE.Phase.ACTIVE:
        require(false,"Threat integration prerequisites unavailable")
        return
    var completed_before := int(profile.data["completed"])
    var abandoned_before := int(profile.data["abandoned"])
    var stash_before: Dictionary = profile.data["stash"].duplicate(true)
    controller.set("threat_enabled",true)
    controller.call("_open","briefing")
    controller.call("_accept")
    require(ledger.phase==EXPEDITION_STATE.Phase.ACTIVE and enemy.active,"Accepting run did not activate threat")
    if not enemy.active:
        return
    # Test-only local placement on the patrol road, not a continuous chase.
    var enemy_at: Vector3 = enemy.global_position
    var at := enemy_at+Vector3(0,0,1.4)
    player.global_position = Vector3(at.x,terrain.surface_height_at(at.x,at.z)+0.05,at.z)
    player.velocity = Vector3.ZERO
    _aim_player(player,enemy_at+Vector3.UP*1.5)
    await _settle(60)
    require(int(controller.get("threat_hits"))>=1 and condition.health<100.0,"Actual mission did not receive hostile damage")
    if ledger.phase==EXPEDITION_STATE.Phase.ACTIVE:
        await _capture("expedition-hostile-contact")
        condition.health = 20.0
        # Place within reach of the actual hostile after its movement.
        var near_enemy: Vector3 = enemy.global_position - enemy.global_basis.z*1.35
        player.global_position = Vector3(near_enemy.x,terrain.surface_height_at(near_enemy.x,near_enemy.z)+0.05,near_enemy.z)
        player.velocity = Vector3.ZERO
        await _settle(155)
        require(ledger.phase==EXPEDITION_STATE.Phase.ABANDONED,"Fatal contact did not fail the expedition")
        require(not enemy.active,"Threat still active after expedition failure")
        require(int(profile.data["abandoned"])==abandoned_before+1,"Hostile failure not recorded exactly once")
        require(int(profile.data["completed"])==completed_before and profile.data["stash"]==stash_before,"Hostile failure changed previously banked recovery")
    if ledger.phase==EXPEDITION_STATE.Phase.ACTIVE:
        player.call("reset_arrival")
    if ledger.phase==EXPEDITION_STATE.Phase.ABANDONED:
        require(str(controller.get("open_view"))=="failure","Failure panel missing after fatal hostile contact")
        controller.call("_close")
    _reset_test_look(player)
    controller.set("threat_enabled",false)
    print("CROSSROADS_THREAT_INTEGRATION: hits=",controller.get("threat_hits")," phase=",ledger.phase)

func _check_options(level: Node3D,player: CharacterBody3D) -> void:
    var controller := level.get_node("FieldExpedition")
    var options = controller.get("options")
    require(options.memory_only,"Scene tests must not write user settings")
    controller.call("_open","pause")
    require(bool(player.get("controls_locked")),"Pause panel did not lock movement")
    controller.call("_show_options")
    controller.call("_cycle_option","sensitivity")
    require(is_equal_approx(float(player.get("look_scale")),1.25),"Sensitivity option did not apply")
    controller.call("_cycle_option","flash")
    require(options.reduced_flash,"Reduced flash setting did not apply")
    var coverage := level.get_node("AshfallGrassCoverage")
    var authored := Vector3(float(coverage.get("near_distance")),float(coverage.get("mid_distance")),float(coverage.get("render_distance")))
    require(authored.x>0.0 and authored.x<authored.y and authored.y<authored.z,"Authored grass tier distances invalid")
    controller.call("_cycle_option","grass")
    require(is_equal_approx(options.grass_range,0.5),"Grass option did not select half distance")
    var half := Vector3(float(coverage.get("near_distance")),float(coverage.get("mid_distance")),float(coverage.get("render_distance")))
    require(half.is_equal_approx(authored*0.5),"Streamed grass distances did not follow graphics option")
    controller.call("_apply_options")
    var repeated := Vector3(float(coverage.get("near_distance")),float(coverage.get("mid_distance")),float(coverage.get("render_distance")))
    require(repeated.is_equal_approx(half),"Reapplying graphics options compounded grass range")
    options.sensitivity = 1.0
    options.reduced_flash = false
    options.grass_range = 1.0
    controller.call("_apply_options")
    var restored := Vector3(float(coverage.get("near_distance")),float(coverage.get("mid_distance")),float(coverage.get("render_distance")))
    require(restored.is_equal_approx(authored),"Streamed grass distances were not restored")
    controller.call("_close")
    require(not bool(player.get("controls_locked")),"Closing settings did not unlock movement")

func _check_distractions(player: CharacterBody3D,controller: Node) -> void:
    var x: float = terrain.main_road_x(174.0)
    var at := Vector3(x,terrain.surface_height_at(x,174.0)+0.05,174.0)
    var impact := Vector3(x,terrain.surface_height_at(x,169.0),169.0)
    await _aim_expedition(player,at,impact)
    require(int(controller.get("distractions"))==3,"Initial distraction allotment wrong")
    controller.set("distraction_requested",true)
    await _settle(2)
    require(int(controller.get("distractions"))==2 and int(controller.get("distraction_count"))==1,"Valid ground impact did not consume exactly one distraction")
    controller.set("distraction_requested",true)
    await _settle(2)
    require(int(controller.get("distractions"))==2,"Distraction cooldown bypassed")
    await _settle(65)
    var camera := player.get_node("Head/Camera3D") as Camera3D
    _aim_player(player,camera.global_position+Vector3(0,10,-0.2))
    await _settle(2)
    controller.set("distraction_requested",true)
    await _settle(2)
    require(int(controller.get("distractions"))==2,"Aiming into empty sky consumed a distraction")
    await _aim_expedition(player,at,impact)
    controller.set("distraction_requested",true)
    await _settle(2)
    require(int(controller.get("distractions"))==1,"Second ground impact failed")
    await _settle(65)
    controller.set("distraction_requested",true)
    await _settle(2)
    require(int(controller.get("distractions"))==0 and int(controller.get("distraction_count"))==3,"Final permitted distraction failed")
    await _settle(65)
    controller.set("distraction_requested",true)
    await _settle(2)
    require(int(controller.get("distractions"))==0 and int(controller.get("distraction_count"))==3,"Distraction allotment exceeded")
    print("CROSSROADS_DISTRACTION_RECEIPT: used=",controller.get("distraction_count")," remaining=",controller.get("distractions"))

func _check_house_joins_and_road(level: Node3D) -> void:
    var road := level.get_node("Roads/VillageRoad") as MeshInstance3D
    var mat := road.get_active_material(0) as StandardMaterial3D
    require(mat!=null,"Road material unavailable")
    if mat!=null:
        require(mat.roughness>=0.95 and mat.roughness_texture==null,"Road roughness must not be overridden")
        require(mat.specular_mode==BaseMaterial3D.SPECULAR_DISABLED and is_zero_approx(mat.metallic) and is_zero_approx(mat.metallic_specular) and not mat.clearcoat_enabled,"Dry road has specular reflection")
    var original_count := 0
    var modular_count := 0
    for site in PROFILE.HOMES:
        var kind := str(site["kind"])
        var house := level.get_node("Houses/"+str(site["name"])) as Node3D
        var dimensions: Vector2 = terrain.house_dimensions(kind)
        if kind in ["blue_sill","lane_brick"]:
            var shell := house.get_node("BuiltHouse/Shell")
            var count := 0
            for child in shell.get_children():
                if str(child.name).begins_with("MasonryCorner") or (child is StaticBody3D and child.has_node("Surface")):
                    count += 1
            require(count==4,"Expected four closed modular corners: "+str(house.name))
            var ceiling := house.get_node("InteriorFinish/OldPlasterCeiling") as MeshInstance3D
            var slab := ceiling.mesh as BoxMesh
            require(slab.size.x>=dimensions.x-0.17 and slab.size.z>=dimensions.y-0.17,"Modular ceiling leaves perimeter gap")
            modular_count += 1
            continue
        var partitions := 0
        var headers := 0
        for child in house.get_children():
            var body := child as StaticBody3D
            if body==null or not is_equal_approx(absf(body.position.x),1.4):
                continue
            var visual := body.get_node_or_null("Surface") as MeshInstance3D
            if visual==null or not visual.mesh is BoxMesh:
                continue
            var box := visual.mesh as BoxMesh
            if box.size.x>0.16:
                continue
            var collision := body.find_children("*","CollisionShape3D",false,false)
            require(collision.size()==1,"Missing partition collider")
            if collision.size()==1:
                var shape := (collision[0] as CollisionShape3D).shape as BoxShape3D
                require(shape!=null and shape.size.is_equal_approx(box.size),"Partition mesh/collision dimensions differ")
            require(body.position.y+box.size.y*0.5>=3.09,"Partition stops below ceiling")
            if absf(body.position.z)>0.1:
                partitions += 1
                require(absf(body.position.z)+box.size.z*0.5>=dimensions.y*0.5-0.11,"Partition stops short of exterior wall")
                require(absf(body.position.z)-box.size.z*0.5>=0.74,"Partition narrowed room doorway")
                require(body.position.y-box.size.y*0.5<=0.16,"Partition floats above floor")
            else:
                headers += 1
                require(box.size.z>=1.55 and body.position.y-box.size.y*0.5>=2.54,"Header gap or obstructed room opening")
        require(partitions==4 and headers==2,"Incorrect partition count: "+str(house.name))
        original_count += 1
    require(original_count==8 and modular_count==4,"House join audit incomplete")
    print("CROSSROADS_HOUSE_ROAD_RECEIPT: original=",original_count," modular=",modular_count," matte_road=",mat!=null)

func _check_living_landscape(level: Node3D) -> void:
    var pine := int(level.get("living_pines"))
    var broadleaf := int(level.get("living_broadleaf"))
    var bare := int(level.get("bare_trees"))
    require(pine>25 and broadleaf>50,"Living woodland diversity insufficient")
    require(bare*10<pine+broadleaf,"Too many dead tree silhouettes")
    require(pine+broadleaf+bare==int(level.get("trees_placed")),"Tree counts inconsistent")
    var crowns := 0
    for tree in level.get_node("LocalNature/TreeStands").get_children():
        var flare := tree.get_node_or_null("RootFlare") as MeshInstance3D
        require(flare!=null and flare.mesh.get_aabb().size.x>0.4 and flare.mesh.get_aabb().size.z>0.4,"Missing grounded root flare")
        var crown := tree.get_node_or_null("LivingCrown") as MeshInstance3D
        if crown==null:
            continue
        crowns += 1
        var lod := tree.get_node_or_null("LivingCrownDistance") as MeshInstance3D
        require(lod!=null,"Missing distant foliage tier")
        if lod!=null:
            require(is_equal_approx(crown.visibility_range_end,lod.visibility_range_begin),"Foliage visibility tiers overlap or leave a gap")
            require(lod.mesh.surface_get_array_len(0)<crown.mesh.surface_get_array_len(0),"Distant foliage must use reduced geometry")
        var bounds := crown.mesh.get_aabb()
        require(bounds.size.x>2.2 and bounds.size.z>2.2 and bounds.size.y>2.5,"Living tree crown lacks 3D volume")
    require(crowns==pine+broadleaf,"Missing living crown geometry")
    var living := level.get_node("LivingLandscape")
    require(int(living.get("grass_placements"))>3500,"Insufficient meadow coverage")
    require(int(living.get("verge_growth_attempts"))==1600 and int(living.get("verge_growth_placements"))>=400,"Neglected verge coverage missing")
    require(int(living.get("understory_count"))>400 and int(living.get("understory_batches"))>8,"Understory generation insufficient")
    for key in ["wildflower_patches","fern_patches","mushroom_patches","reed_patches","moss_stone_patches"]:
        require(int(living.get(key))>5,"Missing habitat detail: "+key)
    var ground := level.get_node("Terrain/WalkableTerrainVisual") as MeshInstance3D
    var grass := ground.get_active_material(0) as ShaderMaterial
    var grass_albedo := grass.get_shader_parameter("grass_albedo") as Texture2D
    require(grass_albedo!=null and grass_albedo.resource_path.contains("/leafy_grass/"),"Terrain has no continuous grass texture")
    for field in ["NorthernFields","SouthernFields","WesternFields","EasternFields"]:
        var outer := level.get_node("Countryside/Farmland/"+field+"/FieldGround") as MeshInstance3D
        require(outer.get_active_material(0)==grass,"Countryside grass differs from the village ground: "+field)
    var cover := living.get_node("PermanentGrass") as Node3D
    require(cover.get_child_count()>400,"Grass cover does not reach the wider countryside")
    var permanent_clumps := 0
    for node in cover.get_children():
        var batch := node as MultiMeshInstance3D
        permanent_clumps += batch.multimesh.instance_count
    require(permanent_clumps>=53000,"Permanent grass density fell below the playtest coverage")
    require(cover.find_children("*","CollisionShape3D",true,false).is_empty(),"Grass cover blocks traversal")
    print("CROSSROADS_NATURE_RECEIPT: pine=",pine," broadleaf=",broadleaf," dead=",bare," grass=",living.get("grass_placements")," understory=",living.get("understory_count"))

func _check_inter_property_nature(world: Node) -> void:
    var nature := world.get_node_or_null("InterPropertyNature") as Node3D
    require(nature!=null,"Missing inter-property natural foliage")
    if nature==null:
        return
    require(nature.find_children("*","CollisionObject3D",true,false).is_empty(),"Nature pass introduced blocking props")
    var count := 0
    for gap in nature.get_children():
        var mid := float(gap.get_meta("clear_passage_z"))
        for child in gap.get_children():
            var batch := child as MultiMeshInstance3D
            require(batch!=null,"Unexpected non-vegetation asset in gap")
            if batch==null:
                continue
            for i in range(batch.multimesh.instance_count):
                var at := batch.global_transform*batch.multimesh.get_instance_transform(i).origin
                require(absf(at.z-mid)>=2.6,"Vegetation encroaches on central passage")
                require(not terrain.is_thoroughfare(at.x,at.z,0.9),"Gap vegetation on route")
                require(absf(at.y-terrain.surface_height_at(at.x,at.z))<0.04,"Gap vegetation floating")
                count += 1
    require(int(nature.get_meta("populated_gaps",0))>0 and int(nature.get_meta("shrubs",0))>0 and int(nature.get_meta("grass",0))>0 and int(nature.get_meta("ferns",0))>0 and int(nature.get_meta("sedges",0))>0,"Gap nature lost vegetation diversity")
    require(count==int(nature.get_meta("shrubs"))+int(nature.get_meta("grass"))+int(nature.get_meta("ferns"))+int(nature.get_meta("sedges")),"Gap vegetation count mismatch")
    print("CROSSROADS_GAP_NATURE_CHECK: instances=",count)

func _check_everyday_world(level: Node3D) -> void:
    var group := level.get_node("CivilianVehicles")
    require(int(group.get("vehicles"))==6 and int(group.get("wheels"))==24 and int(group.get("farm_machines"))==1,"Civilian vehicle collection incomplete")
    require(int(group.get("weathered_vehicles"))==6 and int(group.get("windshield_wipers"))==10,"Vehicle weathering or wiper geometry incomplete")
    for node in group.get_children():
        var vehicle := node as Node3D
        require(vehicle!=null and vehicle.has_meta("vehicle_kind"),"Vehicle metadata missing")
        if vehicle==null:
            continue
        var at := vehicle.global_position
        require(not terrain.is_thoroughfare(at.x,at.z,1.25),"Parked vehicle obstructs roadway: "+str(vehicle.name))
        require(absf(at.y-terrain.surface_height_at(at.x,at.z))<0.3,"Vehicle floating or buried: "+str(vehicle.name))
        var hit := vehicle.get_node_or_null("VehicleCollision") as StaticBody3D
        require(hit!=null and hit.collision_layer==1 and hit.get_child_count()==1,"Parked vehicle collision missing")
        if hit!=null:
            var kind := str(vehicle.get_meta("vehicle_kind"))
            var expected := Vector3(2.50,2.55,3.55) if kind=="tractor" else (Vector3(2.06,2.13,4.94) if kind=="van" else Vector3(1.88,1.48,4.09 if kind=="hatch" else 4.69))
            var shape := hit.get_child(0) as CollisionShape3D
            require(shape!=null and shape.shape is BoxShape3D and (shape.shape as BoxShape3D).size.is_equal_approx(expected),"Vehicle refit changed the original collider: "+str(vehicle.name))
            require(shape!=null and is_equal_approx(shape.position.y,expected.y*0.5),"Vehicle collider moved")
            require(vehicle.find_children("*","CollisionShape3D",true,false).size()==1,"Vehicle added decorative collision")
            var merged := vehicle.find_children("VehicleSurfaces*","MeshInstance3D",false,false)
            require(not merged.is_empty() and int(vehicle.get_meta("saved_static_draws",0))>0,"Vehicle surfaces were not merged")
            if kind!="tractor":
                var cabin := vehicle.get_node_or_null("DetailedCabin") as Node3D
                require(cabin!=null,"Missing modeled cabin: "+str(vehicle.name))
                require(vehicle.has_node("CrownedRoof") and vehicle.has_node("ShapedWindowFrames") and vehicle.has_node("CrownedDecks"),"Missing fitted cab body: "+str(vehicle.name))
                if cabin!=null:
                    var pane := cabin.get_node("ClearGlazing") as MeshInstance3D
                    require(pane.is_visible_in_tree() and pane.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Vehicle glazing lost its visibility or shadow settings")
                    require(not cabin.find_children("CabinSurfaces*","MeshInstance3D",false,false).is_empty(),"Cabin surfaces missing")
            else:
                require(vehicle.has_node("LeftRearMudguard") and vehicle.has_node("RightRearMudguard"),"Farm tractor is missing a rear mudguard")
    var world := level.get_node("EverydayWorld")
    _check_inter_property_nature(world)
    require(int(world.get("sheds"))==3 and int(world.get("hedges"))>=55 and int(world.get("leaf_patches"))>=100,"Everyday environmental dressing incomplete")
    require(int(world.get("bicycles"))>=2 and int(world.get("bins"))>=4,"Residential everyday prop population incomplete")
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.32
    capsule.height = 1.78
    for child in world.get_children():
        var shed := child as Node3D
        if shed==null or not shed.has_meta("tool_shelter"):
            continue
        for z in [0.2,1.5,1.85]:
            var query := PhysicsShapeQueryParameters3D.new()
            query.shape = capsule
            query.transform = Transform3D(Basis.IDENTITY,shed.to_global(Vector3(0,0.96,z)))
            query.collision_mask = 1
            require(level.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(),"Shed approach/entry blocked: "+str(shed.name))
    require(int(world.get("public_buildings"))==1 and int(world.get("public_spaces"))==2 and int(world.get("public_paths"))==4 and int(world.get("public_benches"))==5,"Public village places incomplete")
    var hall := world.get_node("VillageCommunityHall") as Node3D
    for z in [0.5,2.5,3.15]:
        var query := PhysicsShapeQueryParameters3D.new()
        query.shape = capsule
        query.transform = Transform3D(Basis.IDENTITY,hall.to_global(Vector3(0,1.04,z)))
        query.collision_mask = 1
        require(level.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(),"Community hall entrance blocked")
    var interiors := level.get_node("InteriorFinishing")
    require(int(interiors.get("bed_textiles"))==12 and int(interiors.get("softened_surfaces"))>30,"Residential finish pass incomplete")
    var audio := level.get_node("EnvironmentalAudio")
    require((audio.get("woodland_emitters") as Array).size()==4,"Spatial woodland ambience incomplete")
    print("CROSSROADS_EVERYDAY_RECEIPT: vehicles=",group.get("vehicles")," sheds=",world.get("sheds")," hedges=",world.get("hedges")," leaf_patches=",world.get("leaf_patches")," bicycles=",world.get("bicycles")," bins=",world.get("bins"))

func _inspect_public_interiors(level: Node3D,player: CharacterBody3D) -> void:
    var world := level.get_node("EverydayWorld")
    var audio := level.get_node("EnvironmentalAudio")
    var visited := 0
    for child in world.get_children():
        var building := child as Node3D
        if building==null or not building.has_meta("entry_edge"):
            continue
        var edge: float = building.get_meta("entry_edge")
        var outside := building.to_global(Vector3(0,0,edge+2.05))
        var inside_point := building.to_global(Vector3(0,0,edge-1.45))
        player.reset_arrival()
        player.global_position = Vector3(outside.x,terrain.surface_height_at(outside.x,outside.z)+0.08,outside.z)
        await _settle(24)
        if await _walk_to(player,Vector2(inside_point.x,inside_point.z),str(building.name)+" entry",450):
            require(player.is_on_floor(),"Public interior not grounded: "+str(building.name))
            require(bool(audio.get("inside")),"Public interior audio missing: "+str(building.name))
            await _capture("public-"+str(building.name))
            if await _walk_to(player,Vector2(outside.x,outside.z),str(building.name)+" exit",450):
                require(not bool(audio.get("inside")),"Public interior outdoor transition missing: "+str(building.name))
                visited += 1
    require(visited==4,"Expected four completed public/tool shelter round trips")
    print("CROSSROADS_PUBLIC_WALK_RECEIPT: round_trips=",visited)
    player.reset_arrival()
    await _settle(24)

func _check_photographic_surfaces(level: Node3D) -> void:
    var expected: Array[Dictionary] = [
        {"node":"EverydayWorld","property":"roof","source":"rusty_corrugated_iron","scale":0.5},
        {"node":"EverydayWorld","property":"cement","source":"concrete_floor_worn_001","scale":1.0/3.0},
        {"node":"VillageDestinations","property":"concrete","source":"concrete_floor_worn_001","scale":1.0/3.0},
        {"node":"VillageInfrastructure","property":"roof_mat","source":"rusty_corrugated_iron","scale":0.5},
        {"node":"VillageInfrastructure","property":"drain_mat","source":"concrete_floor_worn_001","scale":1.0/3.0}
    ]
    var checked := 0
    for row in expected:
        var owner_node := level.get_node_or_null(str(row["node"]))
        require(owner_node!=null,"Material owner missing: "+str(row["node"]))
        if owner_node==null:
            continue
        var material := owner_node.get(str(row["property"])) as StandardMaterial3D
        require(material!=null,"Photographic material missing: "+str(row["property"]))
        if material==null:
            continue
        _require_pbr(material,str(row["source"]),float(row["scale"]))
        checked += 1
    require(checked==5,"Not all outdoor photographic material assignments were checked")
    print("CROSSROADS_PBR_RECEIPT: checked=",checked)
    _check_public_finish(level)

func _check_public_finish(level: Node3D) -> void:
    var buildings := {
        "VillageDestinations/VillageGeneralStore": ["brick_wall_09",2.010],
        "VillageDestinations/AgriculturalDepot": ["weathered_plank_siding",1.570],
        "VillageDestinations/MotorRepairWorkshop": ["concrete_brick_wall_001",3.0],
        "VillageDestinations/VillageUtilityStation": ["concrete_brick_wall_001",3.0],
        "VillageDestinations/FarmEquipmentShed": ["box_profile_metal_sheet",2.0],
        "EverydayWorld/VillageCommunityHall": ["brick_wall_09",2.010],
    }
    var planes := 0
    var visible_finishes := 0
    for path in buildings:
        var finish := level.get_node_or_null(path+"/ProductionPublicArchitecture") as Node3D
        require(finish!=null,"Missing public construction at "+path)
        if finish==null:
            continue
        require(finish.find_children("*","CollisionShape3D",true,false).is_empty(),"Public finish introduced collision at "+path)
        var wall := finish.get_node_or_null("FinishedWallFaces") as MeshInstance3D
        require(wall!=null and wall.is_visible_in_tree(),"Missing rendered wall finish at "+path)
        if wall==null:
            continue
        var source := "public/"+str(buildings[path][0])
        var expected_path := "res://assets/materials/"+source+"/albedo.jpg"
        var found := false
        for i in range(wall.mesh.get_surface_count()):
            var material := wall.get_active_material(i) as StandardMaterial3D
            if material!=null and material.albedo_texture!=null and material.albedo_texture.resource_path==expected_path:
                _require_pbr(material,source,1.0/float(buildings[path][1]),false)
                found = true
        require(found,"Expected photographed surface was not rendered at "+path)
        if found:
            visible_finishes += 1
        var expected_planes := 2
        var count := 0
        for child in finish.get_children():
            if child is MeshInstance3D and child.visible:
                var material := child.get_active_material(0) as ShaderMaterial
                if material!=null and material.shader.resource_path.ends_with("/production_sheet_metal.gdshader") and str(child.name)!="StoreCanopy":
                    count += 1
        require(count==expected_planes,"Missing profiled roof at "+path)
        planes += count
    require(visible_finishes==6 and planes==12,"Public architecture was incomplete")
    var station := level.get_node_or_null("FieldExpedition/ExpeditionProps/SouthRoadSafehouse/PoliceStation") as Node3D
    require(station!=null,"Police station missing")
    if station!=null:
        var brick := station.get_node_or_null("BuildingShell/FrontPier0/Mesh") as MeshInstance3D
        require(brick!=null,"Police station masonry missing")
        if brick!=null:
            var material := brick.get_active_material(0) as StandardMaterial3D
            require(material!=null and material.albedo_texture!=null,"Police station brick texture missing")
            if material!=null:
                _require_pbr(material,"public/brick_wall_09",1.0/2.010,false)
    print("CROSSROADS_PUBLIC_FINISH_RECEIPT: buildings=",visible_finishes," roof_planes=",planes)

func _require_pbr(mat: StandardMaterial3D,source: String,scale_value: float,triplanar: bool=true) -> void:
    var root_path := "res://assets/materials/"+source+"/"
    require(mat.albedo_texture!=null and mat.albedo_texture.resource_path==root_path+"albedo.jpg","Incorrect albedo source: "+source)
    require(mat.normal_enabled and mat.normal_texture!=null and mat.normal_texture.resource_path==root_path+"normal.jpg","Incorrect normal map: "+source)
    require(mat.roughness_texture!=null and mat.roughness_texture.resource_path==root_path+"roughness.jpg","Incorrect roughness map: "+source)
    require(mat.ao_enabled and mat.ao_texture!=null and mat.ao_texture.resource_path==root_path+"ao.jpg","Incorrect AO map: "+source)
    require(mat.uv1_triplanar==triplanar and absf(mat.uv1_scale.x-scale_value)<0.002,"Physical texture scale incorrect: "+source)
    require(mat.normal_scale<=0.36 and mat.ao_light_affect<=0.15,"Exaggerated relief or occlusion: "+source)

func _check_gravel_surfaces(level: Node3D) -> void:
    var routes := {
        "Roads/WestBackTrack":1,"Roads/EastBackTrack":1,
        "Roads/WestRoadShoulder":3,"Roads/EastRoadShoulder":3,
        "Roads/BlueSillYardWalk":2,"Roads/BlueSillTrackWalk":2,
    }
    for i in range(PROFILE.HOMES.size()):
        routes["Roads/HouseApproach%02d" % i] = 2
    for spec in PROFILE.DISTRICT_LANES:
        routes["Roads/"+str(spec["id"])] = 1
    for spec in PROFILE.DISTRICT_WALKS:
        routes["Roads/"+str(spec["id"])] = 2
    var destinations := level.get_node("VillageDestinations")
    for building in destinations.get_children():
        var path := "VillageDestinations/"+str(building.name)+"/RoadsideGravelApproach"
        if level.has_node(path):
            routes[path] = 4
    require(routes.size()==23+PROFILE.DISTRICT_LANES.size()+PROFILE.DISTRICT_WALKS.size(),"Gravel refit is missing road or service surfaces")
    var checked := 0
    for path in routes:
        var mesh := level.get_node_or_null(path) as MeshInstance3D
        var finish := mesh.get_active_material(0) as ShaderMaterial if mesh!=null else null
        require(finish!=null and finish.shader.resource_path.ends_with("/crossroads_gravel.gdshader"),"Missing gravel surface: "+path)
        if finish==null:
            continue
        var mode := int(routes[path])
        var pack := "gravel_floor_02" if mode==4 else "gravel_ground_01"
        var prefix := "res://assets/materials/routes/"+pack
        for channel in ["albedo","normal","roughness","ao"]:
            var texture := finish.get_shader_parameter("gravel_"+channel) as Texture2D
            require(texture!=null and texture.resource_path==prefix+"/"+channel+".jpg","Incorrect "+channel+" map: "+path)
        require(int(finish.get_shader_parameter("route_mode"))==mode and is_equal_approx(float(finish.get_shader_parameter("tile_metres")),2.0 if mode==4 else 3.0),"Gravel scale or coverage mode changed: "+path)
        var attributes := mesh.mesh.surface_get_arrays(0)
        var verge: PackedVector2Array = attributes[Mesh.ARRAY_TEX_UV2]
        var edge_m := INF
        var lo := INF
        var hi := -INF
        for coordinate in verge:
            edge_m = minf(edge_m,coordinate.y)
            lo = minf(lo,coordinate.x)
            hi = maxf(hi,coordinate.x)
        require(lo==-1.0 and hi==1.0 and is_zero_approx(edge_m),"Gravel margins do not reach the authored boundaries: "+path)
        if mode==3:
            var inward := 1.0 if path.contains("WestRoadShoulder") else -1.0
            require(float(finish.get_shader_parameter("inward"))==inward,"Shoulder taper faces the wrong verge: "+path)
        checked += 1
    require(checked==23,"Gravel material checks incomplete")
    print("CROSSROADS_GRAVEL_RECEIPT: surfaces=",checked)

func _check_production_finish(level: Node3D) -> void:
    var faces := 0
    var planes := 0
    var shaped := 0
    var saved := 0
    var source := "res://assets/materials/architecture/painted_plaster_wall/"
    for home in level.get_node("Houses").get_children():
        var finish := home.get_node_or_null("ProductionArchitecture") as Node3D
        require(finish!=null,"Missing production shell: "+str(home.name))
        if finish==null:
            continue
        require(finish.find_children("*","CollisionShape3D",true,false).is_empty(),"Visual shell introduced collision")
        if home.has_node("BuiltHouse/Shell/SolidGableEnds"):
            var caps := finish.get_node_or_null("ClosedGableEnds") as MeshInstance3D
            require(caps!=null and caps.is_visible_in_tree(),"Missing visible gable closure: "+str(home.name))
            if caps!=null:
                _check_gable_faces(caps,Vector3.RIGHT if int(home.get("house_type"))==0 else Vector3.BACK)
        var wall_surfaces := 0
        var roof_triangles := 0
        for child in finish.get_children():
            var visual := child as MeshInstance3D
            if visual==null or not visual.visible:
                continue
            if str(visual.name)=="ClosedGableEnds":
                continue
            for i in range(visual.mesh.get_surface_count()):
                var material := visual.get_active_material(i)
                if material is ShaderMaterial:
                    var photo := material as ShaderMaterial
                    var texture := photo.get_shader_parameter("albedo_map") as Texture2D
                    require(texture!=null and texture.resource_path==source+"albedo.jpg","Production wall uses the wrong photograph")
                    var maps := {"normal_map":"normal.jpg","roughness_map":"roughness.jpg","ao_map":"ao.jpg"}
                    for map in maps:
                        var map_texture := photo.get_shader_parameter(map) as Texture2D
                        require(map_texture!=null and map_texture.resource_path==source+str(maps[map]),"Incomplete production plaster set")
                    require(visual.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and bool(visual.get_meta("finish_only",false)),"Decorative plaster still casts duplicate shadows: "+str(home.name))
                    wall_surfaces += 1
                elif material is StandardMaterial3D:
                    var roof := material as StandardMaterial3D
                    require(roof.albedo_texture!=null and ("factory_wall/" in roof.albedo_texture.resource_path or "rusty_corrugated_iron/" in roof.albedo_texture.resource_path),"Unexpected roof finish")
                    roof_triangles += visual.mesh.get_faces().size()/3
        require(wall_surfaces>=1 and roof_triangles>200,"Missing visible plaster or physically ribbed roof: "+str(home.name))
        require(int(finish.get_meta("finish_only_batches",0))==wall_surfaces,"Plaster shadow isolation receipt mismatch: "+str(home.name))
        var direct := 0
        for child in home.find_children("*","MeshInstance3D",true,false):
            var original := child as MeshInstance3D
            if original==null or not original.is_visible_in_tree() or original.mesh==null or finish.is_ancestor_of(original):
                continue
            var surface := original.get_active_material(0) as StandardMaterial3D
            if surface!=null and surface.albedo_texture!=null and surface.albedo_texture.resource_path==source+"albedo.jpg":
                if original.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
                    direct += 1
        # Lane Brick retains its original brick wall mesh and an interior skim.
        if not home.has_node("BuiltHouse") or int(home.get("house_type"))==0:
            require(direct>0,"Original single-surface plaster/shadow caster missing: "+str(home.name))
        require(int(finish.get_meta("saved_furniture_draws",0))>0,"Furniture refit did not reduce static draws")
        faces += int(finish.get_meta("wall_faces",0))
        planes += int(finish.get_meta("roof_planes",0))
        shaped += int(finish.get_meta("bevelled_parts",0))
        saved += int(finish.get_meta("saved_furniture_draws",0))
    print("CROSSROADS_PRODUCTION_FINISH: houses=12 wall_faces=",faces," roof_planes=",planes," shaped_parts=",shaped," saved_static_draws=",saved)

func _check_gable_faces(caps: MeshInstance3D,axis: Vector3) -> void:
    require(caps.mesh.get_surface_count()==2,"Gable needs exterior and interior faces")
    for surface in range(caps.mesh.get_surface_count()):
        var arrays := caps.mesh.surface_get_arrays(surface)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        require(vertices.size()==18,"Gable does not cover both complete end polygons")
        var ends := Vector2i.ZERO
        for i in range(0,vertices.size(),3):
            var center := (vertices[i]+vertices[i+1]+vertices[i+2])/3.0
            var normal := normals[i]
            var cross := (vertices[i+1]-vertices[i]).cross(vertices[i+2]-vertices[i])
            require(cross.dot(normal)<0.0,"Gable triangle is back-facing")
            require(normal.dot(axis)*center.dot(axis)*(1.0 if surface==0 else -1.0)>0.0,"Gable end faces the wrong side")
            if center.dot(axis)>0:
                ends.x += 1
            else:
                ends.y += 1
        require(ends==Vector2i(3,3),"One gable end is missing")

func _check_benchmark(level: Node3D) -> void:
    var home := level.get_node("Houses/SouthWhiteYard") as Node3D
    var polish := home.get_node_or_null("BenchmarkPolish")
    require(polish!=null,"Benchmark property not finished")
    if polish!=null:
        require(int(polish.get_meta("plaster_surfaces",0))>20,"Benchmark plaster surfaces not applied")
        require(int(polish.get_meta("roof_slopes",0))==2,"Benchmark roof slope correction missing")
        require(int(polish.get_meta("windows",0))==4,"Benchmark window assemblies incomplete")
        require(int(polish.get_meta("pieces",0))>=70,"Benchmark finish population insufficient")
        var garden := polish.get_node_or_null("GardenWorkstation") as Node3D
        require(garden!=null and garden.has_node("BenchCollision") and garden.has_node("GalvanizedWateringCan") and garden.has_node("HandTrowel"),"Benchmark potting station incomplete")
        if garden!=null:
            var at := garden.global_position
            require(absf(at.y-terrain.surface_height_at(at.x,at.z))<0.05,"Potting station not grounded")
        var tank := polish.get_node_or_null("RainwaterCollection") as Node3D
        require(tank!=null and tank.has_node("ClosedLid") and tank.has_node("TankCollision") and tank.has_node("OverflowOutlet"),"Benchmark rainwater collection incomplete")
        if tank!=null:
            var ground := tank.global_position
            require(absf(ground.y-terrain.surface_height_at(ground.x,ground.z))<0.05,"Rainwater tank not grounded")
        require(polish.has_node("ProppedFrontDoor") and polish.has_node("ProppedRearDoor") and polish.has_node("WashCorner"),"Benchmark domestic detailing missing")
        require(polish.has_node("LivingRoomDetails/DeadRadio") and polish.has_node("BedroomDetails/BedsideWallLamp"),"Benchmark living or bedroom detailing missing")
        var furnishings := polish.get_node_or_null("ProductionFurnishings")
        require(furnishings!=null,"Production furnishings missing")
        if furnishings!=null:
            for label in ["WornTwoSeatSofa","Armchair","TelevisionStand","EnamelRefrigerator","BedroomWardrobe","SecondDiningChair"]:
                var piece := furnishings.get_node_or_null(label) as StaticBody3D
                require(piece!=null and piece.get_child(0) is CollisionShape3D,"Missing physical furniture: "+label)
        var cupboard := polish.get_node_or_null("KitchenSideboard")
        require(cupboard!=null and cupboard.has_node("LeftLeaf/CupboardLeaf") and cupboard.has_node("RightLeaf/CupboardLeaf"),"Searchable kitchen sideboard missing")
        require(polish.has_node("CompactBathroom/WetRoomShower"),"Wet-room fittings missing")
        for path in ["EnamelRefrigerator/FridgeDoor","EnamelRefrigerator/FreezerDoor","BedroomWardrobe/LeftDoor","BedroomWardrobe/RightDoor"]:
            var hinge := polish.get_node_or_null("ProductionFurnishings/"+path) as Node3D
            require(hinge!=null and not bool(hinge.get("opened")) and hinge.has_node("Leaf/CollisionShape3D"),"Missing closed furniture hinge: "+path)
        var clue := polish.get_node_or_null("LivingRoomDetails/RadioWarningTarget") as StaticBody3D
        require(clue!=null and str(clue.get_meta("expedition_target",""))=="clue_south_radio" and clue.collision_layer==0,"Domestic warning should be retained but not targetable")
        var warning := polish.get_node_or_null("LivingRoomDetails/RadioWarning") as Node3D
        require(warning!=null and not warning.visible,"Domestic warning is still visible")
    var grass_library = preload("res://scripts/environment/ashfall_grass_library.gd")
    for variant in range(4):
        var near_mesh: ArrayMesh = grass_library.build(variant)
        var far_mesh: ArrayMesh = grass_library.build(variant,true)
        var near_indices := near_mesh.surface_get_array_index_len(0)
        var far_indices := far_mesh.surface_get_array_index_len(0)
        var expected_far_triangles := [54,60,48,45]
        require(near_indices>far_indices and far_indices==int(expected_far_triangles[variant])*3,"Grass detail topology invalid")
        require(grass_library.build(variant)==near_mesh and grass_library.build(variant,true)==far_mesh,"Grass meshes must be shared across placements")
        require(near_mesh.get_aabb().size.y>0.07 and near_mesh.get_aabb().size.y<0.75,"Grass variant not metre-scale")
    var meadow := level.get_node("LivingLandscape/MeadowDetail")
    var distant_meadow := level.get_node("LivingLandscape/MeadowDistance")
    var mesh_count := {}
    for child in meadow.get_children():
        var batch := child as MultiMeshInstance3D
        if batch!=null:
            mesh_count[batch.multimesh.mesh.get_instance_id()] = true
            var low := distant_meadow.get_node_or_null(str(batch.name)) as MultiMeshInstance3D
            require(low!=null,"Missing low-detail meadow batch")
            if low!=null:
                require(low.multimesh.instance_count==batch.multimesh.instance_count,"Meadow tier lost placements")
                require(low.multimesh.mesh.surface_get_array_len(0)<batch.multimesh.mesh.surface_get_array_len(0),"Meadow distance mesh is not reduced")
                require(is_equal_approx(low.visibility_range_begin,batch.visibility_range_end),"Meadow tier threshold mismatch")
    require(mesh_count.size()==4,"All four shared grass variants must be in use")
    var vehicles := level.get_node("CivilianVehicles")
    require(int(vehicles.get("wheel_arches"))==20,"Civilian wheel arches incomplete")
    for vehicle in vehicles.get_children():
        if str(vehicle.get_meta("vehicle_kind",""))!="tractor":
            require(vehicle.has_node("CutWheelArchPanels") and vehicle.has_node("WheelHousingReturns") and int(vehicle.get_meta("wheel_arches",0))==4,"Missing shaped wheel housing: "+str(vehicle.name))
    var saloon := level.get_node("CivilianVehicles/SouthParkedSaloon") as Node3D
    var cabin := saloon.get_node_or_null("DetailedCabin")
    require(cabin!=null and saloon.get_meta("detailed_cabin",false),"Benchmark vehicle cabin missing")
    if cabin!=null:
        var pane := cabin.get_node("ClearGlazing") as MeshInstance3D
        var material := pane.material_override as StandardMaterial3D
        require(material.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA and material.albedo_color.a<0.35,"Benchmark cabin glazing must show interior")
        require(cabin.has_node("SteeringWheel") and cabin.has_node("Dashboard") and cabin.has_node("RearBench") and cabin.has_node("GearLever"),"Benchmark cabin furnishings incomplete")
        require(cabin.has_node("CabinFloor") and cabin.has_node("Headliner"),"Benchmark cabin boundaries are incomplete")
    require(Vector2(saloon.position.x,saloon.position.z).distance_to(Vector2(-21.65,150.5))<0.08,"Benchmark parked vehicle not in its lot")
    print("CROSSROADS_BENCHMARK_RECEIPT: grass_variants=",mesh_count.size()," pieces=",polish.get_meta("pieces",0) if polish!=null else 0)

func _inspect_benchmark_doors(level: Node3D,player: CharacterBody3D) -> void:
    var home := level.get_node("Houses/SouthWhiteYard") as Node3D
    var interiors := level.get_node("InteriorFinishing")
    var tested := 0
    for side in [1.0,-1.0]:
        var id := "door_south_front" if side>0 else "door_south_rear"
        var label := "ProppedFrontDoor" if side>0 else "ProppedRearDoor"
        var door := home.get_node("BenchmarkPolish/"+label) as Node3D
        var body := door.get_node("TimberLeafBody") as AnimatableBody3D
        require(body.has_meta("expedition_target") and str(body.get_meta("expedition_target"))==id,"Door lacks ray interaction")
        # Occupy the middle of the swing, away from the initially open leaf.
        var block_at := home.to_global(door.position+Vector3(-0.54,0.0,side*0.54))
        block_at.y = maxf(block_at.y,terrain.surface_height_at(block_at.x,block_at.z)+0.04)
        player.velocity = Vector3.ZERO
        player.global_position = block_at
        await _settle(2)
        require(str(interiors.call("toggle_benchmark_door",id))=="Door blocked.","Door accepts motion through player")
        require(bool(door.get("opened")) and not bool(door.get("moving")),"Blocked door changed state")
        player.reset_arrival()
        await _settle(10)
        require(str(interiors.call("toggle_benchmark_door",id))=="Closing door.","Open door did not accept closure")
        await _settle(48)
        require(not bool(door.get("opened")) and not bool(door.get("moving")),"Door did not reach closed position")
        var origin := home.to_global(Vector3(0.0,1.35,side*6.4))
        var dest := home.to_global(Vector3(0.0,1.35,side*4.4))
        var ray := PhysicsRayQueryParameters3D.create(origin,dest,1)
        var result := level.get_world_3d().direct_space_state.intersect_ray(ray)
        require(result.get("collider")==body,"Closed door does not block physical passage")
        require(str(interiors.call("toggle_benchmark_door",id))=="Opening door.","Closed door did not reopen")
        await _settle(48)
        require(bool(door.get("opened")) and is_zero_approx(door.rotation.y),"Door failed to restore open passage")
        result = level.get_world_3d().direct_space_state.intersect_ray(ray)
        require(result.get("collider")!=body,"Open door still blocks physical passage")
        tested += 1
    print("CROSSROADS_BENCHMARK_DOORS: tested=",tested)
    player.reset_arrival()
    await _settle(24)

func _inspect_modular_doors(level: Node3D,player: CharacterBody3D) -> void:
    var interiors := level.get_node("InteriorFinishing")
    var doors: Dictionary = interiors.get("operable_entry_doors")
    var controller := level.get_node("FieldExpedition")
    require(doors.size()==4,"Expected four operable authored modular entries")
    for id in doors:
        var door := doors[id] as Node3D
        var leaf := door.get_node("MetalLeafBody") as AnimatableBody3D
        require(str(leaf.get_meta("expedition_target"))==id,"Modular door target missing")
        require(door.has_node("WeatheredOpenDoor/Visual"),"Original modular door visual missing")
        player.reset_arrival()
        await _settle(12)
        var parent := door.get_parent() as Node3D
        # Hinge pivot is 0.63 m left of the authored passage center.
        var center := door.position+Vector3(0.63,1.17,0)
        var outside := parent.to_global(center+Vector3(0,0,1.1))
        var inside := parent.to_global(center-Vector3(0,0,0.8))
        var ray := PhysicsRayQueryParameters3D.create(outside,inside,1)
        var space := level.get_world_3d().direct_space_state
        require(space.intersect_ray(ray).get("collider")!=leaf,"Open modular entry blocks passage: "+id)
        require(str(interiors.call("toggle_entry_door",id))=="Closing door.","Modular door rejected close: "+id)
        await _settle(48)
        require(not bool(door.get("opened")) and not bool(door.get("moving")),"Modular door did not close: "+id)
        require(space.intersect_ray(ray).get("collider")==leaf,"Closed modular entry has no leaf collision: "+id)
        door.set("locked",true)
        require(str(interiors.call("toggle_entry_door",id))=="Door locked.","Locked door opened: "+id)
        require(not bool(door.get("moving")),"Locked door changed state: "+id)
        door.set("locked",false)
        # Stand outside the 1.19 m swing plus player radius, still within
        # the real 2.7 m interaction range. Do not ask the door to hit us.
        var stand := parent.to_global(center+Vector3(0,-1.14,1.80))
        stand.y = terrain.surface_height_at(stand.x,stand.z)+0.05
        await _aim_expedition(player,stand,parent.to_global(center))
        if await _request_expedition(controller,id):
            await _settle(48)
            require(bool(door.get("opened")) and not bool(door.get("moving")),"Modular door did not reopen: "+id)
            require(space.intersect_ray(ray).get("collider")!=leaf,"Reopened modular entry still blocks passage: "+id)
        # Restore route even if ray acceptance failed, so other tests remain independent.
        if not bool(door.get("opened")) and not bool(door.get("moving")):
            player.reset_arrival()
            await _settle(12)
            interiors.call("toggle_entry_door",id)
            await _settle(48)
    player.reset_arrival()
    await _settle(24)
    print("CROSSROADS_MODULAR_DOORS: tested=",doors.size())

func _inspect_benchmark_bathroom(level: Node3D,player: CharacterBody3D) -> void:
    var home := level.get_node("Houses/SouthWhiteYard") as Node3D
    var bath := home.get_node_or_null("BenchmarkPolish/CompactBathroom") as Node3D
    require(bath!=null and int(bath.get_meta("sanitary_fixtures",0))==2,"Benchmark bathroom fixtures missing")
    if bath==null:
        return
    require(bath.has_node("CloseCoupledToilet/PanCollision") and bath.has_node("CompactBasin/BasinCollision"),"Bathroom fixtures lack physical collision")
    for surface in ["CeramicFloor","ToiletSplashback","BasinSplashback"]:
        var face := bath.get_node_or_null(surface+"/CeramicTileFaces") as MeshInstance3D
        require(face!=null and face.is_visible_in_tree(),"Missing fitted ceramic surface: "+surface)
    var door := bath.get_node_or_null("BathroomDoor") as Node3D
    require(door!=null,"Bathroom lacks physical door")
    if door!=null:
        var body := door.get_node("TimberLeafBody") as AnimatableBody3D
        require(str(body.get_meta("expedition_target"))=="door_south_bathroom","Bathroom door target missing")
        var interiors := level.get_node("InteriorFinishing")
        player.reset_arrival()
        await _settle(12)
        var ray := PhysicsRayQueryParameters3D.create(bath.to_global(Vector3(3.52,1.2,-0.55)),bath.to_global(Vector3(3.52,1.2,-1.55)),1)
        var space := level.get_world_3d().direct_space_state
        require(space.intersect_ray(ray).get("collider")!=body,"Open bathroom door blocks passage")
        require(str(interiors.call("toggle_entry_door","door_south_bathroom"))=="Closing door.","Bathroom door rejected closure")
        await _settle(48)
        require(not bool(door.get("opened")) and space.intersect_ray(ray).get("collider")==body,"Closed bathroom door lacks physical collision")
        require(str(interiors.call("toggle_entry_door","door_south_bathroom"))=="Opening door.","Bathroom door rejected reopening")
        await _settle(48)
        require(bool(door.get("opened")) and space.intersect_ray(ray).get("collider")!=body,"Reopened bathroom door blocks passage")
    var floor_y: float = home.get_meta("interior_floor_y")
    var outside := home.to_global(Vector3(3.52,floor_y+0.04,0.0))
    var inside := home.to_global(Vector3(3.44,floor_y,-1.68))
    player.velocity = Vector3.ZERO
    player.global_position = outside
    await _settle(24)
    if await _walk_to(player,Vector2(inside.x,inside.z),"Benchmark bathroom entry",360):
        require(player.is_on_floor(),"Bathroom player not grounded")
        await _capture("benchmark-bathroom")
        require(await _walk_to(player,Vector2(outside.x,outside.z),"Benchmark bathroom exit",360),"Bathroom exit blocked")
    player.reset_arrival()
    await _settle(24)

func _inspect_kitchens(level: Node3D,player: CharacterBody3D) -> void:
    var round_trips := 0
    var ceiling_fixtures := 0
    for site in PROFILE.HOMES:
        var home := level.get_node("Houses/"+str(site["name"])) as Node3D
        var household := home.get_node("InteriorFinish/HouseholdDetails")
        var light := household.get_node_or_null("DomesticCeilingFixture") as Node3D
        require(light!=null and light.find_children("*","Light3D",true,false).is_empty(),"Expected an unpowered ceiling fixture: "+str(home.name))
        if light!=null:
            ceiling_fixtures += 1
        var sink := household.get_node_or_null("KitchenSinkCabinet") as StaticBody3D
        var kitchen := str(household.get_meta("identity"))=="kitchen"
        require((sink!=null)==kitchen,"Kitchen sink allocation is incorrect: "+str(home.name))
        if sink==null:
            continue
        var stove := household.get_node("EnamelCookingRange") as StaticBody3D
        require(sink.collision_layer==1 and sink.get_child(0) is CollisionShape3D,"Sink cabinet collision missing")
        require(sink.has_node("RecessedSteelBowl") and sink.has_node("SinkSplashback/CeramicTileFaces"),"Missing sink bowl or splashback")
        require(str(sink.get_meta("kitchen_finish_revision",""))=="domestic_joinery_v2" and sink.has_node("KitchenFinish"),"Missing kitchen cabinetry detail")
        require(sink.get_node("KitchenFinish").find_children("*","CollisionObject3D",true,false).is_empty(),"Kitchen dressing introduced collision")
        require(not sink.has_meta("expedition_target"),"Sink added an expedition interaction")
        var floor_y := float(home.get_meta("interior_floor_y"))
        var hall := home.to_global(Vector3(0,floor_y+0.055,0))
        var counter := sink.to_global(Vector3(0,0,-0.93))
        var aisle := home.to_global(Vector3(stove.position.x,floor_y,0))
        var turn := home.to_global(Vector3(stove.position.x,floor_y,sink.position.z-0.93))
        player.global_position = hall
        player.velocity = Vector3.ZERO
        await _settle(24)
        var passed := true
        for point in [aisle,turn,counter,turn,aisle,hall]:
            if not await _walk_to(player,Vector2(point.x,point.z),str(home.name)+" kitchen aisle",380):
                passed = false
                break
        if passed:
            round_trips += 1
        var from := sink.to_global(Vector3(0,0.42,-0.74))
        var to := sink.to_global(Vector3(0,0.42,0))
        var query := PhysicsRayQueryParameters3D.create(from,to,1,[player.get_rid()])
        var hit := level.get_world_3d().direct_space_state.intersect_ray(query)
        require(hit.get("collider")==sink,"Kitchen cabinet face and collider disagree: "+str(home.name))
    require(round_trips==6 and ceiling_fixtures==12,"Residential fixture check did not cover all kitchens and homes")
    print("CROSSROADS_KITCHEN_RECEIPT: round_trips=",round_trips," ceiling_fixtures=",ceiling_fixtures)
    player.reset_arrival()
    await _settle(24)

func _road_walk(player: CharacterBody3D,from_z: float,to_z: float) -> bool:
    var count := maxi(1,ceili(absf(to_z-from_z)/12.0))
    for i in range(count+1):
        var z := lerpf(from_z,to_z,float(i)/float(count))
        var x: float = terrain.main_road_x(z)
        if not await _walk_to(player,Vector2(x,z),"Continuous expedition road %.0f" % z,550):
            return false
    return true

func _inspect_continuous_extraction(level: Node3D,player: CharacterBody3D) -> void:
    var controller := level.get_node("FieldExpedition")
    var ledger = controller.get("ledger")
    var store = controller.get("profile")
    var props = controller.get("props")
    var board := props.get("board") as StaticBody3D
    var utility := level.get_node("VillageDestinations/VillageUtilityStation") as Node3D
    var caches: Dictionary = props.get("caches")
    var records := caches.get("utility_records") as StaticBody3D
    if board==null or utility==null or records==null or ledger.phase==EXPEDITION_STATE.Phase.ACTIVE:
        require(false,"Continuous expedition prerequisites missing")
        return
    controller.set("threat_enabled",false)
    var before := int(store.data["completed"])
    var arrival_resets_before := int(store.data["abandoned"])
    var board_stand := board.to_global(Vector3(0,0,1.65))
    var board_center := board.to_global(Vector3(0,1.46,0))
    # Only reset before accepting. From here on every translation uses
    # the production first-person controller. No test-only teleports.
    player.reset_arrival()
    await _settle(24)
    if not await _road_walk(player,174.0,EXPEDITION_SITES.BOARD_Z):
        return
    if not await _walk_to(player,Vector2(board_stand.x,board_stand.z),"Continuous briefing approach",450):
        return
    _aim_player(player,board_center)
    await _settle(2)
    if not await _request_expedition(controller,"field_board"):
        return
    controller.call("_accept")
    require(ledger.phase==EXPEDITION_STATE.Phase.ACTIVE,"Continuous mission did not start")
    if ledger.phase!=EXPEDITION_STATE.Phase.ACTIVE:
        return
    require(str(controller.call("_objective_guidance")).contains("3.00 kg"),"Active supply target missing")
    var utility_z := utility.global_position.z
    var edge: float = utility.get_meta("entry_edge")
    var entrance := utility.to_global(Vector3(0,0,edge+4.25))
    var inside := utility.to_global(Vector3(0,0,edge-1.9))
    var target_stand := utility.to_global(Vector3(0.68,0,0.55))
    var route_ok := await _road_walk(player,EXPEDITION_SITES.BOARD_Z,utility_z)
    if route_ok:
        route_ok = await _walk_to(player,Vector2(entrance.x,entrance.z),"Continuous utility approach",550)
    if route_ok:
        route_ok = await _walk_to(player,Vector2(inside.x,inside.z),"Continuous utility entry",550)
    if route_ok:
        route_ok = await _walk_to(player,Vector2(target_stand.x,target_stand.z),"Continuous records case",400)
    if route_ok:
        _aim_player(player,records.to_global(Vector3(0,0.17,0)))
        await _settle(2)
        route_ok = await _request_expedition(controller,"utility_records")
    if route_ok:
        controller.call("_take",EXPEDITION_STATE.OBJECTIVE)
        require(ledger.objective_carried(),"Continuous route did not recover records")
        controller.call("_close")
        route_ok = ledger.objective_carried()
    if route_ok:
        route_ok = await _walk_to(player,Vector2(inside.x,inside.z),"Continuous utility interior return",400)
    if route_ok:
        route_ok = await _walk_to(player,Vector2(entrance.x,entrance.z),"Continuous utility exit",550)
    if route_ok:
        route_ok = await _road_walk(player,utility_z,EXPEDITION_SITES.BOARD_Z)
    if route_ok:
        route_ok = await _walk_to(player,Vector2(board_stand.x,board_stand.z),"Continuous return to field board",450)
    if route_ok:
        _aim_player(player,board_center)
        await _settle(2)
        route_ok = await _request_expedition(controller,"field_board")
    if route_ok:
        await _settle(ceili(EXPEDITION_SITES.EXTRACT_SECONDS*60.0)+10)
    require(route_ok and ledger.phase==EXPEDITION_STATE.Phase.EXTRACTED,"Continuous expedition not completed")
    require(int(store.data["completed"])==before+1,"Continuous expedition recovery not committed once")
    require(int(store.data["abandoned"])==arrival_resets_before,"Arrival reset interrupted continuous expedition")
    if route_ok and ledger.phase==EXPEDITION_STATE.Phase.EXTRACTED:
        print("CROSSROADS_CONTINUOUS_EXPEDITION: PASS direct_road_round_trip_m=",absf(EXPEDITION_SITES.BOARD_Z-utility_z)*2.0)
    if not str(controller.get("open_view")).is_empty():
        controller.call("_close")
    if ledger.phase==EXPEDITION_STATE.Phase.ACTIVE:
        player.reset_arrival()
    _reset_test_look(player)

func _inspect_safehouse(level: Node3D,player: CharacterBody3D) -> void:
    var controller := level.get_node("FieldExpedition")
    var store = controller.get("profile")
    var props = controller.get("props")
    var hub := props.safehouse as Node3D
    require(hub!=null and hub.has_node("PoliceStation/Interiors/PublicLobby/ReceptionCounter") and hub.has_node("RampCollision"),"Police station physical fixtures missing")
    if hub==null:
        return
    var station := hub.get_node_or_null("PoliceStation") as Node3D
    if station==null:
        return
    var desk := station.get_node_or_null("Interiors/PublicLobby/ReceptionCounter") as StaticBody3D
    if desk==null:
        return
    var outside := hub.to_global(Vector3(0,0,8.6))
    var inside := hub.to_global(Vector3(0,0,4.0))
    var reception := hub.to_global(Vector3(3.75,0,4.0))
    var station_arrival: Vector3 = hub.call("arrival_position")
    require(station_arrival.distance_to(reception+Vector3(0,0.08,0))<0.01,"Police arrival is not on the reception approach")
    require(is_equal_approx(float(hub.call("arrival_yaw")),hub.global_rotation.y),"Police arrival does not face into reception")
    require(station.get_node_or_null("Player")==null and station.get_node_or_null("WorldEnvironment")==null,"Station duplicated world or player")
    player.reset_arrival()
    await _settle(24)
    if not await _walk_to(player,Vector2(outside.x,outside.z),"Safehouse outside approach",550):
        return
    var door_approach := hub.to_global(Vector3(0,0,6.15))
    if not await _walk_to(player,Vector2(door_approach.x,door_approach.z),"Police entrance",550):
        return
    var hinge := station.get_node("EntranceDetails/FrontWest") as Node3D
    var leaf := hinge.get_node("Leaf") as Node3D
    var original_credits := int(store.data["credits"])
    _aim_player(player,leaf.global_position)
    await _settle(2)
    if await _request_expedition(controller,"police_door_frontwest"):
        await _settle(60)
        require(not bool(hinge.get("opened")),"Police entrance did not close through live dispatcher")
        _aim_player(player,leaf.global_position)
        await _settle(2)
        if await _request_expedition(controller,"police_door_frontwest"):
            await _settle(60)
            require(bool(hinge.get("opened")),"Police entrance did not reopen through live dispatcher")
    require(int(store.data["credits"])==original_credits,"Door use changed recovery credits")
    if not await _walk_to(player,Vector2(inside.x,inside.z),"Safehouse indoor approach",550):
        return
    require(player.is_on_floor() and bool(level.get_node("EnvironmentalAudio").get("inside")),"Safehouse ground or indoor audio missing")
    if not await _walk_to(player,Vector2(reception.x,reception.z),"Police reception",550):
        return
    _aim_player(player,desk.to_global(Vector3(0,0.55,0.40)))
    await _settle(2)
    if await _request_expedition(controller,"safehouse_desk"):
        require(str(controller.get("open_view"))=="safehouse","Safehouse panel unavailable")
        controller.call("_show_stash")
        require(str(controller.get("open_view"))=="stash","Safehouse loadout panel unavailable")
        controller.call("_show_safehouse")
        var before := int(store.data["credits"])
        var stock_before: int = int(store.data["stash"].get("water",0))
        controller.call("_show_market")
        controller.call("_market","buy","water")
        require(int(store.data["credits"])==before-22 and int(store.data["stash"].get("water",0))==stock_before+1,"Safehouse purchase did not settle")
        controller.call("_market","sell","water")
        require(int(store.data["credits"])==before-12 and int(store.data["stash"].get("water",0))==stock_before,"Safehouse sale did not settle")
        controller.call("_show_safehouse")
        controller.call("_show_upgrades")
        require(str(controller.get("open_view"))=="upgrades","Upgrade interface unavailable")
        await _capture("safehouse-upgrades")
        controller.call("_close")
    if not await _walk_to(player,Vector2(inside.x,inside.z),"Police lobby return",550):
        return
    var corridor := hub.to_global(Vector3(0,0,0.05))
    var evidence_approach := hub.to_global(Vector3(-3.0,0,0.05))
    if not await _walk_to(player,Vector2(corridor.x,corridor.z),"Police staff corridor",550):
        return
    if not await _walk_to(player,Vector2(evidence_approach.x,evidence_approach.z),"Police evidence room",550):
        return
    var evidence := station.get_node("Interiors/RecordsEvidence/EvidenceDesk") as Node3D
    var snapshot: Dictionary = store.data.duplicate(true)
    _aim_player(player,evidence.to_global(Vector3(0,0.45,-0.24)))
    await _settle(2)
    if await _request_expedition(controller,"safehouse_storage"):
        require(str(controller.get("open_view"))=="stash","Evidence room did not open existing stash")
        require(store.data==snapshot,"Opening evidence storage mutated recovery snapshot")
        controller.call("_close")
    # Controller-level service isolation, independent of the asset ray test.
    var field = controller.get("condition")
    var old_health: float = field.health
    var old_energy: float = field.energy
    var old_water: float = field.hydration
    var old_selection: Dictionary = controller.get("selected_loadout").duplicate(true)
    var durable: Dictionary = store.data.duplicate(true)
    field.health = 42.0
    field.energy = 37.0
    field.hydration = 23.0
    controller.call("_open","facility_medical")
    controller.call("_facility_recover","health")
    require(field.health==100.0 and field.energy==37.0 and field.hydration==23.0,"First aid changed unrelated condition")
    controller.call("_facility_top_up",{"bandage":99})
    require(controller.get("selected_loadout")==old_selection,"Invalid facility kit mutated selected loadout")
    controller.call("_close")
    controller.call("_open","facility_rest")
    controller.call("_facility_recover","rest")
    require(field.energy==100.0 and field.hydration==100.0,"Rest did not restore inactive condition")
    controller.call("_close")
    var field_ledger = controller.get("ledger")
    var old_phase: int = field_ledger.phase
    field_ledger.phase = EXPEDITION_STATE.Phase.ACTIVE
    field.health = 41.0
    controller.call("_open","facility_medical")
    controller.call("_facility_recover","health")
    controller.call("_facility_top_up",{"bandage":1})
    require(field.health==41.0 and controller.get("selected_loadout")==old_selection,"Active expedition accessed facility recovery")
    field_ledger.phase = old_phase
    controller.call("_close")
    field.health = old_health
    field.energy = old_energy
    field.hydration = old_water
    require(store.data==durable,"Facility inspection or inactive recovery changed durable profile")
    require(await _walk_to(player,Vector2(corridor.x,corridor.z),"Return from evidence room",550),"Evidence room exit blocked")
    require(await _walk_to(player,Vector2(inside.x,inside.z),"Return to lobby",550),"Lobby return blocked")
    require(await _walk_to(player,Vector2(outside.x,outside.z),"Safehouse exit",550),"Safehouse exit blocked")
    player.reset_arrival()
    _reset_test_look(player)
    print("CROSSROADS_SAFEHOUSE_WALKTHROUGH: credits=",store.data["credits"])

# MP-03.4: probe the actual built scene, not just the analytic route mask.
# Sphere probes at walking-body height detect fences, poles and vehicles.
# This is a sampled clearance gate, not a substitute for controller walks.
func _check_district_route_clearance(level: Node3D) -> void:
    var shape := SphereShape3D.new()
    shape.radius = 0.32
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.collision_mask = 1
    var space := level.get_world_3d().direct_space_state
    var paths: Dictionary = {}
    for i in range(PROFILE.DISTRICT_LANES.size()):
        paths[str(PROFILE.DISTRICT_LANES[i]["id"])] = terrain.district_lane_path(i)
    for i in range(PROFILE.DISTRICT_WALKS.size()):
        paths[str(PROFILE.DISTRICT_WALKS[i]["id"])] = terrain.district_walk_path(i)
    var samples := 0
    var blocked := 0
    for label in paths:
        var path: Array = paths[label]
        for i in range(path.size()-1):
            var a: Vector2 = path[i]
            var b: Vector2 = path[i+1]
            var count := maxi(1,ceili(a.distance_to(b)/2.0))
            for k in range(count+1):
                if i>0 and k==0:
                    continue
                var at := a.lerp(b,float(k)/float(count))
                var h: float = terrain.surface_height_at(at.x,at.y)
                samples += 1
                query.transform = Transform3D(Basis.IDENTITY,Vector3(at.x,h+1.0,at.y))
                var hits := space.intersect_shape(query,1)
                if not hits.is_empty():
                    blocked += 1
                    require(false,"District route obstruction: %s at %s collider=%s" % [label,str(at),str(hits[0].get("collider"))])
    print("MP03_CLEARANCE: samples=",samples," blocked=",blocked)
