extends Node
## One set of loan weapons per session. Only field interaction can acquire one.
## The expedition owns the active player, prompts, menus and patrol.
signal discharged(slot: int, impacts: int)

const Actor = preload("res://scripts/levels/natural_player.gd")
const Arms = preload("res://scripts/player/crossroads_arms.gd")
const Watch = preload("res://scripts/player/field_watch.gd")
const Stride = preload("res://scripts/levels/stride_feedback.gd")
const Mix = preload("res://scripts/levels/player_foley_mix.gd")
const Model = preload("res://scripts/firearms/viewmodel.gd")
const Motion = preload("res://scripts/firearms/pistol_motion.gd")
const Sounds = preload("res://scripts/firearms/range_audio.gd")
const Specs = preload("res://scripts/firearms/specs.gd")
const Stand = preload("res://scripts/firearms/station_weapons.gd")
const Impacts = preload("res://scripts/firearms/field_impacts.gd")
const HUD = preload("res://scripts/firearms/field_hud.gd")
const RECOVERY := 0.24
const NONE := -1
var station := Stand.new()
var hands := Model.new()
var sound := Sounds.new()
var results := Impacts.new()
var hud := HUD.new()
var pivot := Node3D.new()
var _enemy: CharacterBody3D
var player: Actor
var arms: Arms
var watch: Watch
var slot := NONE
var ammo: Array[int] = []
var spent := false
var bolt_t := 0.0
var reload_t := 0.0
var aim := 0.0
var raised := 0.0
var recovery := 0.0
var inspect := 0.0
var _holstered := NONE
var _torch_return := NONE
var _lowering := false
var _to_torch := false
var _near := 0.08
var _motion := Motion.new()
var _rest := Transform3D.IDENTITY
var _carry := 0.0
var _cooldown := 0.0
var _throwing := 0.0
var _previous_reload := 0.0
var _step := 1.0 / 60.0
var _pressed := false
var _aiming := false
var _review := false
var _lag := Vector2.ZERO
var _recoil := Vector2.ZERO
var _kick := 0.0
var _bloom := 0.0
var _speed := 0.0
var _rng := RandomNumberGenerator.new()

func setup(actor: Actor, building: Node3D, layer: CanvasLayer, opponent: CharacterBody3D) -> void:
    _enemy = opponent
    player = actor
    arms = player.get_node("Head/Arms") as Arms
    watch = player.get_node("Head/FieldWatch") as Watch
    _near = player.camera.near
    _rest = Stride.carry_pose(Transform3D(Basis.IDENTITY,player._flash_base),1.0).affine_inverse()
    for spec in Specs.LOADOUT:
        ammo.append(spec.capacity)
    name = "FieldWeapons"
    process_priority = player.process_priority + 1
    sound.name = "WeaponSounds"
    sound.channel = Mix.install_bus()
    add_child(sound)
    results.name = "ShotContacts"
    add_child(results)
    hud.settings = player.preferences
    hud.plot = results
    layer.add_child(hud)
    pivot.name = "WeaponGrip"
    pivot.hide()
    player.camera.add_child(pivot)
    hands.field_carry = true
    hands.name = "WeaponHands"
    pivot.add_child(hands)
    station.name = "PlaytestEquipment"
    building.add_child(station)
    station.setup(hands)
    player.landed.connect(_motion.land)
    player.control_suspended.connect(_suspend)
    player.arrival_reset.connect(_reset)

func _release() -> void:
    _pressed = false
    _aiming = false
    _review = false

func _suspend() -> void:
    _release()
    if slot == NONE:
        return
    pivot.hide()
    hud.hide()
    hands.pistol_flash.hide()
    hands.blast.hide()
    hands.flame.hide()
    _recoil = Vector2.ZERO
    _lag = Vector2.ZERO
    _restore_lens()

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        _release()

