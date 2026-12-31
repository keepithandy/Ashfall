extends SceneTree
## Run with --fixed-fps 60 --script res://tests/smoke_field_kit.gd.
## A graphical run also writes PNGs when ASHFALL_SCREENSHOT_DIR is set.
const LEVEL = preload("res://scenes/levels/crossroads.tscn")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const GRID = preload("res://scripts/levels/crossroads_pack_grid.gd")
const VIEW = preload("res://scripts/ui/crossroads_pack_grid_view.gd")
const ARMS = preload("res://scripts/player/crossroads_arms.gd")
const WATCH = preload("res://scripts/player/field_watch.gd")
const VISUALS = preload("res://scripts/items/field_item_visuals.gd")
const SOURCE := "store_ruin_s04_pantry"
const BEANS := "canned_beans"
const DEST := Vector2i(GRID.COLS - 2, GRID.ROWS - 1)

var failures: Array[String] = []
var field
var arms: ARMS
var wrist: WATCH
var beam: SpotLight3D

func _initialize() -> void:
    _run.call_deferred()

func _check(ok: bool, detail: String) -> bool:
    if not ok:
        failures.append(detail)
        push_error(detail)
    return ok

func _settle(ticks: int) -> void:
    for i in ticks:
        await physics_frame
    await process_frame
    await process_frame

func _capture(label: String) -> void:
    var path := OS.get_environment("ASHFALL_SCREENSHOT_DIR")
    if path.is_empty() or DisplayServer.get_name() == "headless":
        return
    if not _check(DirAccess.make_dir_recursive_absolute(path) == OK, "Cannot create capture directory " + path):
        return
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    _check(image != null and not image.is_empty() and image.save_png(
        path.path_join("field-kit-" + label + ".png")) == OK, "Capture failed for " + label)

func _key(code: Key, pressed := true, ctrl := false) -> void:
    var event := InputEventKey.new()
    event.physical_keycode = code
    event.keycode = code
    event.pressed = pressed
    event.ctrl_pressed = ctrl
    root.push_input(event, true)

func _pad(code: JoyButton, pressed:=true) -> void:
    var event := InputEventJoypadButton.new()
    event.device = 0
    event.button_index = code
    event.pressed = pressed
    root.push_input(event,true)

func _run() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE", "1")
    OS.set_environment("ASHFALL_DISABLE_THREAT", "1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE", "1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK", "1")
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST", "0")
    var level := LEVEL.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    field = level.get_node("FieldExpedition")
    var deadline := Time.get_ticks_msec() + 120000
    while not level.get_meta("play_ready", false) and not field.installation_failed and Time.get_ticks_msec() < deadline:
        await process_frame
    arms = level.get_node_or_null("Player/Head/Arms") as ARMS
    wrist = level.get_node_or_null("Player/Head/FieldWatch") as WATCH
    beam = level.get_node_or_null("Player/Head/Flashlight") as SpotLight3D
    if _check(level.get_meta("play_ready", false) and field.ready_for_play and field.profile.ephemeral,
            "Isolated Crossroads did not start") and _check(arms != null and wrist != null and beam != null,
            "Missing first-person kit on the live player"):
        var coverage := level.get_node("AshfallGrassCoverage")
        _check(not coverage.is_processing() and coverage.get_child_count() == 0, "Grass streamed during playtest")
        _check(level.get_node("CivilianVehicles").get_child_count() == 0, "Vehicles or colliders spawned")
        _check(level.get_node("DistantLandscape").get("planted_scrub") == 0 and
            level.get_node("Countryside").get("mountain_scrub") == 0 and
            level.get_node("WesternCreek").get("bank_clumps") == 0, "Low vegetation spawned")
        level.set("sky_cycle_minutes", 0.0)
        level.set("sky_hour", 9.25)
        _check_clean_view()
        _key(KEY_ESCAPE)
        _check(field.abandon_button.disabled, "An idle player can abandon a trip")
        _key(KEY_ESCAPE)
        _key(KEY_F)
        await _settle(12)
        var charge: float = field.flashlight_budget_ms
        var food: float = field.condition.energy
        _check(beam.visible and charge>0 and food<100 and field.condition.hydration<100,"Free roam survival inactive")
        _check(field.indicators.lit and field.indicators.readings[5]==100 and "600 s" in field._preparation_summary(),
            "Battery display lost unused charge from the first reservation")
        level.sky_cycle_minutes = 24.0
        var before_hour: float = level.sky_hour
        field._open("pack")
        await _settle(8)
        _check_dock()
        _check(field.flashlight_budget_ms<charge and field.condition.energy<food and level.sky_hour>before_hour,
            "Pack stopped the clock, survival drain or flashlight")
        level.sky_cycle_minutes = 0.0
        field._close()
        charge = field.flashlight_budget_ms
        food = field.condition.energy
        field._open("briefing")
        await _settle(6)
        _check(field.condition.energy==food and field.flashlight_budget_ms==charge and not field.indicators.is_visible_in_tree(),
            "Briefing kept draining supplies or left field indicators visible")
        field._accept()
        await _settle(18)
        _check(beam.visible and field.flashlight_budget_ms<charge and field.condition.energy<food,"Assignment reset light or food")
        _key(KEY_F)
        await _settle(15)
        var normal: float = field.camera.fov
        var zoom := InputEventMouseButton.new()
        zoom.button_index = MOUSE_BUTTON_MIDDLE
        zoom.pressed = true
        root.push_input(zoom,true)
        await _settle(18)
        var magnification := tan(deg_to_rad(normal*0.5))/tan(deg_to_rad(field.camera.fov*0.5))
        _check(absf(magnification-4.0)<0.1,"Middle mouse zoom failed")
        await _capture("zoom")
        zoom.pressed = false
        root.push_input(zoom,true)
        await _settle(18)
        _check(absf(field.camera.fov-normal)<0.1,"Zoom did not release")
        if _check(field.ledger.phase == STATE.Phase.ACTIVE and field.player.field_input_active(), "Run did not start"):
            await _exercise_pause()
            await _exercise_field_settings(level)
            await _equipment()
            if await _stock_pack():
                await _exercise_pack()
    await _shutdown(level)

