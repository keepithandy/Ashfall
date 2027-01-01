extends SceneTree
const BUILDING = preload("res://scenes/buildings/crossroads_police_station.tscn")
const FACILITY = preload("res://scripts/architecture/police_station_facility.gd")
const STATIC_BATCHES = preload("res://scripts/architecture/police_station_static_batches.gd")
const PREVIEW = preload("res://dev/reviews/station/police_station_full_review.tscn")
var failures := 0
func _initialize() -> void:
    call_deferred("_run")
func check(ok: bool,message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
func _run() -> void:
    var building := BUILDING.instantiate()
    root.add_child(building)
    var bells := building.get_node("Lighting/StationAmbience/RearWindChimes/Ringing") as AudioStreamPlayer3D
    check(bells.playing and bells.max_distance==10.0 and bells.global_position.z < -5.0,"Rear chimes missing or not localized")
    _check_roof_surface_separation(building)
    _check_exterior_bulkheads(building)
    check(building.get_node_or_null("Player")==null and building.get_node_or_null("WorldEnvironment")==null,"Placeable asset owns player or world")
    check(building.get_script()==null,"Building owns gameplay controller")
    check(building.get_node_or_null("Interiors/PublicLobby/ReceptionCounter") is StaticBody3D,"Reception missing")
    for name in ["FrontApproach","Lobby","Reception","ReceptionStaff","Records","Dispatch","Staff","Washroom","RearExit"]:
        check(building.get_node_or_null("PlacementMarkers/"+name) is Marker3D,"Missing approach "+name)
    for path in ["EntranceDetails/PS2Exterior","Interiors/PS2Finishes","Interiors/PublicLobby/PS2Furnishings","Interiors/DispatchOffice/PS2Furnishings","Interiors/WashroomUtility/PS2Furnishings"]:
        var details := building.get_node_or_null(path)
        check(details!=null and details.get_child_count()>=5,"PS V2 detailing missing: "+path)
    var polish := building.get_node_or_null("PS7Abandonment")
    check(polish!=null and polish.find_children("*","CollisionObject3D",true,false).is_empty(),"PS V7 added collision or missing detail group")
    if polish!=null:
        check(polish.get_node_or_null("Lobby/OriginalTaskNote") is MeshInstance3D,"Original operation note missing")
        check(polish.get_node_or_null("Windows/Curtain0") is MeshInstance3D,"Folded curtain missing")
    check((building.get_node("BuildingShell/FrontPier0/Mesh") as MeshInstance3D).mesh.surface_get_material(0) is ShaderMaterial,"Station weathering shader not assigned")
    var realism := building.get_node_or_null("PS8EnvironmentalRealism")
    check(realism!=null and realism.find_children("*","CollisionObject3D",true,false).is_empty(),"PS V8 visuals added collision or missing")
    if realism!=null:
        var vegetation := realism.get_node_or_null("FoundationOvergrowth")
        check(vegetation!=null and vegetation.get_child_count()==2,"Station overgrowth did not batch into two meshes")
        if vegetation!=null:
            check(int(vegetation.get("grass_triangles"))>0 and int(vegetation.get("dry_triangles"))>0,"Station overgrowth is empty")
        check(not realism.has_node("OldHeating"),"Obsolete heating geometry")
    check((building.get_node("BuildingShell/Foundation/Mesh") as MeshInstance3D).mesh.surface_get_material(0) is ShaderMaterial,"Worn foundation material missing")
    check((building.get_node("BuildingShell/Ceiling/Mesh") as MeshInstance3D).mesh.surface_get_material(0) is ShaderMaterial,"Damp ceiling material missing")
    var horror := building.get_node_or_null("PS9QuietHorror")
    check(horror!=null and horror.find_children("*","CollisionObject3D",true,false).is_empty(),"PS V9 introduced collision or missing visual group")
    if horror!=null:
        check(not horror.has_node("StaffRoom/AbandonedCoat"),"Coat left in kitchen")
        check(not horror.has_node("WaitingRoom"),"Orphaned waiting area props")
        var litter := horror.get_node_or_null("GroundLitter")
        check(litter!=null and litter.get_child_count()==2,"Litter did not batch into two meshes")
        if litter!=null:
            check(int(litter.get("leaf_triangles"))==456 and int(litter.get("chip_triangles"))==20,"Litter triangle budget changed")
    var lobby := building.get_node("Interiors/PublicLobby")
    var records := building.get_node("Interiors/RecordsEvidence")
    var office := building.get_node("Interiors/DispatchOffice")
    var bath := building.get_node("Interiors/WashroomUtility")
    for pattern in ["WaitingSeat*", "WaitingSideTable", "*Monitor*", "*Phone*", "*Keyboard*", "Radio*", "EvidenceFolder*", "ArchiveBinder*", "ArchiveSpine*", "FileCabinet", "UtilityCabinet", "SinkCabinet"]:
        check(building.find_children(pattern,"",true,false).is_empty(),"Stale furniture or collision: "+pattern)
    var west := lobby.get_node("WestRadiator") as StaticBody3D
    var east := lobby.get_node("EastRadiator") as StaticBody3D
    check(west.scene_file_path=="res://scenes/props/cast_iron_radiator.tscn" and west.scene_file_path==east.scene_file_path,"Radiator instances must share a scene")
    check(west.get_node("CastSections").mesh==east.get_node("CastSections").mesh and west.has_node("Collision"),"Radiator asset or collision missing")
    var radio := lobby.get_node("ReceptionRadio") as Node3D
    var counter := lobby.get_node("ReceptionCounterTop") as MeshInstance3D
    var boot := radio.get_node("Boot") as MeshInstance3D
    var surface := (counter.global_transform * counter.get_aabb()).end.y
    check(radio.scene_file_path == "res://scenes/equipment/radio.tscn", "Reception radio must use the shared handheld")
    check(absf((boot.global_transform * boot.get_aabb()).position.y - surface) < 0.001, "Radio must rest on the desk")
    check(radio.find_children("*", "CollisionObject3D", true, false).is_empty(), "Radio must leave reception interaction clear")
    var notes := office.get_node("NotesAndPen") as Node3D
    check(notes.has_node("Pen") and notes.has_node("CurledForm") and notes.scene_file_path==lobby.get_node("NotesAndPen").scene_file_path,"Reception must use the preparation notes and pen")
    check(not records.has_node("NotesAndPen") and not records.has_node("PS2Furnishings"),"Records table clutter")
    for unit in ["RecordsShelfA","RecordsShelfB"]:
        var rack := records.get_node(unit)
        check(rack.get_node("Rack").material_override is ShaderMaterial,"Unfinished archive rack")
        for i in 4:
            var carton := rack.get_node("ArchiveBox"+str(i)) as MeshInstance3D
            var base := (carton.transform*carton.get_aabb()).position.y
            check(absf(base-(0.778 if i<2 else 1.308))<0.001,"Floating or buried carton")
    var sink := bath.get_node("PedestalSink") as StaticBody3D
    check(not sink.has_meta("expedition_target") and not sink.has_meta("police_service") and not sink.has_meta("police_utility"),"Washbasin should be passive")
    for path in ["EntranceDetails/FrontWest","EntranceDetails/FrontEast","EntranceDetails/Rear","Interiors/PS4Operations/InteriorDoors/Records","Interiors/PS4Operations/InteriorDoors/Dispatch","Interiors/PS4Operations/InteriorDoors/Staff","Interiors/PS4Operations/InteriorDoors/Wash"]:
        var leaf := building.get_node(path+"/Leaf") as AnimatableBody3D
        var joinery := leaf.get_node("Joinery") as MeshInstance3D
        var size := (leaf.get_node("Collision").shape as BoxShape3D).size
        check(joinery.mesh is ArrayMesh and absf(joinery.get_aabb().size.y-size.y)<0.001 and absf(joinery.get_aabb().size.x-size.x)<0.02,"Joinery does not fit "+path)
        check(leaf.has_node("Glazing")==(not path.ends_with("Wash") and not path.ends_with("Rear")),"Incorrect window on "+path)
    var authenticity := building.get_node_or_null("PS10Architecture")
    check(authenticity!=null and authenticity.find_children("*","CollisionObject3D",true,false).is_empty(),"PS V10 architecture missing or adds collision")
    if authenticity!=null:
        check(authenticity.get_node_or_null("WindowJoinery/FrontGlass0InBeadV1") is MeshInstance3D,"Window joinery missing")
    check(building.get_node_or_null("EntranceDetails/FrontWest/Leaf/Joinery") is MeshInstance3D,"Door hardware does not follow leaf")
    check((building.get_node("EntranceDetails/RoofGutter0") as MeshInstance3D).mesh is ArrayMesh,"Open gutter mesh missing")
    var kitchen := building.get_node("Interiors/StaffBreakRoom")
    check(kitchen.get_child_count()==2 and kitchen.has_node("BreakCounter") and kitchen.has_node("BreakCounterTop"),"Keep only the cooking counter in the staff room")
    var ceiling := building.get_node("BuildingShell/Ceiling/Mesh") as MeshInstance3D
    var underside := (ceiling.global_transform * ceiling.get_aabb()).position.y
    for wall in building.get_node("Interiors/Partitions").find_children("*","StaticBody3D",false,false):
        var visual := wall.get_node("Mesh") as MeshInstance3D
        var collision := wall.get_node("Collision") as CollisionShape3D
        var bounds := visual.global_transform * visual.get_aabb()
        check(is_equal_approx(bounds.end.y,underside),"Ceiling gap above "+str(wall.name))
        check(bounds.size.is_equal_approx(collision.shape.size),"Wall collision mismatch on "+str(wall.name))
    for path in ["Interiors/PublicLobby/ReceptionCounterTop","Interiors/RecordsEvidence/EvidenceDeskTop","Interiors/DispatchOffice/DispatchDeskTop","Interiors/RecordsEvidence/EvidenceDeskFrame","Interiors/DispatchOffice/DispatchDeskFrame","Interiors/WashroomUtility/PedestalSink/Basin","Interiors/WashroomUtility/ToiletBase/Mesh"]:
        check((building.get_node(path) as MeshInstance3D).mesh is ArrayMesh,"PS V11 reconstructed mesh missing: "+path)
    _check_static_batches(building)
    var blocker := CharacterBody3D.new()
    blocker.collision_layer = 2
    blocker.collision_mask = 1
    blocker.position = Vector3(-0.43,0.05,4.65)
    var hit := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.32
    capsule.height = 1.78
    hit.shape = capsule
    hit.position.y = 0.89
    blocker.add_child(hit)
    root.add_child(blocker)
    await physics_frame
    var front := building.get_node("EntranceDetails/FrontWest") as Node3D
    check(str(front.call("request_toggle"))=="Door blocked.","Character in sweep did not block door")
    check(bool(front.get("opened")) and not bool(front.get("moving")),"Blocked door changed state")
    blocker.queue_free()
    await process_frame
    for name in ["FrontWest","FrontEast","Rear"]:
        var hinge := building.get_node("EntranceDetails/"+name) as Node3D
        check(hinge.has_method("request_toggle") and bool(hinge.get("opened")),"Door not initialized: "+name)
        await physics_frame
        check(str(hinge.call("request_toggle"))=="Closing door.","Door close rejected: "+name)
        hinge.call("_physics_process",1.0)
        check(not bool(hinge.get("opened")) and is_zero_approx(hinge.rotation.y),"Door did not close: "+name)
        check(str(hinge.call("request_toggle"))=="Opening door.","Door open rejected: "+name)
        hinge.call("_physics_process",1.0)
        check(bool(hinge.get("opened")),"Door did not reopen: "+name)
    for name in ["Records","Dispatch","Staff","Wash"]:
        var hinge := building.get_node("Interiors/PS4Operations/InteriorDoors/"+name) as Node3D
        check(bool(hinge.get("opened")),"Interior door not initially open: "+name)
        check(str(hinge.call("request_toggle"))=="Closing door.","Interior close rejected: "+name)
        hinge.call("_physics_process",1.0)
        check(not bool(hinge.get("opened")) and is_equal_approx(hinge.rotation.y,float(hinge.get("shut_yaw"))),"Interior did not close")
        check(str(hinge.call("request_toggle"))=="Opening door.","Interior open rejected")
        hinge.call("_physics_process",1.0)
        check(bool(hinge.get("opened")),"Interior failed to reopen")
    var space: PhysicsDirectSpaceState3D = building.get_world_3d().direct_space_state
    var passive_ray := PhysicsRayQueryParameters3D.create(Vector3(5.7,1.62,-3.47),Vector3(5.73,0.78,-4.45),1)
    check(space.intersect_ray(passive_ray).get("collider")==sink,"Basin must still catch physical rays")
    for spot in [Vector3(-6.33,0.85,0.4),Vector3(3.45,0.83,-4.3),Vector3(-3.25,0.31,3.95)]:
        var ray := PhysicsRayQueryParameters3D.create(spot+Vector3.UP,spot,1)
        check(space.intersect_ray(ray).is_empty(),"Removed furniture blocks the room at "+str(spot))
    for name in ["Lobby","Corridor","Records","Dispatch","Staff","Wash"]:
        var control := building.get_node("Interiors/PS4Operations/Switches/"+name)
        var lamp := building.get_node("Lighting/"+name+"TaskLight") as OmniLight3D
        var lens := building.get_node("Lighting/"+name+"LightLens") as MeshInstance3D
        control.call("request_toggle")
        check(not lamp.visible and not (lens.material_override as StandardMaterial3D).emission_enabled,"Switch failed to extinguish "+name)
        control.call("request_toggle")
        check(lamp.visible and (lens.material_override as StandardMaterial3D).emission_enabled,"Switch failed to restore "+name)
    var display := building.get_node("Interiors/RecordsEvidence/RecoveryStockDisplay")
    display.call("refresh",{"food_tin":9,"water":1,"bandage":0})
    check((display.get_node("food_tin/Count") as Label3D).text=="FOOD  x9","Exact stock count missing")
    check((display.get_node("food_tin/Unit3") as Node3D).visible and (display.get_node("water/Unit0") as Node3D).visible and not (display.get_node("water/Unit1") as Node3D).visible,"Stock display wrong")
    display.call("refresh",{})
    check(not (display.get_node("food_tin/Unit0") as Node3D).visible,"Empty stock still displayed")
    var services := building.get_node("FacilityServices")
    for id in FACILITY.TARGETS:
        var target := building.get_node(FACILITY.TARGETS[id])
        check(target.get_meta("expedition_target","")==id and target.has_meta("police_service"),"Missing service target: "+id)
    # Every remaining service must have an unobstructed standing-height approach.
    var service_approaches := {
        "facility_prepare":Vector3(3.9,1.62,0.06),
        "facility_maintenance":Vector3(-4.5,1.62,-3.5),
        "facility_cooking":Vector3(-4.5,1.62,-3.5)
    }
    check(not FACILITY.TARGETS.has("facility_rest"),"Removed staff table is still a service target")
    check(service_approaches.size()==FACILITY.TARGETS.size(),"Update service ray coverage for changed station targets")
    await physics_frame
    for id in FACILITY.TARGETS:
        if not service_approaches.has(id):
            check(false,"Missing service ray approach: "+id)
            continue
        var target := building.get_node(FACILITY.TARGETS[id]) as Node3D
        var ray := PhysicsRayQueryParameters3D.create(service_approaches[id],target.global_position,1)
        var hit_result := target.get_world_3d().direct_space_state.intersect_ray(ray)
        check(hit_result.get("collider")==target,"Service ray blocked: "+id)
    var hotplate := building.get_node(FACILITY.TARGETS["facility_cooking"]) as StaticBody3D
    check(hotplate.get_node_or_null("CastIronBurner") is MeshInstance3D,"Hotplate burner missing")
    check(bool(services.call("cooking_available")),"Powered hotplate unavailable")
    services.call("set_cooking_active",true)
    check(bool(services.get("cooking_active")),"Heating indicator not active")
    services.call("set_supply",false)
    check(not bool(services.get("cooking_active")) and not bool(services.call("cooking_available")),"Power loss failed to stop heat")
    services.call("set_supply",true)
    check(bool(services.call("cooking_available")) and not bool(services.get("cooking_active")),"Power restore resumed cooking unexpectedly")
    check(FACILITY.recovery_tier({"completed":0})==0 and FACILITY.recovery_tier({"completed":1})==1 and FACILITY.recovery_tier({"completed":2})==1 and FACILITY.recovery_tier({"completed":3})==2,"Facility milestone boundaries wrong")
    check(not bool(services.call("service_lamp")),"Unqualified maintenance accepted")
    services.call("refresh",{"completed":1,"stash":{"bandage":2}})
    check(services.get("tier")==1 and not services.get("targets").has("facility_medical"),"First recovery restored the sink interaction")
    check(bool(services.call("service_lamp")) and not bool(services.call("service_lamp")) and (services.get_node("ServiceTaskLamp") as OmniLight3D).visible,"Maintenance not idempotent")
    services.call("refresh",{"completed":3,"stash":{"bandage":2}})
    check(services.get("tier")==2 and not services.has_node("EquipmentInstallation") and not services.has_node("RecoveryInstallation"),"Equipment upgrade added clutter")
    var owned := {"food_tin":2,"water":1,"bandage":3,"tool_kit":1}
    var prior := {"tool_kit":1,"food_tin":1}
    var result := FACILITY.top_up(owned,prior,{"food_tin":2,"water":2,"bandage":3})
    check(result=={"tool_kit":1,"food_tin":2,"water":1,"bandage":3} and prior=={"tool_kit":1,"food_tin":1} and owned["bandage"]==3,"Top-up changed stock or selection, or created supplies")
    check(FACILITY.top_up({}, {}, {"bandage":3}).is_empty(),"Top-up created stock")
    var utility := building.get_node("Infrastructure")
    var utility_cells := {
        "police_utility_breaker":Vector3(-4.5,1.62,-3.5),
        "police_utility_flush":Vector3(5.9,1.62,-2.9)
    }
    await physics_frame
    for id in utility_cells:
        var body := utility.get("controls")[id] as StaticBody3D
        var ray := PhysicsRayQueryParameters3D.create(utility_cells[id],body.global_position,1)
        check(body.get_world_3d().direct_space_state.intersect_ray(ray).get("collider")==body,"Utility control ray obstructed: "+id)
    var staff_switch := building.get_node("Interiors/PS4Operations/Switches/Staff")
    var staff_lamp := building.get_node("Lighting/StaffTaskLight") as OmniLight3D
    staff_switch.call("request_toggle")
    check(not staff_lamp.visible,"Staff preference not disabled")
    check(utility.get("controls").size()==2 and not utility.call("water_available"),"Utility controls or initial supply wrong")
    utility.call("request","police_utility_breaker")
    check(not (building.get_node("Lighting/LobbyTaskLight") as OmniLight3D).visible and (utility.get_node("EmergencyCorridorLamp") as OmniLight3D).visible,"Breaker did not isolate lights")
    utility.call("request","police_utility_breaker")
    check(not staff_lamp.visible and (building.get_node("Lighting/LobbyTaskLight") as OmniLight3D).visible,"Breaker lost room preferences")
    staff_switch.call("request_toggle")
    var repair_data := {"completed":1,"upgrades":{"station_distribution":true,"station_water":true,"station_task_lamp":true}}
    services.call("refresh",repair_data)
    utility.call("refresh",repair_data)
    check(bool(services.get("permanently_repaired")) and (services.get_node("ServiceTaskLamp") as OmniLight3D).visible,"Permanent lamp not restored")
    check(bool(utility.call("water_available")) and not sink.has_meta("expedition_target"),"Kitchen water repair registered the bathroom sink")
    for path in ["PumpCase","RestoredPump","TapFlow","PumpMotor","SupplyPipe","police_utility_tap","police_utility_pump"]:
        check(not utility.has_node(path),"Water equipment returned after upgrades: "+path)
    utility.call("request","police_utility_flush")
    check(str(utility.call("request","police_utility_flush")).contains("already"),"Repeated flush extended operation")
    utility.call("_process",3.0)
    check(not (utility.get_node("FlushFlow") as Node3D).visible,"Timed flush stayed on")
    utility.call("request","police_utility_breaker")
    check(not bool(utility.call("water_available")) and not (services.get_node("ServiceTaskLamp") as OmniLight3D).visible,"Power loss failed to stop equipment")
    utility.call("request","police_utility_breaker")
    check(bool(utility.call("water_available")),"Kitchen water unavailable on power restore")
    await _release_fixture(building)
    var preview := PREVIEW.instantiate()
    root.add_child(preview)
    await physics_frame
    check(preview.get_node_or_null("PoliceStation/BuildingShell")!=null,"Review does not instance building")
    _check_exterior_bulkheads(preview.get_node("PoliceStation"))
    check(preview.is_physics_processing(),"Review startup disabled physics due to failed dependencies")
    check(preview.get_node_or_null("Player/Head/Camera3D") is Camera3D,"Review camera missing")
    # Validate the actual scene instance, not an instance method on a class constant.
    var preview_services := preview.get_node_or_null("PoliceStation/FacilityServices")
    check(preview_services != null and preview_services.has_method("refresh") and preview_services.has_method("service_lamp"),"Facility instance failed to initialize")
    if preview_services == null or not preview_services.has_method("refresh"):
        await _release_fixture(preview)
        call_deferred("quit",1)
        return
    check(int(preview_services.get("tier"))==0 and FACILITY.tier_name(0)=="Emergency shelter","Initial facility tier incorrect")
    check((preview.get_node("Player") as Node3D).position.z>5.0,"Review spawn not outside")
    preview.call("set_preview_tier",2)
    check(int(preview.get_node("PoliceStation/FacilityServices").get("tier"))==2,"Preview progression not applied")
    preview.call("set_preview_tier",0)
    check(preview_services.get("tier")==0,"Preview progression not reversible")
    preview.call("set_night_review",true)
    check(is_equal_approx((preview.get_node("Daylight") as DirectionalLight3D).light_energy,0.12),"Night review failed")
    preview.call("set_night_review",false)
    check(is_equal_approx((preview.get_node("Daylight") as DirectionalLight3D).light_energy,0.65),"Day review restore failed")
    await _release_fixture(preview)
    call_deferred("_finish")

func _release_fixture(scene: Node) -> void:
    # The isolated building starts real electrical ambience; the utility
    # exercise starts and stops cistern playback. Stop producers while
    # the audio server and nodes still exist, then release their streams.
    scene.process_mode = Node.PROCESS_MODE_DISABLED
    for kind in ["AudioStreamPlayer3D","AudioStreamPlayer2D","AudioStreamPlayer"]:
        for voice in scene.find_children("*",kind,true,false):
            voice.stop()
            voice.stream = null
    # Wall-clock drain also works for the older --fixed-fps test command.
    var until := Time.get_ticks_msec()+500
    while Time.get_ticks_msec()<until:
        await process_frame
    scene.queue_free()
    await process_frame
    await physics_frame
    until = Time.get_ticks_msec()+500
    while Time.get_ticks_msec()<until:
        await process_frame
    check(not is_instance_valid(scene),"Station fixture remained alive")

func _finish() -> void:
    check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))==0,"Station fixture left orphan nodes")
    if failures == 0:
        print("POLICE_STATION_SMOKE_PASS")
    quit(0 if failures==0 else 1)

