extends SceneTree
## Unfurnished V3 architecture review only. Full facility regression remains in smoke_police_station_asset.
const LEVEL = preload("res://scenes/levels/ashfall_safehouse.tscn")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool,message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _run() -> void:
    var level := LEVEL.instantiate()
    root.add_child(level)
    await physics_frame
    await process_frame
    check(level.name=="PoliceStationReview","Review scene root changed")
    check(level.is_physics_processing(),"Review physics disabled")
    check(level.get_node_or_null("Player/Head/Camera3D") is Camera3D,"Review camera missing")
    check((level.get_node("Player") as Node3D).position.z>5.0,"Review spawn not outside")
    var interior := level.get_node_or_null("PoliceStation/Interiors")
    check(interior!=null and interior.get_child_count()==2,"Unexpected interior content")
    var partitions := level.get_node_or_null("PoliceStation/Interiors/Partitions")
    check(partitions!=null and partitions.get_child_count()==16,"V2 partition count changed")
    if partitions!=null:
        for child in partitions.get_children():
            var wall := child as StaticBody3D
            check(wall!=null and wall.get_node_or_null("Collision") is CollisionShape3D,"Partition missing collision: "+str(child.name))
    var station := level.get_node("PoliceStation") as Node3D
    var space := station.get_world_3d().direct_space_state
    # Low rays cross the five open door assemblies; high rays must hit their headers.
    _check_opening(space,Vector3(-0.85, 1, -2.65),Vector3(-1.65, 1, -2.65),"Staff")
    _check_opening(space,Vector3(-0.85, 1, 2.65),Vector3(-1.65, 1, 2.65),"Lobby")
    _check_opening(space,Vector3(0.85, 1, -2.65),Vector3(1.65, 1, -2.65),"Records")
    _check_opening(space,Vector3(0.85, 1, 0.35),Vector3(1.65, 1, 0.35),"Dispatch")
    _check_opening(space,Vector3(0.85, 1, 3.35),Vector3(1.65, 1, 3.35),"Washroom")
    for x in [-0.7,0.0,0.7]:
        var aisle := PhysicsRayQueryParameters3D.create(Vector3(x,1.0,-3.9),Vector3(x,1.0,3.9),1)
        check(space.intersect_ray(aisle).is_empty(),"Central aisle obstructed")
    for marker_name in ["Lobby","Dispatch","Staff","Records","Washroom","Corridor"]:
        check(station.get_node_or_null("PlacementMarkers/"+marker_name) is Marker3D,"Room marker missing: "+marker_name)
    for path in ["FacilityServices","Infrastructure","PS7Abandonment/Lobby","PS8EnvironmentalRealism/OldHeating","PS9QuietHorror/Records","PS9QuietHorror/GroundLitter","PS10Architecture/Fixtures"]:
        check(level.get_node_or_null("PoliceStation/"+path)==null,"Interior content remained: "+path)
    for path in ["Foundation","Ceiling","RoofDeck"]:
        var body := level.get_node_or_null("PoliceStation/BuildingShell/"+path)
        check(body is StaticBody3D and body.get_node_or_null("Collision") is CollisionShape3D,"Structural collision missing: "+path)
    for path in ["FrontWest","FrontEast","Rear"]:
        var hinge := level.get_node_or_null("PoliceStation/EntranceDetails/"+path)
        check(hinge!=null and hinge.has_method("request_toggle"),"Entrance door missing: "+path)
        if hinge!=null:
            var leaf := hinge.get_node_or_null("Leaf")
            check(leaf is AnimatableBody3D and leaf.has_meta(METADATA.POLICE_STATION_DOOR),"Entrance door collision/metadata missing: "+path)
    var door_paths := ["EntranceDetails/FrontWest", "EntranceDetails/FrontEast", "EntranceDetails/Rear", "Interiors/Doors/Staff", "Interiors/Doors/Records", "Interiors/Doors/Dispatch", "Interiors/Doors/Washroom", "Interiors/Doors/LobbySouth", "Interiors/Doors/LobbyNorth"]
    for door_path in door_paths:
        var hinge := station.get_node_or_null(door_path)
        check(hinge!=null and hinge.has_method("request_toggle"),"Door missing: "+door_path)
        if hinge==null:
            continue
        var leaf := hinge.get_node_or_null("Leaf") as AnimatableBody3D
        check(leaf!=null and leaf.has_meta(METADATA.POLICE_STATION_DOOR),"Door collision/metadata missing: "+door_path)
        var model := hinge.get_node_or_null("Leaf/Model") as MeshInstance3D
        check(model!=null and model.mesh is ArrayMesh,"Door lacks authored mesh: "+door_path)
        for part in ["LeverSet","LockCylinder","Hinge0","Hinge1","Hinge2"]:
            check(hinge.get_node_or_null("Leaf/"+part) is MeshInstance3D,"Missing door hardware: "+door_path+"/"+part)
        check(hinge.get_node_or_null("Leaf/MortiseLatch") is MeshInstance3D or hinge.get_node_or_null("Leaf/MeetingStrike") is MeshInstance3D,"Missing latch/strike: "+door_path)
        check(bool(hinge.get("opened")),"Door did not start open: "+door_path)
        check(str(hinge.call("request_toggle")).contains("Closing"),"Door refused clear closing sweep: "+door_path)
        await _settle(hinge)
        check(not bool(hinge.get("opened")) and not bool(hinge.get("moving")),"Door did not close: "+door_path)
        hinge.set("locked",true)
        check(str(hinge.call("request_toggle")).contains("locked"),"Lock state ignored: "+door_path)
        hinge.set("locked",false)
        check(str(hinge.call("request_toggle")).contains("Opening"),"Door refused clear opening sweep: "+door_path)
        await _settle(hinge)
        check(bool(hinge.get("opened")) and not bool(hinge.get("moving")),"Door did not reopen: "+door_path)
    var player := level.get_node("Player") as CharacterBody3D
    var original := player.global_position
    player.set_physics_process(false)
    player.global_position = Vector3(-1.75,0.02,-2.77)
    await physics_frame
    await process_frame
    var staff := station.get_node("Interiors/Doors/Staff")
    check(str(staff.call("request_toggle")).contains("blocked"),"Door sweep did not reject character")
    player.global_position = original
    player.set_physics_process(true)
    level.call("set_night_review",true)
    check(is_equal_approx((level.get_node("Daylight") as DirectionalLight3D).light_energy,0.12),"Night review failed")
    level.call("set_night_review",false)
    check(is_equal_approx((level.get_node("Daylight") as DirectionalLight3D).light_energy,0.65),"Day review restore failed")
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.queue_free()
    await process_frame
    check(not is_instance_valid(level),"Review fixture remained alive")
    print("ASHFALL_SAFEHOUSE_V7: ","PASS" if failures==0 else "FAIL")
    quit(0 if failures==0 else 1)

func _check_opening(space: PhysicsDirectSpaceState3D,from: Vector3,to: Vector3,room: String) -> void:
    var low := PhysicsRayQueryParameters3D.create(from,to,1)
    check(space.intersect_ray(low).is_empty(),"Opening obstructed: "+room)
    var high := PhysicsRayQueryParameters3D.create(from+Vector3.UP*1.45,to+Vector3.UP*1.45,1)
    check(not space.intersect_ray(high).is_empty(),"Door header missing: "+room)

func _settle(hinge: Node) -> void:
    for frame in range(120):
        await physics_frame
        if not bool(hinge.get("moving")):
            break
