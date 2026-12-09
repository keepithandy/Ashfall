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
    router.free()
    print("CROSSROADS_SURFACE_ROUTING: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)
