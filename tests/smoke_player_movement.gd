extends SceneTree
## Headless acceptance for the exploration movement controller. Builds a tiny
## world in code (floor, curb, tall wall, low ceiling) and drives the real
## controller through input actions. Needs no imported assets.
## Run: ASHFALL_HEADLESS_ACCEPTANCE=1 godot --headless --fixed-fps 60 \
##      --path . --script res://tests/smoke_player_movement.gd
const PLAYER_SCRIPT = preload("res://scripts/levels/exploration_player.gd")
const BRAIN = preload("res://scripts/levels/crossroads_threat_brain.gd")
const RULES = preload("res://scripts/levels/crossroads_run_rules.gd")
var failures: Array[String] = []
var checks := 0
var player: CharacterBody3D
var noises: Array = []
var landings: Array = []
var stagger_at_landing: Array = []
var resets := 0

func _initialize() -> void:
    call_deferred("_run")

func check(value: bool,why: String) -> void:
    checks += 1
    if not value:
        failures.append(why)

func _frames(count: int) -> void:
    for i in range(count):
        await physics_frame

func _box(parent: Node3D,at: Vector3,size: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    body.add_child(hit)
    body.position = at
    parent.add_child(body)
    return body

func _build_world() -> Node3D:
    var world := Node3D.new()
    root.add_child(world)
    _box(world,Vector3(0,-0.5,0),Vector3(80,1,80))      # floor, top at y=0
    _box(world,Vector3(0,0.1,-8),Vector3(6,0.2,2))      # 0.2 m curb, z -9..-7
    for spec in [[-12.0,0.14],[10.0,0.28],[-20.0,0.35]]:   # more curbs, x, height
        _box(world,Vector3(spec[0],float(spec[1]) * 0.5,-8),Vector3(4,spec[1],2))
    _box(world,Vector3(0,1.0,-14),Vector3(6,2,0.5))     # tall wall, face at z=-13.75
    _box(world,Vector3(20,1.55,0),Vector3(4,0.3,4))     # low slab, underside at 1.4
    return world

func _build_player(world: Node3D) -> CharacterBody3D:
    var body := CharacterBody3D.new()
    body.set_script(PLAYER_SCRIPT)
    body.collision_layer = 2
    body.collision_mask = 1
    body.floor_snap_length = 0.4
    var hit := CollisionShape3D.new()
    hit.name = "CollisionShape3D"
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.32
    capsule.height = 1.78
    hit.shape = capsule
    hit.position = Vector3(0,0.89,0)
    body.add_child(hit)
    var head := Node3D.new()
    head.name = "Head"
    head.position = Vector3(0,1.66,0)
    body.add_child(head)
    var cam := Camera3D.new()
    cam.name = "Camera3D"
    cam.fov = 78.0
    head.add_child(cam)
    var light := SpotLight3D.new()
    light.name = "Flashlight"
    light.position = Vector3(0.16,-0.12,-0.12)
    light.visible = false
    head.add_child(light)
    body.position = Vector3(0,1.5,0)   # spawns in the air: the drop must be silent
    world.add_child(body)
    return body

func _release_all() -> void:
    for action in ["ashfall_forward","ashfall_back","ashfall_left","ashfall_right","ashfall_sprint","ashfall_jump","ashfall_crouch"]:
        Input.action_release(action)

func _place(at: Vector3,yaw: float = 0.0) -> void:
    _release_all()
    player.spawn_position = at
    player.spawn_yaw = yaw
    player.reset_arrival()
    noises.clear()
    landings.clear()
    stagger_at_landing.clear()
    await _frames(20)

func _flat_speed() -> float:
    var v := player.get_real_velocity()
    return Vector2(v.x,v.z).length()

func _tap_jump() -> void:
    Input.action_press("ashfall_jump")
    await _frames(3)
    Input.action_release("ashfall_jump")

func _apex_after_jump(frames: int) -> float:
    var apex := player.position.y
    await _tap_jump()
    for i in range(frames):
        await physics_frame
        apex = maxf(apex,player.position.y)
    return apex

# Pairs on either side of each limit catch fixes that simply raise the
# step height, force the body through ceilings or treat every wall as floor.
func _check_traversal_limits(world: Node3D) -> void:
    for degrees in [52,53,54]:
        var tilt := Basis(Vector3.RIGHT,deg_to_rad(degrees))
        var centre := Vector3(6,0,16) + tilt * Vector3(0,-0.1,-3)
        var slope := _box(world,centre,Vector3(4,0.2,6))
        slope.basis = tilt
        await _place(Vector3(6,0.02,17.5))
        Input.action_press("ashfall_forward")
        await _frames(85)
        _release_all()
        if degrees == 52:
            check(player.position.z < 15.0 and player.position.y > 1.0 and player.is_on_floor(),"Stalled on the 52° slope")
        else:
            check(player.position.z > 16.0 and player.position.y < 0.05,"Walked up the %d° slope" % degrees)
        slope.queue_free()

    # Lintels allow or deny the standing capsule by one centimetre.
    for spec in [[0.29,0.0,true],[0.30,0.0,false],[0.20,1.99,true],[0.20,1.97,false]]:
        var height := float(spec[0])
        var lintel := float(spec[1])
        var step := _box(world,Vector3(6,height*0.5,13),Vector3(4,height,6))
        if lintel > 0.0:
            _box(step,Vector3(0,lintel+0.1-height*0.5,3),Vector3(4,0.2,6))
        await _place(Vector3(6,0.02,17.5))
        Input.action_press("ashfall_forward")
        var peak := 0.0
        for tick in 65:
            var eye: float = player.head.global_position.y
            await physics_frame
            peak = maxf(peak,absf(player.head.global_position.y-eye))
        _release_all()
        var detail := "%.2f m curb with %.2f m lintel" % [height,lintel]
        if spec[2]:
            check(player.position.z < 15.0 and absf(player.position.y-height) < 0.03,"Blocked at "+detail)
        else:
            check(player.position.z > 16.0 and player.position.y < 0.05,"Forced past "+detail)
        check(peak < 0.08,"Camera popped at "+detail)
        step.queue_free()

    for height in [0.28,0.35]:
        var drop := _box(world,Vector3(6,height*0.5,13),Vector3(4,height,6))
        await _place(Vector3(6,height+0.02,14.5),PI)
        Input.action_press("ashfall_forward")
        var airborne := false
        for tick in 65:
            await physics_frame
            airborne = airborne or not player.is_on_floor()
        _release_all()
        check(player.position.z > 17.0 and player.position.y < 0.03,"Stuck descending %.2f m" % height)
        check(airborne == (height > 0.29),"Incorrect ground contact descending %.2f m" % height)
        drop.queue_free()

    # Unlike the lab's compound collision body, these risers are independent.
    for i in 5:
        var rise := (i+1)*0.28
        var depth := 4.0 if i == 4 else 0.32
        _box(world,Vector3(6,rise*0.5,16-i*0.32-depth*0.5),Vector3(12,rise,depth))
    await _place(Vector3(6,0.02,17.5))
    Input.action_press("ashfall_forward")
    await _frames(100)
    _release_all()
    check(player.position.z < 14.5 and absf(player.position.y-1.40) < 0.03,"Stalled on separate 28 × 32 cm treads")

    # Approach at an angle, let go partway up and resume with a 4 kg pack.
    # The first wall contact can cancel forward speed while leaving strafe intact.
    player.mobility_scale = RULES.mobility(4000)
    await _place(Vector3(6,0.02,17.5),0.66)
    Input.action_press("ashfall_forward")
    for tick in 90:
        await physics_frame
        if player.position.z < 15.98:
            break
    _release_all()
    await _frames(25)
    var resting := player.position
    await _frames(20)
    check(resting.y > 0.25 and player.position.distance_to(resting) < 0.02,"Slid while stopped on a stair lip")
    Input.action_press("ashfall_forward")
    for tick in 115:
        await physics_frame
        if player.position.z < 14.25:
            break
    _release_all()
    check(player.position.z < 14.25 and absf(player.position.y-1.40) < 0.03,"Could not restart diagonal stair climb")
    player.mobility_scale = 1.0

func _check_world_edges(world: Node3D) -> void:
    for side in [-1.0,1.0]:
        var corner := Vector3(690.0,0,735.0)*float(side)
        _box(world,corner-Vector3.UP*0.5,Vector3(12,1,12))
        await _place(corner-Vector3(0.5,0,0.5)*float(side)+Vector3.UP*0.02)
        var before := resets
        var outward_x := "ashfall_right" if side>0 else "ashfall_left"
        var outward_z := "ashfall_back" if side>0 else "ashfall_forward"
        Input.action_press(outward_x)
        await _frames(32)
        check(absf(player.position.x-corner.x)<0.01 and absf(player.velocity.x)<0.01,"Player crossed the east/west limit")
        Input.action_press(outward_z)
        await _frames(38)
        check(player.position.distance_to(corner)<0.03,"Could not slide along the edge into the corner")
        _release_all()
        Input.action_press("ashfall_left" if side>0 else "ashfall_right")
        Input.action_press("ashfall_forward" if side>0 else "ashfall_back")
        await _frames(30)
        _release_all()
        await _frames(15)
        var safe := player.position
        check(absf(safe.x)<689.5 and absf(safe.z)<734.5,"Could not leave the corner")
        player.stamina = 20.0
        player.position.y = -25.0
        await _frames(4)
        check(player.position.distance_to(safe)<0.05 and player.is_on_floor(),"Fall recovery lost the last grounded position")
        check(resets==before and player.stamina<25.0,"World safety triggered an arrival reset or stamina refill")

func _run() -> void:
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    var world := _build_world()
    player = _build_player(world)
    player.noise_made.connect(func(_at: Vector3,radius: float): noises.append(radius))
    player.landed.connect(func(impact: float):
        landings.append(impact)
        stagger_at_landing.append(player.stagger_time))
    player.arrival_reset.connect(func(): resets += 1)
    await _frames(45)
    # --- Spawn drop settles silently -------------------------------------
    check(player.is_on_floor() and absf(player.position.y) < 0.03,"Player did not settle on the floor")
    check(noises.is_empty() and landings.is_empty(),"Spawn drop was not silent")
    check(player.get("crouched") == false and player.get("sprinting") == false,"Public crouched/sprinting names changed")
    # --- Walk, sprint, stamina -------------------------------------------
    await _place(Vector3(0,0.02,2))
    Input.action_press("ashfall_forward")
    await _frames(45)
    check(absf(_flat_speed() - 3.4) < 0.15,"Walk speed off target: %.2f" % _flat_speed())
    check(player.position.z < 1.0,"Forward walk did not advance")
    Input.action_press("ashfall_sprint")
    await _frames(30)
    check(player.sprinting and absf(_flat_speed() - 5.6) < 0.2,"Sprint did not reach speed: %.2f" % _flat_speed())
    check(player.stamina < 95.0,"Sprint did not drain stamina")
    _release_all()
    var spent: float = player.stamina
    await _frames(30)
    check(player.stamina <= spent + 0.01,"Stamina recovered before the regen delay")
    await _frames(70)
    check(player.stamina > spent + 3.0,"Stamina did not recover after the delay")
    # --- V2.1 momentum and reversal --------------------------------------
    await _place(Vector3(0,0.02,6))
    Input.action_press("ashfall_forward")
    await _frames(4)
    var unloaded_start := _flat_speed()
    check(unloaded_start > 0.1 and unloaded_start < 2.0,"Walk acceleration must be progressive")
    await _frames(30)
    Input.action_release("ashfall_forward")
    Input.action_press("ashfall_back")
    await _frames(3)
    check(player.velocity.z < -0.1,"Direction reversal skipped braking")
    await _frames(35)
    check(player.velocity.z > 3.0,"Direction reversal did not recover walk speed")
    _release_all()
    await _frames(3)
    check(_flat_speed() > 0.1,"Stopping lost all momentum immediately")
    await _frames(20)
    check(_flat_speed() < 0.05,"Stopping failed to settle")
    # Loaded starts must retain the same progressive response at a lower rate.
    await _place(Vector3(0,0.02,6))
    player.mobility_scale = 0.82
    Input.action_press("ashfall_forward")
    await _frames(4)
    check(_flat_speed() > 0.1 and _flat_speed() < unloaded_start - 0.1,"Burden did not reduce initial acceleration")
    _release_all()
    player.mobility_scale = 1.0
    # Gait transitions must be progressive without changing steady-state speeds.
    await _place(Vector3(0,0.02,6))
    Input.action_press("ashfall_forward")
    await _frames(30)
    Input.action_press("ashfall_sprint")
    await _frames(5)
    check(_flat_speed() > 3.4 and _flat_speed() < 5.5,"Sprint acceleration was not progressive")
    await _frames(25)
    check(absf(_flat_speed() - 5.6) < 0.2,"Sprint transition failed to settle")
    Input.action_release("ashfall_sprint")
    await _frames(5)
    check(_flat_speed() > 3.5 and _flat_speed() < 5.6,"Sprint release did not decelerate progressively")
    await _frames(20)
    check(absf(_flat_speed() - 3.4) < 0.15,"Sprint release failed to settle at walk")
    check(player.set_crouched(true),"Could not crouch during a gait transition")
    await _frames(3)
    check(_flat_speed() > 1.65 and _flat_speed() < 3.4,"Crouch transition skipped deceleration")
    await _frames(20)
    check(absf(_flat_speed() - 1.65) < 0.12,"Crouch transition failed to settle")
    _release_all()
    # --- Sprint only counts as sprint when it is one ---------------------
    for dir in ["ashfall_back","ashfall_left"]:
        await _place(Vector3(0,0.02,2))
        Input.action_press(dir)
        Input.action_press("ashfall_sprint")
        await _frames(30)
        check(not player.sprinting and player.stamina > 99.9,"Sprinting counted for " + dir)
    await _place(Vector3(0,0.02,-12.5))
    Input.action_press("ashfall_forward")
    Input.action_press("ashfall_sprint")
    await _frames(90)
    check(player.position.z > -13.5,"Player passed through the wall")
    check(not player.sprinting and player.stamina > 95.0,"Pushing into a wall still burned stamina (%.1f)" % player.stamina)
    # --- Crouch, ceiling --------------------------------------------------
    await _place(Vector3(20,0.02,6))
    check(player.set_crouched(true) and player.crouched and absf(player.capsule.height - 1.14) < 0.01,"Crouch failed")
    Input.action_press("ashfall_forward")
    await _frames(45)
    check(absf(_flat_speed() - 1.65) < 0.12,"Crouch speed off target: %.2f" % _flat_speed())
    _release_all()
    player.position = Vector3(20,0.02,0)
    await _frames(10)
    check(not player.set_crouched(false) and player.crouched,"Stood up inside a low ceiling")
    player.position = Vector3(20,0.02,6)
    await _frames(10)
    check(player.set_crouched(false) and absf(player.capsule.height - 1.78) < 0.01,"Could not stand in the open")
    # --- Step-up is smooth, tall walls still block -----------------------
    await _place(Vector3(0,0.02,-5))
    Input.action_press("ashfall_forward")
    var previous: float = player.head.global_position.y
    var biggest := 0.0
    var biggest_drop := 0.0
    for i in range(50):
        await physics_frame
        var now: float = player.head.global_position.y
        biggest = maxf(biggest,absf(now - previous))
        biggest_drop = maxf(biggest_drop,previous - now)
        previous = now
    _release_all()
    check(absf(player.position.y - 0.2) < 0.03 and player.is_on_floor(),"Did not climb the curb (y=%.3f)" % player.position.y)
    check(biggest < 0.08,"Camera popped %.3f m on the step" % biggest)
    check(biggest_drop < 0.02,"Camera lurched down %.3f m climbing a step" % biggest_drop)
    await _place(Vector3(0,0.02,-11))
    Input.action_press("ashfall_forward")
    await _frames(90)
    check(player.position.y < 0.05 and player.position.z > -13.5,"Climbed or crossed a 2 m wall")
    for spec in [[-12.0,0.14,true],[10.0,0.28,true],[-20.0,0.35,false]]:
        await _place(Vector3(spec[0],0.02,-5))
        Input.action_press("ashfall_forward")
        await _frames(50)
        _release_all()
        if spec[2]:
            check(absf(player.position.y - float(spec[1])) < 0.03 and player.position.z < -7.0,"Did not climb a %.2f m step (y=%.3f z=%.2f)" % [spec[1],player.position.y,player.position.z])
        else:
            check(player.position.y < 0.05 and player.position.z > -6.9,"Climbed a %.2f m step, over STEP_HEIGHT" % spec[1])
    await _check_traversal_limits(world)
    # --- Jump -------------------------------------------------------------
    await _place(Vector3(0,0.02,2))
    var before: float = player.stamina
    var apex := await _apex_after_jump(40)
    check(apex > 0.42 and apex < 0.52,"Jump apex off target: %.3f" % apex)
    check(absf((before - player.stamina) - 9.0) < 0.6,"Jump stamina cost off: %.2f" % (before - player.stamina))
    await _frames(30)
    check(landings.size() == 1 and absf(float(landings[0]) - 4.16) < 0.5,"Jump landing impact wrong: %s" % str(landings))
    check(noises.size() == 1 and float(noises[0]) >= BRAIN.WALK_HEARING and float(noises[0]) < 20.0,"Jump landing noise wrong: %s" % str(noises))
    check(float(stagger_at_landing[0]) > 0.1,"Landing did not stagger")
    # --- Jump rules -------------------------------------------------------
    await _place(Vector3(0,0.02,2))
    player.set_crouched(true)
    await _tap_jump()
    await _frames(20)
    check(player.is_on_floor() and player.position.y < 0.05 and not player.crouched,"Space while crouched should only stand up")
    await _place(Vector3(0,0.02,2))
    player.stamina = 0.0
    player.exhausted = true
    await _tap_jump()
    await _frames(20)
    check(player.position.y < 0.05,"Jumped while exhausted")
    # --- Weight is felt ---------------------------------------------------
    await _place(Vector3(0,0.02,2))
    player.mobility_scale = 0.82
    var loaded_apex := await _apex_after_jump(40)
    check(loaded_apex > 0.31 and loaded_apex < 0.41,"Loaded jump apex off target: %.3f" % loaded_apex)
    await _place(Vector3(0,0.02,2))
    Input.action_press("ashfall_forward")
    await _frames(45)
    check(absf(_flat_speed() - 3.4 * 0.82) < 0.15,"Loaded walk speed off: %.2f" % _flat_speed())
    player.mobility_scale = 1.0
    # --- Momentum carries through a sprint jump --------------------------
    await _place(Vector3(0,0.02,5))
    Input.action_press("ashfall_forward")
    Input.action_press("ashfall_sprint")
    await _frames(40)
    await _tap_jump()
    await _frames(5)
    check(not player.is_on_floor() and not player.sprinting,"Sprint jump did not leave the ground")
    check(_flat_speed() > 5.2,"Sprint jump lost momentum: %.2f" % _flat_speed())
    _release_all()
    await _frames(40)
    # --- Hard landing -----------------------------------------------------
    await _place(Vector3(0,0.02,6))
    player.position.y = 3.0
    player.velocity = Vector3.ZERO
    var lowest := 99.0
    for i in range(60):
        await physics_frame
        lowest = minf(lowest,player.head.position.y)
    check(landings.size() == 1 and float(landings[0]) > 9.5,"Drop landing impact wrong: %s" % str(landings))
    check(noises.size() == 1 and float(noises[0]) > BRAIN.SPRINT_HEARING,"Hard landing should be louder than a sprint")
    check(float(stagger_at_landing[0]) > 0.45,"Hard landing stagger too short")
    check(player.stamina < 90.0,"Hard landing cost no stamina")
    check(lowest < player.STAND_EYE - 0.05,"No landing dip on the camera")
    # --- Teleports stay silent -------------------------------------------
    player.spawn_position = Vector3(0,2.5,0)
    player.reset_arrival()
    noises.clear()
    landings.clear()
    await _frames(60)
    check(player.is_on_floor() and landings.is_empty() and noises.is_empty() and player.stagger_time == 0.0,"Arrival reset drop was not silent")
    # --- Camera and light -------------------------------------------------
    await _place(Vector3(0,0.02,2))
    var still_low := 9.0
    var still_high := -9.0
    for i in range(40):
        await physics_frame
        still_low = minf(still_low,player.camera.position.y)
        still_high = maxf(still_high,player.camera.position.y)
    Input.action_press("ashfall_forward")
    await _frames(20)
    var walk_low := 9.0
    var walk_high := -9.0
    for i in range(50):
        await physics_frame
        walk_low = minf(walk_low,player.camera.position.y)
        walk_high = maxf(walk_high,player.camera.position.y)
    _release_all()
    check(still_high - still_low < 0.005,"Idle camera moves too much")
    check(walk_high - walk_low > 0.008 and walk_high - walk_low < 0.04,"Walk bob out of range: %.4f" % (walk_high - walk_low))
    await _place(Vector3(0,0.02,2))
    player.set("_look_lag",Vector2(0.1,0.06))
    await _frames(1)
    check(player.flashlight.rotation.y > 0.03 and player.flashlight.rotation.x > 0.01,"Flashlight did not lag the look")
    await _frames(100)
    check(absf(player.flashlight.rotation.y) < 0.01 and absf(player.flashlight.rotation.x) < 0.01,"Flashlight did not settle")
    await _place(Vector3(0,0.02,5))
    player.camera.fov = 90.0
    await _frames(10)
    check(absf(player.camera.fov - 90.0) < 0.3,"Camera FOV option was overwritten: %.2f" % player.camera.fov)
    Input.action_press("ashfall_forward")
    Input.action_press("ashfall_sprint")
    await _frames(45)
    check(player.camera.fov > 92.0,"No sprint FOV kick on top of the option: %.2f" % player.camera.fov)
    _release_all()
    await _frames(90)
    check(absf(player.camera.fov - 90.0) < 0.4,"FOV did not return to the option value: %.2f" % player.camera.fov)
    # --- The contract smoke_crossroads.gd relies on ----------------------
    await _place(Vector3(0,0.02,6))
    var start_z: float = player.position.z
    Input.action_press("ashfall_forward")
    Input.action_press("ashfall_sprint")
    await _frames(36)
    _release_all()
    check(player.position.z < start_z - 0.5 and player.stamina < 99.0,"Level-smoke sprint contract broke")
    player.toggle_flashlight()
    check(player.flashlight.visible,"Flashlight did not activate")
    player.toggle_flashlight()
    check(not player.flashlight.visible,"Flashlight did not deactivate")
    player.position = Vector3(5,0.02,5)
    player.reset_arrival()
    await _frames(20)
    check(player.position.distance_to(player.spawn_position) < 0.25,"Arrival reset did not return to spawn")
    # Carried weight makes sprinting cost more (sprint_cost_scale, set by the expedition).
    var drains: Array[float] = []
    for scale in [1.0,1.35]:
        await _place(Vector3(0,0.02,6))
        player.sprint_cost_scale = scale
        Input.action_press("ashfall_forward")
        Input.action_press("ashfall_sprint")
        await _frames(30)
        _release_all()
        drains.append(100.0 - player.stamina)
    player.sprint_cost_scale = 1.0
    check(drains[0] > 5.0 and drains[1] / drains[0] > 1.25 and drains[1] / drains[0] < 1.45,"Sprint cost did not scale with load: %s" % str(drains))
    # D10 paired runs on the same physical course and identical input.
    var d10_start := failures.size()
    var recovery_gains: Array[float] = []
    for scale in [RULES.stamina_recovery(100,100,100),RULES.stamina_recovery(0,0,10)]:
        await _place(Vector3(0,0.02,6))
        player.stamina_recovery_scale = scale
        player.stamina = 10.0
        await _frames(60)
        recovery_gains.append(player.stamina-10.0)
    check(recovery_gains[0]>0.0 and absf(recovery_gains[1]/maxf(recovery_gains[0],0.001)-0.70)<0.04,"D10 condition recovery remains bounded and slower")
    await _place(Vector3(0,0.02,6))
    player.stamina_recovery_scale = RULES.stamina_recovery(0,0,10)
    player.stamina = 0.0
    player.exhausted = true
    Input.action_press("ashfall_forward")
    await _frames(45)
    check(player.position.z<5.0 and player.is_on_floor(),"D10 depleted player can still retreat on foot")
    _release_all()
    player.stamina_recovery_scale = 1.0
    if failures.size()==d10_start:
        print("AF03_D10_MOVEMENT: PASS")
    # --- Locks, resets, bounds -------------------------------------------
    await _place(Vector3(0,0.02,2))
    player.controls_locked = true
    Input.action_press("ashfall_forward")
    await _frames(30)
    check(absf(player.position.z - 2.0) < 0.05,"Locked controls still moved the player")
    player.controls_locked = false
    _release_all()
    player.stamina = 10.0
    player.set_crouched(true)
    var resets_before := resets
    player.reset_arrival()
    check(player.stamina == 100.0 and not player.crouched and absf(player.capsule.height - 1.78) < 0.01 and resets == resets_before + 1,"Arrival reset incomplete")
    await _frames(20)
    player.position = Vector3(800,0,0)
    await _frames(3)
    check(player.position.distance_to(player.spawn_position)<1.0 and resets==resets_before+1,"Invalid displacement abandoned the trip")
    await _check_world_edges(world)
    check(is_equal_approx(player.noise_radius(),BRAIN.WALK_HEARING) and is_equal_approx(player.stride_length(),0.91),"Noise/stride helpers wrong")
    # Preferences must change input and presentation without bypassing movement rules.
    await _place(Vector3(0,0.02,6))
    var options := PLAYER_SCRIPT.OPTIONS.new()
    options.assign_values({"key_look":true,"key_speed":90.0,"toggle_sprint":true,
        "hold_crouch":true,"auto_walk":true,"sprint_fov":0.0,"fov":80.0,"head_bob":0.0,
        "camera_roll":0.0,"landing_dip":0.0,"breathing":0.0,"light_sway":0.0})
    player.apply_preferences(options)
    Input.action_press("ashfall_walk")
    await _frames(3)
    Input.action_release("ashfall_walk")
    Input.action_press("ashfall_sprint")
    await _frames(3)
    Input.action_release("ashfall_sprint")
    await _frames(24)
    check(player.position.z<5.0 and player.sprinting and player.stamina<100.0,"Toggle sprint or auto-walk lost physical movement costs")
    player._update_view(0.016)
    player._update_light(0.016)
    check(player.camera.position.is_zero_approx() and player.camera.rotation.is_zero_approx() and player.flashlight.rotation.is_zero_approx()
        and is_equal_approx(player.camera.fov,80.0),"Steady view left residual view or light motion")
    player.controls_locked = true
    await _frames(18)
    player.controls_locked = false
    await _frames(3)
    check(not player.sprinting and _flat_speed()<0.05,"Latched motion resumed after a menu")
    Input.action_press("ashfall_crouch")
    await _frames(3)
    check(player.crouched,"Hold-to-crouch did not lower the player")
    Input.action_release("ashfall_crouch")
    await _frames(3)
    check(not player.crouched,"Releasing crouch did not stand the player")
    var initial_yaw := player.rotation.y
    Input.action_press("ashfall_look_left")
    await _frames(20)
    Input.action_release("ashfall_look_left")
    check(player.rotation.y>initial_yaw+0.3,"Keyboard turning did not reach the player")
    options.gamepad = true
    options.swap_sticks = true
    options.pad_invert_x = true
    options.apply_global(root)
    var axis := InputEventJoypadMotion.new()
    axis.device = 0
    axis.axis = JOY_AXIS_LEFT_X
    axis.axis_value = 0.1
    check(axis.is_action("ashfall_view_right"),"Swapped sticks did not update the input map")
    initial_yaw = player.rotation.y
    Input.parse_input_event(axis)
    await _frames(5)
    check(is_equal_approx(initial_yaw,player.rotation.y),"Dead zone allowed stick drift")
    axis.axis_value = 0.9
    Input.parse_input_event(axis)
    await _frames(12)
    check(player.rotation.y>initial_yaw+0.15,"Inverted gamepad look did not rotate the view")
    axis.axis_value = 0.0
    Input.parse_input_event(axis)
    options.assign_values({})
    options.apply_global(root)
    check(not axis.is_action("ashfall_view_right"),"Gamepad input remained active after disabling")
    # Release test-owned nodes before engine shutdown.
    _release_all()
    world.queue_free()
    await _frames(3)
    print("ASHFALL_MOVEMENT_ACCEPTANCE: ",checks - failures.size(),"/",checks," passed")
    for failure in failures:
        push_error(failure)
    call_deferred("quit",0 if failures.is_empty() else 1)
