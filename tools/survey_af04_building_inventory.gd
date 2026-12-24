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
    for root_name in ["Houses","VillageDestinations"]:
        var group := level.get_node_or_null(root_name)
        groups.append({"root":root_name,"present":group != null})
        if group == null: continue
        for child in group.get_children():
            if not child is Node3D: continue
            var node := child as Node3D
            var pos := node.global_position
            candidates.append({"path":str(node.get_path()),"source_scene":node.scene_file_path,"group":root_name,"position":[pos.x,pos.y,pos.z],"yaw_rad":node.global_rotation.y,"district":_district(Vector2(pos.x,pos.z)),"bounds":_bounds(node),"classification":"instance candidate"})
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(1)
        return
    var f := FileAccess.open(OUT+"/building_inventory.json",FileAccess.WRITE)
    if f == null:
        quit(1)
        return
    f.store_string(JSON.stringify({"schema":"af04-buildings-v1","profile_sha256":FileAccess.get_sha256("res://scripts/terrain/crossroads_profile.gd"),"groups":groups,"instance_candidates":candidates,"status":"Existing building candidates only; classification and visual verification remain pending"},"  "))
    f.close()
    print("AF04_BUILDING_INVENTORY: candidates=",candidates.size())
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
