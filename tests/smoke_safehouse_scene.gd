extends SceneTree
## Unfurnished V2 architecture review only. Full facility regression remains in smoke_police_station_asset.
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
    check(interior!=null and interior.get_child_count()==1,"Unexpected interior content")
    var partitions := level.get_node_or_null("PoliceStation/Interiors/Partitions")
    check(partitions!=null and partitions.get_child_count()==16,"V2 partition count changed")
    if partitions!=null:
        for child in partitions.get_children():
            var wall := child as StaticBody3D
            check(wall!=null and wall.get_node_or_null("Collision") is CollisionShape3D,"Partition missing collision: "+str(child.name))
    var station := level.get_node("PoliceStation") as Node3D
    var space := station.get_world_3d().direct_space_state
    # Low rays cross the five rough door openings; high rays must hit their headers.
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
