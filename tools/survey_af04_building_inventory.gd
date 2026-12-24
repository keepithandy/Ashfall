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
    var land = PROFILE.new()
    var space := level.get_world_3d().direct_space_state
    var candidates: Array = []
    var groups: Array = []
    for root_name in ["Houses","VillageDestinations","VillageInfrastructure"]:
        var group := level.get_node_or_null(root_name)
        groups.append({"root":root_name,"present":group != null})
        if group == null: continue
        for child in group.get_children():
            if not child is Node3D: continue
            var node := child as Node3D
            var pos := node.global_position
            candidates.append({"path":str(node.get_path()),"source_scene":node.scene_file_path,"group":root_name,"position":[pos.x,pos.y,pos.z],"yaw_rad":node.global_rotation.y,"district":_district(Vector2(pos.x,pos.z)),"bounds":_bounds(node),"classification":"instance candidate"})
    var police := level.find_child("*PoliceStation*",true,false) as Node3D
    var police_info: Dictionary = {"status":"unverified"}
    if police != null:
        var pos := police.global_position
        police_info = {"path":str(police.get_path()),"position":[pos.x,pos.y,pos.z],"bounds":_bounds(police)}
    var sphere := SphereShape3D.new()
    sphere.radius = 0.35
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = sphere
    query.collision_mask = 1
    var plots: Array = []
    for plot in PROFILE.BUILD_PLOTS:
        var access: Array[Vector2] = [plot.road]
        access.append_array(land.plot_access_path(plot))
        var blockers: Array = []
        var samples := 0
        for i in range(access.size()-1):
            var steps := maxi(1,ceili(access[i].distance_to(access[i+1])))
            for j in range(steps+1):
                var at := access[i].lerp(access[i+1],float(j)/steps)
                query.transform = Transform3D(Basis.IDENTITY,Vector3(at.x,land.surface_height_at(at.x,at.y)+0.9,at.y))
                var hits := space.intersect_shape(query,16)
                samples += 1
                if not hits.is_empty():
                    var paths: Array = []
                    for hit in hits:
                        if hit.collider is Node: paths.append(str(hit.collider.get_path()))
                    blockers.append({"xz":[at.x,at.y],"colliders":paths})
        plots.append({"id":plot.id,"district":_district(plot.at),"status":"reserved","center_xz":[plot.at.x,plot.at.y],"half_extent_xz":[plot.half.x,plot.half.y],"access_samples":samples,"access_blockers":blockers})
    var landmarks: Array = []
    for pattern in ["*Sign*","*Junction*","*Overlook*","*Bridge*","*Crossing*"]:
        for node in level.find_children(pattern,"Node3D",true,false):
            var pos := (node as Node3D).global_position
            landmarks.append({"path":str(node.get_path()),"position":[pos.x,pos.y,pos.z]})
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(1)
        return
    var f := FileAccess.open(OUT+"/building_inventory.json",FileAccess.WRITE)
    if f == null:
        quit(1)
        return
    f.store_string(JSON.stringify({"schema":"af04-buildings-v1","profile_sha256":FileAccess.get_sha256("res://scripts/terrain/crossroads_profile.gd"),"groups":groups,"instance_candidates":candidates,"police":police_info,"plot_reservations":plots,"landmark_candidates":landmarks,"status":"Live candidate and sparse access screening; entrance traversal and visibility remain unverified"},"  "))
    f.close()
    print("AF04_BUILDING_INVENTORY: candidates=",candidates.size()," plots=",plots.size())
    quit(0)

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
