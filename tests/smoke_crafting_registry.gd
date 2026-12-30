extends SceneTree
## R06/R07 registry and production meal definitions.
const REGISTRY = preload("res://scripts/levels/crossroads_crafting_registry.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const PROFILE = preload("res://scripts/levels/crossroads_progress.gd")
const CONDITION = preload("res://scripts/levels/crossroads_field_condition.gd")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
    call_deferred("_run")

func check(condition: bool,message: String) -> void:
    checks += 1
    if not condition:
        failures.append(message)

func _run() -> void:
    check(REGISTRY.recipe_ids()==["boil_water_bottle","cook_beans","cook_meat_noodles","cook_meat_noodles_potable","cook_milk_cereal","cook_milk_cereal_potable","cook_noodles","cook_noodles_potable","cook_soup","cook_stew","fill_water_bottle","prepare_dressing"],"Stable sorted recipe IDs")
    var spec := REGISTRY.recipe("cook_noodles")
    spec["ingredients"]["water"] = 99
    check(REGISTRY.recipe("cook_noodles")["ingredients"]["water"]==1,"Recipe copy altered registry")
    check(REGISTRY.recipe("missing").is_empty(),"Unknown definition")
    var catalog: Dictionary = STATE.ITEMS.duplicate(true)
    var stash := {"instant_noodles":2,"water":1,"cookware":1}
    var before := stash.duplicate(true)
    var incomplete := catalog.duplicate(true)
    incomplete.erase("prepared_noodles")
    check(REGISTRY.plan("cook_noodles",incomplete,stash,"kitchen",true)["reason"]=="invalid_catalog","Unknown output must fail closed")
    for id in REGISTRY.recipe_ids():
        check(REGISTRY.definition_error(REGISTRY.recipe(id),catalog).is_empty(),"Invalid recipe "+id)
    var malformed := REGISTRY.recipe("cook_noodles")
    malformed["duration_ms"] = 0
    check(REGISTRY.definition_error(malformed,catalog)=="invalid_duration","Zero duration accepted")
    malformed = REGISTRY.recipe("cook_noodles")
    malformed["ingredients"]["service_records"] = 1
    check(REGISTRY.definition_error(malformed,catalog)=="invalid_catalog","Mission item consumed")
    malformed = REGISTRY.recipe("cook_noodles")
    malformed["ingredients"]["cookware"] = 1
    check(REGISTRY.definition_error(malformed,catalog)=="overlapping_tool","Reusable tool consumed")
    check(REGISTRY.plan("missing",catalog,stash,"kitchen",true)["reason"]=="unknown_recipe","Unknown recipe accepted")
    check(REGISTRY.plan("cook_noodles",catalog,stash,"workbench",true)["reason"]=="station_unavailable","Wrong station accepted")
    check(REGISTRY.plan("cook_noodles",catalog,stash,"kitchen",false)["reason"]=="station_unavailable","Inactive station accepted")
    check(REGISTRY.plan("cook_noodles",catalog,{"instant_noodles":1,"water":1},"kitchen",true)["reason"]=="missing_tool","Missing saucepan accepted")
    check(REGISTRY.plan("cook_noodles",catalog,{"instant_noodles":1,"cookware":1},"kitchen",true)["reason"]=="missing_ingredient","Missing water accepted")
    check(REGISTRY.plan("cook_noodles",catalog,stash,"kitchen",true,{"water":1})["reason"]=="missing_ingredient","Selected water consumed")
    check(REGISTRY.plan("cook_noodles",catalog,stash,"kitchen",true,{"cookware":1})["reason"]=="missing_tool","Selected tool accepted")
    check(REGISTRY.plan("cook_noodles",catalog,stash,"kitchen",true,{},{"water":true})["reason"]=="protected_stock","Protected ingredient consumed")
    check(REGISTRY.plan("cook_noodles",catalog,stash,"kitchen",true,{},{"cookware":true})["reason"]=="protected_stock","Protected tool accepted")
    check(REGISTRY.plan("cook_noodles",catalog,stash,"kitchen",true,{},{"prepared_noodles":true})["reason"]=="protected_stock","Protected output changed")
    check(REGISTRY.plan("cook_noodles",catalog,stash,"kitchen",true,{"water":2})["reason"]=="invalid_selection","Invalid selection accepted")
    var full := stash.duplicate(true)
    full["prepared_noodles"] = REGISTRY.MAX_UNITS
    var full_before := full.duplicate(true)
    check(REGISTRY.plan("cook_noodles",catalog,full,"kitchen",true)["reason"]=="output_capacity" and full==full_before,"Overflow mutated stock")
    var result := REGISTRY.plan("cook_noodles",catalog,stash,"kitchen",true,{"instant_noodles":1})
    check(result["ok"] and result["stash_after"]=={"instant_noodles":1,"cookware":1,"prepared_noodles":1},"Incorrect stock result")
    check(result["consumed"]=={"instant_noodles":1,"water":1} and result["produced"]=={"prepared_noodles":1} and result["tools"]=={"cookware":1},"Incorrect transaction terms")
    check(stash==before,"Preview mutated stock")
    result["stash_after"]["cookware"] = 99
    check(stash==before,"Preview aliases source stash")
    check(REGISTRY.plan("cook_noodles",catalog,stash,"kitchen",true,{"instant_noodles":1})["stash_after"]=={"instant_noodles":1,"cookware":1,"prepared_noodles":1},"Preview was not repeatable")
    for id in ["beans","soup"]:
        var input := "canned_"+str(id)
        var output := "prepared_"+str(id)
        var supplies := {"cookware":1}
        supplies[input] = 1
        var expected := {"cookware":1}
        expected[output] = 1
        var meal := REGISTRY.plan("cook_"+id,catalog,supplies,"kitchen",true)
        check(meal["ok"] and meal["stash_after"]==expected,"Cooking terms incorrect: "+id)
    _durable()
    _water_cycle()
    _simple_food_expansion()
    _existing_food_catalog()
    _combined_meals()
    _meal_portions()
    _menu_requirements()
    _medical_preparation()
    _source_reconciliation()
    _equipment_maintenance()
    if not failures.is_empty():
        for failure in failures:
            push_error(failure)
        quit(1)
        return
    print("AF02_R06_REGISTRY: PASS ",checks)
    quit(0)

func _durable() -> void:
    for seed_value in [1,2,3,99,73939]:
        var field := STATE.new()
        check(field.begin_supply_pool(seed_value),"Live source start")
        for source in STATE.CRAFT_SUPPLIES:
            for id in STATE.CRAFT_SUPPLIES[source]:
                check(int(field.remaining[source].get(id,0))>=int(STATE.CRAFT_SUPPLIES[source][id]),"Cooking fallback missing")
        for source in field.remaining:
            for id in field.remaining[source]:
                check(not bool(STATE.ITEMS[id].get("craft_only",false)),"Crafted meal spawned in loot")
    var path := "user://r07_craft_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
    var store := PROFILE.new()
    if not (store.open_profile(path) and store.begin_run({}) and store.settle({"service_records":1,"cookware":1,"instant_noodles":2,"water":1,"canned_beans":1,"canned_soup":1})):
        check(false,"Craft profile seed failed")
        return
    var before := store.data.duplicate(true)
    check(store.open_profile(path) and store.data==before and not store.data["balance"].has("craft_count"),"Pre-craft snapshot compatibility")
    var lit := PROFILE.new()
    lit.open_profile(path+"_light",true)
    lit.data = before.duplicate(true)
    check(lit.start_craft("cook_noodles","kitchen",true) and lit.reserve_flashlight_charge()>0 and lit.advance_craft(21.0,"kitchen",true),"Battery use canceled cooking")
    check(store.start_craft("cook_noodles","kitchen",true),"Start cooking")
    check(not store.start_craft("cook_beans","kitchen",true),"Concurrent craft accepted")
    check(not store.advance_craft(19.0,"kitchen",true) and store.data==before,"Early completion")
    store.cancel_craft()
    check(not store.advance_craft(30.0,"kitchen",true) and store.data==before,"Canceled craft committed")
    check(store.start_craft("cook_noodles","kitchen",true),"Restart cooking")
    check(not store.advance_craft(20.0,"kitchen",false) and store.data==before and store.craft_job.is_empty(),"Station loss committed")
    check(store.start_craft("cook_noodles","kitchen",true),"Start write failure")
    var temp := store._path(0 if store.active_slot!=0 else 1)+".tmp"
    check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(temp))==OK,"Block temporary save")
    check(not store.advance_craft(20.0,"kitchen",true) and store.data==before and store.craft_job.is_empty(),"Failed write changed stock")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
    check(store.start_craft("cook_noodles","kitchen",true) and store.advance_craft(20.0,"kitchen",true),"Commit noodles")
    check(store.data["stash"]=={"cookware":1,"instant_noodles":1,"canned_beans":1,"canned_soup":1,"prepared_noodles":1},"Committed stock wrong")
    check(int(store.data["credits"])==60 and int(store.data["revision"])==int(before["revision"])+1,"Craft changed credits or revision incorrectly")
    var after := store.data.duplicate(true)
    check(not store.advance_craft(20.0,"kitchen",true) and store.data==after,"Duplicate completion")
    check(store.open_profile(path) and store.data==after,"Craft reload mismatch")
    var invalid := after.duplicate(true)
    invalid["balance"]["craft_count"] = 2
    check(not store._valid_period(invalid["balance"],int(invalid["completed"]),false),"Impossible craft receipt count accepted")
    check(store.start_craft("cook_beans","kitchen",true) and store.advance_craft(12.0,"kitchen",true),"Cook beans")
    check(store.start_craft("cook_soup","kitchen",true) and store.advance_craft(12.0,"kitchen",true),"Cook soup")
    var balance := store.balance_report(true)
    check(balance.get("craft_count",0)==3 and balance.get("craft_consumed",{})=={"instant_noodles":1,"water":1,"canned_beans":1,"canned_soup":1},"Craft ledger inputs")
    check(balance.get("craft_produced",{})=={"prepared_noodles":1,"prepared_beans":1,"prepared_soup":1},"Craft ledger outputs")
    var staged := {"prepared_noodles":1}
    var run := STATE.new()
    var condition := CONDITION.new()
    check(store.begin_run(staged) and run.begin(),"Crafted loadout launch")
    run.pack = staged.duplicate()
    run.accounting_staged = staged.duplicate()
    condition.energy = 30.0
    condition.hydration = 40.0
    check(condition.use(run,"prepared_noodles") and condition.energy==80.0 and condition.hydration==65.0,"Meal effects")
    check(run.inspect("utility_records") and run.take("utility_records",STATE.OBJECTIVE) and store.settle(run.pack,run.accounting_snapshot()),"Craft return reconciliation")
    var returned := store.data.duplicate(true)
    check(store.open_profile(path) and store.data==returned and store.balance_report().get("craft_count",0)==3,"Craft history reload")
    _interruption_cases(store,path)
    for suffix in [".0.json",".1.json",".0.json.tmp",".1.json.tmp"]:
        if FileAccess.file_exists(path+suffix):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))

