extends SceneTree
const LEVEL = preload("res://scenes/levels/ashfall_safehouse.tscn")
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
    await physics_frame
    check(level.get_node_or_null("Player/Head/Camera3D") is Camera3D,"Safehouse camera missing")
    for room in ["Storage","Workshop","Trade","Medical","Quarters","Operations"]:
        var station := level.get_node_or_null("Rooms/"+room+"/Station") as StaticBody3D
        check(station!=null and station.has_meta("safehouse_station"),"Station missing: "+room)
        if station!=null:
            var id := str(station.get_meta("safehouse_station"))
            level.call("_open_station",id)
            check(str(level.get("active_station"))==id and bool(level.get_node("Player").get("controls_locked")),"Station modal failed: "+room)
            level.call("_close_station")
            check(str(level.get("active_station")).is_empty() and not bool(level.get_node("Player").get("controls_locked")),"Station close failed: "+room)
    level.queue_free()
    await process_frame
    print("ASHFALL_SAFEHOUSE_V7: ", "PASS" if failures==0 else "FAIL")
    quit(0 if failures==0 else 1)
