extends SceneTree
## Exercise the production station in its isolated walkthrough with the actual
## standing player capsule. Facility transactions live in smoke_police_station_asset.
const REVIEW = preload("res://dev/reviews/station/police_station_full_review.tscn")
const SAFEHOUSE = preload("res://scripts/levels/crossroads_safehouse.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const CONTROLLER = preload("res://scripts/levels/exploration_player.gd")

var failures := 0
var station: Node3D
var player: CharacterBody3D
var space: PhysicsDirectSpaceState3D

func _initialize() -> void:
    call_deferred("_run")

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _run() -> void:
    var level := REVIEW.instantiate()
    root.add_child(level)
    station = level.get_node_or_null("PoliceStation") as Node3D
    player = level.get_node_or_null("Player") as CharacterBody3D
    check(station != null and station.scene_file_path == SAFEHOUSE.STATION.resource_path, "Walkthrough must use the Crossroads station")
    check(player != null and player.get_script() == CONTROLLER, "Walkthrough must use the exploration controller")
    check(level.is_physics_processing(), "Review physics disabled")
    if failures == 0:
        player.set_physics_process(false)
        await physics_frame
        await process_frame
        space = station.get_world_3d().direct_space_state
        check(player.get_node_or_null("Head/Camera3D") == root.get_camera_3d() and root.get_camera_3d() != null, "Review camera inactive")
        check(station.to_local(player.global_position).z > 5.0, "Walkthrough must begin outside")
        _check_structure()
        _check_routes()
        await _check_doors()
    level.process_mode = Node.PROCESS_MODE_DISABLED
    for voice in level.find_children("*", "AudioStreamPlayer3D", true, false):
        voice.stop()
        voice.stream = null
    # Station ambience runs on the audio thread. A simulated timer expires too
    # early in CI's accelerated --fixed-fps run.
    var drain_until := Time.get_ticks_msec() + 300
    while Time.get_ticks_msec() < drain_until:
        await process_frame
    level.queue_free()
    await process_frame
    await process_frame
    check(not is_instance_valid(level), "Review fixture remained alive")
    print("ASHFALL_SAFEHOUSE_V7: ", "PASS" if failures == 0 else "FAIL")
    quit(0 if failures == 0 else 1)

func _ray(from: Vector3, to: Vector3) -> Dictionary:
    return space.intersect_ray(PhysicsRayQueryParameters3D.create(
        station.to_global(from), station.to_global(to), player.collision_mask, [player.get_rid()]))

# Route coordinates are in the building's local X/Z plane, 4 cm above the floor.
# test_move uses the controller's full capsule, including its real collision mask.
func _blocker(from: Vector2, to: Vector2) -> Object:
    var origin := station.to_global(Vector3(from.x, 0.04, from.y))
    var motion := station.global_basis * Vector3(to.x - from.x, 0, to.y - from.y)
    var hit := KinematicCollision3D.new()
    if player.test_move(Transform3D(player.global_basis, origin), motion, hit):
        return hit.get_collider()
    return null

func _check_structure() -> void:
    var ceiling := _ray(Vector3.UP, Vector3.UP * 4.0)
    var roof := _ray(Vector3.UP * 4.0, Vector3.UP)
    check(ceiling.get("collider") == station.get_node("BuildingShell/Ceiling"), "Ceiling collision missing")
    check(roof.get("collider") == station.get_node("BuildingShell/RoofDeck"), "Roof collision missing")
    var walls := station.get_node("Interiors/Partitions").find_children("*", "StaticBody3D", false, false)
    check(walls.size() == 15, "Expected fifteen structural partitions and headers")
    for part in walls:
        var hit := part.get_node_or_null("Collision") as CollisionShape3D
        check(hit != null and hit.shape != null and not hit.disabled, "Partition collision missing on " + str(part.name))
    var lintel := _ray(Vector3(0, 2.5, 2.5), Vector3(0, 2.5, 1.0))
    check(lintel.get("collider") == station.get_node("Interiors/Partitions/StaffDoorLintel"), "Lobby header missing")
    var windows := station.get_node("BuildingShell").find_children("*Glass*", "StaticBody3D", false, false)
    check(windows.size() == 10, "Expected ten exterior windows")
    for pane in windows:
        var center: Vector3 = pane.position
        var normal: Vector3 = pane.basis.z * 0.2
        var glass := pane.get_node_or_null("Mesh") as MeshInstance3D
        check(glass != null and glass.mesh != null and glass.is_visible_in_tree(), "Window missing mesh " + str(pane.name))
        check(_ray(center + normal, center - normal).get("collider") == pane, "Window collision missing on " + str(pane.name))

func _check_routes() -> void:
    var collider := player.get_node("CollisionShape3D") as CollisionShape3D
    var standing := PhysicsShapeQueryParameters3D.new()
    standing.shape = collider.shape
    standing.collision_mask = player.collision_mask
    standing.exclude = [player.get_rid()]
    var positions := {}
    for id in ["FrontApproach", "Lobby", "Reception", "ReceptionStaff", "Records", "Dispatch", "Staff", "Washroom", "RearExit"]:
        var marker := station.get_node_or_null("PlacementMarkers/" + id) as Marker3D
        check(marker != null, "Missing approach " + id)
        if marker == null:
            return
        var at := station.to_local(marker.global_position)
        positions[id] = Vector2(at.x, at.z)
        standing.transform = Transform3D(player.global_basis, marker.global_position) * collider.transform
        check(space.intersect_shape(standing, 1).is_empty(), "Player cannot stand at " + id)
        _check_ground(at, id)
    for step in range(-59, 77):
        _check_ground(Vector3(0, 0, step * 0.1), "centre aisle and landings")
    check(_blocker(positions.FrontApproach, positions.RearExit) == null, "Central route obstructed")
    check(_blocker(positions.Lobby, positions.Reception) == null, "Reception approach obstructed")
    # Stay in the middle of the gap between the lobby switch and counter.
    check(_blocker(Vector2(0, 2.2), positions.ReceptionStaff) == null, "Staff approach obstructed")
    var arrival := SAFEHOUSE.ARRIVAL_LOCAL
    check(positions.Reception.is_equal_approx(Vector2(arrival.x, arrival.z)), "Reception marker drifted from the Crossroads arrival")
    _check_desk("Interiors/PublicLobby/ReceptionCounter", positions.Reception)
    var storage := Vector2(-4.6, 0.05)
    check(_blocker(positions.Records, storage) == null, "Recovery storage approach obstructed")
    _check_desk("Interiors/RecordsEvidence/EvidenceDesk", storage)
    _check_desk("Interiors/DispatchOffice/DispatchDesk", Vector2(3.1, 0.05))

func _check_ground(at: Vector3, label: String) -> void:
    var result := _ray(at + Vector3.UP * 0.25, at - Vector3.UP * 0.25)
    check(not result.is_empty() and absf(station.to_local(result.position).y) < 0.002, "Uneven or missing floor at %s %s" % [label, at])

func _check_reach(target: PhysicsBody3D, from: Vector2) -> void:
    # Crossroads targets the first surface hit within reach of the camera.
    var eye := Vector3(from.x, CONTROLLER.STAND_EYE, from.y)
    var direction := eye.direction_to(station.to_local(target.global_position))
    var hit := _ray(eye, eye + direction * SITES.INTERACT_DISTANCE)
    check(hit.get("collider") == target, "Cannot target %s from %s" % [station.get_path_to(target), from])

func _check_desk(path: String, from: Vector2) -> void:
    var desk := station.get_node_or_null(path) as StaticBody3D
    check(desk != null, "Missing desk " + path)
    if desk == null:
        return
    var point := station.to_local(desk.global_position)
    _check_reach(desk, from)
    check(_blocker(from, Vector2(point.x, point.z)) == desk, "Player collision missing at " + path)

func _check_doors() -> void:
    # A separate lane through each front leaf catches a single missing collider.
    var lanes := {
        "EntranceDetails/FrontWest": [Vector2(-0.42, 3.45), Vector2(-0.42, 5.8)],
        "EntranceDetails/FrontEast": [Vector2(0.42, 3.45), Vector2(0.42, 5.8)],
        "EntranceDetails/Rear": [Vector2(0, -3.15), Vector2(0, -5.85)]
    }
    var hallway := "Interiors/PS4Operations/InteriorDoors/"
    for id in ["Records", "Dispatch", "Staff", "Wash"]:
        var room: String = "Washroom" if id == "Wash" else id
        var marker := station.get_node_or_null("PlacementMarkers/" + room) as Marker3D
        if marker == null:
            return
        var at := station.to_local(marker.global_position)
        lanes[hallway + id] = [Vector2(0, at.z), Vector2(at.x, at.z)]
    for path in lanes:
        var leaf := station.get_node_or_null(path + "/Leaf") as AnimatableBody3D
        check(leaf != null and leaf.get_meta(METADATA.POLICE_STATION_DOOR, false) and METADATA.has_target(leaf), "Missing interactive door " + path)
        if leaf == null:
            return
        var start: Vector2 = lanes[path][0]
        var end: Vector2 = lanes[path][1]
        var header := _ray(Vector3(start.x, 2.5, start.y), Vector3(end.x, 2.5, end.y))
        var beam := header.get("collider") as StaticBody3D
        check(beam != null and ("Lintel" in str(beam.name) or "Header" in str(beam.name)), "Header missing above " + path)
        check(_blocker(start, end) == null, "Passage obstructed at " + path)
        check(leaf.get_parent().call("request_toggle") == "Closing door.", "Door refused closing " + path)
    await _settle(lanes)
    for path in lanes:
        var door := station.get_node(path)
        var leaf := door.get_node("Leaf") as AnimatableBody3D
        _check_reach(leaf, lanes[path][0])
        _check_reach(leaf, lanes[path][1])
        check(_blocker(lanes[path][0], lanes[path][1]) == leaf, "Closed door did not stop player " + path)
        door.set("locked", true)
        check(door.call("request_toggle") == "Door locked.", "Lock ignored on " + path)
        door.set("locked", false)
        check(door.call("request_toggle") == "Opening door.", "Door refused reopening " + path)
    await _settle(lanes)
    for path in lanes:
        check(_blocker(lanes[path][1], lanes[path][0]) == null, "Reopened door blocked return " + path)
    player.global_position = station.to_global(Vector3(-1.75, 0.04, -3.15))
    await physics_frame
    var staff := station.get_node(hallway + "Staff")
    check(staff.call("request_toggle") == "Door blocked." and not staff.get("moving"), "Door sweep ignored the player")

func _settle(lanes: Dictionary) -> void:
    for frame in range(120):
        await physics_frame
        if lanes.keys().all(func(path): return not station.get_node(path).get("moving")):
            await physics_frame
            return
    check(false, "Station doors did not settle")
