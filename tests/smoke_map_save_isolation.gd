extends SceneTree
## Launch with tests/run_map_save_isolation.py. Never run against player data.
## Exercise real boot/menu selection and ledger I/O, substituting only the destination
## of the scene handoff. This does not drive a player through two live expeditions.

const BOOT = preload("res://scenes/levels/ashfall_startup.tscn")
const STORE = preload("res://scripts/levels/crossroads_progress.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const VILLAGE := "user://verbove_game_1101_11"
const RANGE := "user://ashfall_playtest_game_2202_22"
const VILLAGE_POINTER := "user://verbove_selection.txt"
const RANGE_POINTER := "user://ashfall_playtest_current_profile.txt"
const PROFILE := "ashfall_profile_path"
const POLICE := "ashfall_start_at_police"
var menu
var stage := OS.get_environment("ASHFALL_QA_STAGE")
var checks := 0
var failures := 0

func _initialize() -> void:
    _run.call_deferred()

func _isolated() -> bool:
    var tag := OS.get_environment("ASHFALL_QA_NAME")
    var token := tag.trim_prefix("Northline_QA_")
    if not tag.begins_with("Northline_QA_") or token.length()!=32 or not token.is_valid_hex_number(false):
        return false
    if DisplayServer.get_name()!="headless" or not OS.get_cmdline_user_args().is_empty():
        return false
    if OS.get_environment("ASHFALL_EPHEMERAL_PROFILE")!="1" or OS.get_environment("ASHFALL_HEADLESS_ACCEPTANCE")!="1":
        return false
    if ProjectSettings.get_setting("application/config/name")!=tag:
        return false
    var project := ProjectSettings.globalize_path("res://").trim_suffix("/")
    var folder := project.get_base_dir()
    var vendor := "Godot" if OS.get_name()=="Windows" else "godot"
    var expected := folder.path_join("data").path_join(vendor).path_join("app_userdata").path_join(tag)
    return folder.get_file().begins_with("ashfall-map-qa-") and project.get_file()=="project" \
        and OS.get_user_data_dir().simplify_path()==expected and DirAccess.dir_exists_absolute(expected)

func _check(ok: bool, description: String) -> bool:
    checks+=1
    if not ok:
        failures+=1
        push_error("MAP_SAVE %s | %s" % [stage,description])
    return ok

func _run() -> void:
    if not _isolated():
        printerr("MAP_SAVE refused. Use tests/run_map_save_isolation.py with a fresh project copy.")
        quit(2)
        return
    match stage:
        "seed":
            if not _check(DirAccess.get_files_at("user://").is_empty(),"Fixture directory already contains files"):
                quit(2)
                return
            _seed(VILLAGE,VILLAGE_POINTER,1,2)
            _seed(RANGE,RANGE_POINTER,2,1)
        "switch":
            await _switch_and_depart()
        "recover":
            await _check_recovery()
        "verify":
            _ledger(VILLAGE,590000,2,1,0,0,3)
            _ledger(RANGE,580000,0,2,1,1,5)
        _:
            _check(false,"Unknown test stage")
    _check(FileAccess.get_file_as_string(VILLAGE_POINTER)==VILLAGE,"Wrong final Verbove pointer")
    _check(FileAccess.get_file_as_string(RANGE_POINTER)==RANGE,"Wrong final Crossroads pointer")
    _check(not FileAccess.file_exists("user://ashfall_current_profile.txt"),"Campaign selection created")
    if is_instance_valid(current_scene):
        current_scene.queue_free()
    for frame in 3:
        await process_frame
    print("MAP_SAVE ",stage," PASS" if failures==0 else " FAIL"," | ",checks," checks")
    quit(0 if failures==0 else 1)

func _point(path: String, value: String) -> bool:
    var file := FileAccess.open(path,FileAccess.WRITE)
    if not _check(file!=null,"Cannot create test pointer"):
        return false
    file.store_string(value)
    file.close()
    return _check(FileAccess.get_file_as_string(path)==value,"Fixture selection did not persist")

func _seed(prefix: String, pointer: String, reservations: int, packs: int) -> void:
    var ledger := STORE.new()
    var run := STATE.new()
    var staged := {}
    # Disk I/O is explicitly confined to the runner's temporary user directory.
    if not _check(ledger.open_profile(prefix),"Could not create fixture ledger"):
        return
    for i in reservations:
        _check(ledger.reserve_flashlight_charge()==10000,"Expected a ten-second charge reservation")
    for i in packs:
        _check(ledger.take_reception_battery(run,staged,false),"Could not stage desk spare")
    _check(staged=={"batteries":packs} and ledger.data.stash==staged,"Spare count at seed")
    _point(pointer,prefix)

func _ledger(prefix: String, charge: int, packs: int, desk: int, started: int, abandoned: int, revision: int):
    var ledger := STORE.new()
    if not _check(ledger.open_profile(prefix),"Cannot reopen ledger "+prefix):
        return null
    var actual := ledger.data
    var expected := {"batteries":packs} if packs>0 else {}
    var report := "%s | %d ms | stash %s | desk %d | runs %d | abandoned %d | revision %d" % [
        prefix,ledger.equipment_state().flashlight_ms,actual.stash,ledger.reception_packs_left(),
        actual.started,actual.abandoned,actual.revision]
    print("LEDGER ",report)
    _check(ledger.equipment_state().flashlight_ms==charge,"Charge mismatch "+report)
    _check(actual.stash==expected and ledger.ready_reception_packs()==packs,"Inventory mismatch "+report)
    _check(ledger.reception_packs_left()==desk,"Desk refill or loss "+report)
    _check(not actual.active and not actual.has("active_staged") and actual.revision==revision,"Recovery state "+report)
    _check(actual.started==started and actual.abandoned==abandoned and actual.completed==0 and actual.credits==0,
        "History mismatch "+report)
    var forfeited := {"batteries":1} if abandoned==1 else {}
    _check(actual.balance.forfeited==forfeited,"Incorrect loss receipt "+report)
    return ledger

func _boot() -> void:
    if is_instance_valid(current_scene):
        current_scene.queue_free()
        await process_frame
    menu=BOOT.instantiate()
    root.add_child(menu)
    current_scene=menu
    _check(STORE.verbove and not STORE.desk_playtest(),"Default startup must select Verbove")

func _f2() -> void:
    # Simulate key down, one auto-repeat and key up. Exactly one switch is valid.
    for event in 3:
        var key := InputEventKey.new()
        key.pressed=event!=2
        key.echo=event==1
        key.keycode=KEY_F2
        root.push_input(key,true)

func _ready_map(village: bool, available: bool=true) -> bool:
    var start := Time.get_ticks_msec()
    while menu.enter_button.disabled and Time.get_ticks_msec()-start<60000:
        await process_frame
    var label := "VERBOVE" if village else "CROSSROADS"
    var scene: String = menu.VERBOVE_PATH if village else menu.LEVEL_PATH
    var profile := VILLAGE if village else RANGE
    var elapsed := Time.get_ticks_msec()-start
    var actual: String = menu.prepared_level.resource_path if menu.prepared_level!=null else "<none>"
    var state := "%s after %d ms | scene %s | preparing %s | New disabled %s | Load disabled %s" % [
        label,elapsed,actual,menu.preparing,menu.enter_button.disabled,menu.load_button.disabled]
    if not _check(elapsed<60000 and not menu.preparing and not menu.enter_button.disabled and menu.prepared_level!=null,
            "No ready scene for "+state):
        return false
    _check(actual==scene and menu.switcher.text.contains(label),"Wrong scene or label "+state)
    _check(STORE.verbove==village and STORE.desk_playtest()!=village,"Wrong mode "+label)
    _check(STORE.selection_path()==(VILLAGE_POINTER if village else RANGE_POINTER),"Wrong pointer file "+label)
    _check(menu.current_profile==(profile if available else "") and menu.load_button.disabled!=available,
        "Selection or Load Game mismatch for %s, got '%s'" % [label,menu.current_profile])
    _check(menu.enter_button.has_focus(),"New Game lacks keyboard focus "+label)
    print("MAP ",label," ready in ",elapsed," ms | load ",available)
    return failures==0

func _load(expected: String) -> bool:
    # Check the actual map before substituting the transition target.
    var probe := PackedScene.new()
    var target := Node.new()
    target.name="LoadProbe"
    var result := probe.pack(target)
    target.free()
    if not _check(result==OK,"Could not pack handoff probe"):
        return false
    menu.prepared_level=probe
    menu.load_button.pressed.emit()
    _f2()
    _check(menu.transitioning and menu.load_button.disabled and menu.enter_button.disabled,"Reentrant Load accepted")
    _check(STORE.verbove==(expected==VILLAGE),"F2 changed map while entering")
    var deadline := Time.get_ticks_msec()+10000
    while (current_scene==null or current_scene==menu) and Time.get_ticks_msec()<deadline:
        await process_frame
    if not _check(current_scene!=null and current_scene.name=="LoadProbe","Scene handoff timed out"):
        return false
    var incoming := str(get_meta(PROFILE,""))
    _check(incoming==expected and STORE.valid_session_profile(incoming),"Wrong Load handoff, got "+incoming)
    _check(get_meta(POLICE,false)==true,"Incomplete scene metadata")
    remove_meta(PROFILE)
    remove_meta(POLICE)
    return failures==0

func _switch_and_depart() -> void:
    await _boot()
    var deadline := Time.get_ticks_msec()+10000
    while not menu.preparing and menu.enter_button.disabled and Time.get_ticks_msec()<deadline:
        await process_frame
    _check(menu.preparing,"Missed initial preparation window")
    _f2()
    if not await _ready_map(false):
        return
    # Retain the loaded resource to avoid a second full disk load during this test.
    var cross_scene: PackedScene = menu.prepared_level
    # A rejected handoff must unlock Load and clear metadata without losing the selection.
    menu.prepared_level=PackedScene.new()
    menu.load_button.pressed.emit()
    _check(menu.transitioning and get_meta(PROFILE,"")==RANGE,"Failed transition never started")
    deadline=Time.get_ticks_msec()+10000
    while menu.transitioning and Time.get_ticks_msec()<deadline:
        await process_frame
    _check(not menu.transitioning and not has_meta(PROFILE) and not has_meta(POLICE),"Stale handoff after rejection")
    _check(menu.current_profile==RANGE and not menu.load_button.disabled and not menu.enter_button.disabled,
        "Failed transition did not restore selection")
    menu.prepared_level=cross_scene
    if not await _load(RANGE):
        return
    var range_ledger = _ledger(RANGE,580000,1,2,0,0,3)
    if range_ledger==null:
        return
    # Interrupt a Crossroads expedition after departure. No settlement before process exit.
    _check(range_ledger.begin_run({"batteries":1}),"Could not stage interrupted departure")
    _check(range_ledger.data.active and range_ledger.data.stash.is_empty(),"Staged spare still in storage")
    await _boot()
    _f2()
    if not await _ready_map(false):
        return
    menu.switcher.pressed.emit()
    if not await _ready_map(true) or not await _load(VILLAGE):
        return
    _ledger(VILLAGE,590000,2,1,0,0,3)

func _check_recovery() -> void:
    var before := STORE.new()
    _check(before.open_profile(RANGE,false,true) and before.data.active and before.data.revision==4
        and before.data.active_staged=={"batteries":1} and before.data.abandoned==0,"Inspection settled the interrupted trip")
    await _boot()
    _f2()
    if not await _ready_map(false):
        return
    var cross_scene: PackedScene = menu.prepared_level
    if not _point(VILLAGE_POINTER,RANGE):
        return
    menu.switcher.pressed.emit()
    if not await _ready_map(true,false):
        return
    _check(not has_meta(PROFILE),"Invalid pointer armed a handoff")
    _f2()
    if not await _ready_map(false) or not await _load(RANGE):
        return
    _check(cross_scene.resource_path=="res://scenes/levels/crossroads.tscn","Crossroads resource changed during recovery")
    _ledger(RANGE,580000,0,2,1,1,5)
    _point(VILLAGE_POINTER,VILLAGE)
    _ledger(VILLAGE,590000,2,1,0,0,3)
