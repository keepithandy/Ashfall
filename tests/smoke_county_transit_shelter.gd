extends SceneTree
const SHELTER = preload("res://scenes/props/county_transit_shelter.tscn")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var stop := SHELTER.instantiate() as Node3D
    root.add_child(stop)
    await physics_frame
    await process_frame
    var notice := stop.get_node_or_null("MissedEvacuation/EvacuationNotice") as StaticBody3D
    var sign := stop.get_node_or_null("StopNameplate/PrintedEnamelFace") as MeshInstance3D
    var ok := notice!=null and sign!=null and stop.has_node("SlabCollision") and stop.has_node("ShelterSeating/BenchCollision") and stop.has_node("RolledCorrugatedRoof")
    if ok:
        var shapes := notice.find_children("*", "CollisionShape3D", false, false)
        ok = shapes.size() == 1 and (shapes[0] as CollisionShape3D).shape is BoxShape3D
        ok = ok and str(notice.get_meta("expedition_target"))=="clue_bus_suspension" and str(notice.get_meta("clue_text")).contains("washout")
        ok = ok and not (sign.material_override as StandardMaterial3D).emission_enabled
        var hit := stop.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0.75,1.53,0.7),Vector3(0.75,1.53,-0.8),1))
        # The temporary review hides the notice without deleting its lore or collision shape.
        ok = ok and not notice.visible and notice.collision_layer==0 and hit.get("collider")!=notice
    print("COUNTY_TRANSIT_SHELTER: ","PASS" if ok else "FAIL")
    stop.queue_free()
    await process_frame
    quit(0 if ok else 1)