func _exercise_field_settings(level: Node3D) -> void:
    var old: Dictionary = field.options.snapshot()
    var requested := old.duplicate(true)
    var sun := level.get_node("OvercastDaylight") as DirectionalLight3D
    var sky := (level.get_node("Atmosphere") as WorldEnvironment).environment
    var original_sun := sun.light_energy
    var original_binding: int = old.bindings.interact
    requested.merge({"reticle":3,"reticle_size":1.5,"reticle_color":3,"field_contrast":1.15,"field_saturation":0.7,
        "sun_shadows":1,"torch_shadows":false,"inventory_layout":1,"inventory_order":2,"toggle_watch":true,
        "pause_unfocused":true,"telemetry":true,"fps_only":true,"hud_indicators":false},true)
    requested.bindings.interact = KEY_K
    requested.bindings.watch = KEY_V
    requested.bindings.pack = KEY_I
    _check(field._commit_settings(requested),"Could not apply field preferences")
    _check(old.bindings.interact==original_binding and field.interact_hint=="[K]","Binding hints did not follow new controls")
    _check(not field.grid_preferred and field.inventory_sort==2,"Default inventory view and sort not applied")
    field.grid_preferred = true
    field.inventory_sort = 1
    field._apply_options()
    _check(field.grid_preferred and field.inventory_sort==1,"Reapplying settings unexpectedly changed the active pack view")
    _check(is_equal_approx(sun.light_energy,original_sun) and sun.directional_shadow_max_distance==45.0 and not beam.shadow_enabled,"Shadow options changed daylight or did not apply")
    _check(sky.adjustment_enabled and is_equal_approx(sky.adjustment_saturation,0.7) and is_equal_approx(sky.adjustment_contrast,1.15),"Contrast or saturation not applied")
    field._refresh_hud()
    _check(field.dot.is_visible_in_tree() and field.dot.shape==3 and field.dot.radius==9.0 and not field.status.is_visible_in_tree()
        and not field.indicators.is_visible_in_tree() and not field.survival_hud.is_visible_in_tree()
        and not field.warning_label.is_visible_in_tree(),"Reticle enabled unrelated HUD elements")
    _check(field.diagnostic_label.visible and not field.diagnostic_label.text.contains("draws"),"Compact FPS overlay incorrect")
    _key(KEY_V)
    _key(KEY_V,false)
    await _settle(8)
    _check(wrist.glance>0.0,"Rebound watch toggle lost on key release")
    _key(KEY_V)
    _key(KEY_V,false)
    await _settle(22)
    _check(wrist.glance==0.0,"Rebound watch toggle did not lower")
    _key(KEY_I)
    _check(field.open_view=="pack" and not field.dot.is_visible_in_tree() and not field.diagnostic_label.visible,"Remapped inventory key or HUD suppression failed")
    field._window_focus(false)
    _check(not field.panel.is_visible_in_tree() and field.open_view=="pause","Focus loss left live inventory running")
    field._window_focus(true)
    _key(KEY_ESCAPE)
    field._window_focus(false)
    _check(field.open_view=="pause" and field.player.controls_locked,"Focus loss failed to open the field menu")
    field._window_focus(true)
    _key(KEY_ESCAPE)
    requested.merge({"hud_prompts":true,"hud_objective":true,"hud_condition":true,"hud_captions":true,
        "hud_notices":true,"hud_keys":true,"caption_size":3,"reduced_flash":true,"ui_scale":1.30,"render_scale":0.75},true)
    field._commit_settings(requested)
    await _settle(3)
    if DisplayServer.get_name()!="headless":
        _check(is_equal_approx(root.content_scale_factor,1.30) and is_equal_approx(root.scaling_3d_scale,0.75),"UI and 3D scales not applied independently")
    field.injury_text_seconds = 1.0
    field.damage_flash = 1.0
    field.focus = "field_board"
    field._refresh_hud()
    _check(field.prompt.text.begins_with("[K]") and field.status.visible and field.survival_hud.visible and field.field_overlay.visible,"Optional field information missing")
    _check(field.warning_label.is_visible_in_tree() and field.warning_label.get_theme_font_size("font_size")==26 and field.damage_overlay.color.a==0.0,"Large injury caption or reduced flash failed")
    await _capture("settings-large")
    _check(not field.prompt.get_global_rect().intersects(field.survival_hud.get_global_rect()),"Interaction prompt overlaps the condition card")
    requested.gamepad = true
    requested.pad_bindings.pack = JOY_BUTTON_DPAD_RIGHT
    field._commit_settings(requested)
    _pad(JOY_BUTTON_DPAD_RIGHT)
    _check(field.open_view=="pack" and field.interact_hint=="[X]","Gamepad inventory or prompts failed")
    _pad(JOY_BUTTON_B)
    _check(field.open_view.is_empty(),"B failed to close inventory")
    _pad(JOY_BUTTON_LEFT_SHOULDER)
    _pad(JOY_BUTTON_LEFT_SHOULDER,false)
    await _settle(5)
    _check(wrist.glance>0.0,"Gamepad watch binding failed")
    _pad(JOY_BUTTON_START)
    _check(field.open_view=="pause" and not wrist.visible and wrist.glance==0.0,"Gamepad Menu failed to suspend the watch")
    _pad(JOY_BUTTON_B)
    _check(field.open_view.is_empty(),"Gamepad did not resume")
    field._pad_connection(0,false)
    _check(field.open_view=="pause" and not field.gamepad_hints,"Disconnect did not pause and restore keyboard hints")
    _key(KEY_ESCAPE)
    field.injury_text_seconds = 0.0
    field.damage_flash = 0.0
    field._commit_settings(old)
    await _settle(3)
    _check(not sky.adjustment_enabled and beam.shadow_enabled and sun.directional_shadow_max_distance==100.0,"Original presentation not restored")
    _check_clean_view()