func _interruption_cases(store: PROFILE,path: String) -> void:
    check(store.market("buy","water"),"Prepare interruption supplies")
    var reserved := store.data.duplicate(true)
    check(store.start_craft("cook_noodles","kitchen",true),"Start before selection change")
    check(not store.advance_craft(20.0,"kitchen",true,{"water":1}) and store.data==reserved and store.craft_job.is_empty(),"New reservation did not cancel")
    check(store.start_craft("cook_noodles","kitchen",true),"Start before protection change")
    check(not store.advance_craft(20.0,"kitchen",true,{},{"cookware":true}) and store.data==reserved and store.craft_job.is_empty(),"New tool protection did not cancel")
    check(store.start_craft("cook_noodles","kitchen",true),"Start before unrelated transaction")
    check(store.market("buy","food_tin"),"Unrelated transaction failed")
    var changed := store.data.duplicate(true)
    check(not store.advance_craft(20.0,"kitchen",true) and store.data==changed and store.craft_job.is_empty(),"Changed revision did not cancel")
    check(store.start_craft("cook_noodles","kitchen",true),"Start before reload")
    check(store.open_profile(path) and store.data==changed and store.craft_job.is_empty(),"Reload revived cooking")
    check(store.open_profile(path,false,true) and not store.start_craft("cook_noodles","kitchen",true) and store.data==changed,"Read-only profile accepted cooking")
    check(store.open_profile(path) and store.start_craft("cook_noodles","kitchen",true),"Start before stale writer")
    var other := PROFILE.new()
    check(other.open_profile(path) and other.market("buy","food_tin"),"Second writer fixture failed")
    var newest := other.data.duplicate(true)
    check(not store.advance_craft(20.0,"kitchen",true) and store.data==changed and store.craft_job.is_empty(),"Stale writer published cooking")
    check(store.open_profile(path) and store.data==newest and int(store.data["stash"].get("prepared_noodles",0))==0,"Stale cooking affected newest snapshot")
    print("AF02_R07_1_INTERRUPTION: reservation, protection, revision, reload, read-only and stale-writer cases checked")

