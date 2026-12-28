extends SceneTree
## Build five-step flights and record the real controller's uphill travel.
## Run with --headless --fixed-fps 60 after import. Pass -- --require-climb to
## fail on a stalled climb or a hard landing during a flight.
const PLAYER_SCRIPT = preload("res://scripts/levels/exploration_player.gd")
const TICKS := 240
var player: CharacterBody3D
var world: Node3D
var noise_events := 0
var landing_events := 0

func _initialize() -> void:
    call_deferred("_run")

func frames(n: int) -> void:
    for i in range(n):
        await physics_frame

func box(parent: Node3D, at: Vector3, size: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    var collision := CollisionShape3D.new()
    collision.shape = shape
    body.add_child(collision)
    parent.add_child(body)
    body.position = at
    return body

func build_player() -> CharacterBody3D:
    var body := CharacterBody3D.new()
    body.set_script(PLAYER_SCRIPT)
    body.collision_layer = 2
    body.collision_mask = 1
    body.floor_snap_length = 0.4
    body.floor_max_angle = 0.9
    var shape := CapsuleShape3D.new()
    shape.radius = 0.32
    shape.height = 1.78
    var collision := CollisionShape3D.new()
    collision.name = "CollisionShape3D"
    collision.shape = shape
    collision.position.y = 0.89
    body.add_child(collision)
    var head := Node3D.new()
    head.name = "Head"
    head.position.y = 1.66
    body.add_child(head)
    var camera := Camera3D.new()
    camera.name = "Camera3D"
    camera.fov = 78.0
    head.add_child(camera)
    var light := SpotLight3D.new()
    light.name = "Flashlight"
    light.visible = false
    head.add_child(light)
    world.add_child(body)
    return body

func reset_player(mobility: float) -> bool:
    Input.action_release("ashfall_forward")
    player.mobility_scale = mobility
    player.spawn_position = Vector3(0, 0.02, 1.5)
    player.spawn_yaw = 0.0
    player.reset_arrival()
    await frames(25)
    noise_events = 0
    landing_events = 0
    return player.is_on_floor() and absf(player.position.y) < 0.05

func walk_until(z_target: float) -> Dictionary:
    var max_eye_delta := 0.0
    var prev_eye: float = player.head.global_position.y
    var airborne := 0
    var elapsed := 0
    var opposing := {}
    Input.action_press("ashfall_forward")
    for i in range(TICKS):
        await physics_frame
        elapsed += 1
        var eye: float = player.head.global_position.y
        max_eye_delta = maxf(max_eye_delta, absf(eye - prev_eye))
        prev_eye = eye
        if not player.is_on_floor():
            airborne += 1
        for index in range(player.get_slide_collision_count()):
            var hit := player.get_slide_collision(index)
            var normal := hit.get_normal()
            if normal.y < cos(player.floor_max_angle) and normal.z > 0.1:
                var collider := hit.get_collider() as Node
                var key := str(collider.get_path()) if is_instance_valid(collider) else "unknown"
                if not opposing.has(key):
                    opposing[key] = {"count": 0, "normal": str(normal), "position": str(hit.get_position())}
                opposing[key]["count"] += 1
        if player.position.z <= z_target:
            break
    Input.action_release("ashfall_forward")
    var released := player.position
    await frames(20)
    return {"ticks":elapsed,"released":str(released),"stopped":str(player.position),"crossed_target_while_input":released.z <= z_target,
        "grounded":player.is_on_floor(),"airborne_ticks":airborne,
        "max_eye_delta_m":max_eye_delta,"landing_signals":landing_events,"noise_signals":noise_events,
        "opposing_contacts":opposing}

func _run() -> void:
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE", "1")
    world = Node3D.new()
    root.add_child(world)
    box(world, Vector3(0,-0.5,0), Vector3(10,1,20))
    player = build_player()
    player.landed.connect(func(_impact: float): landing_events += 1)
    player.noise_made.connect(func(_at: Vector3, _radius: float): noise_events += 1)
    var invalid: Array[String] = []
    # Positive and negative controls ensure that input and collisions are live.
    if not await reset_player(1.0):
        invalid.append("flat control did not start grounded")
    var flat := await walk_until(-0.5)
    if player.position.z > -0.5:
        invalid.append("flat control did not advance")
    var wall := Node3D.new()
    world.add_child(wall)
    var control_body := box(wall, Vector3(0,1,-0.25), Vector3(4,2,0.5))
    control_body.name = "BlockingWall"
    if not await reset_player(1.0):
        invalid.append("wall control did not start grounded")
    var blocked := await walk_until(-0.5)
    var saw_wall := false
    for path in blocked.opposing_contacts:
        saw_wall = saw_wall or str(path).ends_with("/BlockingWall")
    if player.position.z < -0.2 or not player.is_on_floor() or not saw_wall:
        invalid.append("wall control failed to block")
    wall.queue_free()
    await process_frame
    print("STAIR_CONTROLS: ", JSON.stringify({"flat":flat,"wall":blocked,"errors":invalid}))
    var outcomes: Array = []
    var climb_failures: Array[String] = []
    for spec in [[0.14,0.60],[0.20,0.32],[0.28,0.32]]:
        var rise := float(spec[0])
        var tread := float(spec[1])
        var steps := Node3D.new()
        world.add_child(steps)
        for i in range(5):
            var height := rise * float(i+1)
            box(steps, Vector3(0,height*0.5,-(float(i)+0.5)*tread), Vector3(4,height,tread))
        box(steps, Vector3(0,rise*2.5,-5.0*tread-1.0), Vector3(4,rise*5.0,2.0))
        await physics_frame
        for mobility in [1.0,0.91,0.82]:
            if not await reset_player(mobility):
                invalid.append("flight start did not settle")
            var target := -5.0*tread-0.3
            var result := await walk_until(target)
            result["rise_m"] = rise
            result["tread_m"] = tread
            result["mobility_scale"] = mobility
            result["reached_top"] = result.crossed_target_while_input and player.position.z <= target and absf(player.position.y - 5.0*rise) < 0.05 and player.is_on_floor()
            if not result.reached_top or result.landing_signals > 0 or result.noise_signals > 0:
                climb_failures.append("rise %.2f m / tread %.2f m, mobility %.2f" % [rise,tread,mobility])
            outcomes.append(result)
            print("STAIR_TRIAL: ", JSON.stringify(result))
        steps.queue_free()
        await process_frame
        await physics_frame
    var require_climb := OS.get_cmdline_user_args().has("--require-climb")
    print("STAIR_SUMMARY: ", JSON.stringify({"godot":Engine.get_version_info(),"physics_ticks_per_second":Engine.physics_ticks_per_second,"protocol_requires_fixed_fps":60,"outcomes":outcomes.size(),"invalid":invalid,"require_climb":require_climb,"climb_failures":climb_failures}))
    world.queue_free()
    await process_frame
    quit(0 if invalid.is_empty() and (not require_climb or climb_failures.is_empty()) else 1)