func _check_clean_view() -> void:
    field._refresh_hud()
    _check(not field.field_overlay.visible and not field.panel.is_visible_in_tree()
        and not field.pause_menu.is_visible_in_tree(), "An interface covered the field")
    _check(field.indicators.is_visible_in_tree() and field.indicators.readings.size()==6,"Missing field indicators")
    for control in [field.status, field.survival_hud, field.dot, field.prompt, field.progress,
            field.warning_label, field.damage_overlay, field.notice_label]:
        _check(not control.is_visible_in_tree(), "Visible HUD element " + str(control.get_path()))

func _exercise_pause() -> void:
    _check_clean_view()
    var opened_at := Time.get_ticks_msec()
    _key(KEY_ESCAPE)
    await _settle(3)
    _check(field.open_view == "pause" and field.player.controls_locked and field.resume_button.has_focus()
        and field.pause_menu.is_visible_in_tree() and not field.panel.visible, "Escape did not open the pause menu")
    var menu: Control = field.pause_menu
    var music = menu.get_node("MenuMusic")
    _check(music.is_processing() and not music.playing and music.starts_at_ms >= opened_at+90000
        and music.starts_at_ms <= Time.get_ticks_msec()+90000, "Esc menu did not start a silent 90-second countdown")
    _check(menu.get_node("Backdrop").get_global_rect() == root.get_visible_rect()
        and menu.get_node("Layout/Logo").is_visible_in_tree(), "Pause is missing the full intro layout")
    await _capture("00-pause")
    field.settings_button.pressed.emit()
    _check(field.open_view == "options" and not menu.visible and field.settings_overlay.visible, "Settings did not open")
    _check(not music.is_processing() and not music.playing, "Pause settings left music armed")
    var overlay = field.settings_overlay
    overlay.category_buttons[1].pressed.emit()
    _check(overlay.tabs.get_current_tab_control().name == "Graphics" and overlay.logo.is_visible_in_tree(), "Pause settings did not open Graphics")
    _key(KEY_ESCAPE)
    _check(field.open_view == "options" and overlay.category_buttons[1].has_focus(), "Escape lost the selected category")
    _key(KEY_ESCAPE)
    _check(field.open_view == "pause" and field.settings_button.has_focus(), "Settings did not restore menu focus")
    field.abandon_button.pressed.emit()
    _check(field.open_view == "abandon_confirm" and field.resume_button.has_focus(), "No safe abandon confirmation")
    _check(not music.is_processing() and not music.playing, "Abandon confirmation left music armed")
    await _settle(2)
    await _capture("00-abandon")
    _key(KEY_ESCAPE)
    field.quit_button.pressed.emit()
    _check(field.open_view == "quit_confirm" and field.resume_button.has_focus(), "No safe quit confirmation")
    _check(not music.is_processing() and not music.playing, "Quit confirmation left music armed")
    opened_at = Time.get_ticks_msec()
    field.resume_button.pressed.emit()
    _check(field.open_view == "pause" and field.ledger.phase == STATE.Phase.ACTIVE, "Cancel ended the trip")
    _check(music.is_processing() and music.starts_at_ms >= opened_at+90000, "Back did not restart the full delay")
    music.starts_at_ms = Time.get_ticks_msec()
    await _settle(2)
    _check(music.playing and not music.is_processing(), "Pause music did not start at the deadline")
    field.resume_button.pressed.emit()
    _check(field.open_view.is_empty() and field.player.field_input_active(), "Resume left controls locked")
    _check(music.playing and not music.is_processing(), "Resume cut the music off")
    await create_timer(0.35).timeout
    _check(music.playing and music.volume_linear > 0.0 and music.volume_linear < 1.0, "Resume did not fade music")
    _key(KEY_ESCAPE)
    _check(music.is_processing(), "Reopening during the fade lost the new countdown")
    await create_timer(0.75).timeout
    _check(not music.playing and music.is_processing(), "Old fade interrupted the next visit")
    _key(KEY_ESCAPE)
    _check(not music.is_processing(), "Resume left the next countdown active")
    await _settle(3)
    _check_clean_view()