func _water_cycle() -> void:
    var path := "user://r08_water_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
    var store := PROFILE.new()
    if not (store.open_profile(path) and store.begin_run({}) and store.settle({"service_records":1,"empty_bottle":1,"cookware":1,"instant_noodles":1})):
        check(false,"Water profile seed failed")
        return
    var before := store.data.duplicate(true)
    check(not store.start_craft("fill_water_bottle","kitchen_counter",false),"Dry counter accepted refill")
    check(not store.start_craft("fill_water_bottle","kitchen",true),"Wrong refill station accepted")
    check(not store.start_craft("fill_water_bottle","kitchen_counter",true,{"empty_bottle":1}),"Reserved bottle consumed")
    check(store.start_craft("fill_water_bottle","kitchen_counter",true),"Start refill")
    check(not store.advance_craft(3.0,"kitchen_counter",true) and store.data==before,"Early refill changed stock")
    check(not store.advance_craft(1.0,"kitchen_counter",false) and store.data==before,"Water interruption changed stock")
    check(store.start_craft("fill_water_bottle","kitchen_counter",true) and store.advance_craft(4.0,"kitchen_counter",true),"Commit refill")
    check(store.data["stash"]=={"untreated_water":1,"cookware":1,"instant_noodles":1},"Refill duplicated bottle")
    check(not store.start_craft("fill_water_bottle","kitchen_counter",true),"Refill without empty bottle")
    check(not store.start_craft("boil_water_bottle","kitchen",false),"Heat unavailable")
    check(not store.start_craft("boil_water_bottle","kitchen",true,{},{"cookware":true}),"Protected saucepan used")
    check(store.start_craft("boil_water_bottle","kitchen",true) and store.advance_craft(25.0,"kitchen",true),"Commit treatment")
    var treated := store.data.duplicate(true)
    check(store.open_profile(path) and store.data==treated and store.data["stash"]=={"potable_water":1,"cookware":1,"instant_noodles":1},"Treated stock reload")
    var noodles := REGISTRY.plan("cook_noodles_potable",STATE.ITEMS,store.data["stash"],"kitchen",true)
    check(noodles["ok"] and noodles["stash_after"]=={"prepared_noodles":1,"empty_bottle":1,"cookware":1},"Treated noodles lost or duplicated container")
    var run := STATE.new()
    var condition := CONDITION.new()
    check(store.begin_run({"potable_water":1}) and run.begin(),"Water deployment")
    run.pack = {"potable_water":1}
    run.accounting_staged = run.pack.duplicate()
    condition.hydration = 40.0
    check(not condition.can_use("untreated_water") and not condition.use(run,"untreated_water"),"Untreated water consumed")
    check(condition.use(run,"potable_water") and condition.hydration==85.0 and run.pack=={"empty_bottle":1},"Drinking failed to retain bottle")
    check(not condition.use(run,"potable_water"),"Water consumed twice")
    check(run.inspect("utility_records") and run.take("utility_records",STATE.OBJECTIVE),"Water recovery records")
    var report := run.accounting_snapshot()
    check(report["balanced"] and report.get("drink_returns",{})=={"empty_bottle":1},"Bottle accounting missing")
    var invalid := report.duplicate(true)
    invalid["drink_returns"]["empty_bottle"] = 2
    check(not store.settle(run.pack,invalid),"Forged extra bottle accepted")
    var json_report: Variant = JSON.parse_string(JSON.stringify(report))
    var json_items: Variant = JSON.parse_string(JSON.stringify(run.pack))
    check(store._valid_accounting(json_report,json_items),"Serialized water receipt rejected before normalization")
    check(store.settle(run.pack,report),"Water return settlement failed: "+store.message)
    var returned := store.data.duplicate(true)
    check(store.open_profile(path) and store.data==returned and store.data["stash"]=={"empty_bottle":1,"cookware":1,"instant_noodles":1},"Bottle not persisted")
    check(store.start_craft("fill_water_bottle","kitchen_counter",true) and store.advance_craft(4.0,"kitchen_counter",true),"Second refill failed")
    check(int(store.data["stash"].get("untreated_water",0))==1 and not store.data["stash"].has("empty_bottle"),"Second refill duplicated stock")
    for slot in [0,1]:
        var file := store._path(slot)
        if FileAccess.file_exists(file):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
    print("AF02_R08_WATER: refill, treatment, drinking, return and repeat checks")

