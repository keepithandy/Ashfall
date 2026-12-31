extends Node3D
## A self-contained live-fire lane. No campaign state or global input map changes.
const LabHud = preload("res://dev/shared/lab_hud.gd")
const ShotPlot = preload("res://dev/labs/guns/shot_plot.gd")
const Player = preload("res://scripts/levels/natural_player.gd")
const Motion = preload("res://scripts/firearms/pistol_motion.gd")
const Gallery = preload("res://dev/labs/guns/gallery.gd")
const Viewmodel = preload("res://scripts/firearms/viewmodel.gd")
const Sound = preload("res://scripts/firearms/range_audio.gd")
const CONTROLS := "1–3   Gun     LMB   Fire     RMB   Aim     R   Reload     B   Cycle bolt     V   Inspect     G   Group     T   Clear     Esc   Cursor"
const PISTOL_CONTROLS := "WASD   Move     Shift   Sprint     J   Jog     C   Crouch     Space   Jump"
const Specs = preload("res://scripts/firearms/specs.gd")
const PISTOL := Specs.PISTOL
const DOUBLE := Specs.DOUBLE
const RIFLE := Specs.RIFLE
const LOADOUT := Specs.LOADOUT

@onready var player: Player = $Player
@onready var sight: Camera3D = $Player/Head/Camera3D/Sight
@onready var pivot: Node3D = $Player/Head/Camera3D/Sight/WeaponGrip
@onready var hands: Viewmodel = $Player/Head/Camera3D/Sight/WeaponGrip/Hands
@onready var gallery: Gallery = $Gallery
@onready var sound: Sound = $Sound
var hud := LabHud.new()
var plot := ShotPlot.new()
var slot := PISTOL
var ammo: Array[int] = []
var spent := false
var bolt_t := 0.0
var aim := 0.0
var inspect := 0.0
var reload_t := 0.0
var _previous_reload := 0.0
var _motion := Motion.new()
var _step := 1.0 / 60.0
var _recovery := 0.0
var cooldown := 0.0
var recoil := Vector2.ZERO
var _press := false
var _aiming := false
var _review := false
var _equip := 0.0
var _lag := Vector2.ZERO
var _speed := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
    process_priority = player.process_priority + 1
    process_physics_priority = player.process_physics_priority + 1
    for spec in LOADOUT:
        ammo.append(spec.capacity)
    add_child(hud)
    hud.setup("Testing our guns", CONTROLS)
    hud.add_child(plot)
    plot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    plot.mouse_filter = Control.MOUSE_FILTER_IGNORE
    player.control_suspended.connect(_release)
    _motion.bind_player(player)
    _setup_carry()
    var stage := $StudioStage
    stage.configure(6.0)
    stage.floor_material.set_shader_parameter("turntable", false)
    stage.toggle_grid()
    stage.key.directional_shadow_max_distance = 32.0
    sight.make_current()
    _readout()

func _setup_carry() -> void:
    var pistol := slot == PISTOL
    player.pistol_equipped = pistol
    # Keep the original long-gun gait and view when swapping out of the 1911.
    if player.natural != pistol:
        player.natural = pistol
        player.jog_requested = false
        player._reset_motion()
    _motion.reset()
    _recovery = 0.0
    _lag = Vector2.ZERO
    pivot.transform = Transform3D.IDENTITY
    hands.field_carry = pistol
    hands.high_carry = 0.0
    hud.set_controls(CONTROLS + ("\n" + PISTOL_CONTROLS if pistol else ""))

