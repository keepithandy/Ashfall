extends SceneTree
const STORE = preload("res://scripts/levels/crossroads_progress.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const RULES = preload("res://scripts/levels/crossroads_run_rules.gd")
const CONDITION = preload("res://scripts/levels/crossroads_field_condition.gd")
const ECONOMY = preload("res://scripts/levels/crossroads_economy.gd")
var checks := 0
var failures: Array[String] = []
var path := ""

func _initialize() -> void:
    call_deferred("_run")

func check(value: bool,message: String) -> void:
    checks += 1
    if not value:
        failures.append(message)
        print("FAIL: "+message)

func _write(file_path: String,content: String) -> void:
    var file := FileAccess.open(file_path,FileAccess.WRITE)
    if file!=null:
        file.store_string(content)
        file.close()
    else:
        failures.append("Unable to create test fixture: "+file_path)

func _clean() -> void:
    for suffix in [".0.json",".1.json",".0.json.tmp",".1.json.tmp",".0.json.corrupt",".1.json.corrupt",".0.json.corrupt.1",".1.json.corrupt.1"]:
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

    _test_reception_batteries()
    _test_storage_room()
    _test_safehouse_economy()
    _test_batch_market()
    _test_facility_repairs()
    _test_durable_accounting()
    _test_balance()
    _test_second_trip()
    _test_failed_inactive_slot()
    _test_interrupted_corrupt_sibling()
    _test_revision_conflict()
    _test_mirrored_recovery()
    _test_protected_write_failure()
    _test_recovery_matrix()
    _test_balance_catalog_changes()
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

func _test_reception_batteries() -> void:
    _clean()
    var store := STORE.new()
    var run := STATE.new()
    var staged := {}
    check(store.open_profile(path) and store.reception_packs_left()==3,"New desk stock")
    check(store.take_reception_battery(run,staged,false),"First spare failed")
    check(staged=={"batteries":1} and store.data.stash==staged and store.data.credits==0,"Pack not staged for free")
    var again := STORE.new()
    check(again.open_profile(path) and again.data==store.data and again.reception_packs_left()==2 and again.ready_reception_packs()==1 and again.data.stash==staged,
        "Reload duplicated stock or lost pre-run spare")
    check(not store.take_reception_battery(run,staged,true) and store.reception_packs_left()==2,"Spent a pack while charged")
    check(store.begin_run(staged) and run.begin(),"Battery loadout handoff")
    run.pack = staged.duplicate()
    run.accounting_staged = staged.duplicate()
    staged.clear()
    check(store.take_reception_battery(run,staged,false) and run.weight_g()==240,"Active spare mass")
    check(run.inspect("utility_records") and run.take("utility_records",STATE.OBJECTIVE),"No objective")
    check(store.settle(run.pack,run.accounting_snapshot()) and run.extract(),"Spare extraction failed")
    check(store.reception_packs_left()==1 and store.data.stash=={"batteries":2} and store.data.credits==60,"Extraction changed desk stock or reward")
    check(again.open_profile(path) and again.data==store.data and again.balance_report().get("reception")=={"batteries":1},
        "Saved reception receipt did not reconcile")
    var invalid := store.data.duplicate(true)
    invalid.last_balance.reception.stored = 2
    check(not store._valid(invalid),"Unbacked desk receipt was accepted")
    check(again.reception_packs_left()==1,"Loading after extraction refilled reception")
    # Read a pre-counter snapshot and rotate both receipt periods away.
    var old := store.data.duplicate(true)
    old.erase("reception_taken")
    var raw := JSON.stringify(old)
    _write(path+"."+str(store.active_slot)+".json",JSON.stringify({"payload":raw,"sha256":raw.sha256_text()}))
    check(again.open_profile(path) and again.reception_packs_left()==1,"Existing desk receipts ignored")
    for i in 3:
        check(again.begin_run({}) and again.settle({STATE.OBJECTIVE:1}) and again.reception_packs_left()==1,"A later return refilled the desk")
    check(again.take_reception_battery(run,staged,false) and again.reception_packs_left()==0,"Could not collect last original pack")
    check(again.begin_run({}) and again.settle({STATE.OBJECTIVE:1}) and again.reception_packs_left()==0,"Empty desk refilled")
    check(store.open_profile(path) and store.reception_packs_left()==0 and not store.take_reception_battery(run,staged,false),"Reload duplicated final pack")
    _clean()
    staged.clear()
    # Test automatic replacement before and during the job without disk churn.
    store.open_profile(path,true)
    run = STATE.new()
    store.data.equipment.flashlight_ms = 0
    check(store.take_reception_battery(run,staged,true) and store.equipment_state().flashlight_ms==STORE.FLASHLIGHT_MS
        and store.data.stash.is_empty() and staged.is_empty(),"Dead battery did not fit directly")
    check(store.take_reception_battery(run,staged,false),"Missing pre-run auto-fit spare")
    store.data.equipment.flashlight_ms = 0
    check(not store.fit_carried_battery(run,staged,{"batteries":true}) and staged.size()==1,"Protected pack was consumed")
    check(store.fit_carried_battery(run,staged,{}) and staged.is_empty() and store.data.stash.is_empty()
        and store.ready_reception_packs()==0 and store.balance_report(true).repairs=={"batteries":1},"Staged pack did not auto-fit once")
    check(store.begin_run({}) and run.begin(),"Start field battery test")
    run.pack = {"batteries":66}
    check(not store.take_reception_battery(run,staged,false) and store.reception_packs_left()==1 and run.pack.batteries==66,
        "Full pack lost desk stock")
    run.pack.clear()
    store.read_only = true
    check(not store.take_reception_battery(run,staged,false) and store.reception_packs_left()==1 and run.pack.is_empty(),
        "Failed save granted a pack")
    store.read_only = false
    check(store.take_reception_battery(run,staged,false) and not store.take_reception_battery(run,staged,false),"Duplicated last pack")
    store.data.equipment.flashlight_ms = 0
    check(store.fit_carried_battery(run,staged,{}) and run.pack.is_empty() and run.accounting_snapshot().balanced
        and run.accounting_used=={"batteries":1},"Active pack did not reconcile after automatic replacement")
    check(store.abandon_active() and run.abandon() and store.reception_packs_left()==0,"Abandonment restocked batteries")
    _clean()

func _test_safehouse_economy() -> void:
    const ECONOMY = preload("res://scripts/levels/crossroads_economy.gd")
    _clean()
    # Actual v1 fixture with preserved stash, history and counters.
    var legacy := {"version":1,"revision":2,"started":1,"completed":1,"abandoned":0,"active":false,"stash":{"food_tin":2},"last_report":{STATE.OBJECTIVE:1,"food_tin":2},"last_run":1}
    var payload := JSON.stringify(legacy)
    var legacy_bytes := JSON.stringify({"payload":payload,"sha256":payload.sha256_text()})
    _write(path+".0.json",legacy_bytes)
    var store := STORE.new()
    check(store.open_profile(path),"Legacy v1 profile failed migration")
    check(store.balance_report().is_empty() and store.balance_report(true).is_empty(),"Migration invented past trades")
    check(int(store.data["version"])==2 and int(store.data["credits"])==0 and int(store.data["stash"]["food_tin"])==2,"Migration changed existing recovery")
    check(FileAccess.get_file_as_string(path+".0.json")==legacy_bytes,"Legacy snapshot changed on read")
    check(not store.market("buy","water"),"Purchase without credits accepted")
    check(not store.market("sell",STATE.OBJECTIVE),"Objective sold")
    check(store.market("sell","food_tin"),"Legacy stored supply cannot be sold")
    check(store.balance_report().is_empty() and store.balance_report(true)["opening"]==legacy["stash"],"First legacy trade lost its opening stock")
    check(int(store.data["credits"])==7 and int(store.data["stash"]["food_tin"])==1 and int(store.data["market_transactions"])==1,"Sale not atomic")
    var restarted := STORE.new()
    check(restarted.open_profile(path) and restarted.data==store.data,"Market migration did not reload")
    check(not store.market("buy","water"),"Insufficient balance accepted")
    check(restarted.begin_run({}),"Market profile deployment failed")
    var active := restarted.data.duplicate(true)
    check(not restarted.market("sell","food_tin") and restarted.data==active,"Active run allowed market transaction")
    check(not restarted.settle({"food_tin":1}),"Invalid recovery credited reward")
    check(restarted.settle({STATE.OBJECTIVE:1,"tool_kit":1}),"Reward recovery failed")
    check(int(restarted.data["credits"])==67 and int(restarted.data["last_reward"])==60,"Extraction reward not exact")
    check(not restarted.settle({STATE.OBJECTIVE:1}),"Repeat reward accepted")
    check(restarted.market("sell","tool_kit") and int(restarted.data["credits"])==122,"Salvage conversion failed")
    check(restarted.market("upgrade","field_harness") and int(restarted.data["credits"])==2,"Permanent upgrade purchase failed")
    check(not restarted.market("upgrade","field_harness"),"Repeat upgrade accepted")
    check(is_equal_approx(ECONOMY.stamina_multiplier(restarted.data["upgrades"]),0.85),"Harness effect incorrect")
    check(restarted.begin_run({}) and restarted.abandon_active(),"Abandonment after upgrade failed")
    check(restarted.data["upgrades"].has("field_harness") and int(restarted.data["credits"])==2,"Failure lost safehouse progress")
    check(restarted.begin_run({}) and restarted.settle({STATE.OBJECTIVE:1}),"Second paid recovery failed")
    check(restarted.market("buy","water") and int(restarted.data["credits"])==40 and int(restarted.data["stash"]["water"])==1,"Supply purchase failed")
    check(restarted.market("sell","water") and int(restarted.data["credits"])==50,"Buy/sell conversion wrong")
    var snapshot := restarted.data.duplicate(true)
    restarted.prefix = path+"/missing_directory"
    check(not restarted.market("buy","water") and restarted.data==snapshot,"Failed market save mutated state")
    restarted.prefix = path
    var final_store := STORE.new()
    check(final_store.open_profile(path) and final_store.data==snapshot,"Safehouse economy not persisted")
    check(not store.market("sell","food_tin"),"Stale market writer accepted")
    _clean()

func _test_batch_market() -> void:
    _clean()
    var store := STORE.new()
    check(store.open_profile(path),"Batch market profile failed")
    check(store.begin_run({}) and store.settle({STATE.OBJECTIVE:1,"camera":1}),"Batch market recovery failed")
    var before := store.data.duplicate(true)
    check(not store.market("buy","food_tin",0),"Zero purchase accepted")
    check(not store.market("buy","food_tin",-1),"Negative purchase accepted")
    check(not store.market("buy","food_tin",5),"Unaffordable batch accepted")
    check(not store.market("sell","camera",2),"Overstock sale accepted")
    check(not store.market("upgrade","field_harness",2),"Batch upgrade accepted")
    check(store.data==before,"Rejected batch changed profile")
    check(store.market("buy","food_tin",3),"Three-unit purchase failed")
    check(int(store.data["credits"])==15 and int(store.data["stash"]["food_tin"])==3,"Batch debit/stock mismatch")
    check(int(store.data["market_transactions"])==1 and int(store.data["revision"])==3,"Batch purchase did not commit once")
    check(store.market("sell","food_tin",2),"Two-unit sale failed")
    check(int(store.data["credits"])==29 and int(store.data["stash"]["food_tin"])==1,"Batch sale credit/stock mismatch")
    check(int(store.data["market_transactions"])==2 and int(store.data["revision"])==4,"Batch sale did not commit once")
    var snapshot := store.data.duplicate(true)
    store.prefix = path+"/missing_directory"
    check(not store.market("sell","camera",1) and store.data==snapshot,"Failed batch save mutated profile")
    store.prefix = path
    var reopened := STORE.new()
    check(reopened.open_profile(path) and reopened.data==snapshot,"Batch market state did not reload")
    check(reopened.begin_run({}),"Batch market active-run fixture failed")
    var active := reopened.data.duplicate(true)
    check(not reopened.market("sell","food_tin",1) and reopened.data==active,"Active run allowed batch sale")
    _clean()

func _test_facility_repairs() -> void:
    _clean()
    var store := STORE.new()
    check(store.open_profile(path),"Facility test profile failed")
    check(not store.repair_facility("station_distribution"),"Repair before extraction accepted")
    var haul := {STATE.OBJECTIVE:1,"wire_coil":1,"fuse":1,"spare_parts":1,"duct_tape":1,"spare_bulb":1,"electrical_wire":1}
    check(store.begin_run({}) and store.settle(haul),"Facility salvage recovery failed")
    var original := store.data.duplicate(true)
    check(not store.repair_facility("station_water"),"Kitchen water before distribution accepted")
    check(not store.repair_facility("station_distribution",{"wire_coil":1}),"Staged cable consumed")
    check(not store.repair_facility("station_distribution",{},{"fuse":true}),"Locked fuse consumed")
    check(not store.repair_facility("unknown"),"Unknown repair accepted")
    check(store.data==original,"Rejected repairs mutated durable snapshot")
    var inspector := STORE.new()
    check(inspector.open_profile(path,false,true),"Inspect-only profile failed")
    check(not inspector.repair_facility("station_distribution") and inspector.data==original,"Read-only repair accepted")
    store.prefix = path+"/missing_directory"
    check(not store.repair_facility("station_distribution") and store.data==original,"Failed repair write consumed salvage")
    store.prefix = path
    check(store.repair_facility("station_distribution"),"Distribution repair failed")
    check(not store.data["stash"].has("wire_coil") and not store.data["stash"].has("fuse"),"Distribution recipe not deducted exactly")
    check(int(store.data["credits"])==60 and int(store.data["revision"])==3,"Facility repair changed reward or revision unexpectedly")
    var saved := store.data.duplicate(true)
    check(not store.repair_facility("station_distribution") and store.data==saved,"Repeat repair consumed salvage")
    var restarted := STORE.new()
    check(restarted.open_profile(path) and restarted.data==saved,"Permanent distribution did not reload")
    check(restarted.repair_facility("station_water"),"Water installation failed")
    check(not store.repair_facility("station_task_lamp"),"Stale facility writer accepted")
    check(restarted.begin_run({}),"Post-upgrade deployment failed")
    check(not restarted.repair_facility("station_task_lamp"),"Active run accepted facility repair")
    check(restarted.abandon_active(),"Post-upgrade abandonment failed")
    check(restarted.repair_facility("station_task_lamp"),"Lamp installation failed")
    var final_store := STORE.new()
    check(final_store.open_profile(path) and final_store.data==restarted.data,"Repairs did not survive disk reload")
    check(final_store.data["stash"].is_empty() and final_store.data["upgrades"].size()==3 and int(final_store.data["credits"])==60,"Repair end state incorrect")
    check(int(final_store.data["market_transactions"])==3 and int(final_store.data["completed"])==1,"Repair transaction count or outcome changed")
    _clean()

func _test_durable_accounting() -> void:
    _clean()
    var store := STORE.new()
    check(store.open_profile(path),"R01 fresh profile unavailable")
    var haul := {STATE.OBJECTIVE:1,"food_tin":2}
    check(store.begin_run({}) and store.settle(haul),"R01 legacy-style seed recovery failed")
    check(not store.data.has("last_accounting"),"Legacy-style recovery invented details")
    var loadout := {"food_tin":1}
    check(store.begin_run(loadout),"R01 staged start failed")
    var run := STATE.new()
    check(run.begin(),"R01 live ledger start failed")
    run.pack = loadout.duplicate(true)
    run.accounting_staged = loadout.duplicate(true)
    check(run.inspect("store_counter") and run.take_many("store_counter","food_tin",2) and run.consume("food_tin"),"R01 field transactions failed")
    check(run.inspect("utility_records") and run.take("utility_records",STATE.OBJECTIVE),"R01 records unavailable")
    var detail := run.accounting_snapshot()
    var prior := store.data.duplicate(true)
    var bad := detail.duplicate(true)
    bad["staged"] = {}
    check(not store.settle(run.pack,bad) and store.data==prior,"R01 invalid detail committed")
    store.prefix = path+"/missing_directory"
    check(not store.settle(run.pack,detail) and store.data==prior,"R01 failed write changed report or reward")
    store.prefix = path
    check(store.settle(run.pack,detail),"R01 correct settlement rejected")
    check(store.data["last_accounting"]==detail and int(store.data["stash"]["food_tin"])==3 and int(store.data["credits"])==120,"R01 durable accounting mismatch")
    check(not store.settle(run.pack,detail),"R01 duplicate settlement accepted")
    var restarted := STORE.new()
    check(restarted.open_profile(path) and restarted.data==store.data,"R01 detail lost on reload")
    check(restarted.begin_run({}) and restarted.abandon_active() and restarted.data["last_accounting"]==detail,"R01 abandonment changed previous report")
    check(restarted.begin_run({}) and restarted.settle({STATE.OBJECTIVE:1}) and not restarted.data.has("last_accounting"),"R01 older caller reused obsolete detail")
    _clean()
    print("AF02_R01_DURABLE: checked accounting, failed-write retry, reload and one-time reward")

func _test_balance() -> void:
    _clean()
    var store := STORE.new()
    var seed := {STATE.OBJECTIVE:1,"food_tin":2,"camera":1,"wire_coil":1,"fuse":1}
    check(store.open_profile(path) and store.begin_run({}) and store.settle(seed),"Balance seed failed")
    var opening: Dictionary = store.data["stash"].duplicate()
    var first := store.balance_report()
    check(first["opening"].is_empty() and first["deposited"]==opening and first["closing"]==opening,"First deposit counted records or omitted salvage")
    check(store.market("sell","camera") and store.market("buy","food_tin",2),"Sale or batch purchase failed")
    check(store.market("sell","food_tin",2) and store.market("upgrade","field_harness"),"Batch sale or harness failed")
    check(store.repair_facility("station_distribution"),"Distribution repair failed")
    var market := store.balance_report(true)
    check(market["opening"]==opening and market["closing"]=={"food_tin":2},"Market stash did not reconcile by ID")
    check(market["bought"]=={"food_tin":2} and market["sold"]=={"camera":1,"food_tin":2},"Offsetting trades were netted away")
    check(market["repairs"]=={"wire_coil":1,"fuse":1} and market["upgrade_cost"]==120,"Repair and upgrade costs mixed")
    check(market["sale_income"]==104 and market["purchase_cost"]==30 and market["closing_credits"]==14 and market["reward"]==0,"Market balance included a second reward or estimated resale")
    check(store.balance_report()==first and store.data["market_transactions"]==5,"Later market activity rewrote the return or counted units as trades")
    var loadout := {"food_tin":1}
    check(store.begin_run(loadout) and store.balance_report(true)["staged"]==loadout,"Active reservation not reflected")
    var restarted := STORE.new()
    check(restarted.open_profile(path) and restarted.balance_report()==first,"Interruption erased the last successful return")
    check(restarted.balance_report(true)["forfeited"]==loadout and restarted.balance_report(true)["staged"].is_empty(),"Interrupted supplies not forfeited exactly once")
    check(restarted.begin_run(loadout),"Second launch failed")
    var haul := {STATE.OBJECTIVE:1,"food_tin":2}
    var detail := {"balanced":true,"staged":loadout,"found":haul,"used":loadout,"discarded":{},"held":haul,"lost":{}}
    var prior := restarted.data.duplicate(true)
    restarted.prefix = path+"/missing_directory"
    check(not restarted.settle(haul,detail) and restarted.data==prior,"Failed write advanced balances")
    restarted.prefix = path
    check(restarted.settle(haul,detail) and not restarted.settle(haul,detail),"Retry failed or duplicate accepted")
    var closed := restarted.balance_report()
    check(closed["opening"]==opening and closed["staged"]==loadout and closed["forfeited"]==loadout,"Lost and returned loadouts conflated")
    check(closed["deposited"]=={"food_tin":2} and closed["closing"]==restarted.data["stash"] and closed["closing"]=={"food_tin":2},"Closing stash did not match deposit")
    check(closed["opening_credits"]==60 and closed["reward"]==60 and closed["closing_credits"]==74 and restarted.data["credits"]==74,"Closing credits did not reconcile")
    check(restarted.data["revision"]==11 and restarted.data["market_transactions"]==5,"Balance tracking introduced transactions")
    check(restarted.market("buy","water") and restarted.balance_report()==closed,"New trade changed closed period")
    var reloaded := STORE.new()
    check(reloaded.open_profile(path) and reloaded.data==restarted.data and reloaded.balance_report()==closed,"Balance changed after reload")
    var current := reloaded.balance_report(true)
    check(current["opening"]==closed["closing"] and current["opening_credits"]==74 and current["closing_credits"]==52 and current["bought"]=={"water":1},"Period rollover repeated previous activity")
    current["bought"].clear()
    check(reloaded.data==restarted.data,"Report leaked mutable profile data")
    # Valid JSON and checksum are insufficient if either equation fails.
    for field in ["bought","sold","staged","forfeited"]:
        var bad := reloaded.data.duplicate(true)
        bad["last_balance"][field]["food_tin"] += 1
        check(not reloaded._valid(bad),"Accepted inconsistent "+field)
    var mismatch := reloaded.data.duplicate(true)
    mismatch["last_balance"]["opening"]["credits"] += 1
    check(not reloaded._valid(mismatch),"Accepted incorrect starting credits")
    mismatch = reloaded.data.duplicate(true)
    mismatch["stash"] = {"food_tin":2,"bandage":1}
    check(not reloaded._valid(mismatch),"Equal unit count hid the wrong item")
    mismatch = reloaded.data.duplicate(true)
    mismatch["balance"]["trades"] = 2
    check(not reloaded._valid(mismatch),"Rejected sale counted as a trade")
    mismatch = reloaded.data.duplicate(true)
    mismatch["credits"] += 1
    var payload := JSON.stringify(mismatch)
    _write(reloaded._path(reloaded.active_slot),JSON.stringify({"payload":payload,"sha256":payload.sha256_text()}))
    var fallback := STORE.new()
    check(fallback.open_profile(path) and not fallback.message.is_empty() and fallback.data["credits"]==74 and fallback.balance_report()==closed,"Re-signed invalid balance did not fall back safely")
    _clean()
    # Earlier v2 builds saved field counts but knew nothing about trades.
    var legacy := fallback.data.duplicate(true)
    legacy.erase("balance")
    legacy.erase("last_balance")
    payload = JSON.stringify(legacy)
    _write(path+".0.json",JSON.stringify({"payload":payload,"sha256":payload.sha256_text()}))
    var migrated := STORE.new()
    check(migrated.open_profile(path) and migrated.data==legacy and migrated.balance_report().is_empty(),"Earlier v2 report invented a balance")
    check(migrated.market("buy","water") and migrated.balance_report(true)["opening_credits"]==74,"Legacy balance did not start at first observed trade")
    check(migrated.open_profile(path) and migrated.data["last_accounting"]==detail and migrated.data["credits"]==52,"Legacy trade rewrote history")
    _clean()
    print("AF02_R01_BALANCE: checked stash, trades, upgrades, repairs, loss, retry and reload")

func _test_second_trip() -> void:
    _clean()
    var first := STORE.new()
    check(first.open_profile(path) and first.begin_run({}),"R02 first trip did not start")
    check(first.settle({STATE.OBJECTIVE:1,"food_tin":2}),"R02 first recovery failed")
    var returned := first.data.duplicate(true)
    var restarted := STORE.new()
    check(restarted.open_profile(path) and restarted.data==returned,"R02 restart lost first recovery")
    check(int(restarted.data["completed"])==1 and int(restarted.data["credits"])==60,"R02 reserve authorization or reward lost")
    check(restarted.begin_run({"food_tin":1}),"R02 loaded second trip failed")
    var reserve := STATE.new()
    check(reserve.begin_supply_pool(200,false,int(restarted.data["completed"])>0),"R02 reserve was not authorized")
    check(reserve.inspect(STATE.WORKSHOP_RESERVE),"R02 workshop reserve not searchable")
    check(reserve.take(STATE.WORKSHOP_RESERVE,"radio_components"),"R02 workshop pickup failed")
    check(reserve.inspect(STATE.WORKSHOP_RESERVE) and not reserve.remaining[STATE.WORKSHOP_RESERVE].has("radio_components"),"R02 reserve refilled when reopened")
    var interrupted := STORE.new()
    check(interrupted.open_profile(path),"R02 active run could not recover after restart")
    check(int(interrupted.data["abandoned"])==1 and int(interrupted.data["completed"])==1,"R02 failed trip changed completion")
    check(int(interrupted.data["credits"])==60 and interrupted.data["stash"]=={"food_tin":1},"R02 failed pack or reward returned")
    check(interrupted.balance_report(true)["forfeited"]=={"food_tin":1},"R02 failed loadout missing from accounting")
    check(interrupted.data["last_report"]==returned["last_report"] and not interrupted.data.has("active_staged"),"R02 failure changed last saved recovery")
    check(interrupted.begin_run({}),"R02 third trip could not start")
    var third := STATE.new()
    check(third.begin_supply_pool(201,false,int(interrupted.data["completed"])>0) and third.inspect(STATE.WORKSHOP_RESERVE),"R02 reserve authorization did not survive failure")
    check(interrupted.abandon_active(),"R02 cleanup failure could not settle")
    _clean()
    print("AF02_R02_SECOND_TRIP: checked restart, reserve, reopen and failed pack")

func _test_failed_inactive_slot() -> void:
    _clean()
    var store := STORE.new()
    check(store.open_profile(path) and store.begin_run({}) and store.settle({STATE.OBJECTIVE:1,"food_tin":2}),"R03 seed recovery failed")
    var before := store.data.duplicate(true)
    var active_path := store._path(store.active_slot)
    var inactive_path := store._path(1-store.active_slot)
    _write(inactive_path,"corrupted inactive snapshot")
    check(store.market("sell","food_tin"),"R03 could not write after preserving an unreadable inactive snapshot")
    check(store.data["stash"]=={"food_tin":1} and FileAccess.get_file_as_string(inactive_path+".corrupt")=="corrupted inactive snapshot","R03 trade did not preserve and quarantine the unreadable slot")
    check(FileAccess.file_exists(active_path),"R03 valid active snapshot disappeared")
    var reopened := STORE.new()
    check(reopened.open_profile(path) and reopened.data["stash"]=={"food_tin":1} and reopened.data["credits"]==67,"R03 profile did not remain writable after quarantine")
    _clean()
    print("AF02_R03_INACTIVE: checked unreadable inactive slot preserves both files")

func _test_interrupted_corrupt_sibling() -> void:
    _clean()
    var store := STORE.new()
    var haul := {STATE.OBJECTIVE:1,"food_tin":1}
    check(store.open_profile(path) and store.begin_run({}) and store.settle(haul),"Corrupt sibling recovery seed failed")
    check(store.begin_run({"food_tin":1}),"Corrupt sibling interrupted run failed to start")
    var invalid_slot := 1-store.active_slot
    var invalid_path := store._path(invalid_slot)
    var quarantined_path := invalid_path+".corrupt"
    _write(invalid_path,"synthetic damaged snapshot")

    var recovered := STORE.new()
    check(recovered.open_profile(path) and recovered.usable,"Valid active snapshot was not recovered with a corrupt sibling")
    check(recovered.data["completed"]==1 and recovered.data["abandoned"]==1 and recovered.data["stash"].is_empty(),"Interrupted loadout or secured recovery was mishandled")
    check(FileAccess.get_file_as_string(quarantined_path)=="synthetic damaged snapshot","Damaged snapshot was not preserved in quarantine")
    check(not recovered.message.is_empty() and recovered.message.contains("preserved"),"Recovery did not report its preserved snapshot")
    var second_open := STORE.new()
    check(second_open.open_profile(path) and second_open.data==recovered.data and second_open.data["abandoned"]==1,"Reopening charged the interrupted expedition twice")
    check(second_open.begin_run({}) and second_open.usable,"Recovered profile could not start another expedition")
    check(FileAccess.get_file_as_string(quarantined_path)=="synthetic damaged snapshot","Later save replaced the quarantined snapshot")
    _clean()
    print("AF02_R03_CORRUPT_ACTIVE: quarantined damaged sibling and recovered interrupted run once")

func _test_revision_conflict() -> void:
    _clean()
    var store := STORE.new()
    check(store.open_profile(path) and store.begin_run({}) and store.settle({STATE.OBJECTIVE:1,"food_tin":1}),"SV09 seed failed")
    var original := store.data.duplicate(true)
    var conflict := original.duplicate(true)
    conflict["stash"] = {"water":1}
    conflict.erase("balance")
    conflict.erase("last_balance")
    var payload := JSON.stringify(conflict)
    var slot := store._path(1-store.active_slot)
    _write(slot,JSON.stringify({"payload":payload,"sha256":payload.sha256_text()}))
    var original_bytes := FileAccess.get_file_as_string(store._path(store.active_slot))
    var conflict_bytes := FileAccess.get_file_as_string(slot)
    var reopened := STORE.new()
    check(not reopened.open_profile(path) and not reopened.usable,"SV09 equal-revision conflict accepted")
    check(not reopened.begin_run({}) and not store.market("sell","food_tin"),"SV09 conflicting profile allowed progression")
    check(FileAccess.get_file_as_string(store._path(store.active_slot))==original_bytes and FileAccess.get_file_as_string(slot)==conflict_bytes,"SV09 conflict changed either save")
    _clean()
    print("AF02_R03_SV09: equal-revision conflict blocked and both snapshots preserved")

func _test_mirrored_recovery() -> void:
    _clean()
    var seed := STORE.new()
    check(seed.open_profile(path) and seed.reserve_flashlight_charge()==10000,"Mirror seed failed")
    var saved := FileAccess.get_file_as_string(seed._path(seed.active_slot))
    _write(seed._path(1-seed.active_slot),saved)
    var resumed := STORE.new()
    var stale := STORE.new()
    check(resumed.open_profile(path) and stale.open_profile(path),"Mirrored profile could not open")
    check(resumed.reserve_flashlight_charge()==10000,"Identical backups blocked the next save")
    check(FileAccess.get_file_as_string(resumed._path(1-resumed.active_slot))==saved,"Last known good snapshot changed")
    var written := _slots()
    check(stale.reserve_flashlight_charge()==0 and _slots()==written,"Stale session overwrote a newer snapshot")
    var reopened := STORE.new()
    check(reopened.open_profile(path) and reopened.data.revision==2 and reopened.equipment_state().flashlight_ms==STORE.FLASHLIGHT_MS-20000,"Restored profile did not persist the next transaction")
    check(reopened.begin_run({}),"Mirrored interruption seed failed")
    var active := FileAccess.get_file_as_string(reopened._path(reopened.active_slot))
    _write(reopened._path(1-reopened.active_slot),active)
    var read_back := STORE.new()
    check(read_back.open_profile(path) and read_back.data.abandoned==1 and not read_back.data.active,"Mirrored interrupted run did not settle once")
    written = _slots()
    check(read_back.open_profile(path) and read_back.data.abandoned==1 and _slots()==written,"Mirrored interruption was settled twice")
    _clean()

func _test_protected_write_failure() -> void:
    _clean()
    var store := STORE.new()
    check(store.open_profile(path) and store.begin_run({}) and store.settle({STATE.OBJECTIVE:1,"wire_coil":1,"fuse":1}),"SV06/SV10 seed failed")
    var before := store.data.duplicate(true)
    var active_bytes := FileAccess.get_file_as_string(store._path(store.active_slot))
    store.prefix = path+"/missing_directory"
    check(not store.repair_facility("station_distribution") and store.data==before,"SV06 failed repair consumed protected materials")
    store.prefix = path
    check(FileAccess.get_file_as_string(store._path(store.active_slot))==active_bytes,"SV06 failed repair rewrote valid save")
    check(not store.repair_facility("station_distribution",{},{"fuse":true}) and store.data==before,"SV10 protected fuse consumed")
    check(store.repair_facility("station_distribution"),"SV10 unlocked repair failed")
    var reopened := STORE.new()
    check(reopened.open_profile(path) and reopened.data==store.data and reopened.data["stash"].is_empty(),"SV10 repair did not persist exact recipe")
    _clean()
    print("AF02_R03_SV06_SV10: failed write and protected repair preserve stock")

func _slots() -> Array:
    var files := []
    for suffix in [".0.json",".1.json"]:
        files.append(FileAccess.get_sha256(path+suffix) if FileAccess.file_exists(path+suffix) else "missing")
    return files

func _test_recovery_matrix() -> void:
    _clean()
    var store := STORE.new()
    check(store.open_profile(path) and store.data["credits"]==0 and store.data["upgrades"].is_empty() and store.begin_run({}),"SV01 fresh start failed")
    var loadout := {"tool_kit":3,"water":2,"bandage":5}
    var haul := loadout.duplicate()
    haul[STATE.OBJECTIVE] = 1
    check(store.mass(loadout)==7100 and store.settle(haul),"SV02 full recovery failed")
    var saved := store.data.duplicate(true)
    var files := _slots()
    check(store.open_profile(path) and not store.settle(haul) and not store.market("sell",STATE.OBJECTIVE),"SV05 replay or record sale accepted")
    check(store.data==saved and saved["stash"]==loadout and saved["credits"]==60 and _slots()==files,"SV05 reload changed payout or stock")
    check(store.market("buy","bandage"),"SV02 extra dressing unavailable")
    var overflow := loadout.duplicate()
    overflow["bandage"] += 1
    saved = store.data.duplicate(true)
    files = _slots()
    check(not store.begin_run(overflow) and store.data==saved and _slots()==files,"SV02 overflow changed stock")
    check(store.begin_run(loadout) and store.data["stash"]=={"bandage":1},"SV02 exact boundary refused")
    saved = store.data.duplicate(true)
    files = _slots()
    # Obstruct the actual temporary file after the stale-writer checks.
    var temp := ProjectSettings.globalize_path(store._path(1-store.active_slot)+".tmp")
    check(DirAccess.make_dir_absolute(temp)==OK,"SV06 could not block destination")
    check(not store.settle(haul) and store.message.contains("save unavailable") and store.data==saved and _slots()==files,"SV06 failed write advanced recovery")
    check(DirAccess.remove_absolute(temp)==OK and store.settle(haul),"SV06 retry failed")
    check(store.open_profile(path) and store.data["credits"]==95 and store.data["stash"]==overflow and not store.settle(haul),"SV06 retry did not pay exactly once")
    check(store.begin_run(loadout) and store.open_profile(path),"SV04 interruption failed")
    saved = store.data.duplicate(true)
    files = _slots()
    check(store.open_profile(path) and store.data==saved and _slots()==files and saved["abandoned"]==1 and saved["stash"]=={"bandage":1},"SV04 second reopen changed forfeiture")
    print("AF02_R03_RECOVERY: SV01 SV02 SV04 SV05 SV06 ",files)
    _clean()

func _test_balance_catalog_changes() -> void:
    _clean()
    var store := STORE.new()
    var haul := {STATE.OBJECTIVE:1,"food_tin":2,"camera":1,"wire_coil":1,"fuse":1}
    check(store.open_profile(path) and store.begin_run({}) and store.settle(haul),"Catalog change profile seed failed")
    check(store.market("sell","camera") and store.market("buy","food_tin",2),"Catalog change trade setup failed")
    check(store.market("upgrade","field_harness") and store.repair_facility("station_distribution"),"Catalog change installation setup failed")
    check(store.begin_run({}) and store.settle({STATE.OBJECTIVE:1}),"Catalog change closeout failed")
    var saved := store.data.duplicate(true)
    var booked: Dictionary = saved["last_balance"]
    check(booked.has("purchase_cost") and booked["purchase_cost"]==30 and booked["sale_income"]==90,"Booked transaction prices were not persisted")
    check(booked["repairs"]=={"wire_coil":1,"fuse":1} and booked["reward"]==ECONOMY.REWARD,"Booked repair parts or reward were not persisted")

    # Simulate this profile after a future update changes prices and recipes.
    booked["purchase_cost"] += 1
    booked["sale_income"] += 1
    booked["upgrade_cost"] += 1
    booked["repairs"].erase("fuse")
    booked["reward"] += 1
    saved["last_reward"] = booked["reward"]
    saved["stash"]["fuse"] = 1
    saved["balance"]["opening"]["stash"]["fuse"] = 1

    var payload := JSON.stringify(saved)
    var bytes := JSON.stringify({"payload":payload,"sha256":payload.sha256_text()})
    _write(path+".0.json",bytes)
    _write(path+".1.json",bytes)

    var reopened := STORE.new()
    var recorded_open := reopened.open_profile(path)
    var current_report := reopened._reconcile(saved["balance"],saved,saved.get("active_staged",{}),{},0)
    var closed_report := reopened._reconcile(saved["last_balance"],saved["balance"]["opening"],saved["last_balance"]["staged"],saved["last_report"],int(saved["last_reward"]))
    check(recorded_open and reopened.data==saved,"Recorded balances became unreadable after economy tuning. open="+str(recorded_open)+" profile="+reopened.message+" valid="+str(reopened._valid(saved))+" current="+JSON.stringify(current_report)+" closed="+JSON.stringify(closed_report))
    var recorded_report := reopened.balance_report()
    check(recorded_report["details_available"] and recorded_report["purchase_cost"]==31 and recorded_report["sale_income"]==91 and recorded_report["upgrade_cost"]==121 and recorded_report["reward"]==61,"Saved price or reward changed after economy tuning")
    check(recorded_report["repairs"]=={"wire_coil":1} and recorded_report["closing"].get("fuse",0)==1,"Saved repair recipe changed after economy tuning")

    var legacy := saved.duplicate(true)
    for period_key in ["balance","last_balance"]:
        var period: Dictionary = legacy[period_key]
        for receipt_key in ["purchase_cost","sale_income","upgrade_cost","repairs","reward"]:
            period.erase(receipt_key)
    payload = JSON.stringify(legacy)
    bytes = JSON.stringify({"payload":payload,"sha256":payload.sha256_text()})
    _write(path+".0.json",bytes)
    _write(path+".1.json",bytes)

    var old_profile := STORE.new()
    check(old_profile.open_profile(path) and old_profile.data==legacy,"Earlier PR #80 balance became unreadable after economy tuning")
    var old_report := old_profile.balance_report()
    check(not old_report.is_empty() and not old_report["details_available"],"Unrecorded legacy prices were presented as exact")
    check(old_report["closing"]==saved["balance"]["opening"]["stash"] and old_report["repairs"]=={"wire_coil":1},"Legacy balances or inferred repair consumption changed")

    _clean()
    print("AF02_R01_CATALOG_STABILITY: saved prices, reward and repair parts survive later catalog changes")

func _test_storage_room() -> void:
    _clean()
    var store := STORE.new()
    var run := STATE.new()
    var furniture := preload("res://tests/smoke_expedition_state.gd").installed_sites()
    var plan := STATE.LOOT.layout(774,furniture,{})
    check(store.open_profile(path) and store.begin_run({},"crossroads",plan) and run.begin_live(774,furniture,plan,false),"Storage departure")
    var records: String = plan.records
    check(run.inspect(records) and run.take(records,STATE.OBJECTIVE),"Storage records")
    for key in run.remaining:
        if run.remaining[key].has("water"):
            check(run.inspect(key) and run.take(key,"water"),"Storage supplies")
            break
    var snapshot := store.data.duplicate(true)
    var pack := run.pack.duplicate()
    check(not store.deposit(run,{STATE.OBJECTIVE:1}) and not store.deposit(run,{"water":2}) and not store.deposit(run,{}),"Invalid storage accepted")
    store.prefix = path+"/missing_directory"
    check(not store.deposit(run,{"water":1}) and store.data==snapshot and run.pack==pack and run.accounting_stored.is_empty(),"Failed storage write lost goods")
    store.prefix = path
    check(store.deposit(run,{"water":1}) and run.pack=={STATE.OBJECTIVE:1} and run.accounting_snapshot().balanced,"Deposit split")
    check(not store.deposit(run,{"water":1}) and store.data.stash=={"water":1} and store.data.credits==0 and store.data.active,"Duplicate storage or early reward")
    check(store.balance_report(true).delivered=={"water":1},"Missing delivery receipt")
    for key in run.remaining:
        if run.remaining[key].has("cookware"):
            check(run.inspect(key) and run.take(key,"cookware"),"Storage cookware")
            break
    check(store.settle(run.pack,run.accounting_snapshot()) and run.extract(),"Filing after a delivery")
    check(store.data.stash=={"water":1,"cookware":1} and store.data.credits==ECONOMY.REWARD and store.data.completed==1,"Wrong filing value")
    check(store.data.last_accounting.stored=={"water":1} and run.returned_items()=={"water":1,"cookware":1,STATE.OBJECTIVE:1},"Combined report")
    check(not store.deposit(run,{"cookware":1}) and not store.settle(run.recovered),"Repeated settlement")
    var second := STORE.new()
    check(second.open_profile(path) and second.data==store.data and second.data.field_history.crossroads==plan,"Filed save round trip")
    var next := STATE.LOOT.layout(774,furniture,second.data.field_history.crossroads)
    check(next.home!=plan.home and next.empty!=plan.empty,"Same random seed repeated the previous house")
    check(second.begin_run({"water":1},"crossroads",next) and run.begin_live(774,furniture,next,true),"Repeated trip")
    run.accounting_staged = {"water":1}
    run.pack = run.accounting_staged.duplicate()
    check(second.deposit(run,run.pack) and run.pack.is_empty() and run.accounting_snapshot().balanced,"Return staged goods")
    check(not second.settle(run.pack,run.accounting_snapshot()),"Reward without records")
    var interrupted := STORE.new()
    check(interrupted.open_profile(path) and interrupted.data.abandoned==1 and interrupted.data.completed==1,"Interrupted return")
    check(interrupted.data.stash==store.data.stash and interrupted.data.credits==store.data.credits and interrupted.data.field_history.crossroads==next,"Interrupted save lost storage or history")
    check(interrupted.begin_run({},"second_map",plan) and interrupted.abandon_active(),"Map transition")
    var final := STORE.new()
    check(final.open_profile(path) and final.data.field_history=={"crossroads":next,"second_map":plan},"Map history collision")
    check(final.begin_run({}) and final.settle({STATE.OBJECTIVE:1}) and final.data.stash==store.data.stash,"Delivery lost at later filing")
    _clean()
    print("EVIDENCE_DESK saved deliveries, failed writes, filing, interruption, map history")