func _simple_food_expansion() -> void:
    var store := PROFILE.new()
    check(store.open_profile("user://r073_memory",true) and store.begin_run({}) and store.settle({"service_records":1,"canned_meat":1,"canned_beans":1,"cookware":1}),"Stew seed")
    var before := store.data.duplicate(true)
    check(not store.start_craft("cook_stew","kitchen",true,{"canned_meat":1}),"Reserved meat consumed")
    check(store.start_craft("cook_stew","kitchen",true),"Start stew")
    check(not store.advance_craft(17.0,"kitchen",true) and store.data==before,"Early stew completion")
    check(store.advance_craft(1.0,"kitchen",true),"Stew completion")
    check(store.data["stash"]=={"cookware":1,"prepared_stew":1},"Stew ingredients or saucepan incorrect")
    check(store.balance_report(true).get("craft_consumed",{})=={"canned_meat":1,"canned_beans":1},"Stew receipt inputs")
    check(store.balance_report(true).get("craft_produced",{})=={"prepared_stew":1},"Stew receipt output")
    var run := STATE.new()
    var condition := CONDITION.new()
    check(run.begin(),"Food use start")
    run.pack = {"crackers":1,"dried_fruit":1,"protein_bar":1,"juice":1,"prepared_stew":1}
    run.accounting_staged = run.pack.duplicate(true)
    check(not condition.use(run,"crackers") and int(run.pack["crackers"])==1,"Full condition consumed snack")
    for row in [["crackers",15.0,0.0],["dried_fruit",20.0,0.0],["protein_bar",25.0,0.0],["juice",10.0,25.0],["prepared_stew",65.0,5.0]]:
        var id := str(row[0])
        condition.energy = 20.0
        condition.hydration = 40.0
        check(STATE.pack_section(id)==STATE.pack_section("food_tin"),"Consumable not organized as ready-use: "+id)
        check(condition.use(run,id) and condition.energy==20.0+float(row[1]) and condition.hydration==40.0+float(row[2]),"Food effect: "+id)
        check(not condition.use(run,id),"Food duplicated: "+id)
    check(run.pack.is_empty() and bool(run.accounting_snapshot()["balanced"]),"Food accounting mismatch")
    print("AF02_R07_3_FOOD: simple recipe and direct consumption checks")

func _existing_food_catalog() -> void:
    var store := PROFILE.new()
    var provisions := {"canned_beans":1,"canned_soup":1,"canned_meat":1,"cereal":1,"soda":1,"emergency_rations":1,"instant_noodles":1,"powdered_milk":1,"cookware":1}
    var recovered := provisions.duplicate(true)
    recovered[STATE.OBJECTIVE] = 1
    if not (store.open_profile("user://r0731_memory",true) and store.begin_run({}) and store.settle(recovered) and store.begin_run(provisions)):
        check(false,"Existing food loadout seed failed")
        return
    var run := STATE.new()
    var condition := CONDITION.new()
    check(run.begin(),"Existing food run")
    run.pack = provisions.duplicate(true)
    run.accounting_staged = provisions.duplicate(true)
    for id in ["instant_noodles","powdered_milk","cookware","untreated_water"]:
        check(not condition.can_use(id) and not run.consume(id),"Preparation-only item consumed: "+id)
    for row in [["canned_beans",35.0,5.0],["canned_soup",20.0,15.0],["canned_meat",35.0,0.0],["cereal",25.0,0.0],["soda",5.0,20.0],["emergency_rations",55.0,0.0]]:
        var id := str(row[0])
        condition.energy = 100.0
        condition.hydration = 100.0
        check(not condition.use(run,id) and int(run.pack.get(id,0))==1,"Full condition wasted provision: "+id)
        condition.energy = 20.0
        condition.hydration = 40.0
        check(STATE.pack_section(id)==STATE.pack_section("food_tin"),"Food not ready-use: "+id)
        check(condition.use(run,id) and condition.energy==20.0+float(row[1]) and condition.hydration==40.0+float(row[2]),"Existing provision effect: "+id)
        check(not condition.use(run,id),"Consumed provision reused: "+id)
    check(run.inspect("utility_records") and run.take("utility_records",STATE.OBJECTIVE),"Provision run records")
    var report := run.accounting_snapshot()
    check(bool(report["balanced"]) and report["used"]=={"canned_beans":1,"canned_soup":1,"canned_meat":1,"cereal":1,"soda":1,"emergency_rations":1},"Provision accounting")
    check(store.settle(run.pack,report) and store.data["stash"]=={"instant_noodles":1,"powdered_milk":1,"cookware":1},"Used food restored or ingredients lost at settlement")
    var caps := STATE.new()
    check(caps.begin(),"Food cap fixture")
    caps.pack = {"canned_soup":1}
    condition.energy = 95.0
    condition.hydration = 95.0
    check(condition.use(caps,"canned_soup") and condition.energy==100.0 and condition.hydration==100.0,"Food effects exceeded cap")
    for id in STATE.ITEMS:
        var item: Dictionary = STATE.ITEMS[id]
        if item["behavior"]=="consumable":
            condition.energy = 0.0
            condition.hydration = 0.0
            condition.health = 50.0
            check(condition.can_use(id),"Catalog consumable has no use effect: "+id)
    print("AF02_R07_3_1_FOOD: existing provisions, bounds and return accounting checked")

