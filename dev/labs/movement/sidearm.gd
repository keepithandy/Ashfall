extends Node3D
## Optional 1911 for the movement course. The field player still owns locomotion.
signal carried(armed: bool)
const Player = preload("res://dev/labs/movement/movement_player.gd")
const Feedback = preload("res://scripts/levels/stride_feedback.gd")
const Motion = preload("res://scripts/firearms/pistol_motion.gd")
const HUD = preload("res://dev/shared/lab_hud.gd")
const Reticle = preload("res://dev/labs/movement/reticle.gd")
const Guns = preload("res://dev/labs/guns/guns.gd")
const Sound = Guns.Sound
const SPEC := Guns.LOADOUT[Guns.PISTOL]
const RECOVERY := 0.24
const CONTROLS := "LMB   Fire     RMB   Aim     R   Reload     F   Light     Shift   Sprint     J   Jog     C   Crouch     Tab   Next     P   Pack     Backspace   Retry     Esc   Cursor"

var player: Player
var table_gun: Node3D
var hud: HUD
var reticle := Reticle.new()
var sight := Camera3D.new()
var pivot := Node3D.new()
var hands := Guns.Viewmodel.new()
var sound := Sound.new()
var held := false
var ammo: int = SPEC.capacity
var raised := 0.0
var aim := 0.0
var reload_t := 0.0
var recovery := 0.0
var _motion := Motion.new()
var _carry := 0.0
var _light_requested := false
var _last_reload := 0.0
var _step := 1.0 / 60.0
var _jog_carry := false
var marks: Array[MeshInstance3D] = []
var _gear: Node3D
var _controls: String
var _rest: Transform3D
var _press := false
var _aiming := false
var _cooldown := 0.0
var _bloom := 0.0
var _kick := 0.0
var _recoil := Vector2.ZERO
var _rng := RandomNumberGenerator.new()

func setup(actor: Player, item: Node3D, overlay: HUD, controls: String) -> void:
    player = actor
    table_gun = item
    hud = overlay
    _controls = controls
    _gear = player.head.get_node("WalkingGear")
    process_priority = player.process_priority + 1
    process_physics_priority = player.process_physics_priority + 1
    hud.add_child(reticle)
    add_child(sound)
    sight.name = "PistolSight"
    sight.near = 0.018
    sight.far = player.camera.far
    player.camera.add_child(sight)
    sight.add_child(pivot)
    hands.pistol_only = true
    pivot.hide()
    pivot.add_child(hands)
    _rest = Feedback.carry_pose(Transform3D(Basis.IDENTITY, player._flash_base), 1.0)
    player.control_suspended.connect(_release)
    player.arrival_reset.connect(_reset)
    player.landed.connect(_motion.land)

func _release() -> void:
    _press = false
    _aiming = false

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        _release()

func _reset() -> void:
    _release()
    _recoil = Vector2.ZERO
    sight.rotation = Vector3.ZERO
    aim = 0.0
    reload_t = 0.0
    recovery = 0.0
    _carry = 0.0
    _motion.reset()
    raised = 0.0
    _last_reload = 0.0
    _light_requested = false
    hands.high_carry = 0.0
    _jog_carry = false
    _bloom = 0.0
    _kick = 0.0
    _cooldown = 0.0
    hands.equip(Guns.PISTOL)
    player.look_scale = player.preferences.sensitivity

func _near_table() -> bool:
    if player.sprinting or aim > 0.0 or reload_t > 0.0 or _stowing():
        return false
    var cam := get_viewport().get_camera_3d()
    var delta := table_gun.global_position - cam.global_position
    # Reachable from the 10 m starting position. Look back at the table to return it.
    return delta.length() <= 3.2 and -cam.global_basis.z.dot(delta.normalized()) > (0.9 if held else 0.65)

func _interact() -> void:
    held = not held
    carried.emit(held)
    _release()
    if held and player.flashlight.visible:
        player.toggle_flashlight()
    sound.play(Sound.CLOTH, -11)
    _sync_hands()

func _stowing() -> bool:
    return player.pistol_equipped and (not held or _light_requested)

func _sync_hands() -> void:
    # Let the hand clear the screen before the table or torch takes over.
    if _stowing() and raised > 0.0:
        return
    if _light_requested:
        _light_requested = false
        if held and not player.flashlight.visible:
            player.toggle_flashlight()
    table_gun.visible = not held
    var draw := held and not player.flashlight.visible and not _gear.visible
    if player.pistol_equipped == draw:
        return
    player.pistol_equipped = draw
    pivot.visible = draw
    reticle.radius = 0.0
    reticle.queue_redraw()
    hud.set_controls(CONTROLS if draw else _controls)
    _reset()
    if draw:
        player._zoom_held = false
        sight.fov = player.camera.fov
        sight.make_current()
    else:
        player.camera.make_current()