func _restore_lens() -> void:
    player.sight_kick = Vector3.ZERO
    player.sight_weight = 0.0
    player.look_scale = player.preferences.sensitivity
    player.camera.near = _near

func _reset() -> void:
    _release()
    _motion.reset()
    _throwing = 0.0
    _recoil = Vector2.ZERO
    _lag = Vector2.ZERO
    _carry = 0.0
    _kick = 0.0
    _bloom = 0.0
    raised = 0.0
    recovery = 0.0
    aim = 0.0
    inspect = 0.0
    _previous_reload = 0.0
    reload_t = 0.0
    bolt_t = 0.0
    _lowering = false
    _to_torch = false
    hands.high_carry = 0.0
    hands.pistol_flash.hide()
    _restore_lens()
    if slot != NONE:
        hands.equip(slot)

func interact(index: int, target: Node3D) -> bool:
    if not station.matches(index, target) or _lowering or _throwing>0.0 or not player.field_input_active():
        return false
    if station.owned[index]:
        if slot != index:
            return false
        station.owned[index] = false
        put_away()
        hud.message(Specs.NAMES[index] + " returned")
    else:
        station.owned[index] = true
        select(index)
        hud.message("LMB  Fire     %s  Aim     %s  Reload     %s  Holster     F2  Group" % [
            _key("aim"),_key("reload"),_key("stow")], 5.5)
    return true

func select(index: int) -> void:
    if _throwing>0.0 or index < 0 or index >= ammo.size():
        return
    if not station.owned[index]:
        hud.message("Pick up the 1911 at reception" if index == Specs.PISTOL else "Pick up the " + Specs.NAMES[index].to_lower() + " in dispatch")
        return
    if slot == index and not _lowering:
        return
    arms.set_stowed(true)
    player.flashlight.hide()
    player._zoom_held = false
    player.zoom_amount = 0.0
    watch.set_glancing(false)
    _holstered = NONE
    _torch_return = NONE
    slot = index
    _reset()
    player.pistol_equipped = slot == Specs.PISTOL
    player.sight_fov = Specs.LOADOUT[slot].zoom
    station.select(slot)
    results.clear()
    sound.play(Sounds.CLOTH,-12)
    # Show only after the first computed pose, never at the camera origin.
    pivot.hide()

func put_away() -> void:
    slot = NONE
    _holstered = NONE
    _torch_return = NONE
    _reset()
    station.select(NONE)
    player.pistol_equipped = false
    pivot.hide()
    hud.dismiss()

func _lower(torch: bool) -> void:
    if _lowering:
        return
    _release()
    reload_t = 0.0
    _previous_reload = 0.0
    bolt_t = 0.0
    _lowering = true
    _to_torch = torch
    sound.play(Sounds.CLOTH,-15)

func _stow() -> void:
    var light := _to_torch
    var old := slot
    put_away()
    if light:
        _torch_return = old
        player.toggle_flashlight()
    else:
        _holstered = old
        arms.set_stowed(true)
        hud.message("Holstered   ·   "+_key(Stand.ACTIONS[old])+"  Draw "+Specs.NAMES[old],1.7)

func holster_for_throw() -> void:
    if slot != NONE:
        var old := slot
        put_away()
        _holstered = old
        arms.set_stowed(true)
        hud.message(_key(Stand.ACTIONS[old])+"  Draw "+Specs.NAMES[old],1.8)
    # A throw uses the watch hand through release and follow-through.
    watch.set_glancing(false)
    _throwing = 0.0 if player.preferences.reduced_motion else preload("res://scripts/levels/crossroads_stone.gd").HAND_TIME

func _key(action: String) -> String:
    var code: int = player.preferences.bindings[action]
    return "RMB" if code == -MOUSE_BUTTON_RIGHT else Actor.BINDINGS.label(code)

func _watching() -> bool:
    return watch.glance > 0.001 or watch._held

func _live() -> bool:
    return player.field_input_active() and player.camera.current and player.get_parent().get_meta("play_ready",false)