func _combined_meals() -> void:
    for variant in [["cook_meat_noodles","instant_noodles","canned_meat","prepared_meat_noodles",24.0,75.0,25.0],["cook_milk_cereal","cereal","powdered_milk","prepared_milk_cereal",15.0,55.0,35.0]]:
        var base_id := str(variant[0])
        var first := str(variant[1])
        var second := str(variant[2])
        var output := str(variant[3])
        for water_id in ["water","potable_water"]:
            var recipe_id := base_id+("_potable" if water_id=="potable_water" else "")
            var inputs := {first:1,second:1,water_id:1,"cookware":1}
            var expected := {"cookware":1,output:1}
            if water_id=="potable_water":
                expected["empty_bottle"] = 1
            var store := PROFILE.new()
            var seed := inputs.duplicate(true)
            seed[STATE.OBJECTIVE] = 1
            if not (store.open_profile("user://r0732_memory",true) and store.begin_run({}) and store.settle(seed)):
                check(false,"Combined meal seed: "+recipe_id)
                continue
            var before := store.data.duplicate(true)
            var dirty := inputs.duplicate(true)
            dirty.erase(water_id)
            dirty["untreated_water"] = 1
            check(not REGISTRY.plan(recipe_id,STATE.ITEMS,dirty,"kitchen",true)["ok"],"Untreated substitution accepted: "+recipe_id)
            check(not store.start_craft(recipe_id,"kitchen",true,{second:1}),"Reserved ingredient accepted: "+recipe_id)
            check(not store.start_craft(recipe_id,"kitchen",true,{},{"cookware":true}),"Protected tool accepted: "+recipe_id)
            check(store.start_craft(recipe_id,"kitchen",true),"Combined meal start: "+recipe_id)
            check(not store.advance_craft(float(variant[4])-1.0,"kitchen",true) and store.data==before,"Early meal completion: "+recipe_id)
            check(not store.advance_craft(1.0,"kitchen",false) and store.data==before,"Interrupted meal changed stock: "+recipe_id)
            check(store.start_craft(recipe_id,"kitchen",true) and store.advance_craft(float(variant[4]),"kitchen",true),"Combined meal commit: "+recipe_id)
            check(store.data["stash"]==expected,"Wrong combined meal output: "+recipe_id)
            var receipt := store.balance_report(true)
            check(receipt.get("craft_consumed",{})=={first:1,second:1,water_id:1},"Wrong recipe receipt inputs: "+recipe_id)
            var produced := expected.duplicate()
            produced.erase("cookware")
            check(receipt.get("craft_produced",{})==produced,"Wrong recipe receipt outputs: "+recipe_id)
            var after := store.data.duplicate(true)
            check(not store.advance_craft(100.0,"kitchen",true) and store.data==after,"Duplicate completion: "+recipe_id)
            var run := STATE.new()
            var condition := CONDITION.new()
            check(store.begin_run({output:1}) and run.begin(),"Combined meal deployment: "+recipe_id)
            run.pack = {output:1}
            run.accounting_staged = run.pack.duplicate(true)
            condition.energy = 10.0
            condition.hydration = 20.0
            check(condition.use(run,output) and condition.energy==10.0+float(variant[5]) and condition.hydration==20.0+float(variant[6]),"Combined meal effects: "+recipe_id)
            check(run.inspect("utility_records") and run.take("utility_records",STATE.OBJECTIVE),"Combined meal records: "+recipe_id)
            expected.erase(output)
            check(store.settle(run.pack,run.accounting_snapshot()) and store.data["stash"]==expected,"Combined meal return: "+recipe_id)
    print("AF02_R07_3_2_MEALS: four recipe variants and recovery checks")