func _ready_for_shot() -> bool:
    return not _stowing() and raised == 1.0 and recovery == 0.0 and _carry == 0.0 and reload_t == 0.0 \
        and player.is_on_floor() and not player.sprinting

func _input(event: InputEvent) -> void:
    if not player.field_input_active():
        _release()
        return
    if event.is_action_pressed("ashfall_interact") and _near_table():
        _interact()
    elif not player.pistol_equipped:
        return
    elif event.is_action_pressed("ashfall_flashlight") and held:
        _release()
        _light_requested = not _light_requested
    elif event is InputEventMouseButton:
        match event.button_index:
            MOUSE_BUTTON_LEFT:
                # Check both now and after movement. A click in the last
                # blocked frame must not fire when recovery expires next tick.
                if event.pressed and _ready_for_shot():
                    _press = true
            MOUSE_BUTTON_RIGHT: _aiming = event.pressed
            MOUSE_BUTTON_MIDDLE: pass
            _: return
    elif event is InputEventKey and event.pressed and not event.echo:
        if event.alt_pressed or event.is_command_or_control_pressed():
            return
        match event.physical_keycode if event.physical_keycode else event.keycode:
            KEY_R:
                if ammo < SPEC.capacity and _ready_for_shot():
                    _press = false
                    reload_t = 0.0001
                    sound.play(Sound.CLOTH, -12)
            KEY_BACKSPACE: player.reset_arrival()
            KEY_ESCAPE:
                _release()
                return
            _: return
    else:
        return
    get_viewport().set_input_as_handled()

func _reload(dt: float) -> void:
    var before := reload_t
    reload_t += dt / SPEC.reload
    sound.pistol_reload(before, reload_t, ammo == 0)
    if reload_t >= 1.0:
        ammo = SPEC.capacity
        reload_t = 0.0

func spread() -> float:
    var base := lerpf(SPEC.hip, SPEC.aimed, aim) * (0.73 if player.crouched else 1.0)
    return deg_to_rad(base + _bloom * lerpf(1.0, 0.48, aim) + _kick)

func _physics_process(dt: float) -> void:
    _sync_hands()
    if not player.pistol_equipped:
        return
    if not player.field_input_active():
        _release()
    _step = dt
    _cooldown = maxf(0.0, _cooldown - dt)
    _last_reload = reload_t
    if reload_t > 0.0 and not _stowing():
        _reload(dt)
    # Use the measured planar velocity. Releasing Shift or carrying a heavy
    # pack shouldn't instantly buy a stationary shot while still at speed.
    var v := player.get_real_velocity()
    var pace := Vector2(v.x, v.z).length() / player.mobility_scale
    var moving := minf(6.0, 0.32 * pace + 0.13 * pace * pace)
    var fast := player.sprinting or pace > Player.JOG + 0.4
    _jog_carry = player.jogging and pace > 1.45
    var high := 1.0 if fast else (0.64 if _jog_carry else 0.0)
    var unsteady := high > 0.0 or not player.is_on_floor()
    # Start presenting the sights during braking. The shot lock stays in
    # force until the full recovery interval has elapsed.
    var target := Vector3(1.0, high, float(_aiming and not unsteady))
    if _stowing():
        target = Vector3.ZERO
    elif reload_t > 0.0 and reload_t < 0.84:
        target = Vector3.RIGHT
    var state := _motion.advance(dt, target)
    raised = state.x
    _carry = state.y
    aim = state.z
    recovery = RECOVERY if unsteady else maxf(0.0, recovery - dt)
    if fast or not player.is_on_floor():
        moving = maxf(moving, 4.5)
    _bloom = move_toward(_bloom, moving, dt * (30.0 if moving > _bloom else 10.0))
    _kick = move_toward(_kick, 0.0, dt * 2.35)
    var ready := _ready_for_shot()
    player.look_scale = player.preferences.sensitivity * lerpf(1.0, 0.54, aim)
    if _press and ready and _cooldown <= 0.00001:
        _fire()
    _press = false # A blocked trigger pull must never turn into a delayed shot.
    sight.rotation = Vector3(_recoil.x, _recoil.y, -_recoil.y * 0.36)
    _recoil *= exp(-dt * 8.5)

