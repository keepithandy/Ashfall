extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const GROUND = preload("res://scripts/terrain/crossroads_terrain.gd")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var profile := PROFILE.new()
    var center := PROFILE.WESTERN_RISE_CENTER
    var extent := PROFILE.WESTERN_RISE_EXTENT
    var ok := is_equal_approx(profile.western_rise(center.x,center.y),PROFILE.WESTERN_RISE_HEIGHT)
    var highest_grade := 0.0
    for x in range(-88,-51,2):
        for z in range(-72,-15,2):
            var at := Vector2(x,z)
            var rise := profile.western_rise(at.x,at.y)
            if rise>0.0:
                ok = ok and not profile.is_thoroughfare(at.x,at.y,2.0)
                for site in PROFILE.HOMES:
                    ok = ok and profile.house_pad_weight(site,at.x,at.y)==0.0
            var grade := absf(profile.surface_height_at(at.x+2.0,at.y)-profile.surface_height_at(at.x,at.y))/2.0
            highest_grade = maxf(highest_grade,grade)
            grade = absf(profile.surface_height_at(at.x,at.y+2.0)-profile.surface_height_at(at.x,at.y))/2.0
            highest_grade = maxf(highest_grade,grade)
    ok = ok and highest_grade<0.40
    ok = ok and profile.western_rise(center.x+extent.x,center.y)==0.0
    ok = ok and profile.western_rise(center.x,center.y+extent.y)==0.0
    var ground := GROUND.new()
    root.add_child(ground)
    await physics_frame
    await physics_frame
    for offset in [Vector2.ZERO,Vector2(-8,0),Vector2(8,0),Vector2(0,-12),Vector2(0,12)]:
        var at: Vector2 = center+offset
        var y := profile.surface_height_at(at.x,at.y)
        var hit := ground.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,y+5.0,at.y),Vector3(at.x,y-5.0,at.y),1))
        if hit.is_empty():
            ok = false
        else:
            ok = ok and hit.get("collider")==ground and absf((hit["position"] as Vector3).y-y)<0.025
    print("CROSSROADS_WESTERN_RISE: ","PASS" if ok else "FAIL"," sampled_axis_grade=",highest_grade)
    ground.queue_free()
    await process_frame
    quit(0 if ok else 1)