func _meal_portions() -> void:
    # All six full meals have exactly one corresponding half; never split twice.
    for row in [["prepared_beans","half_beans",430,45,5],["prepared_soup","half_soup",420,30,20],["prepared_noodles","half_noodles",850,50,25],["prepared_stew","half_stew",770,65,5],["prepared_meat_noodles","half_meat_noodles",1190,75,25],["prepared_milk_cereal","half_milk_cereal",1340,55,35]]:
        var full_id := str(row[0])
        var half_id := str(row[1])
        var run := STATE.new()
        var condition := CONDITION.new()
        check(run.begin(),"Portion run")
        run.pack = {full_id:1}
        run.accounting_staged = run.pack.duplicate(true)
        condition.energy = 100.0
        condition.hydration = 100.0
        check(not condition.use(run,full_id,true) and run.pack=={full_id:1},"Full condition split meal")
        condition.energy = 0.0
        condition.hydration = 0.0
        check(condition.use(run,full_id,true),"Half meal failed: "+full_id)
        check(run.pack=={half_id:1} and run.weight_g()*2==int(row[2]),"Leftover mass/count: "+full_id)
        check(condition.energy==float(row[3])/2.0 and condition.hydration==float(row[4])/2.0,"Half effects: "+full_id)
        check(not condition.use(run,half_id,true) and run.pack=={half_id:1},"Split leftover twice")
        check(condition.use(run,half_id) and run.pack.is_empty(),"Finish leftover")
        check(condition.energy==float(row[3]) and condition.hydration==float(row[4]),"Total meal effects changed")
        check(run.accounting_snapshot()["balanced"],"Two halves did not reconcile")
    var path := "user://r0733_portions_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
    var store := PROFILE.new()
    if not (store.open_profile(path) and store.begin_run({}) and store.settle({"service_records":1,"prepared_stew":1}) and store.begin_run({"prepared_stew":1})):
        check(false,"Portion save seed failed")
        return
    var first := STATE.new()
    var vitals := CONDITION.new()
    check(first.begin(),"Portion return start")
    first.pack = {"prepared_stew":1}
    first.accounting_staged = first.pack.duplicate(true)
    vitals.energy = 10.0
    vitals.hydration = 10.0
    check(vitals.use(first,"prepared_stew",true),"Eat half before return")
    check(first.inspect("utility_records") and first.take("utility_records",STATE.OBJECTIVE),"Portion records")
    var report := first.accounting_snapshot()
    var forged := report.duplicate(true)
    forged["meal_halves"]["prepared_stew"] = 2
    check(not store.settle(first.pack,forged),"Forged leftover receipt accepted")
    forged = report.duplicate(true)
    forged.erase("meal_halves")
    check(not store.settle(first.pack,forged),"Missing leftover receipt accepted")
    check(store.settle(first.pack,report) and store.data["stash"]=={"half_stew":1},"Leftover not deposited")
    var saved := store.data.duplicate(true)
    check(store.open_profile(path) and store.data==saved,"Leftover reload mismatch")
    check(store.begin_run({"half_stew":1}),"Stage saved half")
    var second := STATE.new()
    check(second.begin(),"Second portion run")
    second.pack = {"half_stew":1}
    second.accounting_staged = second.pack.duplicate(true)
    vitals.energy = 0.0
    vitals.hydration = 0.0
    check(vitals.use(second,"half_stew") and second.pack.is_empty(),"Consume saved half")
    check(second.inspect("utility_records") and second.take("utility_records",STATE.OBJECTIVE),"Second portion records")
    check(store.settle(second.pack,second.accounting_snapshot()) and store.data["stash"].is_empty(),"Leftover duplicated on second return")
    for slot in [0,1]:
        var file := store._path(slot)
        if FileAccess.file_exists(file):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
    print("AF02_R07_3_3_PORTIONS: halves, mass, effects, receipt and restart checks")

func _menu_requirements() -> void:
    var stash := {"instant_noodles":2,"canned_meat":1,"water":1,"cookware":1}
    var selected := {"instant_noodles":1,"water":1}
    var protected := {"cookware":true}
    var before := stash.duplicate(true)
    var requirements := REGISTRY.requirements("cook_meat_noodles",STATE.ITEMS,stash,selected,protected)
    var by_id := {}
    for row in requirements:
        by_id[row["id"]] = row
    check(requirements.size()==4,"Menu omitted ingredient or tool")
    check(by_id.get("instant_noodles",{}).get("available",-1)==1 and by_id.get("instant_noodles",{}).get("reserved",-1)==1,"Menu reserved count")
    check(by_id.get("water",{}).get("missing",-1)==1 and by_id.get("water",{}).get("owned",-1)==1,"Menu staged water shortage")
    check(by_id.get("cookware",{}).get("protected",false) and by_id.get("cookware",{}).get("retained",false) and by_id.get("cookware",{}).get("available",-1)==0,"Menu protected reusable tool")
    check(not REGISTRY.plan("cook_meat_noodles",STATE.ITEMS,stash,"kitchen",true,selected,protected)["ok"],"Blocked menu recipe planned")
    var ready := REGISTRY.requirements("cook_meat_noodles",STATE.ITEMS,stash)
    for row in ready:
        check(int(row["missing"])==0,"Ready ingredient reported missing")
    check(REGISTRY.plan("cook_meat_noodles",STATE.ITEMS,stash,"kitchen",true)["ok"],"Ready menu recipe rejected")
    var missing := REGISTRY.requirements("cook_milk_cereal_potable",STATE.ITEMS,stash)
    var missing_count := 0
    for row in missing:
        if int(row["missing"])>0:
            missing_count += 1
    check(missing_count==3,"Menu omitted simultaneous shortages")
    check(REGISTRY.requirements("missing",STATE.ITEMS,stash).is_empty(),"Unknown menu recipe")
    check(REGISTRY.requirements("fill_water_bottle",STATE.ITEMS,{}).size()==1,"Bottle collection menu terms")
    check(stash==before and selected=={"instant_noodles":1,"water":1} and protected=={"cookware":true},"Menu inspection mutated stock")
    print("AF02_R07_3_4_MENU: ingredient availability and reservation checks")

