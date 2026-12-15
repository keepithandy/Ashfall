extends SceneTree
## Live safehouse review smoke test. The old legacy hub fixture is intentionally
## not used: the current safehouse is the in-village police station preview.
const LEVEL = preload("res://scenes/levels/ashfall_safehouse.tscn")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const FACILITY = preload("res://scripts/architecture/police_station_facility.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool,message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _run() -> void:
    var level := LEVEL.instantiate()
    root.add_child(level)
    await physics_frame
    await process_frame
    check(level.name=="PoliceStationReview","Live safehouse did not instantiate the police-station review scene")
    check(level.get_node_or_null("PoliceStation/BuildingShell")!=null,"Live police station shell missing")
    check(level.get_node_or_null("Player/Head/Camera3D") is Camera3D,"Live safehouse camera missing")
    check(level.is_physics_processing(),"Live safehouse review physics disabled")

    var services := level.get_node_or_null("PoliceStation/FacilityServices")
    var infrastructure := level.get_node_or_null("PoliceStation/Infrastructure")
    check(services!=null and services.has_method("refresh") and services.has_method("service_lamp"),"Live facility services failed to initialize")
    check(infrastructure!=null and infrastructure.has_method("refresh") and infrastructure.has_method("request"),"Live facility infrastructure failed to initialize")
    if services!=null:
        check(int(services.get("tier"))==0,"Live safehouse did not start at emergency tier")
        level.call("set_preview_tier",1)
        check(int(services.get("tier"))==1,"Live facility progression did not apply")
        level.call("set_preview_tier",0)
        check(int(services.get("tier"))==0,"Live facility progression did not reset")

    var service_target := level.get_node_or_null("PoliceStation/Interiors/DispatchOffice/DispatchDesk") as StaticBody3D
    check(service_target!=null and service_target.has_meta(METADATA.POLICE_SERVICE),"Live recovery service target missing metadata")
    if service_target!=null:
        var service_id := METADATA.target(service_target)
        check(FACILITY.TARGETS.has(service_id),"Live recovery service target has an unknown ID")
    var utility_target := level.get_node_or_null("PoliceStation/Infrastructure/police_utility_breaker") as StaticBody3D
    check(utility_target!=null and utility_target.has_meta(METADATA.POLICE_UTILITY),"Live utility target missing metadata")

    level.call("set_night_review",true)
    check(is_equal_approx((level.get_node("Daylight") as DirectionalLight3D).light_energy,0.12),"Live night review failed")
    level.call("set_night_review",false)
    check(is_equal_approx((level.get_node("Daylight") as DirectionalLight3D).light_energy,0.65),"Live day review restore failed")

    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.queue_free()
    await process_frame
    check(not is_instance_valid(level),"Live safehouse fixture remained alive")
    print("ASHFALL_SAFEHOUSE_V7: ","PASS" if failures==0 else "FAIL")
    quit(0 if failures==0 else 1)