func _ready_to_fire() -> bool:
    return slot != NONE and raised >= 0.99999 and not _lowering and not _review and inspect < 0.01 \
        and not _watching() and not player.sprinting and player.is_on_floor() and recovery <= 0.0 \
        and _carry < 0.00001 and reload_t == 0.0 and bolt_t == 0.0

func observe(event: InputEvent) -> void:
    # Releases must reach us even when the cursor, focus or a modal changes.
    if slot == NONE:
        return
    if event is InputEventMouseMotion and _live():
        _lag = (_lag + event.relative * 0.0008).limit_length(0.08)
    if event.is_action_released("ashfall_aim"):
        _aiming = false
    if event is InputEventKey and not event.pressed and Actor.BINDINGS.code_for(event) == KEY_V and KEY_V not in player.preferences.bindings.values():
        _review = false

func handle_press(key: int, event: InputEvent) -> bool:
    if not _live():
        return false
    var keys := player.preferences.bindings
    if key == keys.jog:
        player.jog_requested = not player.jog_requested
        hud.message("Jog" if player.jog_requested else "Walk",1.1)
        return true
    for i in Stand.ACTIONS.size():
        if key == keys[Stand.ACTIONS[i]]:
            select(i)
            return true
    if slot == NONE:
        if key == keys.flashlight and _torch_return != NONE:
            select(_torch_return)
            return true
        if key == keys.stow and _holstered != NONE and not player.flashlight.visible:
            select(_holstered)
            return true
        return false
    if key == keys.flashlight or key == keys.stow:
        # A dead flashlight must not holster a perfectly usable weapon.
        if key == keys.flashlight and not _lowering and not player.reserve_light():
            return true
        _lower(key == keys.flashlight)
    elif key == keys.aim:
        _aiming = not _lowering
        _review = false
    elif key == keys.zoom:
        pass # The field binocular zoom cannot stack with the iron sights.
    elif key == keys.inspect or (key == KEY_V and KEY_V not in keys.values()):
        if not _lowering and reload_t == 0.0 and bolt_t == 0.0:
            _review = (not _review) if key == keys.inspect else true
            _aiming = false
            _pressed = false
    elif key == keys.reload:
        if ammo[slot] < Specs.LOADOUT[slot].capacity and _ready_to_fire():
            _pressed = false
            _aiming = _aiming and slot == Specs.PISTOL
            reload_t = 0.0001
            sound.play(Sounds.CLOTH,-12)
    elif key == keys.bolt:
        if slot == Specs.RIFLE and spent and _ready_to_fire():
            _release()
            bolt_t = 0.0001
            sound.play(Sounds.DRY,-12,0.8)
    elif event is InputEventMouseButton and key == -MOUSE_BUTTON_LEFT:
        # Also check after physics. A blocked click can never fire on a later tick.
        _pressed = _ready_to_fire() and _cooldown <= 0.00001
    elif key == KEY_F2:
        hud.show_group = not hud.show_group
    elif key == KEY_F3:
        results.clear(true)
    else:
        return false
    return true

func _mechanism(dt: float) -> void:
    _previous_reload = reload_t
    if reload_t > 0:
        reload_t += dt / Specs.LOADOUT[slot].reload
        sound.reload_cues(slot,ammo[slot],spent,_previous_reload,reload_t)
        if reload_t >= 1.0:
            if slot == Specs.RIFLE:
                spent = false
            ammo[slot] = Specs.LOADOUT[slot].capacity
            reload_t = 0.0
    if bolt_t > 0:
        var before := bolt_t
        bolt_t += dt / 0.86
        sound.bolt_cues(before,bolt_t)
        if bolt_t >= 1.0:
            bolt_t = 0.0
            spent = false