func _medical_preparation() -> void:
    var supplies := {"gauze":2,"medical_tape":1,"medical_scissors":1}
    var store := PROFILE.new()
    var path := "user://r09_medical_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
    var haul := supplies.duplicate(true)
    haul[STATE.OBJECTIVE] = 1
    haul["sterile_dressing"] = 1
    if not (store.open_profile(path) and store.begin_run({}) and store.settle(haul)):
        check(false,"R09 medical seed failed")
        return
    var before := store.data.duplicate(true)
    check(not store.start_craft("prepare_dressing","kitchen",true),"R09 wrong station")
    check(not store.start_craft("prepare_dressing","medical",false),"R09 unavailable station")
    check(not store.start_craft("prepare_dressing","medical",true,{"gauze":1}),"R09 reserved gauze")
    check(not store.start_craft("prepare_dressing","medical",true,{},{"medical_scissors":true}),"R09 protected tool")
    check(REGISTRY.plan("prepare_dressing",STATE.ITEMS,{"gauze":2,"medical_tape":1},"medical",true)["reason"]=="missing_tool","R09 missing scissors")
    check(store.start_craft("prepare_dressing","medical",true),"R09 start")
    check(not store.advance_craft(7.0,"medical",true) and store.data==before,"R09 premature completion")
    check(not store.advance_craft(1.0,"medical",false) and store.data==before and store.craft_job.is_empty(),"R09 station interruption")
    check(store.start_craft("prepare_dressing","medical",true),"R09 restart")
    store.cancel_craft()
    check(not store.advance_craft(8.0,"medical",true) and store.data==before,"R09 canceled job")
    check(store.start_craft("prepare_dressing","medical",true) and store.advance_craft(8.0,"medical",true),"R09 completion")
    check(store.data["stash"]=={"medical_scissors":1,"bandage":1,"sterile_dressing":1},"R09 exact inputs/tool retention")
    check(int(store.data["credits"])==60 and int(store.data["revision"])==int(before["revision"])+1,"R09 reward or revision changed")
    var committed := store.data.duplicate(true)
    check(not store.advance_craft(8.0,"medical",true) and store.open_profile(path) and store.data==committed,"R09 duplicate/reload")
    var run := STATE.new()
    var condition := CONDITION.new()
    var loadout := {"bandage":1,"sterile_dressing":1}
    check(store.begin_run(loadout) and run.begin(),"R09 deploy")
    run.pack = loadout.duplicate(true)
    run.accounting_staged = loadout.duplicate(true)
    check(not condition.use(run,"sterile_dressing") and run.pack==loadout,"R09 healthy use consumed item")
    condition.health = 40.0
    check(condition.use(run,"sterile_dressing") and condition.health==75.0,"R09 sterile effect")
    check(not condition.use(run,"sterile_dressing"),"R09 reused sterile dressing")
    check(condition.use(run,"bandage") and condition.health==100.0,"R09 capped health")
    check(run.inspect("utility_records") and run.take("utility_records",STATE.OBJECTIVE),"R09 objective")
    check(run.accounting_snapshot()["balanced"] and store.settle(run.pack,run.accounting_snapshot()),"R09 consumption accounting")
    var returned := store.data.duplicate(true)
    check(store.open_profile(path) and store.data==returned and store.data["stash"]=={"medical_scissors":1},"R09 return/reload")
    for slot in [0,1]:
        var file := store._path(slot)
        if FileAccess.file_exists(file):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
    print("AF02_R09_MEDICAL: checked preparation, retained tool, cancellation, treatment and return")

func _reachable_recipes(stock: Dictionary) -> Array[String]:
    var available := {}
    for source in stock.values():
        for id in source:
            if int(source[id])>0:
                available[id] = true
    var pending := REGISTRY.recipe_ids()
    var changed := true
    while changed:
        changed = false
        for id in pending.duplicate():
            var recipe := REGISTRY.recipe(id)
            var ready := true
            for group in ["ingredients","tools"]:
                for item in recipe[group]:
                    ready = ready and available.has(item)
            if ready:
                for item in recipe["outputs"]:
                    available[item] = true
                pending.erase(id)
                changed = true
    return pending

func _source_reconciliation() -> void:
    # The former budgets are now divided between searchable home fixtures.
    check(STATE.SITES.SOURCES.is_empty(),"Supply case returned to a vacant plot")
    var guaranteed: Dictionary = STATE.SOURCES.duplicate(true)
    for source in STATE.CRAFT_SUPPLIES:
        check(guaranteed.has(source),"Missing supply budget: "+str(source))
        for id in STATE.CRAFT_SUPPLIES[source]:
            guaranteed[source][id] = maxi(int(guaranteed[source].get(id,0)),int(STATE.CRAFT_SUPPLIES[source][id]))
    check(_reachable_recipes(guaranteed).is_empty(),"R12 recipe depends on random or unplaced stock")
    var sites := preload("res://tests/smoke_expedition_state.gd").installed_sites()
    for seed_value in range(16):
        var plan := STATE.LOOT.layout(seed_value,sites,{})
        var homes := STATE.LOOT.distribute(seed_value,sites,plan,guaranteed,STATE.ITEMS,STATE.OBJECTIVE)
        check(_reachable_recipes(homes).is_empty(),"Household supplies lost a recipe")
    var broken := guaranteed.duplicate(true)
    broken["store_counter"].erase("cookware")
    check("cook_beans" in _reachable_recipes(broken),"R12 missing reusable tool negative control")
    broken = guaranteed.duplicate(true)
    broken["store_stock"].erase("medical_tape")
    check("prepare_dressing" in _reachable_recipes(broken),"R12 missing medical input negative control")
    var totals := {}
    for source in guaranteed.values():
        for id in source:
            totals[id] = int(totals.get(id,0))+int(source[id])
    for repair in STATE.ECONOMY.FACILITY_UPGRADES.values()+PROFILE.EQUIPMENT_SERVICE.values():
        for id in repair["parts"]:
            check(int(totals.get(id,0))>=int(repair["parts"][id]),"R12 repair requires random material: "+str(id))
        for id in repair.get("tools",{}):
            check(int(totals.get(id,0))>=int(repair["tools"][id]),"R12 repair tool has no guaranteed source: "+str(id))
    var rows := []
    for id in STATE.ITEMS:
        var fixed := []
        var contextual := []
        var recipes := []
        for source in guaranteed:
            if guaranteed[source].has(id):
                fixed.append(source)
        for source in STATE.SOURCE_KINDS:
            var table: Array = STATE.LOOT.TABLES[STATE.SOURCE_KINDS[source]]
            if not id in STATE.LEGACY_IDS and not bool(STATE.ITEMS[id].get("craft_only",false)) and STATE.ITEMS[id]["category"] in table[0]:
                contextual.append(source)
        for recipe in REGISTRY.recipe_ids():
            if REGISTRY.recipe(recipe)["outputs"].has(id):
                recipes.append(recipe)
        var portion := str(STATE.ITEMS[id].get("meal_parent",""))
        rows.append({"id":id,"fixed":fixed,"contextual":contextual,"recipes":recipes,"portion_of":portion,"reserve":STATE.RESERVE_STOCK.has(id)})
    print("AF02_R12_SOURCES: ",JSON.stringify({"catalog_count":STATE.ITEMS.size(),"items":rows}))
    print("AF02_R12_SOURCE_CONTRACT: PASS recipes=",REGISTRY.recipe_ids().size())

