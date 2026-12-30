extends RefCounted
## R06: recipe definitions and pure stock planning. Only the progression
## owner may publish a plan. This module never writes a profile or grants stock.
## Prepared meals are catalogued as craft-only stock; never random loot.
const RECIPES := {
    "prepare_dressing":{"name":"Assemble field dressing","station":"medical","duration_ms":8000,"ingredients":{"gauze":2,"medical_tape":1},"tools":{"medical_scissors":1},"outputs":{"bandage":1}},
    "cook_beans":{"name":"Warm canned beans","station":"kitchen","duration_ms":12000,"ingredients":{"canned_beans":1},"tools":{"cookware":1},"outputs":{"prepared_beans":1}},
    "cook_stew":{"name":"Meat and bean stew","station":"kitchen","duration_ms":18_000,"ingredients":{"canned_meat":1,"canned_beans":1},"tools":{"cookware":1},"outputs":{"prepared_stew":1}},
    "cook_meat_noodles":{"name":"Meat noodles (sealed water)","station":"kitchen","duration_ms":24000,"ingredients":{"instant_noodles":1,"canned_meat":1,"water":1},"tools":{"cookware":1},"outputs":{"prepared_meat_noodles":1}},
    "cook_meat_noodles_potable":{"name":"Meat noodles (treated water)","station":"kitchen","duration_ms":24000,"ingredients":{"instant_noodles":1,"canned_meat":1,"potable_water":1},"tools":{"cookware":1},"outputs":{"prepared_meat_noodles":1,"empty_bottle":1}},
    "cook_milk_cereal":{"name":"Milk cereal (sealed water)","station":"kitchen","duration_ms":15000,"ingredients":{"cereal":1,"powdered_milk":1,"water":1},"tools":{"cookware":1},"outputs":{"prepared_milk_cereal":1}},
    "cook_milk_cereal_potable":{"name":"Milk cereal (treated water)","station":"kitchen","duration_ms":15000,"ingredients":{"cereal":1,"powdered_milk":1,"potable_water":1},"tools":{"cookware":1},"outputs":{"prepared_milk_cereal":1,"empty_bottle":1}},
    "cook_soup":{"name":"Warm canned soup","station":"kitchen","duration_ms":12000,"ingredients":{"canned_soup":1},"tools":{"cookware":1},"outputs":{"prepared_soup":1}},
    "cook_noodles":{"name":"Prepare instant noodles","station":"kitchen","duration_ms":20000,"ingredients":{"instant_noodles":1,"water":1},"tools":{"cookware":1},"outputs":{"prepared_noodles":1}},
    "fill_water_bottle":{"name":"Collect untreated water","station":"kitchen_counter","duration_ms":4000,"ingredients":{"empty_bottle":1},"tools":{},"outputs":{"untreated_water":1}},
    "boil_water_bottle":{"name":"Boil and cool water","station":"kitchen","duration_ms":25000,"ingredients":{"untreated_water":1},"tools":{"cookware":1},"outputs":{"potable_water":1}},
    "cook_noodles_potable":{"name":"Prepare noodles with treated water","station":"kitchen","duration_ms":20000,"ingredients":{"instant_noodles":1,"potable_water":1},"tools":{"cookware":1},"outputs":{"prepared_noodles":1,"empty_bottle":1}}
}
const MAX_UNITS := 100000
const MAX_DURATION_MS := 3600000

static func recipe_ids() -> Array[String]:
    var ids: Array[String] = []
    for id in RECIPES:
        ids.append(str(id))
    ids.sort()
    return ids

static func recipe(id: String) -> Dictionary:
    if not RECIPES.has(id):
        return {}
    return RECIPES[id].duplicate(true)

static func _whole(value: Variant,minimum: int,maximum: int) -> bool:
    return value is int and value>=minimum and value<=maximum

static func _valid_counts(counts: Variant,catalog: Dictionary,allow_empty: bool=true) -> bool:
    if not counts is Dictionary or (not allow_empty and counts.is_empty()):
        return false
    for id in counts:
        if not id is String or not catalog.has(id) or not _whole(counts[id],1,MAX_UNITS):
            return false
        var item: Variant = catalog[id]
        if not item is Dictionary or item.get("category","")=="objective" or item.get("behavior","")=="mission":
            return false
    return true

