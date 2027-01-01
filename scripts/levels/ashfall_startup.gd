extends Control
const INTRO_MUSIC_DELAY := 10
const VERBOVE_PATH := "res://scenes/levels/verbove.tscn"
const LEVEL_PATH := "res://scenes/levels/crossroads.tscn"
const OPTIONS = preload("res://scripts/levels/crossroads_options.gd")
const SETTINGS_PANEL = preload("res://scripts/ui/ashfall_settings_panel.gd")
const PROFILE_STORE = preload("res://scripts/levels/crossroads_progress.gd")
const Picker = preload("res://scripts/ui/new_game.gd")
var picker: Picker
var blackout_load: Button
var blackout_profile := ""
var options := OPTIONS.new()
var settings_overlay: SETTINGS_PANEL
var prepared_level: PackedScene
var current_profile := ""
var switcher: Button
var start_in_verbove:=PROFILE_STORE.launch_verbove()
var preparing := false
var transitioning := false
@onready var enter_button: Button = $Layout/Actions/Enter
@onready var load_button: Button = $Layout/Actions/Load

func _ready() -> void:
    PROFILE_STORE.lab_selected=false
    PROFILE_STORE.verbove=start_in_verbove
    options.load_options(OS.get_environment("ASHFALL_EPHEMERAL_PROFILE")=="1" or DisplayServer.get_name()=="headless")
    if (OS.is_debug_build() or OS.has_feature("crossroads_playtest")) and "--post-lab" in OS.get_cmdline_user_args():
        # The dedicated preview borrows display and accessibility preferences, then
        # takes the existing memory-only profile route. Never replace Load Game.
        get_tree().set_meta("ashfall_session_options",options.snapshot())
        OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
        options.apply_global(get_tree().root,DisplayServer.get_name()!="headless")
        await _request_level()
        if prepared_level!=null:
            _new_game()
            return
    options.apply_global(get_tree().root,true)
    get_window().focus_exited.connect(_window_focus.bind(false))
    get_window().focus_entered.connect(_window_focus.bind(true))
    _install_switcher()
    blackout_load=load_button.duplicate(0) as Button
    blackout_load.name="LoadBlackout"
    blackout_load.text="[ Load Blackout ]"
    $Layout/Actions.add_child(blackout_load)
    $Layout/Actions.move_child(blackout_load,load_button.get_index()+1)
    blackout_load.pressed.connect(func(): _enter_level(blackout_profile,false))
    _read_selection()
    _bind_actions()

func _read_selection() -> void:
    current_profile=""
    DisplayServer.window_set_title(PROFILE_STORE.window_title())
    var selection := PROFILE_STORE.selection_path()
    var legacy := PROFILE_STORE.default_profile()
    if FileAccess.file_exists(selection):
        var path := FileAccess.get_file_as_string(selection).strip_edges()
        if PROFILE_STORE.valid_session_profile(path) and not path.ends_with("_blackout"):
            current_profile = path
    elif FileAccess.file_exists(legacy+".0.json") or FileAccess.file_exists(legacy+".1.json"):
        current_profile = legacy
    blackout_profile=""
    if PROFILE_STORE.verbove and FileAccess.file_exists(PROFILE_STORE.blackout_selection()):
        var saved:=FileAccess.get_file_as_string(PROFILE_STORE.blackout_selection()).strip_edges()
        if PROFILE_STORE.valid_session_profile(saved) and saved.ends_with("_blackout"):
            blackout_profile=saved
    blackout_load.visible=not blackout_profile.is_empty()
    blackout_load.disabled=true
    if switcher:
        var location:="VERBOVE   /   1980"
        if not PROFILE_STORE.verbove:
            location="CROSSROADS   /   TEST RANGE" if PROFILE_STORE.desk_playtest() else "CROSSROADS   /   CAMPAIGN"
        switcher.text="  ‹   %s   ›     ·     F2  SWITCH MAP  "%location
    enter_button.disabled=true
    load_button.disabled=true

func _install_switcher() -> void:
    switcher=Button.new()
    switcher.name="Location"
    switcher.flat=true
    # The cursor can start on this button. Keep the hint in its own row
    # so a delayed tooltip cannot cover New Game or Load Game.
    switcher.accessibility_description="Change maps with F2. Each map has its own saves."
    switcher.add_theme_font_size_override("font_size",16)
    switcher.add_theme_color_override("font_color",Color("c8b797"))
    switcher.add_theme_color_override("font_hover_color",Color("ffdfac"))
    $Layout/Actions.add_child(switcher)
    $Layout/Actions.move_child(switcher,0)
    switcher.pressed.connect(_change_map)

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.keycode==KEY_F2 and event.pressed and not event.echo:
        _change_map()
        get_viewport().set_input_as_handled()