func _equipment_maintenance() -> void:
    var store := PROFILE.new()
    var path := "user://r10_equipment_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
    check(store.open_profile(path),"R10 fresh profile")
    check(store.equipment_state()==PROFILE.EQUIPMENT_DEFAULT,"R10 serviceable defaults")
    var free_roam := PROFILE.new()
    check(free_roam.open_profile(path+"_walk",true) and free_roam.reserve_flashlight_charge()==10000,"R10 free roam lighting")
    # Write a pre-R10 fixture, then load it without rewriting the old slot.
    var legacy := store.data.duplicate(true)
    legacy.erase("equipment")
    var legacy_file := FileAccess.open(store._path(0),FileAccess.WRITE)
    var payload := JSON.stringify(legacy)
    legacy_file.store_string(JSON.stringify({"payload":payload,"sha256":payload.sha256_text()}))
    legacy_file.close()
    check(store.open_profile(path) and store.equipment_state()==PROFILE.EQUIPMENT_DEFAULT,"R10 old-save migration")
    check(FileAccess.get_file_as_string(store._path(0)).contains(payload.json_escape()),"R10 migration rewrote old save")
    var invalid := store.data.duplicate(true)
    invalid["equipment"]["flashlight_ms"] = PROFILE.FLASHLIGHT_MS+1
    check(not store._valid(invalid),"R10 overcharged save accepted")
    invalid["equipment"] = {"flashlight_ms":0,"harness_condition":-1}
    check(not store._valid(invalid),"R10 negative condition accepted")
    check(store.begin_run({}),"R10 first deployment")
    var reserved := store.reserve_flashlight_charge()
    check(reserved==10000 and store.equipment_state()["flashlight_ms"]==590000,"R10 prepaid charge")
    check(not store.service_equipment("flashlight"),"R10 active service accepted")
    check(store.settle({STATE.OBJECTIVE:1,"batteries":2,"fabric":2,"duct_tape":1,"sewing_kit":1}),"R10 seed materials")
    var before := store.data.duplicate(true)
    check(not store.service_equipment("flashlight",{"batteries":2}) and store.data==before,"R10 selected batteries consumed")
    check(not store.service_equipment("flashlight",{},{"batteries":true}) and store.data==before,"R10 protected batteries consumed")
    var temp := store._path(1-store.active_slot)+".tmp"
    check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(temp))==OK,"R10 block service write")
    check(not store.service_equipment("flashlight") and store.data==before,"R10 failed write consumed battery")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
    check(store.service_equipment("flashlight") and store.data["stash"]["batteries"]==1 and store.equipment_state()["flashlight_ms"]==PROFILE.FLASHLIGHT_MS,"R10 battery replacement")
    check(not store.service_equipment("flashlight"),"R10 full battery consumed replacement")
    check(store.begin_run({}) and store.settle({STATE.OBJECTIVE:1}),"R10 second reward")
    check(store.market("upgrade","field_harness"),"R10 install existing harness")
    check(store.begin_run({}) and store.equipment_state()["harness_condition"]==90 and is_equal_approx(store.harness_multiplier(),0.85),"R10 wear and existing harness effect")
    before = store.data.duplicate(true)
    temp = store._path(1-store.active_slot)+".tmp"
    DirAccess.make_dir_absolute(ProjectSettings.globalize_path(temp))
    check(store.reserve_flashlight_charge()==0 and store.data==before,"R10 failed charge write granted light")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
    check(store.reserve_flashlight_charge()==10000,"R10 charge after failed write")
    var remaining := int(store.equipment_state()["flashlight_ms"])
    check(store.open_profile(path) and not store.data["active"] and store.equipment_state()["flashlight_ms"]==remaining and store.equipment_state()["harness_condition"]==90,"R10 interrupted run refilled equipment")
    var stale := PROFILE.new()
    check(stale.open_profile(path),"R10 stale fixture")
    before = store.data.duplicate(true)
    check(not store.service_equipment("harness",{},{"sewing_kit":true}) and store.data==before,"R10 protected reusable tool")
    check(store.service_equipment("harness") and store.equipment_state()["harness_condition"]==100 and store.data["stash"].get("sewing_kit")==1 and not store.data["stash"].has("fabric"),"R10 repair consumes materials and retains tool")
    check(not stale.service_equipment("harness"),"R10 stale repair accepted")
    check(store.open_profile(path) and store.equipment_state()["harness_condition"]==100 and store.balance_report(true).get("repairs",{})=={"fabric":2,"duct_tape":1} and store.balance_report(true).get("closing",{})==store.data["stash"] and int(store.data["credits"])==0,"R10 service reload/accounting")
    check(store.begin_run({}),"R10 drain start")
    var total := 0
    while true:
        var charge := store.reserve_flashlight_charge()
        if charge==0:
            break
        total += charge
    check(total==remaining and store.equipment_state()["flashlight_ms"]==0,"R10 exhaustion or free charge")
    check(store.abandon_active(),"R10 drain abandon")
    for slot in [0,1]:
        if FileAccess.file_exists(store._path(slot)):
            DirAccess.remove_absolute(ProjectSettings.globalize_path(store._path(slot)))
    print("AF02_R10_EQUIPMENT: charge, repair, migration, failed-write, stale-writer, interruption and accounting checked")
