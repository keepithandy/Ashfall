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

# A map registers real furniture by stable interaction ID. Coordinates, the
# station and supply-table names are never candidates. No global RNG calls.
static func _pick(roll: RandomNumberGenerator, choices: Array) -> Variant:
    return choices[roll.randi_range(0,choices.size()-1)]

static func layout(seed_value: int, furniture: Dictionary, previous: Dictionary) -> Dictionary:
    if furniture.is_empty():
        return {}
    var roll := RandomNumberGenerator.new()
    roll.seed = hash([seed_value,"placement"])
    var homes := {}
    var keys := furniture.keys()
    keys.sort()
    for key in keys:
        var home: String = furniture[key].home
        if not homes.has(home):
            homes[home] = []
        homes[home].append(key)
    var candidates := homes.keys()
    if candidates.size()>1:
        candidates.erase(previous.get("home",""))
    var home: String = _pick(roll,candidates)
    var dry: Array = homes[home].filter(func(key): return furniture[key].slot!="wash")
    if dry.is_empty():
        dry = homes[home].duplicate()
    if dry.size()>1:
        dry.erase(previous.get("records",""))
    var records: String = _pick(roll,dry)
    # Randomize empty furniture independently of the item rolls. At least
    # one supply site stays open on small maps if one is available.
    var available := keys.duplicate()
    available.erase(records)
    # Keep enough working storage for the whole supply budget. Which of
    # the eligible cabinets are stocked still changes on every departure.
    if keys.size()>=10:
        for group in [ROOM_SLOTS.food,ROOM_SLOTS.mechanical,ROOM_SLOTS.medical]:
            var eligible := available.filter(func(key): return furniture[key].slot in group)
            var needed := 2-int(furniture[records].slot in group)
            for i in range(mini(needed,eligible.size())):
                var keep: String = _pick(roll,eligible)
                available.erase(keep)
                eligible.erase(keep)
    var empty: Array = []
    var count := roll.randi_range(floori(keys.size()*0.24),floori(keys.size()*0.43))
    for i in range(mini(count,maxi(0,available.size()-1))):
        var key: String = _pick(roll,available)
        empty.append(key)
        available.erase(key)
    empty.sort()
    if empty==previous.get("empty",[]) and not empty.is_empty() and not available.is_empty():
        empty[roll.randi_range(0,empty.size()-1)] = _pick(roll,available)
        empty.sort()
    return {"home":home,"records":records,"empty":empty}

# Prefer furniture appropriate to the item, then spread stacks to avoid
# cramming a whole supply table into one drawer when a pantry rolled empty.
const ROOM_SLOTS := {
    "food":["pantry","sideboard"],
    "medical":["wash","bedside"],
    "mechanical":["work","bench","entry"],
    "utility":["work","bench","entry","sideboard"],
    "rare":["work","bench","entry"],
    "clothing":["wardrobe","linen"],
    "household":["linen","wardrobe","sideboard","entry"],
    "documents":["sideboard","wardrobe","bedside","entry"],
    "valuable":["bedside","wardrobe","sideboard"]
}

# Bulky spares and cordage can go in a chest or wardrobe. Keep rations
# and pots in kitchen furniture, and medicine in the washroom or bedside.
const KITCHEN := ["cookware","empty_bottle","kitchen_utensils","cup","cutlery"]
const DRY_STORAGE := ["entry","bench","work","linen","wardrobe"]
const ROOM_GRAMS := {"entry":3700,"bench":4100,"work":3200,"linen":3300,"wardrobe":3700,"pantry":4400,"sideboard":3000,"bedside":850,"wash":1200}

static func _slots_for(id: String,category: String) -> Array:
    if id in KITCHEN:
        return ROOM_SLOTS.food
    if id=="seed_sack":
        return ["entry","bench","pantry"]
    if id in ["rope","wire_coil","spare_parts","spare_flashlight","batteries"]:
        return DRY_STORAGE
    if id in ["soap","sponge","cleaning_supplies"]:
        return ["wash","linen","entry"]
    return ROOM_SLOTS.get(category,[])

static func distribute(seed_value: int,furniture: Dictionary,plan: Dictionary,pools: Dictionary,catalog: Dictionary,objective: String) -> Dictionary:
    var roll := RandomNumberGenerator.new()
    roll.seed = hash([seed_value,"contents"])
    var stock := {}
    var occupied: Array = []
    var grams := {}
    var keys := furniture.keys()
    keys.sort()
    for key in keys:
        stock[key] = {}
        if key in plan.empty:
            continue
        occupied.append(key)
        var local: String = _pick(roll,furniture[key].choices)
        stock[key][local] = 1
        grams[key] = int(catalog[local].grams)
    stock[plan.records][objective] = 1
    grams[plan.records] += int(catalog[objective].grams)
    var groups := pools.values()
    groups.append(generate(seed_value,"personal_papers","office_drawer",catalog))
    for group: Dictionary in groups:
        for id: String in group:
            if id==objective:
                continue
            var preferred := _slots_for(id,catalog[id].category)
            var mass := int(catalog[id].grams)
            var limit := int(catalog[id].stack_limit)
            for n in range(int(group[id])):
                # Cap each stack before ranking suitable locations. If the
                # normal drawers are full, use another dry storage space.
                var best := INF
                var target := ""
                for key in occupied:
                    var items: Dictionary = stock[key]
                    if int(items.get(id,0))>=limit:
                        continue
                    var slot: String = furniture[key].slot
                    var fill := float(grams[key]+mass)/float(ROOM_GRAMS.get(slot,3000))
                    var score := float(items.size())*.45+roll.randf()+fill*2.5
                    if slot not in preferred:
                        score += 50.0 if slot in DRY_STORAGE else 100.0
                    if items.has(id):
                        score -= .65
                    if score<best:
                        best = score
                        target = key
                # A map with very few fixtures may need multiple stacks per
                # source. Preserve the entire budget even on such maps.
                if target.is_empty():
                    target = _pick(roll,occupied)
                stock[target][id] = int(stock[target].get(id,0))+1
                grams[target] += mass
    return stock
