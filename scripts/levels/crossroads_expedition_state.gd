extends RefCounted
## Single-expedition ledger. Integer grams avoid float boundary errors.
## The progression ledger settles recovery separately before this run closes.
const CAPACITY_G := 8000
const OBJECTIVE := "service_records"
const ITEMS := {
    "food_tin":{"name":"Sealed food tin","rarity":"Common","grams":450,"description":"Shelf-stable provisions."},
    "water":{"name":"Water bottle","rarity":"Common","grams":850,"description":"Sealed drinking water."},
    "bandage":{"name":"Field dressing","rarity":"Common","grams":120,"description":"Packed medical supplies."},
    "tool_kit":{"name":"Mechanic tool kit","rarity":"Uncommon","grams":1600,"description":"Compact hand tools."},
    "spare_parts":{"name":"Mechanical parts","rarity":"Uncommon","grams":1250,"description":"Wrapped replacement parts."},
    "seed_sack":{"name":"Seed sample","rarity":"Common","grams":1100,"description":"Sealed agricultural stock."},
    "wire_coil":{"name":"Cable coil","rarity":"Uncommon","grams":950,"description":"Insulated spare cable."},
    "service_records":{"name":"Sealed service records","rarity":"Objective","grams":900,"description":"Required recovery objective."}
}
const SOURCES := {
    "store_counter":{"food_tin":3,"water":2},
    "store_stock":{"food_tin":2,"bandage":3},
    "depot_stock":{"seed_sack":2,"spare_parts":1},
    "workshop_tools":{"tool_kit":1,"spare_parts":2},
    "equipment_stock":{"wire_coil":2,"bandage":1},
    "utility_records":{"service_records":1}
}
enum Phase { READY, ACTIVE, EXTRACTED, ABANDONED }
var phase := Phase.READY
var pack: Dictionary = {}
var remaining: Dictionary = {}
var searched: Dictionary = {}
var recovered: Dictionary = {}
var recovered_grams := 0
var run_number := 0
var last_message := ""

func begin(stock_seed: int=0) -> bool:
    if phase==Phase.ACTIVE:
        return false
    pack.clear()
    remaining = SOURCES.duplicate(true)
    if stock_seed!=0:
        _vary_stock(stock_seed)
    searched.clear()
    recovered.clear()
    recovered_grams = 0
    run_number += 1
    phase = Phase.ACTIVE
    last_message = "Expedition started. Recover the sealed service records."
    return true

func weight_g() -> int:
    var total := 0
    for id in pack:
        total += int(ITEMS[id]["grams"])*int(pack[id])
    return total

func objective_carried() -> bool:
    return int(pack.get(OBJECTIVE,0))==1

func inspect(source: String) -> bool:
    if phase!=Phase.ACTIVE or not remaining.has(source):
        return false
    searched[source] = true
    return true

func take(source: String,id: String) -> bool:
    if phase!=Phase.ACTIVE or not searched.has(source) or not remaining.has(source) or not ITEMS.has(id):
        last_message = "Search a container first."
        return false
    var stock: Dictionary = remaining[source]
    if int(stock.get(id,0))<=0:
        last_message = "Nothing remains of that item."
        return false
    var grams := int(ITEMS[id]["grams"])
    if weight_g()+grams>CAPACITY_G:
        last_message = "Pack full. Discard optional supplies to make room."
        return false
    stock[id] = int(stock[id])-1
    if int(stock[id])==0:
        stock.erase(id)
    pack[id] = int(pack.get(id,0))+1
    last_message = "Packed: "+str(ITEMS[id]["name"])
    return true

func discard(id: String) -> bool:
    if phase!=Phase.ACTIVE or id==OBJECTIVE or int(pack.get(id,0))<=0:
        last_message = "Required records cannot be discarded." if id==OBJECTIVE else "Item unavailable."
        return false
    pack[id] = int(pack[id])-1
    if int(pack[id])==0:
        pack.erase(id)
    # Discard destroys this unit; it is never returned to its source.
    last_message = "Discarded: "+str(ITEMS[id]["name"])
    return true

func consume(id: String) -> bool:
    if phase!=Phase.ACTIVE or not (id in ["food_tin","water","bandage"]) or int(pack.get(id,0))<=0:
        return false
    pack[id] = int(pack[id])-1
    if int(pack[id])==0:
        pack.erase(id)
    last_message = "Used: "+str(ITEMS[id]["name"])
    return true

func extract() -> bool:
    if phase!=Phase.ACTIVE or not objective_carried():
        last_message = "Recover the sealed service records before extracting."
        return false
    recovered = pack.duplicate(true)
    recovered_grams = weight_g()
    pack.clear()
    phase = Phase.EXTRACTED
    last_message = "Extraction successful. Recovery report available."
    return true

func abandon() -> bool:
    if phase!=Phase.ACTIVE:
        return false
    pack.clear()
    remaining.clear()
    searched.clear()
    recovered.clear()
    recovered_grams = 0
    phase = Phase.ABANDONED
    last_message = "Expedition abandoned. Carried supplies lost."
    return true

func _vary_stock(seed_value: int) -> void:
    # Vary only quantities already represented by physical models. Every
    # source retains its item types and at least one unit of each.
    # The required objective is never randomized or removed.
    var random := RandomNumberGenerator.new()
    random.seed = seed_value
    for source in remaining:
        var items: Dictionary = remaining[source]
        for id in items:
            var count := int(items[id])
            if id!=OBJECTIVE and count>1 and random.randf()<0.45:
                items[id] = count-1