func _rig(hand: Node3D, side: String) -> void:
    var glove := hand.get_node_or_null("Glove") as Node3D
    var sleeve := hand.get_node_or_null("GloveCuff/FieldSleeve") as MeshInstance3D
    _check(not hand.has_node("WhiteArm") and hand.find_children("*","Skeleton3D",true,false).is_empty(),
        "Duplicate arm or character body on "+side)
    if _check(glove!=null and sleeve!=null and sleeve.mesh is CylinderMesh,"Missing fitted grip or cuff on "+side):
        var parts := glove.find_children("*","MeshInstance3D",true,false)
        _check(not parts.is_empty() and parts.all(func(mesh): return mesh.material_override is ShaderMaterial and mesh.material_override.shader==ARMS.GRIP.Leather),
            "Glove finish missing on "+side)
        _check(sleeve.mesh.material is ShaderMaterial and sleeve.mesh.material.shader==ARMS.GRIP.SkinBuilder.SLEEVE,"Jacket finish missing on "+side)
    _check(hand.find_children("*", "Light3D", true, false).is_empty() and
        hand.find_children("*", "CollisionObject3D", true, false).is_empty(), "World components on " + side)
    for mesh: MeshInstance3D in hand.find_children("*", "MeshInstance3D", true, false):
        if not _check(mesh.layers == ARMS.ARM_LAYER and mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
                "Unexpected field mesh layer or shadow on " + str(mesh.get_path())):
            break

func _equipment() -> void:
    _rig(arms, "r")
    _rig(wrist, "l")
    _check(arms.visible and arms.held_id.is_empty() and not beam.visible and not wrist.visible, "Incorrect resting kit")
    _check(field.player.flashlight == beam and (beam.light_cull_mask & ARMS.ARM_LAYER) == 0,
        "Player beam illuminates its own housing")
    var bulb := arms._model.get_node_or_null("Geometry/Diode") as MeshInstance3D
    if not _check(bulb != null and bulb.material_override is StandardMaterial3D, "Missing flashlight diode"):
        return
    var diode := bulb.material_override as StandardMaterial3D
    await _capture("01-carry")
    _key(KEY_F)
    await _settle(18)
    _check(beam.visible and diode.emission_enabled and field.flashlight_budget_ms > 0, "F failed to light or draw charge")
    await _capture("02-light")
    await _check_lamp_axis(bulb)
    _key(KEY_F)
    _check(not beam.visible and not diode.emission_enabled, "F left beam or diode on")
    _key(KEY_T)
    await _settle(22)
    var digits := wrist.watch.get_node("Digits") as Label3D
    _check(wrist.visible and wrist.watch.backlight and digits.text == "09:15", "T did not show the field clock")
    await _capture("03-watch")
    current_scene.set("sky_hour", 12.5)
    await _settle(2)
    _check(digits.text == "12:30", "Watch did not follow the live sky")
    _key(KEY_T, false)
    await _settle(16)
    _check(not wrist.visible and not wrist.watch.backlight, "Watch remained raised after releasing T")
    field._hold_item(BEANS)
    _key(KEY_Q)
    _check(arms.held_id.is_empty(), "Unowned food appeared in hand")