func _release() -> void:
    _press = false
    _aiming = false
    _review = false

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        _release()
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if not player.field_input_active():
            return # The exploration player consumes the first click to recapture.
        match event.button_index:
            MOUSE_BUTTON_LEFT:
                if event.pressed and reload_t == 0:
                    _press = true
            MOUSE_BUTTON_RIGHT: _aiming = event.pressed
            MOUSE_BUTTON_MIDDLE: pass # Keep the field zoom out of the sights.
            _: return
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseMotion and slot != PISTOL and player.field_input_active():
        _lag = (_lag + event.relative * 0.0008).limit_length(0.08)
    elif event is InputEventKey and not event.echo:
        var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
        if key == KEY_ESCAPE:
            _release()
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
            return
        if key == KEY_V and not event.pressed:
            _review = false
        if not event.pressed or event.alt_pressed or event.is_command_or_control_pressed():
            return
        match key:
            KEY_1, KEY_2, KEY_3: _select(key - KEY_1)
            KEY_J:
                if slot != PISTOL or not player.field_input_active():
                    return
                player.jog_requested = not player.jog_requested
            KEY_R: _reload() # Consume before the shared controller's return-to-start.
            KEY_T: _clear()
            KEY_B:
                if slot == RIFLE and spent and bolt_t == 0 and reload_t == 0 and _equip == 0:
                    _release()
                    bolt_t = 0.0001
                    sound.play(Sound.DRY, -12, 0.8)
            KEY_V: _review = player.field_input_active()
            KEY_G: plot.show_group = not plot.show_group
            _: return
        get_viewport().set_input_as_handled()

func _select(next: int) -> void:
    if next == slot:
        return
    _release()
    bolt_t = 0
    _previous_reload = 0.0
    slot = next
    aim = 0
    inspect = 0
    reload_t = 0
    _equip = 0.27
    recoil = Vector2.ZERO
    hands.equip(slot)
    _setup_carry()
    sound.play(Sound.CLOTH, -11)
    _clear()

func _clear() -> void:
    plot.clear()
    gallery.clear_marks()

func _reload() -> void:
    if reload_t > 0 or bolt_t > 0 or _equip > 0 or ammo[slot] == LOADOUT[slot].capacity:
        return
    _press = false
    _review = false
    _aiming = _aiming and slot == PISTOL
    reload_t = 0.0001
    sound.play(Sound.CLOTH, -12)

func _advance_reload(dt: float) -> void:
    var before := reload_t
    reload_t += dt / LOADOUT[slot].reload
    sound.reload_cues(slot, ammo[slot], spent, before, reload_t)
    if reload_t >= 1.0:
        if slot == RIFLE:
            spent = false
        ammo[slot] = LOADOUT[slot].capacity
        reload_t = 0

func _spread() -> float:
    var spec: Dictionary = LOADOUT[slot]
    var cone := lerpf(spec.hip, spec.aimed, aim)
    if player.crouched:
        cone *= 0.93 if slot == DOUBLE else 0.73
    return deg_to_rad(cone + _speed * 0.25 + (0.0 if player.is_on_floor() else 1.5))

func _fire() -> void:
    if ammo[slot] == 0 or (slot == RIFLE and spent):
        sound.play(Sound.DRY, -10)
        cooldown = 0.18
        return
    var spec: Dictionary = LOADOUT[slot]
    ammo[slot] -= 1
    if slot == RIFLE:
        spent = true
    cooldown = spec.interval
    sound.shot(slot)
    hands.fire(ammo[slot])
    var space := get_world_3d().direct_space_state
    var origin := sight.global_position
    var contacts: Array[Dictionary] = []
    var radius := tan(_spread())
    for i in spec.pellets:
        var sample := Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * radius
        var direction := sight.global_basis * Vector3(sample.x, sample.y, -1).normalized()
        var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 90, 1, [player.get_rid()])
        var hit := space.intersect_ray(query)
        if hit.is_empty():
            continue
        gallery.mark(hit)
        if hit.collider.has_meta("paper") or hit.collider.has_meta("steel"):
            contacts.append(hit)
    if not contacts.is_empty():
        sound.impact(contacts[0], origin.distance_to(contacts[0].position))
    plot.record(contacts, spec.pellets, origin)
    var kick := deg_to_rad(spec.kick) * (0.76 if player.crouched else 1.0) * (1.0 - aim * 0.22)
    recoil += Vector2(1, _rng.randf_range(-0.3, 0.3)) * kick

