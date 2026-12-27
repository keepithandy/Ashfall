extends SceneTree
## Current-map police entrance regression; no legacy residence expectations.
## Run after import: ASHFALL_HEADLESS_ACCEPTANCE=1 ASHFALL_EPHEMERAL_PROFILE=1 \
##   godot --headless --rendering-method gl_compatibility --fixed-fps 60 --path . \
##   --script res://tests/smoke_police_reception.gd
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
    call_deferred("_run")

func check(value: bool, message: String) -> void:
    checks += 1
    if not value:
        failures.append(message)
        push_error(message)

func frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func place(player, hub: Node3D) -> void:
    Input.action_release("ashfall_forward")
    player.spawn_position = hub.to_global(Vector3(0,2.5,9.7))
    player.spawn_yaw = hub.global_rotation.y
    player.reset_arrival()
    await frames(80)

# Record contacts during input, including normals and positions. The prior
# mixed fixture reported only the last contact after 14 settling ticks.
func walk_to(player: CharacterBody3D, target: Vector2, label: String, max_frames: int = 550) -> Dictionary:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    Input.action_press("ashfall_forward")
    var contacts := {}
    var reached := false
    var steps := 0
    for i in range(max_frames):
        var delta := target - Vector2(player.global_position.x, player.global_position.z)
        if delta.length() < 0.42:
            reached = true
            break
        player.rotation.y = atan2(-delta.x, -delta.y)
        await physics_frame
        steps += 1
        for c in range(player.get_slide_collision_count()):
            var hit := player.get_slide_collision(c)
            var normal := hit.get_normal()
            var wish := Vector3(delta.x, 0, delta.y).normalized()
            if normal.y < cos(player.floor_max_angle) and normal.dot(wish) < -0.1:
                var collider := hit.get_collider() as Node
                var key := str(collider.get_path()) if is_instance_valid(collider) else "unknown"
                if not contacts.has(key):
                    contacts[key] = {"count": 0, "normal": str(normal), "position": str(hit.get_position()), "player": str(player.global_position)}
                contacts[key]["count"] += 1
    var at_release := player.global_position
    Input.action_release("ashfall_forward")
    await frames(14)
    var stopped := player.global_position
    var settled_collision := player.get_last_slide_collision()
    var settled_contact := "none"
    if settled_collision != null:
        var collider := settled_collision.get_collider() as Node
        settled_contact = "%s normal=%s" % [str(collider.get_path()) if is_instance_valid(collider) else "unknown", str(settled_collision.get_normal())]
    var result := {"label": label, "target": str(target), "reached": reached, "ticks": steps,
        "at_release": str(at_release), "stopped": str(stopped), "grounded": player.is_on_floor(),
        "final_distance": Vector2(stopped.x,stopped.z).distance_to(target), "blocking_contacts": contacts, "settled_last_contact": settled_contact}
    print("POLICE_ROUTE: ", JSON.stringify(result))
    return result

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE", "1")
    OS.set_environment("ASHFALL_DISABLE_THREAT", "1")
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST", "0")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE", "1")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    level.get_node("AshfallGrassCoverage").set_process(false)
    var field = level.get_node("FieldExpedition")
    var deadline := Time.get_ticks_msec() + 60000
    while (not field.ready_for_play or not bool(level.get_meta("construction_ready",false))) and not field.installation_failed and Time.get_ticks_msec() < deadline:
        await process_frame
    check(field.ready_for_play and field.profile.ephemeral, "Isolated current map initialized")
    check(bool(level.get_meta("construction_ready",false)), "Current map construction completed")
    if field.ready_for_play and bool(level.get_meta("construction_ready",false)):
        await frames(12)
        var hub := field.props.safehouse as Node3D
        var player := level.get_node("Player") as CharacterBody3D
        var station := hub.get_node_or_null("PoliceStation") as Node3D if hub != null else null
        check(hub != null and station != null and hub.has_node("RampCollision"), "Current police station and ramp exist")
        if hub != null and station != null:
            var hinge := station.get_node_or_null("EntranceDetails/FrontWest")
            var east := station.get_node_or_null("EntranceDetails/FrontEast")
            check(hinge != null and bool(hinge.get("opened")) and not bool(hinge.get("moving")), "Front-west entrance starts open and still")
            check(east != null and bool(east.get("opened")) and not bool(east.get("moving")), "Front-east entrance starts open and still")
            if hinge != null and east != null and bool(hinge.get("opened")) and bool(east.get("opened")) and not bool(hinge.get("moving")) and not bool(east.get("moving")):
                # A deliberate obstruction validates that the route test fails
                # and its live collision capture identifies a blocking body.
                var barrier := StaticBody3D.new()
                barrier.name = "RegressionControlBarrier"
                barrier.collision_layer = 1
                barrier.collision_mask = 0
                var collision := CollisionShape3D.new()
                var box := BoxShape3D.new()
                box.size = Vector3(4,2,0.25)
                collision.shape = box
                barrier.add_child(collision)
                hub.add_child(barrier)
                barrier.position = Vector3(0,1,7.35)
                await place(player,hub)
                check(player.is_on_floor(), "Negative-control start is grounded")
                var approach := hub.to_global(Vector3(0,0,6.15))
                var negative := await walk_to(player,Vector2(approach.x,approach.z),"deliberate barrier",180)
                var barrier_seen := false
                for key in negative.blocking_contacts:
                    barrier_seen = barrier_seen or str(key).ends_with("/RegressionControlBarrier")
                check(not negative.reached and barrier_seen, "Negative control detects an actual obstruction while moving")
                barrier.queue_free()
                await process_frame
                await physics_frame
                # First reproduce the old direct lateral route as a diagnostic.
                # The open east door can occupy that straight line; a failure
                # here is recorded, rather than treated as a current route gate.
                await place(player,hub)
                check(player.is_on_floor(), "Unobstructed approach start is grounded")
                var diagnostic_ok := true
                for leg in [["direct entrance",Vector3(0,0,6.15)],["direct lobby",Vector3(0,0,4.0)],["direct reception",Vector3(3.75,0,4.0)]]:
                    var point: Vector3 = hub.to_global(leg[1])
                    var result := await walk_to(player,Vector2(point.x,point.z),str(leg[0]))
                    if not result.reached or result.final_distance >= 0.6 or not result.grounded:
                        diagnostic_ok = false
                        break
                print("POLICE_DIRECT_DIAGNOSTIC: reached_and_stopped=",diagnostic_ok)
                # The current authored route passes around the open door.
                # Walk both ways using the actual controller and actual world.
                await place(player,hub)
                check(player.is_on_floor(), "Route start at sidewalk is grounded")
                var legs := [
                    ["inbound entrance",Vector3(0,0,6.15)],
                    ["inbound lobby",Vector3(0,0,3.2)],
                    ["inbound door clearance",Vector3(1.65,0,3.2)],
                    ["inbound desk approach",Vector3(1.65,0,4.0)],
                    ["reception",Vector3(3.75,0,4.0)],
                    ["outbound desk approach",Vector3(1.65,0,4.0)],
                    ["outbound door clearance",Vector3(1.65,0,3.2)],
                    ["outbound lobby",Vector3(0,0,3.2)],
                    ["outbound entrance",Vector3(0,0,6.15)],
                    ["outbound sidewalk",Vector3(0,0,9.7)],
                ]
                for leg in legs:
                    var point: Vector3 = hub.to_global(leg[1])
                    var result := await walk_to(player,Vector2(point.x,point.z),str(leg[0]))
                    check(result.reached and result.final_distance < 0.6 and result.grounded, "Grounded route reaches and stops near " + str(leg[0]))
                    if not result.reached:
                        break
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    if field.cues != null:
        field.cues.silence()
        for voice in field.cues.voices:
            voice.stream = null
        field.cues.clips.clear()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    print("POLICE_RECEPTION: checks=",checks," failures=",failures.size())
    print("POLICE_RECEPTION: ","PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)