func spread() -> float:
    if slot == NONE:
        return 0.0
    var spec: Dictionary = Specs.LOADOUT[slot]
    var cone := lerpf(spec.hip, spec.aimed, aim)
    if player.crouched:
        cone *= 0.93 if slot == Specs.DOUBLE else 0.73
    if slot == Specs.PISTOL:
        return deg_to_rad(cone + _bloom * lerpf(1.0, 0.48, aim) + _kick)
    return deg_to_rad(cone + _speed * 0.25 + (0.0 if player.is_on_floor() else 1.5))

func _fire() -> void:
    var spec: Dictionary = Specs.LOADOUT[slot]
    if ammo[slot] == 0 or (slot == Specs.RIFLE and spent):
        _cooldown = 0.18
        sound.play(Sounds.DRY,-10)
        return
    ammo[slot] -= 1
    _cooldown = spec.interval
    if slot == Specs.RIFLE:
        spent = true
    sound.shot(slot)
    hands.reduced_flash = player.preferences.reduced_flash
    hands.fire(ammo[slot])
    var hit := results.trace(slot, player.camera, player, _enemy, spread())
    if not hit.is_empty() and hit.collider != _enemy and not hit.collider.is_in_group(&"debug_patrol"):
        sound.impact(hit, results.distance)
    discharged.emit(slot,results.struck)
    _kick = minf(2.0,_kick + lerpf(0.72,0.38,aim))
    var impulse := deg_to_rad(spec.kick) * (0.76 if player.crouched else 1.0) * (1.0 - aim * 0.22)
    _recoil += Vector2(1,_rng.randf_range(-0.3,0.3)) * impulse

func tick(dt: float) -> void:
    if not is_instance_valid(player):
        return
    if _throwing>0.0 and _live():
        _throwing = maxf(0.0,_throwing-dt)
    _cooldown = maxf(0.0,_cooldown - dt)
    if slot == NONE:
        return
    if not _live():
        _release()
        return
    if player.flashlight.visible:
        var previous := slot
        put_away()
        _torch_return = previous
        return
    _step = dt
    _mechanism(dt)
    var v := player.get_real_velocity()
    _speed = Vector2(v.x,v.z).length()
    var pace := _speed / player.mobility_scale
    var moving := minf(6.0, 0.32 * pace + 0.13 * pace * pace)
    var fast := player.sprinting or pace > Actor.JOG + 0.4
    var jogging := player.jogging and pace > 1.45
    var high := 1.0 if fast else (0.64 if jogging else 0.0)
    var unsteady := high > 0.0 or not player.is_on_floor()
    if unsteady or _watching():
        _review = false
    var reviewing := _review and not _aiming and not _lowering
    inspect = move_toward(inspect,float(reviewing),dt*4.0)
    var target := Vector3(1.0, high, float(_aiming and not unsteady and not reviewing))
    if _lowering or _watching():
        target = Vector3.ZERO
    elif (reload_t > 0.0 and (slot != Specs.PISTOL or reload_t < 0.84)) or bolt_t > 0.0:
        target = Vector3.RIGHT
    var pose := _motion.advance(dt, target)
    raised = pose.x
    _carry = pose.y
    aim = pose.z
    if _lowering and raised < 0.00001:
        _stow()
        return
    recovery = RECOVERY if unsteady else maxf(0.0, recovery - dt)
    if fast or not player.is_on_floor():
        moving = maxf(moving, 4.5)
    _bloom = move_toward(_bloom, moving, dt * (30.0 if moving > _bloom else 10.0))
    _kick = move_toward(_kick, 0.0, dt * 2.35)
    if _pressed and _ready_to_fire() and _cooldown <= 0.00001:
        _fire()
    _pressed = false
    var comfort := 0.18 if player.preferences.reduced_motion else 1.0
    player.sight_kick = Vector3(_recoil.x, _recoil.y, -_recoil.y * 0.36) * comfort
    _recoil *= exp(-dt * 8.5)
    player.look_scale = player.preferences.sensitivity * lerpf(1.0,0.54,aim)