func _physics_process(dt: float) -> void:
    if not player.field_input_active():
        _release()
    var v := player.get_real_velocity()
    _speed = Vector2(v.x, v.z).length()
    if player.is_on_floor():
        sound.steps(_speed * dt, player.stride_length(), player.crouched)
    cooldown = maxf(0, cooldown - dt)
    _equip = maxf(0, _equip - dt)
    _previous_reload = reload_t
    _step = dt
    if reload_t > 0:
        _advance_reload(dt)
    if bolt_t > 0:
        var before := bolt_t
        bolt_t += dt / 0.86
        sound.bolt_cues(before, bolt_t)
        if bolt_t >= 1:
            bolt_t = 0
            spent = false
    var ready := reload_t == 0 and bolt_t == 0 and _equip == 0 and not player.sprinting
    var reviewing := ready and _review and not _aiming
    if slot == PISTOL:
        var high := Motion.carry_weight(player, _speed / player.mobility_scale)
        var unsteady := high > 0.0 or not player.is_on_floor()
        if unsteady:
            _review = false
            reviewing = false
        var target := Vector3(1.0, high, float(_aiming and not unsteady and not reviewing))
        if reload_t > 0.0 and reload_t < 0.84:
            target = Vector3.RIGHT
        var pose := _motion.advance(dt, target)
        aim = pose.z
        _recovery = Motion.RECOVERY if unsteady else maxf(0.0, _recovery - dt)
        ready = ready and _recovery == 0.0 and pose.x >= 0.99999 and pose.y < 0.00001
    else:
        aim = move_toward(aim, float(ready and _aiming), dt * 4.5)
    inspect = move_toward(inspect, float(reviewing), dt * 4)
    player.look_scale = lerpf(1, 0.54, aim)
    if ready and _press and not reviewing and inspect < 0.1 and cooldown < 0.00001:
        _fire()
    _press = false
    sight.rotation = Vector3(recoil.x, recoil.y, -recoil.y * 0.36)
    recoil *= exp(-dt * 8.5)
    plot.pulse = maxf(0, plot.pulse - dt)

func _process(delta: float) -> void:
    if slot == PISTOL:
        var t := Engine.get_physics_interpolation_fraction()
        var pose := _motion.sample((1.0 - t) * _step)
        var load_pose := lerpf(_previous_reload, reload_t, t) if reload_t > 0.0 else 0.0
        var amount := 0.0 if player.preferences.reduced_motion else player.preferences.light_sway
        sight.fov = lerpf(player.camera.fov - 10, LOADOUT[slot].zoom, pose.z)
        pivot.transform = _motion.view_transform(player, delta, pose, amount)
        hands.high_carry = pose.y
        hands.pose(delta, pose.z, inspect, load_pose, 0.0, 0.0, ammo[slot], 0.0, false,
            Vector2.ZERO, _aiming and _recovery == 0.0)
    else:
        sight.fov = lerpf(player.camera.fov - 10, LOADOUT[slot].zoom, aim)
        _lag *= exp(-delta * 12)
        hands.pose(delta, aim, inspect, reload_t, bolt_t, _equip / 0.27, ammo[slot],
            _speed, player.sprinting, _lag)
    _readout()

func _readout() -> void:
    var state := ""
    plot.crosshair = maxf(4, tan(_spread()) * plot.size.y * 0.5 / tan(deg_to_rad(sight.fov * 0.5)))
    if not player.field_input_active():
        state = "Click to resume"
    elif reload_t > 0:
        state = "Reloading   %d%%" % int(reload_t * 100)
    elif bolt_t > 0:
        state = "Cycling bolt"
    elif slot == PISTOL and _recovery > 0.0:
        state = "Sprinting" if player.sprinting else ("Jogging" if player.jogging and _speed > 1.45 else "Settling")
    elif ammo[slot] == 0:
        state = "Empty   ·   R to load"
    elif slot == RIFLE and spent:
        state = "B   Cycle bolt"
    if bolt_t > 0 or aim > 0.5 or inspect > 0 or reload_t > 0 or player.sprinting or _recovery > 0.0 or not player.field_input_active():
        plot.crosshair = 0
    var info := "%s     %d / %d" % [ShotPlot.NAMES[slot], ammo[slot], LOADOUT[slot].capacity]
    if not state.is_empty():
        info += "     " + state
    elif not plot.last.is_empty() and not plot.show_group:
        info += "     " + plot.last
    hud.set_readout(info)
    plot.queue_redraw()
