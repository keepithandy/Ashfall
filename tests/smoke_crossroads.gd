extends SceneTree
## Level acceptance: authored layout, terrain collision, controls and actual render receipts.
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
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
    if output.is_empty():
        return
    await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    require(image != null and not image.is_empty(),"No rendered screenshot: "+name)
    if image != null and not image.is_empty():
        require(image.save_png(output.path_join(name+".png")) == OK,"Screenshot write failed: "+name)

func _run() -> void:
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
    require(int(interiors.get("ramps"))==20,"Expected twenty grounded entrance ramps")
    require(int(interiors.get("modular_ceilings"))==4,"Expected four modular ceilings")
    var sound := level.get_node("EnvironmentalAudio")
    if OS.get_environment("ASHFALL_REQUIRE_AUDIO")=="1":
        require(int(sound.get("loaded_clips"))==11,"Audio review pack failed to load")
    _check_seams(level)
    require(int(plots.get("gates"))==12,"Expected twelve front gates")
    require(int(plots.get("rear_openings"))==12,"Expected twelve rear openings")
    require(int(plots.get("fence_spans"))>=300,"Homestead boundary generation insufficient")
    require(int(level.get("route_meshes"))==15,"Expected three roads and twelve approaches")
    require(int(level.get("shoulder_meshes"))==2,"Expected both road shoulders")
    require(int(level.get("trees_placed"))>=80,"Local woodland generation insufficient")
    require(int(level.get("vegetation_placed"))>=500,"Local vegetation generation insufficient")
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
    # Walk from arrival to the first residence and return without teleporting.
    await _walkthrough(level,player)
    # Two additional grounded viewpoints. This is not a full traversal or human visual review.
    var site: Dictionary = PROFILE.HOMES[0]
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
    print("Crossroads: houses=",houses.get_child_count()," routes=",level.get("route_meshes")," shoulders=",level.get("shoulder_meshes")," gates=",plots.get("gates")," fences=",plots.get("fence_spans")," trees=",level.get("trees_placed")," plants=",level.get("vegetation_placed"))
    for failure in failures:
        push_error(failure)
    quit(0 if failures.is_empty() else 1)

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

func _walk_to(player: CharacterBody3D,target: Vector2,label: String) -> bool:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    Input.action_press("ashfall_forward")
    var reached := false
    for i in range(1800):
        var delta := target-Vector2(player.position.x,player.position.z)
        if delta.length()<0.42:
            reached = true
            break
        player.rotation.y = atan2(-delta.x,-delta.y)
        await physics_frame
    Input.action_release("ashfall_forward")
    await _settle(14)
    require(reached,"Walkthrough could not reach "+label)
    return reached

func _walkthrough(level: Node3D,player: CharacterBody3D) -> void:
    var site: Dictionary = PROFILE.HOMES[0]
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