func _check_lamp_axis(bulb: MeshInstance3D) -> void:
    var lens: Camera3D = field.camera
    var regular := lens.fov
    for angle in [65, 78, 95]:
        lens.fov = angle
        for inspect in [false, true]:
            if arms.inspecting != inspect:
                _key(KEY_H)
            await _settle(18)
            _check(beam.visible and arms.visible and arms.inspecting == inspect, "Flashlight pose lost at FOV %s" % angle)
            var forward := -beam.global_basis.z
            var axis := -arms._model.global_basis.z
            # The mesh cylinder is rotated. The torch root defines its axis.
            if _check(axis.dot(forward) > 0.999, "Flashlight turned away from the live beam"):
                for distance: float in [1.0, 3.0]:
                    var target := beam.global_position + forward * distance
                    var along := (target - bulb.global_position).dot(forward) / axis.dot(forward)
                    var hit := bulb.global_position + axis * along
                    _check(hit.distance_to(target) < 0.005, "Torch missed the beam centre at %s m, FOV %s" % [distance, angle])
            if inspect:
                await _capture("02-inspect-%s" % angle)
    _key(KEY_H)
    lens.fov = regular
    await _settle(18)

func _check_dock() -> void:
    var screen := root.get_visible_rect()
    var rect: Rect2 = field.panel.get_global_rect()
    _check(field.panel.is_visible_in_tree() and screen.encloses(rect) and rect.position.x>screen.get_center().x,
        "Inventory obscures the center or extends outside the window")
    _check(field.inventory_background.color.a==0.0 and field.inventory_live_bar.is_visible_in_tree()
        and field.player.controls_locked,"Inventory needs a visible world and locked field controls")
    _check(not field.inventory_warning.visible and field.inventory_vitals.is_visible_in_tree()
        and field.inventory_vitals.values[0].text==str(ceili(field.condition.health)),
        "Idle inventory should show vitals without a status badge")
    var view: VIEW = field.pack_grid_view
    var show_gear: bool = field.open_view=="pack" and view.is_visible_in_tree()
    _check(field.inventory_gear.is_visible_in_tree()==show_gear,"Equipment slots leaked into another view")
    if show_gear:
        _check(field.inventory_gear.get_child_count()==6 and field.inventory_charge.text=="%d%%" % field._flashlight_percent(),
            "Expected hands and five equipment slots with battery charge")
    if view.is_visible_in_tree():
        var extent := view.size - Vector2(0, VIEW.BAR)
        _check((Vector2(VIEW.BOARD) * view._cell_size()).is_equal_approx(extent)
            and view._cell(Vector2.ONE)==Vector2i.ZERO
            and view._cell(extent - Vector2.ONE)==VIEW.BOARD - Vector2i.ONE,
            "Inventory slots must fill the grid and accept input at both corners")