# Roof surfaces are axis-aligned in the standalone station. Detect overlapping
# same-facing box planes, not the intentional perpendicular/contact joints.
func _check_roof_surface_separation(building: Node3D) -> void:
    var paths: Array[String] = [
        "BuildingShell/RoofDeck/Mesh",
        "BuildingShell/SideFasciaW", "BuildingShell/SideFasciaE",
        "BuildingShell/EndFasciaN", "BuildingShell/EndFasciaS"
    ]
    for suffix in ["0","2"]:
        for part in ["SideParapet","EndParapet","SideCoping","EndCoping"]:
            paths.append("EntranceDetails/PS2Exterior/"+part+suffix)
    for i in range(7):
        paths.append("EntranceDetails/PS2Exterior/RoofStandingSeam"+str(i))
    var bounds: Array[AABB] = []
    for path in paths:
        var part := building.get_node_or_null(path) as MeshInstance3D
        if part==null:
            check(false,"Roof visual missing: "+path)
            return
        bounds.append(part.global_transform * part.get_aabb())
    for i in range(bounds.size()):
        for j in range(i+1,bounds.size()):
            var a := bounds[i]
            var b := bounds[j]
            for axis in range(3):
                var u := (axis+1)%3
                var v := (axis+2)%3
                var overlap_u := minf(a.end[u],b.end[u])-maxf(a.position[u],b.position[u])
                var overlap_v := minf(a.end[v],b.end[v])-maxf(a.position[v],b.position[v])
                if overlap_u>0.0001 and overlap_v>0.0001:
                    var same_plane := absf(a.position[axis]-b.position[axis])<0.0001 or absf(a.end[axis]-b.end[axis])<0.0001
                    check(not same_plane,"Coplanar roof surfaces: "+paths[i]+" / "+paths[j])