func _change_map() -> void:
    if transitioning or is_instance_valid(settings_overlay) or switcher==null or is_instance_valid(picker):
        return
    PROFILE_STORE.verbove=not PROFILE_STORE.verbove
    PROFILE_STORE.lab_selected=not PROFILE_STORE.verbove
    prepared_level=null
    _read_selection()
    if preparing: return
    await get_tree().process_frame
    if DisplayServer.get_name()!="headless": await RenderingServer.frame_post_draw
    _request_level()

func _bind_actions() -> void:
    enter_button.pressed.connect(_choose_game)
    load_button.pressed.connect(_load_game)
    $Layout/Actions/Settings.pressed.connect(_show_settings)
    $Layout/Actions/Quit.pressed.connect(_quit_game)
    $MenuMusic.arm(INTRO_MUSIC_DELAY)
    await get_tree().process_frame
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    call_deferred("_request_level")

func _window_focus(focused: bool) -> void:
    options.apply_focus(focused)

func _request_level() -> void:
    if preparing or transitioning or prepared_level!=null:return
    preparing=true
    while not transitioning:
        var started:=Time.get_ticks_msec()
        var village:=PROFILE_STORE.verbove
        if village:
            prepared_level=await _prepare_village()
            var elapsed:=Time.get_ticks_msec()-started
            # A map switch or quit also returns null, without a resource failure.
            var outcome:="staged"
            if transitioning or not PROFILE_STORE.verbove:
                outcome="canceled"
            elif prepared_level==null:
                outcome="failed"
            print_verbose("ASHFALL_STARTUP_RESOURCE_LOAD: Verbove ",outcome," ms=",elapsed)
        else:
            # Retain the existing Crossroads loader and its shutdown checks.
            prepared_level=ResourceLoader.load(LEVEL_PATH,"PackedScene") as PackedScene
            print_verbose("ASHFALL_STARTUP_RESOURCE_LOAD: main_thread ms=",Time.get_ticks_msec()-started)
        if village==PROFILE_STORE.verbove: break
        prepared_level=null
        await get_tree().process_frame
    preparing=false
    enter_button.text="[ New Game ]"
    if transitioning:return
    if prepared_level==null:
        enter_button.text="[ Map unavailable ]"
        push_error("Unable to load the game scene")
        return
    enter_button.disabled=false
    load_button.disabled=current_profile.is_empty()
    blackout_load.disabled=blackout_profile.is_empty()
    if not is_instance_valid(settings_overlay):
        enter_button.grab_focus()

func _prepare_village() -> PackedScene:
    # Keep a strong reference to each completed part until the parent scene
    # acquires it from the resource cache. One renderer frame per batch keeps
    # the intro interactive and lets a map switch cancel this load cleanly.
    var parts:=PackedStringArray()
    for dependency in ResourceLoader.get_dependencies(VERBOVE_PATH):
        var piece:=dependency.get_slice("::",2) if dependency.contains("::") else dependency
        if piece.ends_with("verbove_houses.tscn"):
            for dep in ResourceLoader.get_dependencies(piece):
                parts.append(dep.get_slice("::",2) if dep.contains("::") else dep)
        if not piece.is_empty():parts.append(piece)
    var cache:Array[Resource]=[]
    var begin:=Time.get_ticks_msec()
    for piece in parts:
        if transitioning or not PROFILE_STORE.verbove:return null
        if piece.is_empty():continue
        var resource:=ResourceLoader.load(piece)
        if resource==null:return null
        cache.append(resource)
        if Time.get_ticks_msec()-begin>=18:
            var ratio:=roundi(99.*cache.size()/parts.size())
            enter_button.text="[ Loading   %d%% ]"%ratio
            await get_tree().process_frame
            begin=Time.get_ticks_msec()
    if transitioning or not PROFILE_STORE.verbove:return null
    return ResourceLoader.load(VERBOVE_PATH,"PackedScene") as PackedScene

func _quit_game() -> void:
    if transitioning or is_instance_valid(settings_overlay):
        return
    transitioning = true
    await $MenuMusic.finish_for_quit()
    while preparing: await get_tree().process_frame
    get_tree().quit()

func _choose_game() -> void:
    if not PROFILE_STORE.verbove:
        _new_game()
        return
    if transitioning or is_instance_valid(picker):
        return
    $Layout.hide()
    picker=Picker.new()
    picker.canceled.connect(_close_picker)
    picker.chosen.connect(_new_game)
    add_child(picker)

