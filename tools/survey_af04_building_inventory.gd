extends SceneTree
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const OUT := "user://af04_building_inventory"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    var grass := level.get_node_or_null("AshfallGrassCoverage")
    if grass != null: grass.set_process(false)
    var field = level.get_node("FieldExpedition")
    var deadline := Time.get_ticks_msec()+120000
    while (not field.ready_for_play or not bool(level.get_meta("construction_ready",false))) and Time.get_ticks_msec()<deadline:
        await process_frame
    if not field.ready_for_play or not bool(level.get_meta("construction_ready",false)):
        push_error("World initialization timed out")
        quit(1)
        return
    for i in range(5): await physics_frame
    var candidates: Array = []
    var groups: Array = []
    for root_name in ["Houses","VillageDestinations"]:
        var group := level.get_node_or_null(root_name)
        groups.append({"root":root_name,"present":group != null})
        if group == null: continue
        for child in group.get_children():
            if not child is Node3D: continue
            var node := child as Node3D
            var pos := node.global_position
            candidates.append({"path":str(node.get_path()),"source_scene":node.scene_file_path,"group":root_name,"position":[pos.x,pos.y,pos.z],"yaw_rad":node.global_rotation.y,"district":_district(Vector2(pos.x,pos.z)),"bounds":_bounds(node),"classification":"instance candidate"})
    var station_report := _station_assessment(field)
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(1)
        return
    var f := FileAccess.open(OUT+"/building_inventory.json",FileAccess.WRITE)
    if f == null:
        quit(1)
        return
    f.store_string(JSON.stringify({"schema":"af04-buildings-v1","profile_sha256":FileAccess.get_sha256("res://scripts/terrain/crossroads_profile.gd"),"groups":groups,"instance_candidates":candidates,"police_station":station_report,"status":"Building candidates and police station structural assessment; traversal and functional acceptance pending"},"  "))
    f.close()
    print("AF04_BUILDING_INVENTORY: candidates=",candidates.size())
    quit(0 if station_report.get("present", false) and station_report.get("reception_present", false) else 1)

func _district(at: Vector2) -> String:
    if at.x < -100.0: return "west / creek"
    if at.x > 50.0: return "east"
    if at.y < -100.0: return "north"
    if at.y > 130.0: return "south"
    return "centre"

func _bounds(node: Node3D) -> Variant:
    var bounds := AABB()
    var found := false
    var meshes: Array[Node] = node.find_children("*","MeshInstance3D",true,false)
    if node is MeshInstance3D: meshes.append(node)
    for item in meshes:
        var mesh := item as MeshInstance3D
        if mesh.mesh == null: continue
        var box: AABB = mesh.global_transform * mesh.get_aabb()
        bounds = bounds.merge(box) if found else box
        found = true
    if not found: return null
    return {"min":[bounds.position.x,bounds.position.y,bounds.position.z],"size":[bounds.size.x,bounds.size.y,bounds.size.z]}

func _station_assessment(field: Node) -> Dictionary:
    var props = field.get("props")
    if props == null or props.safehouse == null:
        return {"present":false,"reason":"Safehouse provider missing"}
    var station := props.safehouse.station as Node3D
    var desk := props.safehouse.desk as Node3D
    if not is_instance_valid(station):
        return {"present":false,"reason":"Station missing"}
    var doors: Array = []
    var colliders: Array = []
    for item in station.find_children("*","CollisionObject3D",true,false):
        var body := item as CollisionObject3D
        var record := {"path":str(body.get_path()),"layer":body.collision_layer,"mask":body.collision_mask,"position":[body.global_position.x,body.global_position.y,body.global_position.z]}
        colliders.append(record)
        if "door" in str(body.name).to_lower() or "door" in str(body.get_path()).to_lower():
            doors.append(record)
    var reception: Dictionary = {}
    if is_instance_valid(desk):
        reception = {"path":str(desk.get_path()),"position":[desk.global_position.x,desk.global_position.y,desk.global_position.z],"inside_station_tree":station.is_ancestor_of(desk)}
    var expected := Vector2(PROFILE.POLICE_STATION_CENTER)
    var actual := Vector2(station.global_position.x,station.global_position.z)
    return {"present":true,"path":str(station.get_path()),"bounds":_bounds(station),"center_offset_m":actual.distance_to(expected),"reception_present":is_instance_valid(desk),"reception":reception,"facility_services_present":station.has_node("FacilityServices"),"infrastructure_present":station.has_node("Infrastructure"),"collision_objects":colliders,"door_candidates":doors,"limitations":"Structural evidence only; door operation, approach clearance, extraction, services and safehouse protection require runtime player tests."}