func _fire() -> void:
    _cooldown = SPEC.interval
    if ammo == 0:
        sound.play(Sound.DRY, -10)
        return
    ammo -= 1
    sound.shot(Guns.PISTOL)
    hands.fire(ammo)
    var sample := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * tan(spread())
    var direction := sight.global_basis * Vector3(sample.x, sample.y, -1).normalized()
    var origin := sight.global_position
    var ray := PhysicsRayQueryParameters3D.create(origin, origin + direction * 90, 1, [player.get_rid()])
    var hit := get_world_3d().direct_space_state.intersect_ray(ray)
    if not hit.is_empty():
        _mark(hit)
        sound.impact(hit, origin.distance_to(hit.position))
    _kick = minf(2.0, _kick + lerpf(0.72, 0.38, aim))
    var impulse := deg_to_rad(SPEC.kick) * (0.76 if player.crouched else 1.0) * (1.0 - aim * 0.22)
    _recoil += Vector2(1, _rng.randf_range(-0.3, 0.3)) * impulse

func _mark(hit: Dictionary) -> void:
    if marks.size() >= 48:
        marks.pop_front().queue_free()
    var mark := MeshInstance3D.new()
    mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if marks.is_empty():
        var material := StandardMaterial3D.new()
        material.albedo_color = Color("141619")
        var chip := CylinderMesh.new()
        chip.height = 0.002
        chip.top_radius = 0.017
        chip.bottom_radius = 0.020
        chip.radial_segments = 12
        chip.material = material
        mark.mesh = chip
    else:
        mark.mesh = marks[0].mesh
    add_child(mark)
    mark.global_position = hit.position + hit.normal * (0.013 if hit.collider.name == "Ground" else 0.006)
    mark.global_basis = Basis(Quaternion(Vector3.UP, hit.normal))
    marks.append(mark)

func _process(dt: float) -> void:
    _sync_hands()
    reticle.hint.hide()
    if player.field_input_active() and _near_table():
        reticle.prompt(get_viewport().get_camera_3d(), table_gun.global_position, held)
    if not player.pistol_equipped:
        return
    var t := Engine.get_physics_interpolation_fraction()
    var pose := _motion.sample((1.0 - t) * _step)
    sight.fov = lerpf(player.camera.fov, SPEC.zoom, pose.z)
    var local := player.global_basis.inverse() * player.get_real_velocity()
    var running := smoothstep(0.0, 0.64, pose.y)
    var stance := inverse_lerp(Player.STAND_EYE, Player.CROUCH_EYE, player._eye)
    var balance := _motion.balance(dt, Vector2(local.x, local.z) / Player.SPRINT_SPEED,
        stance, not player.is_on_floor(), player.velocity.y, running,
        player.preferences.light_sway, player.preferences.landing_dip)
    var run := _motion.running_pose(dt, player._bob_phase, player._look_lag, player.preferences.light_sway)
    var base := player.camera.transform.affine_inverse()
    var grip := base * Feedback.carry_pose(player.flashlight.transform, 1.0) * _rest.affine_inverse()
    var low := base * Feedback.carry_pose(player.flashlight.transform, 0.0) * _rest.affine_inverse()
    var moving := balance * grip.interpolate_with(run, running)
    var carry := moving.interpolate_with(Transform3D.IDENTITY, pose.z)
    pivot.transform = low.interpolate_with(carry, pose.x).scaled(Vector3.ONE * Feedback.VIEW_SCALE)
    hands.high_carry = pose.y
    var reload_pose := lerpf(_last_reload, reload_t, t) if reload_t > 0.0 else 0.0
    hands.pose(dt, pose.z, 0.0, reload_pose, 0.0, 0.0, ammo, 0.0, false, Vector2.ZERO,
        _aiming and recovery == 0.0 and not _stowing())
    var opacity := smoothstep(0.62, 1.0, pose.x) * (1.0 - smoothstep(0.12, 0.90, pose.z))
    if not player.field_input_active() or reload_t > 0.0:
        opacity = 0.0
    reticle.update_aim(spread() if opacity > 0.0 else 0.0, sight.fov, recovery > 0.0, opacity)

func readout() -> String:
    var state := ""
    if not player.field_input_active():
        state = "Click to resume"
    elif reload_t > 0.0:
        state = "Reloading"
    elif player.sprinting:
        state = "Sprint   ·   Fire blocked"
    elif _jog_carry:
        state = "Jog   ·   Fire blocked"
    elif recovery > 0.0:
        state = "Settling"
    elif ammo == 0:
        state = "R   Reload"
    return "1911    %d / %d" % [ammo, SPEC.capacity] + ("     ·     " + state if state else "")