func _close_picker() -> void:
    picker.hide()
    picker.queue_free()
    picker=null
    $Layout.show()
    enter_button.grab_focus()

func _new_game(mode: String="") -> void:
    var prefix := PROFILE_STORE.game_prefix()+"%d_%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()]
    if not mode.is_empty():
        prefix+="_"+mode
        picker.hide()
    _enter_level(prefix,true)

func _load_game() -> void:
    if not current_profile.is_empty():
        _enter_level(current_profile,false)

func _enter_level(prefix: String, is_new: bool) -> void:
    if transitioning or is_instance_valid(settings_overlay) or prepared_level == null:
        return
    transitioning = true
    enter_button.disabled = true
    load_button.disabled = true
    blackout_load.disabled = true
    var tree := get_tree()
    tree.set_meta("ashfall_profile_path",prefix)
    # Changing scenes removes the intro player, so finish any audible tail first.
    await $MenuMusic.fade_out()
    await tree.process_frame
    if DisplayServer.get_name() != "headless":
        await RenderingServer.frame_post_draw
    call_deferred("_change_level",prefix,is_new)

func _change_level(prefix: String, is_new: bool) -> void:
    var tree := get_tree()
    if prepared_level == null or not prepared_level.can_instantiate():
        _reject_transition(tree,"Unable to instantiate game scene")
        return
    var selection_temp := ""
    if is_new and OS.get_environment("ASHFALL_EPHEMERAL_PROFILE") != "1":
        # Keep the existing Load Game selection until the scene accepts the handoff.
        selection_temp = prefix+".selection.tmp"
        var pointer := FileAccess.open(selection_temp,FileAccess.WRITE)
        if pointer == null:
            _reject_transition(tree,"Unable to prepare game profile selection")
            return
        pointer.store_string(prefix)
        pointer.flush()
        var write_error := pointer.get_error()
        pointer.close()
        if write_error != OK:
            DirAccess.remove_absolute(ProjectSettings.globalize_path(selection_temp))
            _reject_transition(tree,"Unable to write game profile selection")
            return
    if is_new and is_instance_valid(picker):
        tree.set_meta("verbove_briefing",prefix.ends_with("_blackout"))
    tree.set_meta("ashfall_start_at_police",true)
    var error := tree.change_scene_to_packed(prepared_level)
    if error != OK:
        if not selection_temp.is_empty():
            DirAccess.remove_absolute(ProjectSettings.globalize_path(selection_temp))
        _reject_transition(tree,"Unable to enter game: "+str(error))
        return
    if not selection_temp.is_empty():
        var temp_abs := ProjectSettings.globalize_path(selection_temp)
        var selection:=PROFILE_STORE.blackout_selection() if prefix.ends_with("_blackout") else PROFILE_STORE.selection_path()
        var pointer_abs := ProjectSettings.globalize_path(selection)
        if DirAccess.rename_absolute(temp_abs,pointer_abs)!=OK:
            DirAccess.remove_absolute(temp_abs)
            push_error("Unable to select the new game as the Load Game profile; previous selection preserved")
    current_profile = prefix
    prepared_level = null

func _reject_transition(tree: SceneTree, message: String) -> void:
    tree.remove_meta("verbove_briefing")
    if is_instance_valid(picker):
        _close_picker()
    tree.remove_meta("ashfall_start_at_police")
    tree.remove_meta("ashfall_profile_path")
    transitioning = false
    $MenuMusic.arm(INTRO_MUSIC_DELAY)
    push_warning(message)
    enter_button.disabled = false
    load_button.disabled = current_profile.is_empty()
    blackout_load.disabled = blackout_profile.is_empty()
    enter_button.grab_focus()



func _show_settings() -> void:
    if transitioning:
        return
    if is_instance_valid(settings_overlay):
        return
    $MenuMusic.fade_out()
    settings_overlay = SETTINGS_PANEL.new()
    add_child(settings_overlay)
    settings_overlay.configure(options,_commit_settings,_hide_settings)

func _commit_settings(values: Dictionary) -> bool:
    options.assign_values(values)
    options.apply_global(get_tree().root)
    get_tree().set_meta("ashfall_session_options",options.snapshot())
    return options.save_options()

func _hide_settings() -> void:
    settings_overlay.hide()
    settings_overlay.queue_free()
    settings_overlay = null
    $MenuMusic.arm(INTRO_MUSIC_DELAY)
    $Layout/Actions/Settings.grab_focus()
