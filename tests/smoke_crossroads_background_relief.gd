extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const COUNTRY = preload("res://scripts/terrain/crossroads_countryside.gd")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var land := PROFILE.new()
    var ok := PROFILE.BACKGROUND_HILLS.size()==18
    for hill in PROFILE.BACKGROUND_HILLS:
        var shape: Vector4 = hill[0]
        ok = ok and land.background_relief(shape.x,shape.y)>float(hill[1])*0.65
    for z in range(-750,751,10):
        var road := land.main_road_x(float(z))
        for offset in [-12.0,0.0,12.0]:
            ok = ok and land.background_relief(road+float(offset),float(z))==0.0
    for z in range(-210,211,2):
        for x in [-180.0,180.0]:
            ok = ok and is_equal_approx(land.outer_height_at(x,z),land.height_at(x,z))
    for x in range(-180,181,2):
        for z in [-210.0,210.0]:
            ok = ok and is_equal_approx(land.outer_height_at(x,z),land.height_at(x,z))
    var country := COUNTRY.new()
    country.trees_enabled = false
    root.add_child(country)
    await physics_frame
    await physics_frame
    var checked := 0
    for hill in PROFILE.BACKGROUND_HILLS:
        var shape: Vector4 = hill[0]
        var h := land.surface_height_at(shape.x,shape.y)
        var hit := country.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(shape.x,h+100,shape.y),Vector3(shape.x,h-100,shape.y),1))
        if hit.is_empty():
            ok = false
        else:
            var point: Vector3 = hit["position"]
            ok = ok and absf(point.y-h)<0.05
            checked+=1
    var forest := country.get_node("Farmland/FarTreeLine")
    ok = ok and int(forest.get_meta("ridge_trees",0))==0 and forest.get_child_count()==0
    var woodland := country.get_node("Farmland/MountainWoodland")
    var trees := int(woodland.get_meta("trees",-1))
    var understory := int(woodland.get_meta("understory",-1))
    ok = ok and trees==0 and woodland.find_children("*","CollisionObject3D",true,false).is_empty()
    if PROFILE.LOW_VEGETATION:
        ok = ok and understory>0
    else:
        ok = ok and understory==0 and woodland.find_children("*","MultiMeshInstance3D",true,false).is_empty()
    var actual := 0
    for group in woodland.get_children():
        for child in group.get_children():
            var batch := child as MultiMeshInstance3D
            if batch==null:
                ok = false
                continue
            for i in range(batch.multimesh.instance_count):
                var at := batch.multimesh.get_instance_transform(i).origin
                ok = ok and absf(at.y-land.surface_height_at(at.x,at.z))<0.05
                ok = ok and absf(at.x-land.main_road_x(at.z))>35.0
                actual += 1
    ok = ok and actual==trees+understory
    var infill := country.get_node("Farmland/WoodlandInfill")
    var infill_count := int(infill.get_meta("trees",0))
    ok = ok and infill_count==0 and infill.get_child_count()==0
    ok = ok and infill.find_children("*","CollisionObject3D",true,false).is_empty()
    var infill_actual := 0
    for child in infill.get_children():
        var batch := child as MultiMeshInstance3D
        if batch==null:
            ok = false
            continue
        if str(batch.name).ends_with("_Distance"):
            ok = ok and is_equal_approx(batch.visibility_range_begin,115.0)
            continue
        ok = ok and is_equal_approx(batch.visibility_range_end,115.0)
        for i in range(batch.multimesh.instance_count):
            var at := batch.multimesh.get_instance_transform(i).origin
            ok = ok and absf(at.y-land.surface_height_at(at.x,at.z))<0.05
            ok = ok and absf(at.x-land.main_road_x(at.z))>39.0
            infill_actual += 1
    ok = ok and infill_actual==infill_count
    ok = ok and infill.get_child_count()==int(infill.get_meta("batches",0))
    print("CROSSROADS_BACKGROUND_RELIEF: ","PASS" if ok else "FAIL"," hill_collision_samples=",checked)
    country.queue_free()
    await process_frame
    quit(0 if ok else 1)