static func definition_error(spec: Dictionary,catalog: Dictionary) -> String:
    if not spec.get("name") is String or str(spec["name"]).is_empty() or not spec.get("station") is String or str(spec["station"]).is_empty():
        return "invalid_definition"
    if not _whole(spec.get("duration_ms"),1,MAX_DURATION_MS):
        return "invalid_duration"
    if not _valid_counts(spec.get("ingredients"),catalog,false) or not _valid_counts(spec.get("tools"),catalog) or not _valid_counts(spec.get("outputs"),catalog,false):
        return "invalid_catalog"
    var inputs: Dictionary = spec["ingredients"]
    var tools: Dictionary = spec["tools"]
    var outputs: Dictionary = spec["outputs"]
    for id in tools:
        if inputs.has(id) or outputs.has(id):
            return "overlapping_tool"
    for id in inputs:
        if outputs.has(id):
            return "overlapping_output"
    return ""

## Read-only menu detail. The authoritative plan still decides whether a job
## can start; these rows explain every input rather than only its first error.
static func requirements(id: String,catalog: Dictionary,stash: Dictionary,selected: Dictionary={},protected: Dictionary={}) -> Array[Dictionary]:
    var rows: Array[Dictionary] = []
    var spec := recipe(id)
    if spec.is_empty() or not definition_error(spec,catalog).is_empty():
        return rows
    if not _valid_counts(stash,catalog) or not _valid_counts(selected,catalog):
        return rows
    for field in ["ingredients","tools"]:
        var terms: Dictionary = spec[field]
        var ids: Array = terms.keys()
        ids.sort()
        for key in ids:
            var item_id := str(key)
            var owned := int(stash.get(item_id,0))
            var reserved := int(selected.get(item_id,0))
            var locked := protected.has(item_id)
            var available := 0 if locked else maxi(0,owned-reserved)
            var needed := int(terms[key])
            rows.append({"id":item_id,"needed":needed,"owned":owned,"reserved":reserved,
                "protected":locked,"available":available,"missing":maxi(0,needed-available),
                "retained":field=="tools"})
    return rows

static func _failure(reason: String) -> Dictionary:
    return {"ok":false,"reason":reason}

## selected counts are reserved for the next expedition. Protected IDs cannot
## be consumed, used as tools or increased by a craft. Stash is never mutated.
## Capacity matches the existing persistent profile's per-ID count limit,
## not the 8 kg field pack limit. The final owner must revalidate at commit.
static func plan(id: String,catalog: Dictionary,stash: Dictionary,station: String,station_ready: bool,selected: Dictionary={},protected: Dictionary={}) -> Dictionary:
    var spec := recipe(id)
    if spec.is_empty():
        return _failure("unknown_recipe")
    var error := definition_error(spec,catalog)
    if not error.is_empty():
        return _failure(error)
    if station!=str(spec["station"]) or not station_ready:
        return _failure("station_unavailable")
    if not _valid_counts(stash,catalog) or not _valid_counts(selected,catalog):
        return _failure("invalid_stock")
    for key in selected:
        if int(selected[key])>int(stash.get(key,0)):
            return _failure("invalid_selection")
    for field in ["ingredients","tools"]:
        var requirements: Dictionary = spec[field]
        for key in requirements:
            if protected.has(key):
                return _failure("protected_stock")
            if int(stash.get(key,0))-int(selected.get(key,0))<int(requirements[key]):
                return _failure("missing_tool" if field=="tools" else "missing_ingredient")
    var next := stash.duplicate(true)
    for key in spec["ingredients"]:
        var remaining := int(next[key])-int(spec["ingredients"][key])
        if remaining==0:
            next.erase(key)
        else:
            next[key] = remaining
    for key in spec["outputs"]:
        if protected.has(key):
            return _failure("protected_stock")
        var count := int(next.get(key,0))+int(spec["outputs"][key])
        if count>MAX_UNITS:
            return _failure("output_capacity")
        next[key] = count
    return {"ok":true,"reason":"","recipe_id":id,"duration_ms":spec["duration_ms"],
        "consumed":spec["ingredients"].duplicate(true),"produced":spec["outputs"].duplicate(true),
        "tools":spec["tools"].duplicate(true),"stash_after":next}
