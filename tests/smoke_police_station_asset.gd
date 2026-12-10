extends SceneTree
const BUILDING = preload("res://scenes/buildings/crossroads_police_station.tscn")
const PREVIEW = preload("res://scenes/levels/ashfall_safehouse.tscn")
var failures := 0
func _initialize() -> void:
    call_deferred("_run")
func check(ok: bool,message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
func _run() -> void:
    var building := BUILDING.instantiate()
    root.add_child(building)
    check(building.get_node_or_null("Player")==null and building.get_node_or_null("WorldEnvironment")==null,"Placeable asset owns player or world")
    check(building.get_script()==null,"Building owns gameplay controller")
    check(building.get_node_or_null("Interiors/PublicLobby/ReceptionCounter") is StaticBody3D,"Reception missing")
    for name in ["FrontApproach","Lobby","Reception","Records","Dispatch","Staff","Washroom","RearExit"]:
        check(building.get_node_or_null("PlacementMarkers/"+name) is Marker3D,"Missing approach "+name)
    building.queue_free()
    await process_frame
    var preview := PREVIEW.instantiate()
    root.add_child(preview)
    await physics_frame
    check(preview.get_node_or_null("PoliceStation/BuildingShell")!=null,"Review does not instance building")
    check((preview.get_node("Player") as Node3D).position.z>5.0,"Review spawn not outside")
    preview.queue_free()
    await process_frame
    quit(0 if failures==0 else 1)
