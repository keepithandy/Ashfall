extends SceneTree
const AUDIO = preload("res://scripts/levels/crossroads_audio.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var router := AUDIO.new()
    var land := PROFILE.new()
    var road := Vector2(land.main_road_x(9.0),9.0)
    var ok: bool = router.outdoor_surface(road)=="asphalt"
    ok = ok and router.outdoor_surface(Vector2(-94.0,59.0))=="gravel"
    ok = ok and router._recording_group("wood","L")=="stone_L"
    ok = ok and router._recording_group("grass","R")=="soil_R"
    for join in [PROFILE.SOUTH_TRACK_JOIN,PROFILE.NORTH_TRACK_JOIN]:
        ok = ok and absf(join.x-land.main_road_x(join.y))<0.001
        ok = ok and land.junction_flare(join)>0.69
        ok = ok and router.outdoor_surface(join)=="asphalt"
        for route in [PROFILE.WEST_CART_TRACK,PROFILE.EAST_FARM_LANE]:
            var adjacent: Vector2 = route[1] if join==PROFILE.SOUTH_TRACK_JOIN else route[-2]
            var mouth: Vector2 = join+(adjacent-join).normalized()*4.65
            ok = ok and land.junction_crossing_weight(mouth)>0.99
            ok = ok and router.outdoor_surface(mouth)=="gravel"
            ok = ok and absf(land.junction_grade_delta(mouth,100.0,0.0))<=0.1801
    ok = ok and land.junction_crossing_weight(PROFILE.POLICE_STATION_CENTER)==0.0
    router.free()
    print("CROSSROADS_SURFACE_ROUTING: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)