func _process(dt: float) -> void:
    if not is_instance_valid(player):
        return
    if not _live():
        hud.hide()
        pivot.hide()
        return
    if slot == NONE:
        if hud.has_message() or hud.visible:
            hud.update_kit(dt,NONE,0,"",0.0,player.camera.fov,false,0.0)
        return
    # The primary camera is shared by rendering, targeting, the watch and audio.
    var t := Engine.get_physics_interpolation_fraction()
    var pose := _motion.sample((1.0 - t) * _step)
    player.sight_weight = pose.z
    player.camera.near = 0.018
    var load_pose := lerpf(_previous_reload,reload_t,t) if reload_t > 0.0 else 0.0
    var amount := 0.0 if player.preferences.reduced_motion else player.preferences.light_sway
    if slot == Specs.PISTOL:
        _pistol_pose(dt,pose,load_pose,amount)
    else:
        # Scale about the eye to keep both long barrels inside the body radius.
        var running := pose.y > 0.05
        pivot.transform = Transform3D.IDENTITY.scaled(Vector3.ONE * 0.26)
        _lag *= exp(-dt*12.0)
        hands.pose(dt,pose.z,inspect,load_pose,bolt_t,1.0 - pose.x,ammo[slot],_speed * amount,running,_lag*amount)
    pivot.visible = pose.x > 0.001
    var opacity := smoothstep(0.62,1.0,pose.x)*(1.0-smoothstep(0.12,0.90,pose.z))
    if reload_t > 0 or inspect > 0.0 or bolt_t > 0 or _watching():
        opacity = 0.0
    hud.update_kit(dt,slot,ammo[slot],_status(),spread(),player.camera.fov,not _ready_to_fire(),opacity)

func _pistol_pose(dt: float, pose: Vector3, load_pose: float, amount: float) -> void:
    var local := player.global_basis.inverse() * player.get_real_velocity()
    var running := smoothstep(0.0,0.64,pose.y)
    var stance := inverse_lerp(Actor.STAND_EYE, Actor.CROUCH_EYE, player._eye)
    var balance := _motion.balance(dt, Vector2(local.x,local.z) / Actor.SPRINT_SPEED,stance,
        not player.is_on_floor(),player.velocity.y,running,amount,player.preferences.landing_dip)
    var run := _motion.running_pose(dt,player._bob_phase,player._look_lag,amount)
    # Remove camera translation only. Recoil is inherited from the eye once.
    var base := Transform3D(Basis.IDENTITY,-player.camera.position)
    var grip := base * Stride.carry_pose(player.flashlight.transform,1.0) * _rest
    var low := base * Stride.carry_pose(player.flashlight.transform,0.0) * _rest
    var moving := balance * grip.interpolate_with(run,running)
    var carry := moving.interpolate_with(Transform3D.IDENTITY,pose.z)
    pivot.transform = low.interpolate_with(carry,pose.x).scaled(Vector3.ONE * Stride.VIEW_SCALE)
    hands.high_carry = pose.y
    hands.pose(dt,pose.z,inspect,load_pose,0.0,0.0,ammo[slot],0.0,false,Vector2.ZERO,
        _aiming and recovery == 0.0 and not _lowering)

func _status() -> String:
    if _lowering:
        return ""
    if reload_t > 0.0:
        return "Reloading    %d%%" % int(reload_t * 100.0)
    if bolt_t > 0.0:
        return "Cycling bolt"
    if ammo[slot] == 0:
        return _key("reload")+"    Reload"
    if slot == Specs.RIFLE and spent:
        return _key("bolt")+"    Cycle bolt"
    if not player.is_on_floor() or recovery > 0.0:
        return "Sprinting" if player.sprinting else ("Jogging" if player.jogging and _carry > 0.0 else "Settling")
    if inspect > 0:
        return "Inspecting"
    return ""