func _check_exterior_bulkheads(building: Node) -> void:
    for suffix in ["0", "2"]:
        var housing := building.get_node_or_null("EntranceDetails/FrontLampHousing" + suffix) as MeshInstance3D
        var lens := building.get_node_or_null("EntranceDetails/FrontLampLens" + suffix) as MeshInstance3D
        check(housing != null and housing.mesh is ArrayMesh, "Exterior cast housing missing")
        check(lens != null and lens.mesh is ArrayMesh, "Exterior reeded diffuser missing")
        if housing != null:
            check(housing.get_node_or_null("Seal") is MeshInstance3D and housing.get_node_or_null("Fasteners") is MeshInstance3D, "Exterior seal or fasteners missing")
            check(housing.find_children("*", "CollisionObject3D", true, false).is_empty(), "Exterior lamp added collision")
        if lens != null:
            var material := lens.material_override as ShaderMaterial
            check(material != null and float(material.get_shader_parameter("glow_strength")) > 0.0, "Front diffuser is not powered")
        var light := building.get_node_or_null("Lighting/PorchLamp" + suffix) as OmniLight3D
        check(light != null and is_equal_approx(light.omni_range, 3.0), "Porch light range changed")
    var rear := building.get_node_or_null("EntranceDetails/PS2Exterior/RearLampHousing") as MeshInstance3D
    var rear_lens := building.get_node_or_null("EntranceDetails/PS2Exterior/RearLampLens") as MeshInstance3D
    check(rear != null and rear.mesh is ArrayMesh and rear.basis.z.z < 0.0, "Rear bulkhead does not face outside")
    if rear_lens != null:
        var material := rear_lens.material_override as ShaderMaterial
        check(rear_lens.mesh is ArrayMesh and material != null and is_zero_approx(float(material.get_shader_parameter("glow_strength"))), "Rear diffuser should remain unpowered")
    else:
        check(false, "Rear diffuser missing")

