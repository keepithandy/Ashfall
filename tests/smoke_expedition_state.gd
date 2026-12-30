extends SceneTree
const INVENTORY_ICONS = preload("res://scripts/levels/crossroads_inventory_icons.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const CONDITION = preload("res://scripts/levels/crossroads_field_condition.gd")
const PROFILE = preload("res://scripts/levels/crossroads_progress.gd")
const LOOT = preload("res://scripts/levels/crossroads_loot.gd")
const ECONOMY = preload("res://scripts/levels/crossroads_economy.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
    call_deferred("_run")

func check(condition: bool,message: String) -> void:
    checks += 1
    if not condition:
        failures.append(message)

func _take_all(ledger: STATE,source: String) -> void:
    check(ledger.inspect(source),"Cannot inspect "+source)
    var copy: Dictionary = ledger.remaining[source].duplicate()
    for item in copy:
        for n in range(int(copy[item])):
            check(ledger.take(source,str(item)),"Cannot transfer "+str(item))

func _test_return_accounting() -> void:
    var run := STATE.new()
    check(run.begin(),"Accounting start failed")
    run.pack = {"food_tin":1}
    run.accounting_staged = run.pack.duplicate(true)
    check(run.inspect("store_counter") and run.take_many("store_counter","food_tin",2),"Accounting pickup failed")
    check(run.consume("food_tin") and run.discard("food_tin"),"Accounting removal failed")
    var before := run.accounting_snapshot()
    check(not run.take_many("store_counter","food_tin",99) and run.accounting_snapshot()==before,"Rejected pickup changed accounting")
    check(run.inspect("utility_records") and run.take("utility_records",STATE.OBJECTIVE),"Accounting objective missing")
    check(run.extract(),"Accounting extraction failed")
    var report := run.accounting_snapshot()
    var expected_found := {"food_tin":2}
    expected_found[STATE.OBJECTIVE] = 1
    var expected_held := {"food_tin":1}
    expected_held[STATE.OBJECTIVE] = 1
    check(bool(report["balanced"]) and report["staged"]=={"food_tin":1} and report["found"]==expected_found,"Accounting inputs wrong")
    check(report["used"]=={"food_tin":1} and report["discarded"]=={"food_tin":1} and report["held"]==expected_held,"Accounting settlement wrong")
    check(run.begin() and run.inspect("store_counter"),"Accounting second start failed")
    check(run.take_selected("store_counter",{"food_tin":2})==2,"Accounting bulk transfer failed")
    check(run.abandon(),"Accounting abandonment failed")
    report = run.accounting_snapshot()
    check(bool(report["balanced"]) and report["staged"].is_empty() and report["found"]=={"food_tin":2} and report["lost"]=={"food_tin":2} and report["held"].is_empty(),"Accounting loss/reset wrong")
    print("AF02_R01_ACCOUNTING: checked transfer, use, discard, return and loss")

func _test_pantry_provisions() -> void:
    var cases := {"smoked_sprats":"store_counter","pickled_cucumbers":"store_counter","buckwheat":"store_stock"}
    var units := {"smoked_sprats":1,"pickled_cucumbers":1,"buckwheat":1}
    var run := STATE.new()
    var profile := PROFILE.new()
    check(profile.open_profile("user://pantry_smoke",true),"In-memory pantry profile failed")
    for first_run in [true,false]:
        check(profile.begin_run({}) and run.begin_supply_pool(73939 if first_run else 147878,first_run),"Pantry run failed")
        for id in cases:
            check(run.inspect(cases[id]) and run.take(cases[id],id),"Missing store provision: "+id)
            check(STATE.pack_section(id)==STATE.pack_section("food_tin"),"Provision is not ready to use: "+id)
        check(run.weight_g()==1365,"Pantry mass changed")
        if first_run:
            var condition := CONDITION.new()
            for id in cases:
                check(not condition.use(run,id),"Full reserves wasted "+id)
            check(run.pack==units,"Full reserves changed pantry stock")
            condition.hydration = 96.0
            check(not condition.can_use("buckwheat") and not condition.can_use("smoked_sprats"),"Dry food can be used when only thirsty")
            check(condition.can_use("pickled_cucumbers"),"Pickles should restore hydration")
            condition.energy = 10.0
            check(condition.use(run,"pickled_cucumbers") and condition.energy==20.0 and condition.hydration==100.0,"Pickle effects or cap incorrect")
            check(condition.use(run,"smoked_sprats") and condition.energy==45.0,"Sprat energy incorrect")
            check(condition.use(run,"buckwheat") and condition.energy==75.0,"Buckwheat energy incorrect")
            check(run.pack.is_empty() and run.accounting_used==units,"Pantry consumption mismatch")
        check(run.inspect("utility_records") and run.take("utility_records",STATE.OBJECTIVE) and run.extract(),"Pantry recovery failed")
        check(profile.settle(run.recovered,run.accounting_snapshot()),"Pantry accounting rejected")
        check(profile.data["stash"]==({} if first_run else units),"Consumed goods returned or recovered stock lost")
    var credits := int(profile.data["credits"])
    for id in cases:
        check(profile.market("sell",id) and not profile.market("sell",id),"Invalid sale quantity for "+id)
    check(profile.data["stash"].is_empty() and int(profile.data["credits"])==credits+27,"Pantry sale value incorrect")

func _run() -> void:
    _test_return_accounting()
    _test_pantry_provisions()
    var ledger := STATE.new()
    var units := 0
    var grams := 0
    _test_household_placement()
    check(SITES.SOURCES.is_empty(),"Vacant plots registered as search sites")
    for source in STATE.SOURCES:
        for item in STATE.SOURCES[source]:
            check(STATE.ITEMS.has(item),"Unknown stock item")
            var count := int(STATE.SOURCES[source][item])
            check(count>0 and int(STATE.ITEMS[item]["grams"])>0,"Nonpositive quantity or weight")
            units += count
            grams += count*int(STATE.ITEMS[item]["grams"])
    check(units==20 and grams==14780,"Authored stock inventory changed unexpectedly")
    check(ledger.phase==STATE.Phase.READY,"New state must be ready")
    check(not ledger.inspect("store_counter"),"Unaccepted expedition can inspect")
    check(not ledger.extract(),"Unaccepted expedition can extract")
    check(ledger.begin(),"First expedition start failed")
    check(not ledger.begin(),"Active expedition can be reset in place")
    check(ledger.run_number==1,"Run counter incorrect")
    check(not ledger.take("store_counter","food_tin"),"Unsearched source can be looted")
    check(not ledger.inspect("bogus"),"Unknown source accepted")
    check(ledger.inspect("store_counter"),"Valid search failed")
    check(not ledger.take("store_counter","service_records"),"Taking absent stock succeeded")
    check(not ledger.take("store_counter","bogus"),"Unknown item accepted")
    check(ledger.take("store_counter","food_tin"),"Valid transfer failed")
    check(ledger.weight_g()==450 and int(ledger.remaining["store_counter"]["food_tin"])==2,"Transfer did not conserve stock and weight")
    check(ledger.discard("food_tin"),"Optional discard failed")
    check(ledger.weight_g()==0 and int(ledger.remaining["store_counter"]["food_tin"])==2,"Discard resurrected source stock")
    check(not ledger.discard("food_tin"),"Duplicate discard accepted")
    check(ledger.inspect("store_counter") and int(ledger.remaining["store_counter"]["food_tin"])==2,"Reselection refilled a case")
    check(not ledger.extract(),"Extraction without objective succeeded")
    check(ledger.abandon(),"Abandon failed")
    check(ledger.phase==STATE.Phase.ABANDONED and ledger.pack.is_empty() and ledger.remaining.is_empty(),"Abandoned run retained carried state")
    check(ledger.begin(),"Second expedition failed to start")
    check(ledger.run_number==2,"Repeat counter incorrect")
    check(int(ledger.remaining["store_counter"]["food_tin"])==3,"New run did not restore authored stock")
    _take_all(ledger,"store_counter")
    _take_all(ledger,"depot_stock")
    check(ledger.weight_g()==6500,"Expected 6.50 kg after two source transfers")
    check(ledger.inspect("workshop_tools"),"Workshop inspection failed")
    check(not ledger.take("workshop_tools","tool_kit"),"Capacity overflow was accepted")
    check(ledger.weight_g()==6500 and int(ledger.remaining["workshop_tools"]["tool_kit"])==1,"Rejected transfer mutated pack or stock")
    check(ledger.inspect("utility_records"),"Objective case inspection failed")
    check(ledger.take("utility_records",STATE.OBJECTIVE),"Objective transfer failed")
    check(ledger.objective_carried() and ledger.weight_g()==7400,"Objective possession/weight mismatch")
    check(not ledger.take("utility_records",STATE.OBJECTIVE),"Objective duplicated")
    check(not ledger.discard(STATE.OBJECTIVE),"Required records discarded")
    check(ledger.extract(),"Valid extraction failed")
    check(ledger.phase==STATE.Phase.EXTRACTED and ledger.pack.is_empty(),"Extraction did not settle carried state")
    check(ledger.recovered_grams==7400 and int(ledger.recovered[STATE.OBJECTIVE])==1,"Recovery summary incorrect")
    check(not ledger.extract(),"Duplicate extraction succeeded")
    check(not ledger.take("workshop_tools","tool_kit"),"Completed run can be looted")
    check(not ledger.abandon(),"Completed run can be abandoned")
    check(ledger.begin(),"Third expedition failed to start")
    check(ledger.recovered.is_empty() and ledger.recovered_grams==0 and ledger.weight_g()==0 and not ledger.objective_carried(),"Prior recovery leaked into new run")
    check(int(ledger.remaining["utility_records"][STATE.OBJECTIVE])==1,"Objective missing from new run")
    # Repeated runs vary only authored optional quantities.
    var variant_a := STATE.new()
    var variant_b := STATE.new()
    check(variant_a.begin(12345) and variant_b.begin(12345),"Seeded runs did not start")
    check(variant_a.remaining==variant_b.remaining,"Seeded stock is not repeatable")
    for source in STATE.SOURCES:
        for id in STATE.SOURCES[source]:
            var original := int(STATE.SOURCES[source][id])
            var amount := int(variant_a.remaining[source].get(id,0))
            check(amount>=maxi(1,original-1) and amount<=original,"Stock variant exceeds authored physical units")
            check(STATE.ITEMS[id].has("rarity"),"Item classification missing")
    check(int(variant_a.remaining["utility_records"][STATE.OBJECTIVE])==1,"Variant removed required records")
    # Candidate catalog and weighted generator tests. No existing ledger
    # assertions are removed, and the mission remains in its dedicated case.
    check(STATE.ITEMS.size()==118,"Expanded catalog count changed")
    check(LOOT.TABLES.size()==12,"Container type count changed")
    for id in STATE.ITEMS:
        var item: Dictionary = STATE.ITEMS[id]
        check(item["id"]==id and int(item["grams"])>0 and int(item["stack_limit"])>0,"Invalid catalog entry "+str(id))
        if id!=STATE.OBJECTIVE:
            check(ECONOMY.SELL.has(id) and int(ECONOMY.SELL[id])==int(item["trade_value"]),"Trade definition mismatch "+str(id))
    for kind in LOOT.TABLES:
        var first := LOOT.generate(101,"fixture",str(kind),STATE.ITEMS)
        check(first==LOOT.generate(101,"fixture",str(kind),STATE.ITEMS),"Same seed changed stock")
        var varied := false
        for seed_value in range(102,132):
            var stock := LOOT.generate(seed_value,"fixture",str(kind),STATE.ITEMS)
            if stock!=first:
                varied = true
            for id in stock:
                var item: Dictionary = STATE.ITEMS[id]
                check(id!=STATE.OBJECTIVE and not bool(item.get("craft_only",false)) and item["category"] in LOOT.TABLES[kind][0],"Ineligible generated item")
                check(int(stock[id])>0 and int(stock[id])<=int(item["stack_limit"]),"Generated quantity outside limit")
        check(varied,"Different seeds did not vary "+str(kind))
    var live_a := STATE.new()
    var live_b := STATE.new()
    check(live_a.begin_supply_pool(73939,true) and live_b.begin_supply_pool(73939,true),"Live seeded ledger failed")
    check(live_a.remaining==live_b.remaining,"Live stock not deterministic")
    check(live_a.remaining["utility_records"]=={STATE.OBJECTIVE:1},"Supply pool lost the records")
    var found := false
    for source in STATE.SOURCE_KINDS:
        for id in live_a.remaining[source].keys():
            if id in STATE.LEGACY_IDS:
                continue
            found = true
            var count := int(live_a.remaining[source][id])
            check(live_a.inspect(source) and live_a.take(source,str(id)),"Generated item cannot be collected")
            check(live_a.inspect(source) and int(live_a.remaining[source].get(id,0))==count-1,"Reopening regenerated stock")
            var after := live_a.remaining.duplicate(true)
            check(not live_a.begin_supply_pool(98765) and live_a.remaining==after,"Active run regenerated stock")
            check(live_a.discard(str(id)),"Generated item cannot be discarded")
    check(found,"No contextual loot in live seed fixture")
    # These test supply budgets in isolation. Furniture distribution is checked separately.
    check(SITES.RESIDENTIAL_KINDS.is_empty() and SITES.SHED_KINDS.is_empty(),"Retired source definitions became live")
    _check_supply_pool(live_b,73939,true)
    for source in STATE.SOURCE_KINDS:
        if not live_b.remaining.has(source):
            continue
        var stock: Dictionary = live_b.remaining[source]
        check(live_b.inspect(source),"Cannot search supply pool "+str(source))
        for id in stock.keys():
            var count := int(stock[id])
            check(live_b.take(source,str(id)),"Supply pool transfer failed")
            check(live_b.inspect(source) and int(stock.get(id,0))==count-1,"Supply pool refilled on inspect")
            check(live_b.discard(str(id)),"Supply pool discard failed")
    check(live_b.abandon() and live_b.begin_supply_pool(147878),"Civic repeat run failed")
    _check_supply_pool(live_b,147878,false)
    _check_retired_stock_fixtures()
    var reserve := STATE.new()
    check(reserve.begin_supply_pool(100,false,false) and not reserve.remaining.has(STATE.WORKSHOP_RESERVE),"Reserve accessible without recovery authorization")
    check(not reserve.inspect(STATE.WORKSHOP_RESERVE),"Locked reserve inspected")
    check(reserve.abandon() and reserve.begin_supply_pool(200,false,true),"Authorized return did not start")
    check(reserve.remaining[STATE.WORKSHOP_RESERVE]==STATE.RESERVE_STOCK,"Authorized reserve stock mismatch")
    check(reserve.inspect(STATE.WORKSHOP_RESERVE) and reserve.take(STATE.WORKSHOP_RESERVE,"radio_components"),"Reserve pickup failed")
    check(reserve.inspect(STATE.WORKSHOP_RESERVE) and not reserve.remaining[STATE.WORKSHOP_RESERVE].has("radio_components"),"Reserve rerolled on inspection")
    check(not reserve.begin_supply_pool(201,false,true),"Active reserve regenerated")
    _test_bulk_scavenging()
    _test_valuable_scavenging()
    _test_inventory_organization()
    _test_inventory_presentation()
    _test_exact_selection()
    _test_inventory_icons()
    variant_a = null
    variant_b = null
    print("ASHFALL_EXPEDITION_LEDGER: ",checks-failures.size(),"/",checks," passed; stock=",units," mass_g=",grams," capacity_g=",STATE.CAPACITY_G)
    for failure in failures:
        push_error(failure)
    quit(0 if failures.is_empty() else 1)

func _test_bulk_scavenging() -> void:
    var run := STATE.new()
    check(run.begin(),"Bulk fixture start failed")
    check(run.fitting_plan("store_counter").is_empty(),"Unsearched bulk preview exposed stock")
    check(run.take_fitting("store_counter")==0,"Unsearched bulk transfer succeeded")
    check(run.inspect("store_counter"),"Bulk fixture search failed")
    var initial: Dictionary = run.remaining.duplicate(true)
    var preview := run.fitting_plan("store_counter")
    check(preview==run.fitting_plan("store_counter") and run.remaining==initial and run.pack.is_empty(),"Bulk preview mutated stock or was nondeterministic")
    check(not run.take_many("store_counter","food_tin",0),"Zero quantity accepted")
    check(not run.take_many("store_counter","food_tin",-1),"Negative quantity accepted")
    check(not run.take_many("store_counter","food_tin",4),"Overstock transfer accepted")
    check(not run.take_many("store_counter","bogus",1),"Unknown item accepted in batch")
    check(run.remaining==initial and run.pack.is_empty(),"Invalid batch mutated stock")
    check(run.take_many("store_counter","food_tin",2),"Exact batch failed")
    check(int(run.pack.get("food_tin",0))==2 and int(run.remaining["store_counter"]["food_tin"])==1,"Batch conservation failed")
    check(run.take_fitting("store_counter")==3,"Remaining fitting batch count incorrect")
    check(run.remaining["store_counter"].is_empty() and run.weight_g()==3050,"Bulk source did not conserve stock and mass")
    check(run.take_fitting("store_counter")==0,"Empty source duplicated stock")
    check(run.inspect("depot_stock"),"Depot fixture search failed")
    run.take_fitting("depot_stock")
    check(run.weight_g()<=7100,"Bulk pickup used reserved mission space")
    check(run.inspect("workshop_tools"),"Workshop fixture search failed")
    var before: Dictionary = run.remaining.duplicate(true)
    var pack_before: Dictionary = run.pack.duplicate(true)
    check(not run.take_many("workshop_tools","tool_kit",1),"Overweight exact transfer succeeded")
    check(run.remaining==before and run.pack==pack_before,"Overweight batch mutated inventory")
    run.take_fitting("workshop_tools")
    check(run.weight_g()<=7100,"Bulk partial transfer consumed mission reserve")
    check(run.inspect("utility_records") and run.fitting_quantity("utility_records",STATE.OBJECTIVE)==1,"Reserved space cannot fit objective")
    check(run.take_fitting("utility_records")==1 and run.objective_carried(),"Bulk objective recovery failed")
    check(run.take_fitting("utility_records")==0,"Bulk duplicated objective")
    check(run.extract(),"Bulk extraction failed")
    check(run.take_fitting("depot_stock")==0,"Completed expedition allowed bulk pickup")
    check(ECONOMY.salvage_value({"food_tin":2,"water":1,STATE.OBJECTIVE:1})==24,"Salvage valuation included objective or wrong quantity")
    check(ECONOMY.salvage_value({})==0,"Empty salvage has value")
    var constrained := STATE.new()
    check(constrained.begin() and constrained.inspect("store_counter"),"Constrained bulk fixture start failed")
    # 15 food tins = 6750 g; just 350 g remains before the record reserve.
    constrained.pack = {"food_tin":15}
    check(constrained.fitting_quantity("store_counter","food_tin")==0,"Bulk stack used record reserve")
    check(constrained.fitting_plan("store_counter").is_empty(),"Bulk plan used record reserve")
    check(constrained.take("store_counter","food_tin"),"Manual pickup no longer allows deliberate use of reserved space")
    check(constrained.abandon() and constrained.begin(),"Bulk reset fixture failed")
    check(constrained.pack.is_empty() and constrained.fitting_plan("store_counter").is_empty(),"Bulk source state survived new run")

func _test_valuable_scavenging() -> void:
    var run := STATE.new()
    check(run.begin() and run.inspect("store_counter"),"Value fixture setup failed")
    # 6200 g carried, 900 g of optional capacity after mission reserve.
    # Alphabetical bulk takes two dressings and a camera (114 credits).
    # Optimal bulk takes one dressing, a camera and silverware (167).
    run.pack = {"water":6,"seed_sack":1}
    run.remaining["store_counter"] = {"bandage":2,"camera":1,"silverware":1}
    var before: Dictionary = run.remaining.duplicate(true)
    var carried: Dictionary = run.pack.duplicate(true)
    var plan := run.valuable_plan("store_counter")
    check(plan=={"bandage":1,"camera":1,"silverware":1},"Value planner missed optimal bounded combination")
    check(ECONOMY.salvage_value(run.fitting_plan("store_counter"))==114,"Fitting comparison fixture incorrect")
    check(ECONOMY.salvage_value(plan)==167,"Value preview total incorrect")
    check(run.valuable_plan("store_counter")==plan and run.remaining==before and run.pack==carried,"Value preview mutated state")
    check(run.valuable_plan("depot_stock").is_empty(),"Value preview exposed unsearched stock")
    check(run._apply_bulk("store_counter",{"camera":1,"silverware":2})==0,"Invalid bulk plan committed")
    check(run.remaining==before and run.pack==carried,"Invalid bulk plan partially transferred")
    check(run._apply_bulk("store_counter",{"bandage":2,"camera":1,"silverware":1})==0,"Bulk plan violated mission reserve")
    check(run.remaining==before and run.pack==carried,"Overweight bulk plan mutated stock")
    check(run.take_valuable("store_counter")==3 and run.weight_g()==7090,"Optimal bulk transfer mass incorrect")
    check(run.remaining["store_counter"]=={"bandage":1},"Optimal transfer removed unfitting stock")
    check(run.take_valuable("store_counter")==0,"Value pickup exceeded reserve")
    check(run.inspect("utility_records") and run.take_valuable("utility_records")==1,"Value pickup failed to prioritize objective")
    check(run.objective_carried() and run.weight_g()==7990,"Objective mass incorrect")
    check(run.extract() and run.take_valuable("store_counter")==0,"Value pickup allowed after extraction")
    var tie := STATE.new()
    check(tie.begin() and tie.inspect("store_counter"),"Tie fixture setup failed")
    # 6600 g carried leaves 500 g; both items sell for 7 credits,
    # but cannot fit together. The 65 g bar wins over the 450 g tin.
    tie.pack = {"food_tin":12,"bandage":10}
    tie.remaining["store_counter"] = {"food_tin":1,"protein_bar":1}
    check(tie.valuable_plan("store_counter")=={"protein_bar":1},"Equal-value outcome did not prefer lighter load")

func _test_inventory_organization() -> void:
    var stock := {"food_tin":2,"camera":1,"bandage":3,STATE.OBJECTIVE:1}
    var before := stock.duplicate(true)
    check(STATE.ordered_items(stock,0)==[STATE.OBJECTIVE,"bandage","camera","food_tin"],"Alphabetical order incorrect")
    check(STATE.ordered_items(stock,1)==[STATE.OBJECTIVE,"camera","bandage","food_tin"],"Sale order incorrect")
    check(STATE.ordered_items(stock,2)==[STATE.OBJECTIVE,"bandage","food_tin","camera"],"Mass order incorrect")
    check(STATE.ordered_items(stock,3)==[STATE.OBJECTIVE,"camera","bandage","food_tin"],"Rarity order incorrect")
    check(stock==before,"Sorting mutated inventory")
    check(STATE.organized_pack(stock,1)==[STATE.OBJECTIVE,"bandage","food_tin","camera"],"Backpack section order or within-section sort incorrect")
    check(STATE.organized_pack(stock,0,"medical")==[STATE.OBJECTIVE,"bandage"],"Backpack organization hid required objective or ignored filter")
    check(STATE.pack_section("spare_backpack")=="Recovered salvage" and STATE.pack_section("bandage")=="Ready-use supplies","Salvage misclassified as equipped or ready-use")
    check(stock==before,"Backpack organization changed item counts")
    var stash := {"food_tin":9,"water":1,"bandage":8,"camera":2}
    var saved := stash.duplicate(true)
    check(STATE.preset_loadout(stash,"light")=={"food_tin":1,"water":1,"bandage":1},"Light kit wrong")
    check(STATE.preset_loadout(stash,"extended")=={"food_tin":2,"water":1,"bandage":2},"Partial extended kit wrong")
    check(STATE.preset_loadout({"camera":4},"light").is_empty(),"Kit generated unowned supplies")
    check(STATE.preset_loadout(stash,"unknown").is_empty(),"Unknown kit accepted")
    check(stash==saved,"Kit preview changed stash")
    var bulk_stash := {"water":20,"food_tin":10}
    var selection := {"water":7}
    var bulk_before := bulk_stash.duplicate(true)
    var selection_before := selection.duplicate(true)
    check(STATE.edit_loadout(bulk_stash,selection,"water",2)==null,"Bulk edit exceeded reserved mass")
    check(STATE.edit_loadout(bulk_stash,selection,"water",14)==null,"Bulk edit exceeded stored quantity")
    check(STATE.edit_loadout(bulk_stash,selection,"water",-8)==null,"Bulk edit removed unavailable units")
    check(STATE.edit_loadout(bulk_stash,selection,STATE.OBJECTIVE,1)==null,"Bulk edit selected required records")
    check(STATE.edit_loadout(bulk_stash,selection,"water",1)=={"water":8},"Valid bulk edit rejected")
    check(STATE.edit_loadout(bulk_stash,selection,"water",-7)=={},"Remove all failed")
    check(selection==selection_before and bulk_stash==bulk_before,"Selection edit changed its inputs")

func _test_inventory_presentation() -> void:
    var items := {STATE.OBJECTIVE:1,"food_tin":2,"water":1,"camera":1,"bandage":3}
    var before := items.duplicate(true)
    check(STATE.ordered_items(items,0,"medical")==[STATE.OBJECTIVE,"bandage"],"Medical filter missed records or dressing")
    check(STATE.ordered_items(items,1,"food")==[STATE.OBJECTIVE,"water","food_tin"],"Food filter failed value ordering")
    check(STATE.ordered_items(items,0,"mechanical")==[STATE.OBJECTIVE],"Filter hid required records")
    check(STATE.ordered_items({"camera":1},0,"medical").is_empty(),"Filter displayed unrelated stock")
    check(STATE.ordered_items(items,0,"all").size()==5,"All filter lost inventory")
    var summary := STATE.recovery_summary(items)
    check(int(summary["units"])==8 and int(summary["optional_units"])==7,"Recovery count mismatch")
    check(int(summary["grams"])==3470 and int(summary["optional_grams"])==2570,"Recovery mass mismatch")
    check(int(summary["sale_value"])==150 and bool(summary["records"]),"Recovery value/objective mismatch")
    check(summary["categories"]=={"food":3,"valuable":1,"medical":3},"Recovery category totals wrong")
    check(STATE.recovery_summary({})["sale_value"]==0 and not STATE.recovery_summary({})["records"],"Empty recovery summary incorrect")
    check(items==before,"Presentation mutated inventory")

func _test_exact_selection() -> void:
    var run := STATE.new()
    check(run.begin() and run.inspect("store_counter"),"Selected transfer setup failed")
    var stock_before := run.remaining.duplicate(true)
    var plan := {"food_tin":2,"water":1}
    var preview := run.bulk_preview("store_counter",plan)
    check(bool(preview["valid"]) and int(preview["units"])==3 and int(preview["grams"])==1750 and int(preview["sale_value"])==24,"Selected preview arithmetic incorrect")
    check(run.remaining==stock_before and run.pack.is_empty(),"Preview mutated stock")
    check(not bool(run.bulk_preview("depot_stock",plan)["valid"]),"Unsearched selection preview allowed")
    check(run.take_selected("store_counter",{"food_tin":2,"water":3})==0,"Invalid selection transferred")
    check(run.remaining==stock_before and run.pack.is_empty(),"Invalid selection partially transferred")
    check(run.take_selected("store_counter",plan)==3 and run.weight_g()==1750,"Selected transfer failed")
    check(run.remaining["store_counter"]=={"food_tin":1,"water":1},"Selected transfer stock incorrect")
    check(run.take_selected("store_counter",plan)==0,"Stale selection succeeded")
    check(run.weight_g()==1750,"Stale selection altered pack")
    var found := STATE.ordered_items({STATE.OBJECTIVE:1,"food_tin":2,"water":1},0,"all","  FOOD  ")
    check(found==[STATE.OBJECTIVE,"food_tin"],"Search failed or hid mission records")
    check(STATE.ordered_items({"water":1},0,"medical","water").is_empty(),"Search bypassed category")

func _test_inventory_icons() -> void:
    var keys: Dictionary = {}
    for id in STATE.ITEMS:
        var category := str(STATE.ITEMS[id]["category"])
        var key := INVENTORY_ICONS.icon_key(str(id),category)
        check(INVENTORY_ICONS.SHAPES.has(key),"Missing icon mapping: "+str(id))
        check(INVENTORY_ICONS.ITEM_OVERRIDES.has(id),"Missing catalog art assignment: "+str(id))
        keys[key] = true
    check(keys.size()>=50,"Inventory icon variants missing")
    check(INVENTORY_ICONS.icon_key("camera","valuable")!=INVENTORY_ICONS.icon_key("silverware","valuable"),"Distinct camera icon missing")
    for key in keys:
        var bitmap := Image.new()
        check(bitmap.load_svg_from_string(INVENTORY_ICONS.svg_for(str(key)))==OK and bitmap.get_size()==Vector2i(48,48),"Icon SVG invalid: "+str(key))
    check(INVENTORY_ICONS.icon_key("unknown","unknown")=="household","Icon fallback missing")

func _check_supply_pool(run: STATE,seed_value: int,first_run: bool) -> void:
    var authored := STATE.new()
    check(authored.begin(0 if first_run else seed_value),"Authored stock reference start failed")
    check(run.remaining.size()==STATE.SOURCES.size(),"Unexpected supply pool count")
    for id: String in STATE.SOURCES:
        var expected: Dictionary = authored.remaining[id].duplicate(true)
        if STATE.SOURCE_KINDS.has(id):
            var extra := LOOT.generate(seed_value,id,str(STATE.SOURCE_KINDS[id]),STATE.ITEMS,STATE.LEGACY_IDS)
            for item in extra:
                expected[item] = int(extra[item])
        if STATE.CRAFT_SUPPLIES.has(id):
            for item in STATE.CRAFT_SUPPLIES[id]:
                expected[item] = maxi(int(expected.get(item,0)),int(STATE.CRAFT_SUPPLIES[id][item]))
        check(run.remaining.get(id,{})==expected,"Supply generation mismatch: "+id)
    for group in [SITES.LEGACY_RESIDENTIAL_KINDS,SITES.LEGACY_SHED_KINDS]:
        for id in group:
            check(not run.remaining.has(id) and not run.inspect(id),"Phantom retired stock: "+str(id))
    check(run.remaining.get("utility_records",{})=={STATE.OBJECTIVE:1},"Required records not fixed")
    check(not run.remaining.has(STATE.WORKSHOP_RESERVE),"Unauthorized reserve appeared")

func _check_retired_stock_fixtures() -> void:
    # Direct generator evidence for explicit historical definitions; no
    # production registry mutation, no fictitious live houses.
    for group in [SITES.LEGACY_RESIDENTIAL_KINDS,SITES.LEGACY_SHED_KINDS]:
        check(not group.is_empty(),"Historical fixture silently empty")
        for id in group:
            var kind := str(group[id])
            var populated := false
            var varied := false
            var first := LOOT.generate(73939,str(id),kind,STATE.ITEMS)
            for seed_value in range(73939,73959):
                var stock := LOOT.generate(seed_value,str(id),kind,STATE.ITEMS)
                check(stock==LOOT.generate(seed_value,str(id),kind,STATE.ITEMS),"Historical fixture nondeterministic: "+str(id))
                populated = populated or not stock.is_empty()
                varied = varied or stock!=first
                for item in stock:
                    check(item!=STATE.OBJECTIVE and STATE.ITEMS[item]["category"] in LOOT.TABLES[kind][0],"Historical fixture ineligible stock")
            check(populated and varied,"Historical generator fixture did not exercise stock: "+str(id))

const HOME = preload("res://scripts/levels/reclamation/container.gd")
const PILOT = preload("res://scripts/levels/c07/pilot.gd")

static func installed_sites() -> Dictionary:
    # This is a catalog fixture. The map registers many more instances at runtime.
    var furniture := {}
    for plot: String in HOME.SUPPLIES:
        for slot: String in HOME.SUPPLIES[plot]:
            furniture["store_ruin_"+plot+"_"+slot] = {"home":plot,"slot":slot,"choices":HOME.SUPPLIES[plot][slot][1]}
    for key: String in PILOT.SEARCHES:
        furniture[key] = {"home":"c07","slot":key.get_slice("_",1),"choices":PILOT.FINDS[key]}
    return furniture

func _totals(pools: Dictionary) -> Dictionary:
    var totals := {}
    for stock: Dictionary in pools.values():
        for id in stock:
            totals[id] = int(totals.get(id,0))+int(stock[id])
    return totals

func _test_household_placement() -> void:
    var catalog := installed_sites()
    var original := {}
    for key: String in catalog:
        if catalog[key].home in ["s04","c05","n04","c07"]:
            original[key] = catalog[key]
    check(original.size()==17,"Original four-home fixture changed")
    _check_household_layout(original,"original")
    _check_household_layout(catalog,"catalog")
    var small := {"one":{"home":"test","slot":"entry","choices":["matches"]},"two":{"home":"test","slot":"work","choices":["duct_tape"]}}
    var first := LOOT.layout(4,small,{})
    check(LOOT.layout(4,small,first).records!=first.records and LOOT.layout(4,{},{}).is_empty(),"Single home / missing map")

func _check_household_layout(furniture: Dictionary, label: String) -> void:
    var expected_homes := {}
    var dry := {}
    for key: String in furniture:
        expected_homes[furniture[key].home] = true
        if furniture[key].slot!="wash":
            dry[key] = true
    if label=="original":
        check(expected_homes.size()==4 and dry.size()==14,"Original record candidates changed")
    var minimum := floori(furniture.size()*.24)
    var maximum := floori(furniture.size()*.43)
    var previous := {}
    var homes := {}
    var empties := {}
    var locations := {}
    var seeds := range(512)
    seeds.append_array([1077,1623,5127])
    for i: int in seeds:
        var plan := LOOT.layout(i,furniture,previous)
        check(plan==LOOT.layout(i,furniture,previous),"Unstable placement for fixed input")
        check(plan.home!=previous.get("home","") and plan.empty!=previous.get("empty",[]),"Repeated house or empty pattern")
        check(plan.empty.size()>=minimum and plan.empty.size()<=maximum and plan.records not in plan.empty,"Empty pattern "+label)
        check(dry.has(plan.records) and furniture[plan.records].home==plan.home,"Record location "+label)
        var ledger := STATE.new()
        var pool := STATE.new()
        var unlocked := i%2==0
        check(ledger.begin_live(i,furniture,plan,unlocked) and pool.begin_supply_pool(i,false,unlocked),"Residential start")
        var snapshot := ledger.remaining.duplicate(true)
        check(ledger.remaining.size()==furniture.size() and ledger.remaining.has_all(furniture.keys()),"Stock outside houses")
        check(not ledger.begin_live(123,furniture,plan,false) and ledger.remaining==snapshot,"Active run rerolled")
        var totals := _totals(snapshot)
        check(totals.get(STATE.OBJECTIVE,0)==1 and snapshot[plan.records].has(STATE.OBJECTIVE),"Objective count")
        var baseline := _totals(pool.remaining)
        for id in baseline:
            check(int(totals.get(id,0))>=int(baseline[id]),"Lost supply "+id)
        for id in totals:
            check(not bool(STATE.ITEMS[id].get("craft_only",false)),"Craft item generated "+id)
        # Only the vestry explicitly offers a dressing as a local find outside
        # a medical slot. Re-roll without supply pools to distinguish that
        # one local item from any wrongly routed pool stock.
        var vestry := "store_ruin_stmichael_sideboard"
        var local := {}
        if furniture.has(vestry):
            local = LOOT.distribute(i,furniture,plan,{},STATE.ITEMS,STATE.OBJECTIVE)[vestry]
        for key in furniture:
            check(snapshot[key].is_empty()==(key in plan.empty),"Wrong occupancy")
            for id: String in snapshot[key]:
                if STATE.ITEMS[id].category=="food" or id in LOOT.KITCHEN:
                    check(furniture[key].slot in ["pantry","sideboard"],"Rations outside kitchen furniture")
                if STATE.ITEMS[id].category=="medical":
                    var authored: bool = key==vestry and id in ["bandage","gauze"] and id in furniture[key].choices \
                        and local.get(id,0)==1 and snapshot[key][id]==1
                    check(furniture[key].slot in ["bedside","wash"] or authored,"Medicine in the wrong room "+str(key))
                check(snapshot[key][id]<=STATE.ITEMS[id].stack_limit,"Overfilled stack")
            check(ledger.inspect(key) and ledger.inspect(key) and ledger.remaining[key]==snapshot[key],"Open rerolled")
            if snapshot[key].is_empty():
                empties[key] = true
        for id in STATE.SOURCES:
            check(not ledger.inspect(id),"Retired search site "+id)
        check(not ledger.inspect(STATE.WORKSHOP_RESERVE),"Offsite workshop reserve")
        check(ledger.take(plan.records,STATE.OBJECTIVE) and not ledger.take(plan.records,STATE.OBJECTIVE),"Record pickup")
        homes[plan.home] = int(homes.get(plan.home,0))+1
        locations[plan.records] = true
        previous = plan
    check(empties.has_all(furniture.keys()) and homes.has_all(expected_homes.keys()) and locations==dry,"Placement coverage "+label)
    print("HOUSEHOLD_DISTRIBUTION runs=",seeds.size()," homes=",homes," locations=",locations.size()," can_be_empty=",empties.size()," fixture=",label)