func _stock_pack() -> bool:
    # Gather the four recipe supplies from the live household roll in one
    # cupboard to exercise the same drag, cancel and exact-slot operations.
    var unit := field.household_stores[SOURCE] as StaticBody3D
    var home := unit.get_node("../..") as Node3D
    var test_items := {}
    for id in [BEANS,"smoked_sprats","pickled_cucumbers","cookware"]:
        for shelf: Dictionary in field.ledger.remaining.values():
            if int(shelf.get(id,0))>0:
                shelf[id] -= 1
                if shelf[id]==0:
                    shelf.erase(id)
                test_items[id] = 1
                break
    var spare: Dictionary = field.ledger.remaining["store_ruin_s04_entry"]
    for id in field.ledger.remaining[SOURCE]:
        spare[id] = int(spare.get(id,0))+int(field.ledger.remaining[SOURCE][id])
    field.ledger.remaining[SOURCE] = test_items
    field.player.global_position = home.to_global(Vector3(1.017,.06,1.092))
    field.player.velocity = Vector3.ZERO
    field.player.reset_physics_interpolation()
    await _settle(22)
    var dir: Vector3 = field.camera.global_position.direction_to(unit.global_position)
    field.player.rotation.y = atan2(-dir.x,-dir.z)
    field.player.pitch = asin(dir.y)
    field.player.head.rotation.x = field.player.pitch
    await _settle(5)
    field._interact(field._ray_target())
    if not _check(field.open_view == "source" and field.opened_source == SOURCE, "Pantry did not open"):
        return false
    var opened_at: float = field.condition.elapsed
    await _settle(36)
    _check_dock()
    _check(field.condition.elapsed>opened_at,"Looting stopped field simulation")
    await _capture("03a-container")
    var view: VIEW = field.pack_grid_view
    var card: Control
    for child in field.rows.get_children():
        if child.get_meta("item_id", "") == BEANS:
            card = child
            break
    if not _check(card != null and view.visible, "Missing draggable source item"):
        return false
    field.inventory_scroll.ensure_control_visible(card)
    await _settle(2)
    var grab := card.get_global_rect().position + Vector2(28, 25)
    var outside := view.global_position - Vector2(36, -112)
    var stock: int = field.ledger.remaining.hash()
    _pointer_at(grab, true)
    _move_to(outside)
    await _settle(2)
    _check(view._lifted and view._preview.is_visible_in_tree() and not view._over_board(),
        "Source item didn't follow the pointer outside the board")
    await _capture("03b-pickup")
    _pointer_at(outside, false)
    _check(not view._lifted and field.ledger.remaining.hash() == stock and field.ledger.pack.is_empty(),
        "Releasing outside the grid changed the container")
    _pointer_at(grab, true)
    _pointer(view, Vector2i(3, 2), false)
    await _settle(4)
    var index := view.grid.index_of(BEANS)
    if not _check(index >= 0 and view.grid.at_cell(Vector2i(3, 2)) == index and
            field.ledger.pack.get(BEANS, 0) == 1 and field.ledger.remaining[SOURCE].get(BEANS, 0) == 0,
            "Dragging from the container did not place exactly one tin in the chosen slot"):
        return false
    await _capture("03c-transfer")
    field._inspect_inventory_item("cookware")
    var reusable := false
    for label: Label in field.rows.find_children("*", "Label", true, false):
        if label.text.begins_with("Reusable at the staff hotplate"):
            reusable = true
    _check(reusable, "The saucepan inspector does not explain its kitchen use")
    for id in ["smoked_sprats", "pickled_cucumbers", "cookware"]:
        var before := int(field.ledger.remaining[SOURCE].get(id, 0))
        field._take(id)
        if not _check(before > 0 and int(field.ledger.remaining[SOURCE].get(id, 0)) == before - 1
                and field.ledger.pack.get(id, 0) == 1, "Could not transfer one " + id):
            return false
    field._close()
    return true