func _check_static_batches(building: Node3D) -> void:
    var collision_count := building.find_children("*","CollisionShape3D",true,false).size()
    var body_count := building.find_children("*","CollisionObject3D",true,false).size()
    var door := building.get_node("EntranceDetails/FrontWest/Leaf")
    var door_visual := door.get_node("Joinery") as MeshInstance3D
    var visible_before := door_visual.visible
    var stats := STATIC_BATCHES.apply(building)
    check(int(stats["source_meshes"])>0 and int(stats["estimated_draws_saved"])>0,"Station batching found no reusable details")
    var instances := 0
    var batches := 0
    for node in building.find_children("StaticDetailBatch_*","MultiMeshInstance3D",true,false):
        var batch := node as MultiMeshInstance3D
        check(batch.multimesh!=null and batch.multimesh.mesh!=null,"Missing static batch mesh")
        if batch.multimesh!=null:
            instances += batch.multimesh.instance_count
        check(batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Batch introduced shadows")
        batches += 1
    check(instances==int(stats["source_meshes"]) and batches==int(stats["batches"]),"Static batch accounting")
    check(building.find_children("*","CollisionShape3D",true,false).size()==collision_count and building.find_children("*","CollisionObject3D",true,false).size()==body_count,"Static batching altered collision")
    check(door_visual.visible==visible_before,"Moving door detail was changed")
    check(STATIC_BATCHES.apply(building)==stats and building.find_children("StaticDetailBatch_*","MultiMeshInstance3D",true,false).size()==batches,"Static batching not idempotent")
