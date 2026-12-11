extends SceneTree
## Read-only actual prefab floor/foundation support survey. No full level or save.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const SCENES := {
    "white": preload("res://scenes/houses/white_garden_house.tscn"),
    "green": preload("res://scenes/houses/green_longhouse.tscn"),
    "ochre": preload("res://scenes/houses/ochre_workers_house.tscn"),
    "blue_sill": preload("res://scenes/houses/blue_sill_crossroads.tscn"),
    "lane_brick": preload("res://scenes/houses/lane_brick_crossroads.tscn")
}

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var land := PROFILE.new()
    var directory := "user://masterplan_survey"
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))!=OK:
        quit(1)
        return
    var file := FileAccess.open(directory+"/foundation_support.csv",FileAccess.WRITE)
    if file==null:
        quit(1)
        return
    file.store_line("site,fixture,x_m,z_m,bottom_y,top_y,terrain_y,gap_m")
    var ok := true
    for site in PROFILE.HOMES:
        var packed: PackedScene = SCENES[str(site["kind"])]
        var house := packed.instantiate() as Node3D
        house.position = Vector3(site["x"],land.site_floor_height(site)+0.04,site["z"])
        house.rotation.y = float(site["yaw"])
        root.add_child(house)
        var fixtures: Array[Node] = []
        var foundation := house.get_node_or_null("Foundation")
        if foundation!=null:
            fixtures.append(foundation)
        else:
            var shell := house.get_node_or_null("BuiltHouse/Shell")
            if shell!=null:
                for part in shell.get_children():
                    if str(part.name).begins_with("GroundFloor_") or part.name=="UtilitySlab":
                        fixtures.append(part)
        if fixtures.is_empty():
            ok = false
            push_error("Missing foundation/slab: "+str(site["name"]))
        for fixture in fixtures:
            var count := 0
            for child in fixture.find_children("*","CollisionShape3D",true,false):
                var shape_node := child as CollisionShape3D
                if not shape_node.shape is BoxShape3D:
                    continue
                var half := (shape_node.shape as BoxShape3D).size*0.5
                for u in [-1.0,0.0,1.0]:
                    for v in [-1.0,0.0,1.0]:
                        var bottom := shape_node.global_transform*Vector3(float(u)*half.x,-half.y,float(v)*half.z)
                        var top := shape_node.global_transform*Vector3(float(u)*half.x,half.y,float(v)*half.z)
                        var ground := land.surface_height_at(bottom.x,bottom.z)
                        file.store_line("%s,%s,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f" % [site["name"],fixture.name,bottom.x,bottom.z,bottom.y,top.y,ground,bottom.y-ground])
                        count += 1
            if count==0:
                ok = false
                push_error("No box support: "+str(fixture.name))
        house.free()
    file.close()
    print("MP01_3_4_FOUNDATION_SURVEY: ", "PASS" if ok else "FAIL"," (coverage only; inspect measured gaps)")
    quit(0 if ok else 1)