func _pointer(view: VIEW, cell: Vector2i, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
    # Exercise routing, including overlays and grid focus, in viewport coordinates.
    var local := (Vector2(cell) + Vector2.ONE * 0.5) * view._cell_size()
    var at := view.get_global_transform_with_canvas() * local
    _pointer_at(at, pressed, button)

func _move_to(at: Vector2) -> void:
    var motion := InputEventMouseMotion.new()
    if field.pack_grid_view._lifted:
        motion.button_mask = MOUSE_BUTTON_MASK_LEFT
        motion.relative = at - (field.pack_grid_view.global_position + field.pack_grid_view._pointer)
        motion.screen_relative = motion.relative
    motion.position = at
    motion.global_position = at
    root.push_input(motion, true)

func _pointer_at(at: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
    _move_to(at)
    var event := InputEventMouseButton.new()
    event.button_index = button
    event.pressed = pressed
    event.position = at
    event.global_position = at
    root.push_input(event, true)

func _exercise_pack() -> void:
    var ledger: STATE = field.ledger
    var initial := ledger.accounting_snapshot()
    var weight := ledger.weight_g()
    var stock := ledger.remaining.hash()
    field._hold_item("cookware")
    _check(arms.held_id.is_empty(), "Unsupported cookware equipped")
    field.show_field_hud = true
    field._refresh_hud()
    _check(field.survival_supplies.text.begins_with("Food 3 ") and field._ready_supply(0) == BEANS,
        "Real food is missing from the HUD or ready-use slot")
    field.show_field_hud = false
    _check_clean_view()
    for id in [BEANS, "smoked_sprats", "pickled_cucumbers", ""]:
        _key(KEY_Q)
        var expected := VISUALS.scene_path("flashlight" if id == "" else id)
        _check(arms._glove.scene_file_path==ARMS.GRIP.Equipment.GLOVES[ARMS.GRIP.grip_index(id)].resource_path,"Grip did not follow "+id)
        _check(arms.held_id == id and arms._model.scene_file_path == expected, "Q selected the wrong model for " + expected)

    field._open("pack")
    await _settle(8)
    var view: VIEW = field.pack_grid_view
    var grid: GRID = field.pack_grid
    var index := grid.index_of(BEANS)
    if not _check(view != null and view.is_visible_in_tree() and view.grid == grid and index >= 0,
            "Live pack did not bind its carried items"):
        return
    if DisplayServer.get_name() != "headless":
        _check(view._views.get(BEANS) is SubViewport, "Missing 3D beans preview")
    for key in [KEY_Q, KEY_H, field.options.bindings.stow, KEY_T, KEY_F]:
        _key(key)
    await _settle(3)
    _check(not arms.visible and not arms.stowed and not arms.inspecting and arms.held_id.is_empty()
        and not wrist.visible and not beam.visible, "Pack let field controls through")
    _key(KEY_T, false)
    _check_dock()
    await _capture("04-pack")

    var shortcuts := field.rows.get_node_or_null("QuickUse") as HBoxContainer
    _check(shortcuts!=null and shortcuts.get_child_count()==3
        and shortcuts.get_child(0).get_meta("ready_use_id","")==BEANS,
        "Quick-use bar lost the available food or a shortcut")
    # Lift the bottom cell of the upright tin. It becomes the left cell after R.
    var origin: Vector2i = grid.entries[index].pos
    _pointer(view, origin + Vector2i.DOWN, true)
    var from := view._preview.global_position
    var shift := Vector2(5, 7)
    _move_to(view.global_position + view._pointer + shift)
    _check((view._preview.global_position - from).is_equal_approx(shift), "Preview snapped to a cell during a small motion")
    await _settle(1)
    var off_grid := view.get_global_rect().end + Vector2(26, -120)
    _move_to(off_grid)
    _check(view._preview.is_visible_in_tree() and not view._over_board() and
        grid.entries[index].pos == origin, "Item clipped or committed while outside the grid")
    await _capture("04a-floating")
    _key(KEY_R) # Rotation is local to the open pack.
    _move_to(view.global_position + Vector2(5.63, 4.27) * view._cell_size())
    await _capture("04b-rotate")
    _pointer(view, DEST, false)
    var moved: Dictionary = grid.entries[index].duplicate()
    _check(moved.pos == DEST and moved.rotated and moved["size"] == Vector2i(2, 1)
        and grid.at_cell(origin) == -1 and grid.at_cell(DEST + Vector2i.RIGHT) == index,
        "Dragging and rotating the tin did not move both occupied cells")
    _pointer(view, DEST, true)
    _pointer(view, grid.entries[grid.index_of("cookware")].pos, false)
    _check(not view._lifted and grid.entries[index] == moved, "Occupied drop displaced a stack")
    _pointer(view, DEST, true)
    _check(view._lifted, "Window pointer could not pick up the moved tin")
    _pointer(view, origin, true, MOUSE_BUTTON_RIGHT)
    _pointer(view, origin, false, MOUSE_BUTTON_RIGHT)
    _pointer(view, origin, false)
    _check(not view._lifted and grid.entries[index] == moved, "Cancel did not restore both cells")
    field.filter_control.item_selected.emit(STATE.INVENTORY_FILTERS.find("household"))
    await _settle(3)
    _check(view.selected_id == "cookware" and not view._matches(moved), "Category filter did not isolate cookware")
    _pointer(view, DEST, true)
    _pointer(view, origin, false)
    _check(grid.entries[index] == moved, "Hidden tin could be dragged")
    await _capture("05-filter")
    field.inventory_reset.pressed.emit()
    field.inventory_search.text = "beans"
    field.inventory_search.text_changed.emit("beans")
    _check(view.selected_id == BEANS and view._matches(moved), "Name search failed to restore the tin")
    field.grid_toggle.pressed.emit()
    _check(not view.visible, "List toggle did not hide the grid")
    await _settle(3)
    _check_dock()
    await _capture("05-list")
    field.grid_toggle.pressed.emit()
    field._close()
    field._open("pack")
    await _settle(8)
    _check(view.is_visible_in_tree() and field.inventory_query.is_empty() and field.inventory_filter == "all"
        and grid.index_of(BEANS) == index and grid.entries[index] == moved, "Reopening lost layout or kept a filter")
    _pointer(view, DEST, true)
    _pointer(view, DEST, false)
    await _capture("06-reopened")
    _pointer(view, DEST, true)
    _key(KEY_ESCAPE)
    _check(not view._lifted and field.open_view == "pack" and grid.entries[index] == moved, "Escape failed to cancel the drag")
    _pointer(view, DEST, true)
    field._close()
    _check(not view._lifted and grid.entries[index] == moved, "Closing the inventory left a pending drag")
    field._open("pack")
    var hold: Button
    for button: Button in field.rows.find_children("*", "Button", true, false):
        if button.text == "Hold" and button.is_visible_in_tree() and not button.disabled:
            hold = button
            break
    if not _check(hold != null and view.selected_id == BEANS, "Selected food has no Hold action"):
        return
    hold.pressed.emit()
    await _settle(16)
    _check(field.open_view.is_empty() and arms.visible and arms.held_id == BEANS, "Hold did not equip the selected food")
    _rig(arms, "r")
    await _capture("07-beans")
    var carry := arms.position
    _key(KEY_H)
    await _settle(16)
    _check(arms.inspecting and arms.position.y > carry.y, "H did not raise the held food")
    await _capture("08-inspect")
    _key(field.options.bindings.stow)
    _check(arms.stowed and not arms.visible and not arms.inspecting, "Stow failed to hide or end inspection")
    _key(field.options.bindings.stow)
    _check(arms.visible and arms.held_id == BEANS, "Stow did not restore the held food")
    _key(KEY_F)
    _check(beam.visible and arms.held_id.is_empty(), "F did not switch to the flashlight")
    _key(KEY_F)
    _check(not beam.visible and arms.held_id == BEANS, "F did not restore the provision")
    _check(ledger.accounting_snapshot() == initial and ledger.weight_g() == weight and ledger.remaining.hash() == stock,
        "Holding or rearranging stock changed the ledger")
    field._open("pack")
    field._discard(BEANS)
    field._close()
    _check(not ledger.pack.has(BEANS) and grid.index_of(BEANS) < 0 and grid.at_cell(DEST) == -1
        and ledger.accounting_snapshot().balanced, "Discard left stale inventory")
    _check(arms.held_id.is_empty() and field.held_food.is_empty() and arms._model.scene_file_path == VISUALS.scene_path("flashlight"),
        "Discarding the last held tin left an invalid hand model")

    field._hold_item("smoked_sprats")
    field.condition.energy = 35
    field._open("pack")
    _key(KEY_1, true, true)
    _check(not ledger.pack.has("smoked_sprats") and field.condition.energy == 60 and arms.held_id.is_empty(),
        "Ready-use did not consume the displayed provision or clear the grip")
    field._close()
    field._hold_item("pickled_cucumbers")
    await _exercise_boundary()
    _key(field.options.bindings.arrival)
    _check(field.open_view=="abandon_confirm" and ledger.phase==STATE.Phase.ACTIVE,"Return bypassed abandonment confirmation")
    field.quit_button.pressed.emit()
    _check(ledger.phase==STATE.Phase.ABANDONED and ledger.pack.is_empty() and not field.profile.data.active
        and arms.held_id.is_empty() and field.held_food.is_empty(),"Confirmed abandonment did not clear carried supplies")

func _exercise_boundary() -> void:
    var player: CharacterBody3D = field.player
    var land = current_scene.land
    var z := -734.5
    var x: float = land.main_road_x(z)
    var cargo: Dictionary = field.ledger.pack.duplicate()
    var abandoned: int = field.profile.data.abandoned
    player.position = Vector3(x,land.surface_height_at(x,z)+0.05,z)
    player.rotation.y = 0.0
    player.velocity = Vector3.ZERO
    Input.action_press("ashfall_forward")
    await _settle(42)
    Input.action_release("ashfall_forward")
    _check(absf(player.position.z+735)<0.01 and player.is_on_floor(),"North road did not stop at the world edge")
    player.position.y = -25.0
    await _settle(6)
    _check(player.is_on_floor() and absf(player.position.z+735)<0.1,"Fall recovery moved the player away from the road")
    _check(not cargo.is_empty() and field.ledger.phase==STATE.Phase.ACTIVE and field.ledger.pack==cargo
        and field.profile.data.active and field.profile.data.abandoned==abandoned and arms.held_id=="pickled_cucumbers",
        "World safety ended the expedition or changed carried items")

func _shutdown(level: Node3D) -> void:
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    if field.cues != null:
        field.cues.shutdown()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    # The mixer runs in real time even during fixed-FPS headless tests.
    await _drain_audio()
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    await _drain_audio()
    _check(not is_instance_valid(level), "Field scene did not release")
    print("ASHFALL_FIELD_KIT: ", "PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)

func _drain_audio() -> void:
    var deadline := Time.get_ticks_msec() + 500
    while Time.get_ticks_msec() < deadline:
        await process_frame
