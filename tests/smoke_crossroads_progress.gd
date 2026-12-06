extends SceneTree
const STORE = preload("res://scripts/levels/crossroads_progress.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const RULES = preload("res://scripts/levels/crossroads_run_rules.gd")
const CONDITION = preload("res://scripts/levels/crossroads_field_condition.gd")
var checks := 0
var failures: Array[String] = []
var path := ""

func _initialize() -> void:
    call_deferred("_run")

func check(value: bool,message: String) -> void:
    checks += 1
    if not value:
        failures.append(message)

func _write(file_path: String,content: String) -> void:
    var file := FileAccess.open(file_path,FileAccess.WRITE)
    if file!=null:
        file.store_string(content)
        file.close()
    else:
        failures.append("Unable to create test fixture: "+file_path)

func _clean() -> void:
    for suffix in [".0.json",".1.json",".0.json.tmp",".1.json.tmp"]:
        var target: String = path+str(suffix)
        if FileAccess.file_exists(target):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(target))

func _run() -> void:
    path = "user://ashfall_progress_test_"+str(Time.get_ticks_usec())+"_"+str(OS.get_process_id())
    var store := STORE.new()
    check(store.open_profile(path),"Fresh profile cannot open")
    check(store.data["revision"]==0 and store.data["stash"].is_empty(),"Initial profile invalid")
    check(not store.settle({STATE.OBJECTIVE:1}),"Settlement without run accepted")
    check(not store.begin_run({"water":1}),"Unowned loadout accepted")
    check(not store.begin_run({STATE.OBJECTIVE:1}),"Records allowed in loadout")
    check(not store.begin_run({"unknown":1}),"Unknown loadout accepted")
    check(not store.begin_run({"food_tin":-1}),"Negative loadout accepted")
    check(store.begin_run({}),"First start failed")
    check(bool(store.data["active"]) and int(store.data["revision"])==1,"Start not committed")
    check(not store.begin_run({}),"Duplicate active start accepted")
    check(not store.settle({"food_tin":2}),"Missing required records accepted")
    check(not store.settle({STATE.OBJECTIVE:2}),"Duplicate records accepted")
    check(not store.settle({STATE.OBJECTIVE:1,"tool_kit":5}),"Overweight recovery accepted")
    check(store.settle({STATE.OBJECTIVE:1,"food_tin":2,"water":1}),"First extraction failed")
    check(int(store.data["completed"])==1 and not bool(store.data["active"]),"Run outcome not recorded")
    check(int(store.data["stash"]["food_tin"])==2 and int(store.data["stash"]["water"])==1,"Stash deposit wrong")
    check(not store.data["stash"].has(STATE.OBJECTIVE),"Required records became reusable supply")
    check(not store.settle({STATE.OBJECTIVE:1,"food_tin":2}),"Duplicate settlement accepted")
    check(int(store.data["revision"])==2,"Duplicate settlement changed revision")
    var restarted := STORE.new()
    check(restarted.open_profile(path),"Completed save cannot reload")
    check(restarted.data==store.data,"Reload did not preserve progression")
    check(int(restarted.data["last_run"])==1 and restarted.mass(restarted.data["last_report"])==2650,"Last report incorrect")
    check(restarted.begin_run({"food_tin":1,"water":1}),"Valid stored loadout rejected")
    check(int(restarted.data["stash"]["food_tin"])==1 and not restarted.data["stash"].has("water"),"Loadout not deducted")
    check(not store.begin_run({}),"Stale writer accepted")
    var interrupted := STORE.new()
    check(interrupted.open_profile(path),"Interrupted profile cannot recover")
    check(int(interrupted.data["abandoned"])==1 and int(interrupted.data["started"])==2 and not bool(interrupted.data["active"]),"Interrupted run not forfeited")
    check(int(interrupted.data["stash"]["food_tin"])==1 and not interrupted.data["stash"].has("water"),"Forfeited loadout resurrected")
    check(int(interrupted.data["completed"])==1 and int(interrupted.data["last_run"])==1,"Abandonment erased last successful report")
    check(not interrupted.abandon_active(),"Repeated abandonment counted twice")
    check(interrupted.begin_run({"food_tin":1}),"Third run cannot begin")
    check(interrupted.settle({STATE.OBJECTIVE:1,"food_tin":1}),"Return of surviving loadout failed")
    check(int(interrupted.data["stash"]["food_tin"])==1 and int(interrupted.data["completed"])==2,"Surviving loadout duplicated")
    check(int(interrupted.data["started"])==3 and int(interrupted.data["revision"])==6,"Transaction counts inconsistent")
    check(interrupted.begin_run({}),"Fourth run cannot begin")
    var before := interrupted.data.duplicate(true)
    interrupted.prefix = path+"/missing_directory"
    check(not interrupted.settle({STATE.OBJECTIVE:1}),"Unavailable save accepted settlement")
    check(interrupted.data==before,"Failed save mutated in-memory recovery")
    interrupted.prefix = path
    check(interrupted.settle({STATE.OBJECTIVE:1}),"Retry after save failure failed")
    check(int(interrupted.data["completed"])==3,"Retry credited wrong number of extractions")
    # Corrupt the inactive older snapshot. The latest completed run must survive.
    _write(path+"."+str(1-interrupted.active_slot)+".json","broken snapshot")
    var fallback := STORE.new()
    check(fallback.open_profile(path),"Valid snapshot rejected when other is corrupt")
    check(int(fallback.data["completed"])==3 and int(fallback.data["stash"]["food_tin"])==1,"Fallback changed valid recovery")
    check(not fallback.message.is_empty(),"Corruption warning missing")
    # Both invalid: never silently initialize an empty profile or overwrite it.
    _write(path+"."+str(fallback.active_slot)+".json","{\"payload\":\"invalid\",\"sha256\":\"bad\"}")
    var invalid := STORE.new()
    check(not invalid.open_profile(path) and not invalid.usable,"Double corruption silently reset profile")
    check(not invalid.begin_run({}),"Corrupt profile allows expedition")
    check(FileAccess.get_file_as_string(path+".0.json").contains("broken") or FileAccess.get_file_as_string(path+".1.json").contains("broken"),"Corrupt file overwritten")
    _clean()
    # Memory-only ledger used by scene tests; never accesses production save.
    var memory := STORE.new()
    check(memory.open_profile(path,true),"Memory profile failed")
    check(memory.begin_run({}) and memory.settle({STATE.OBJECTIVE:1,"bandage":1}),"Memory transactions failed")
    check(not FileAccess.file_exists(path+".0.json") and not FileAccess.file_exists(path+".1.json"),"Memory profile wrote to disk")

    var ledger := STATE.new()
    var condition := CONDITION.new()
    check(ledger.begin(),"Condition test run could not start")
    check(ledger.inspect("store_counter"),"Condition source unavailable")
    check(ledger.take("store_counter","food_tin") and ledger.take("store_counter","water"),"Condition items missing")
    check(ledger.inspect("store_stock") and ledger.take("store_stock","bandage"),"Dressing unavailable")
    check(not condition.use(ledger,"food_tin"),"Full energy consumed food")
    check(int(ledger.pack["food_tin"])==1,"Rejected use removed food")
    condition.advance(100.0,false)
    check(is_equal_approx(condition.energy,96.5) and is_equal_approx(condition.hydration,94.5),"Normal drain wrong")
    check(condition.use(ledger,"food_tin") and condition.energy==100.0,"Food did not replenish energy")
    check(not ledger.pack.has("food_tin"),"Consumed food retained")
    check(condition.use(ledger,"water") and condition.hydration==100.0,"Water did not replenish hydration")
    check(not ledger.pack.has("water"),"Consumed water retained")
    check(not condition.use(ledger,"bandage"),"Uninjured player consumed dressing")
    condition.advance(100.0,true)
    check(is_equal_approx(condition.energy,93.0) and is_equal_approx(condition.hydration,89.0),"Sprint drain incorrect")
    condition.hydration = 0.55
    condition.advance(20.0,false)
    check(is_equal_approx(condition.health,96.5),"Depletion damage integrated incorrectly")
    check(condition.use(ledger,"bandage") and condition.health==100.0,"Medical dressing failed")
    check(not ledger.pack.has("bandage"),"Used medical dressing retained")
    check(not condition.use(ledger,"bandage"),"Missing dressing reused")
    condition.advance(500.0,false)
    check(condition.health==0.0 and condition.hydration==0.0,"Condition collapse did not clamp")
    condition.reset()
    check(condition.health==100.0 and condition.hydration==100.0 and condition.energy==100.0 and condition.elapsed==0.0,"New run condition failed to reset")
    check(not ledger.consume(STATE.OBJECTIVE),"Objective consumed")
    check(RULES.NAMES.size()==4,"Four difficulty tiers missing")
    check(is_equal_approx(RULES.drain_scale(1),1.0) and is_equal_approx(RULES.damage_scale(1),1.0),"Standard tuning changed")
    check(is_equal_approx(RULES.drain_scale(-1),1.0),"Invalid difficulty did not fall back")
    check(is_equal_approx(RULES.mobility(0),1.0) and is_equal_approx(RULES.mobility(8000),0.82),"Encumbrance mobility bounds incorrect")
    check(is_equal_approx(RULES.stamina_cost(8000),1.35),"Encumbrance stamina cost incorrect")
    check(is_equal_approx(RULES.mobility(9000),0.82),"Encumbrance above limit not clamped")
    condition.reset()
    condition.advance(100.0,false,RULES.drain_scale(3))
    check(is_equal_approx(condition.energy,93.7) and is_equal_approx(condition.hydration,90.1),"Hardcore condition rate incorrect")
    check(RULES.optional_mass({STATE.OBJECTIVE:1,"food_tin":2},STATE.ITEMS)==900,"Optional recovery counted required records")
    print("ASHFALL_PROGRESS_CONDITION: ",checks-failures.size(),"/",checks," passed")
    for failure in failures:
        push_error(failure)
    quit(0 if failures.is_empty() else 1)
