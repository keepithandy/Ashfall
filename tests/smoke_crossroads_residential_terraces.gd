extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const TERRAIN = preload("res://scripts/terrain/crossroads_terrain.gd")
const TERRACE = preload("res://scripts/architecture/residential_terrace.gd")
const AUDIO = preload("res://scripts/levels/crossroads_audio.gd")

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var land := PROFILE.new()
    var terrain := TERRAIN.new()
    root.add_child(terrain)
    var gardens: Array[Node3D] = []
    var ok := true
    for spec in PROFILE.RESIDENTIAL_TERRACES:
        var index: int = spec[0]
        var site: Dictionary = PROFILE.HOMES[index]
        var plot := Node3D.new()
        root.add_child(plot)
        TERRACE.build(plot,land,index)
        var garden := plot.get_node("GardenTerrace") as Node3D
        gardens.append(garden)
        var path := land.terrace_wall_path(index)
        var gate: Vector2 = site.get("rear_gate",Vector2(float(site["x"])+float(site["side"])*(18.0+float(index%4)*0.8),float(site["z"])+2.8))
        for at in path:
            ok = ok and land.terrace_wall_reserved(at)
            ok = ok and at.distance_to(gate)>5.0
            ok = ok and not land.is_thoroughfare(at.x,at.y,1.0)
        ok = ok and not land.terrace_wall_reserved(gate,1.0)
        var drainage: Array[Vector2] = land.garden_swale_path(index)
        for at in drainage:
            ok = ok and land.garden_swale_reserved(at)
            ok = ok and not land.terrace_access_reserved(at,0.35)
        var segments := int(garden.get_meta("swale_segments"))
        if segments>0:
            var swale := garden.get_node_or_null("ShallowInfiltrationSwale") as MeshInstance3D
            if swale==null:
                ok = false
            else:
                var data := swale.mesh.surface_get_arrays(0)
                var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
                ok = ok and vertices.size()==segments*6
                for v in vertices:
                    ok = ok and absf(v.y-land.surface_height_at(v.x,v.z)-0.027)<0.005
                    var at := Vector2(v.x,v.z)
                    ok = ok and not land.terrace_wall_reserved(at,0.18)
                    ok = ok and not land.terrace_access_reserved(at,0.25)
                    ok = ok and not land.is_thoroughfare(at.x,at.y,0.45)
        var access := garden.get_node("GardenAccess") as Node3D
        var walk: Array[Vector2] = land.terrace_access_path(index)
        ok = ok and walk[0].distance_to(gate)<0.001
        ok = ok and float(access.get_meta("path_length_m"))>4.0
        var audio := AUDIO.new()
        for i in range(walk.size()-1):
            for j in range(11):
                var at := walk[i].lerp(walk[i+1],float(j)/10.0)
                ok = ok and land.terrace_access_reserved(at)
                ok = ok and not land.terrace_wall_reserved(at,0.56)
                ok = ok and audio.outdoor_surface(at)=="gravel"
        audio.free()
        ok = ok and int(garden.get_meta("retaining_sections"))+int(garden.get_meta("edging_sections"))+int(garden.get_meta("skipped_sections"))==6
    await physics_frame
    await physics_frame
    var total := 0
    var retaining := 0
    for garden in gardens:
        for child in garden.get_children():
            if not child is StaticBody3D:
                continue
            var body := child as StaticBody3D
            var top: float = body.get_meta("wall_top")
            var at := body.global_position
            var hit := terrain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,top+2.0,at.z),Vector3(at.x,top-2.0,at.z),1))
            if hit.is_empty():
                ok = false
            else:
                var point: Vector3 = hit["position"]
                ok = ok and hit["collider"]==body and absf(point.y-top)<0.03
            if bool(body.get_meta("retaining")):
                retaining += 1
                ok = ok and float(body.get_meta("cross_grade"))>=0.14
            total += 1
    var treads := 0
    for garden in gardens:
        var access := garden.get_node("GardenAccess")
        var count := 0
        for child in access.get_children():
            if not child is StaticBody3D:
                continue
            var body := child as StaticBody3D
            var top: float = body.get_meta("tread_top")
            var at := body.global_position
            ok = ok and float(body.get_meta("max_sampled_lip"))<=0.1851
            var hit := terrain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,top+1.0,at.z),Vector3(at.x,top-1.0,at.z),1))
            if hit.is_empty():
                ok = false
            else:
                var point: Vector3 = hit["position"]
                ok = ok and hit["collider"]==body and absf(point.y-top)<0.03
            count += 1
        ok = ok and count==int(access.get_meta("stone_treads"))
        treads += count
    print("MP01_3_1_ACCESS_SMOKE: treads=",treads," gardens=",gardens.size())
    ok = ok and total>0
    print("MP01_3_WALLS: ","PASS" if ok else "FAIL"," sections=",total," retaining=",retaining)
    quit(0 if ok else 1)
