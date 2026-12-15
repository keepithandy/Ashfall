extends SceneTree
## R06 component contract. Synthetic output entries are deliberately not
## production catalog changes. R07 owns their real metadata and save wiring.
const REGISTRY = preload("res://scripts/levels/crossroads_crafting_registry.gd")
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
    call_deferred("_run")

func check(condition: bool,message: String) -> void:
    checks += 1
    if not condition:
        failures.append(message)

func _run() -> void:
    check(REGISTRY.recipe_ids()==["cook_beans","cook_noodles","cook_soup"],"Stable sorted recipe IDs")
    var spec := REGISTRY.recipe("cook_noodles")
    spec["ingredients"]["water"] = 99
    check(REGISTRY.recipe("cook_noodles")["ingredients"]["water"]==1,"Recipe copy altered registry")
    check(REGISTRY.recipe("missing").is_empty(),"Unknown definition")
    var catalog: Dictionary = STATE.ITEMS.duplicate(true)
    var stash := {"instant_noodles":2,"water":1,"cookware":1}
    var before := stash.duplicate(true)
    check(REGISTRY.plan("cook_noodles",catalog,stash,"kitchen",true)["reason"]=="invalid_catalog","Unimplemented outputs must fail closed")
    for id in ["prepared_beans","prepared_soup","prepared_noodles"]:
        catalog[id] = {"category":"food","behavior":"consumable"}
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
        var input := "canned_"+id
        var output := "prepared_"+id
        var supplies := {"cookware":1}
        supplies[input] = 1
        var expected := {"cookware":1}
        expected[output] = 1
        var meal := REGISTRY.plan("cook_"+id,catalog,supplies,"kitchen",true)
        check(meal["ok"] and meal["stash_after"]==expected,"Cooking terms incorrect: "+id)
    if not failures.is_empty():
        for failure in failures:
            push_error(failure)
        quit(1)
        return
    print("AF02_R06_REGISTRY: PASS ",checks)
    quit(0)
