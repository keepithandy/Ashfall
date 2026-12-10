extends SceneTree
const BUILDING = preload("res://scenes/buildings/crossroads_police_station.tscn")
const PREVIEW = preload("res://scenes/levels/ashfall_safehouse.tscn")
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
    check(building.get_node_or_null("Player")==null and building.get_node_or_null("WorldEnvironment")==null,"Placeable asset owns player or world")
    check(building.get_script()==null,"Building owns gameplay controller")
    check(building.get_node_or_null("Interiors/PublicLobby/ReceptionCounter") is StaticBody3D,"Reception missing")
    for name in ["FrontApproach","Lobby","Reception","ReceptionStaff","Records","Dispatch","Staff","Washroom","RearExit"]:
        check(building.get_node_or_null("PlacementMarkers/"+name) is Marker3D,"Missing approach "+name)
    for path in ["EntranceDetails/PS2Exterior","Interiors/PS2Finishes","Interiors/PublicLobby/PS2Furnishings","Interiors/RecordsEvidence/PS2Furnishings","Interiors/DispatchOffice/PS2Furnishings","Interiors/StaffBreakRoom/PS2Furnishings","Interiors/WashroomUtility/PS2Furnishings"]:
        var details := building.get_node_or_null(path)
        check(details!=null and details.get_child_count()>=5,"PS V2 detailing missing: "+path)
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
    building.queue_free()
    await process_frame
    var preview := PREVIEW.instantiate()
    root.add_child(preview)
    await physics_frame
    check(preview.get_node_or_null("PoliceStation/BuildingShell")!=null,"Review does not instance building")
    check((preview.get_node("Player") as Node3D).position.z>5.0,"Review spawn not outside")
    preview.call("set_night_review",true)
    check(is_equal_approx((preview.get_node("Daylight") as DirectionalLight3D).light_energy,0.10),"Night review failed")
    preview.call("set_night_review",false)
    check(is_equal_approx((preview.get_node("Daylight") as DirectionalLight3D).light_energy,0.85),"Day review restore failed")
    preview.queue_free()
    await process_frame
    quit(0 if failures==0 else 1)
