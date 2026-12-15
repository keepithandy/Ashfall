extends RefCounted
## Contextual stock generation independent of scene geometry.
## The caller owns the resulting dictionary for the full expedition.
const RARITIES := ["Common","Uncommon","Rare","Very Rare","Exceptional"]
const WEIGHTS := [60,25,10,4,1]
# [eligible categories, min draws, max draws, empty percentage]
const TABLES := {
    "general_supply":[["food","medical","utility","household"],1,4,8],
    "kitchen_cabinet":[["food","household"],1,4,18],
    "refrigerator":[["food"],1,3,35],
    "bathroom_cabinet":[["medical","household"],1,3,20],
    "bedroom_drawer":[["clothing","documents","valuable","household"],1,3,25],
    "wardrobe":[["clothing","household"],1,3,20],
    "garage_storage":[["utility","mechanical","rare"],1,4,15],
    "toolbox":[["utility","mechanical"],1,3,12],
    "office_drawer":[["documents","valuable","utility"],1,3,22],
    "utility_cabinet":[["mechanical","utility","rare"],1,3,18],
    "outdoor_storage":[["utility","mechanical","household"],1,3,30],
    "emergency_supply":[["food","medical","utility","rare"],2,4,5]
}

static func generate(expedition_seed: int, container_id: String, kind: String, catalog: Dictionary, excluded: Array = []) -> Dictionary:
    if container_id.is_empty() or not TABLES.has(kind):
        return {}
    var spec: Array = TABLES[kind]
    var random := RandomNumberGenerator.new()
    random.seed = hash([expedition_seed,container_id,kind])
    if random.randi_range(1,100)<=int(spec[3]):
        return {}
    var ids: Array = catalog.keys()
    ids.sort()
    var stock: Dictionary = {}
    for draw in range(random.randi_range(int(spec[1]),int(spec[2]))):
        var buckets: Array = [[],[],[],[],[]]
        for id in ids:
            var item: Dictionary = catalog[id]
            if id in excluded or bool(item.get("craft_only",false)) or item["category"]=="objective" or not (item["category"] in spec[0]):
                continue
            if int(stock.get(id,0))>=int(item["stack_limit"]):
                continue
            var rank := RARITIES.find(item["rarity"])
            if rank>=0:
                buckets[rank].append(id)
        var total := 0
        for rank in range(WEIGHTS.size()):
            if not buckets[rank].is_empty():
                total += int(WEIGHTS[rank])
        if total==0:
            break
        var roll := random.randi_range(1,total)
        for rank in range(WEIGHTS.size()):
            if buckets[rank].is_empty():
                continue
            roll -= int(WEIGHTS[rank])
            if roll>0:
                continue
            var id: String = str(buckets[rank][random.randi_range(0,buckets[rank].size()-1)])
            var room := int(catalog[id]["stack_limit"])-int(stock.get(id,0))
            stock[id] = int(stock.get(id,0))+random.randi_range(1,mini(room,2))
            break
    return stock
