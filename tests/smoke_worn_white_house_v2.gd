extends SceneTree
const HOUSE = preload("res://scenes/houses/worn_white_house_v2_candidate.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const TERRAIN = preload("res://scripts/terrain/crossroads_terrain.gd")
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_check")

func require(ok: bool,message: String) -> void:
    if not ok:
        failures.append(message)

func _settle(frames: int) -> void:
    for i in range(frames):
        await physics_frame

func _ray(house: Node3D,a: Vector3,b: Vector3) -> Dictionary:
    return house.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(house.to_global(a),house.to_global(b),1))

func _check() -> void:
    var ground := TERRAIN.new()
    root.add_child(ground)
    var land := PROFILE.new()
    var site: Dictionary = {}
    for item in PROFILE.HOMES:
        if str(item["name"])=="WornWhiteHouse":
            site = item
            break
    var house := HOUSE.instantiate() as Node3D
    house.position = Vector3(float(site["x"]),land.site_floor_height(site)+0.04,float(site["z"]))
    house.rotation.y = float(site["yaw"])
    root.add_child(house)
    require(bool(house.call("prepare_site_thresholds")),"Site thresholds failed")
    await _settle(3)
    var registry: Dictionary = house.call("interaction_registry")
    var cabinet = registry["cabinets"].get("cabinet_WornWhiteHouse")
    var letter := house.get_node_or_null("BuiltCottage/KitchenDining/HouseholdLetter")
    require(registry["doors"].size()==6 and registry["compartments"].size()==2 and is_instance_valid(cabinet) and letter!=null,"Missing interaction registry")
    require(registry["switches"].has("switch_WornWhiteHouse") and registry["furniture_doors"].size()==2,"Missing switch or wardrobe registry")
    if is_instance_valid(cabinet):
        require(str(cabinet.get_meta("expedition_target"))=="cabinet_WornWhiteHouse" and cabinet.has_node("DrawerMotion"),"Cabinet source changed")
        var hit := _ray(house,Vector3(2.0,1.16,-1.42),Vector3(2.0,1.16,-0.51))
        require(hit.get("collider")==cabinet,"Cabinet front ray obstructed")
    if letter!=null:
        require(str(letter.get_meta("expedition_target"))=="clue_home_WornWhiteHouse","Letter source changed")
        var hit := _ray(house,Vector3(-2.98,1.35,1.57),Vector3(-2.98,0.802,1.57))
        require(hit.get("collider")==letter,"Letter ray obstructed")
    var switch_body = registry["switches"].get("switch_WornWhiteHouse")
    if is_instance_valid(switch_body):
        var hit := _ray(house,Vector3(0.76,1.22,4.05),Vector3(0.76,1.22,4.86))
        require(hit.get("collider")==switch_body,"Switch ray obstructed")
    require(house.has_node("BuiltCottage/Bedroom/HalfPackedCase"),"Missing bedroom evacuation detail")
    require(house.has_node("SiteThresholds/EntranceSill") and house.has_node("SiteThresholds/RearSill"),"Missing threshold collisions")
    # Sample a capsule along the open hall and into each room. This is a
    # clearance probe, not a claim of player-controller walking acceptance.
    var shape := CapsuleShape3D.new()
    shape.radius = 0.30
    shape.height = 1.76
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.collision_mask = 1
    var points: Array[Vector2] = []
    for j in range(25):
        points.append(Vector2(0,-6.0+float(j)*0.5))
    for z in [-2.5,2.5]:
        for side in [-1.0,1.0]:
            for j in range(1,5):
                points.append(Vector2(float(side)*float(j)*0.40,float(z)))
    for at in points:
        var floor_hit := _ray(house,Vector3(at.x,0.6,at.y),Vector3(at.x,-0.5,at.y))
        if floor_hit.is_empty():
            require(false,"Missing floor at "+str(at))
            continue
        var floor_position: Vector3 = floor_hit["position"]
        query.transform = Transform3D(Basis.IDENTITY,floor_position+Vector3.UP*0.94)
        require(house.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty(),"Blocked open route at "+str(at))
    # Animate every architectural leaf to closed and back to open.
    for id in registry["doors"]:
        var hinge = registry["doors"][id]
        require(str(hinge.request_toggle()).begins_with("Closing"),"Door close request failed: "+str(id))
    await _settle(45)
    for id in registry["doors"]:
        var hinge = registry["doors"][id]
        require(not hinge.opened and not hinge.moving,"Door closed endpoint failed: "+str(id))
        require(str(hinge.request_toggle()).begins_with("Opening"),"Door open request failed: "+str(id))
    await _settle(45)
    for id in registry["doors"]:
        var hinge = registry["doors"][id]
        require(hinge.opened and not hinge.moving,"Door open endpoint failed: "+str(id))
    for failure in failures:
        push_error(failure)
    print("WORN_WHITE_V2_SITE_FIT: ","PASS" if failures.is_empty() else "FAIL"," probes=",points.size()," failures=",failures.size())
    house.queue_free()
    ground.queue_free()
    await process_frame
    quit(0 if failures.is_empty() else 1)
