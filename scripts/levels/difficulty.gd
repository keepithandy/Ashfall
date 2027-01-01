extends RefCounted
## The profile name carries immutable rules across every expedition and reload.
## Existing two-number profiles retain the original Medium balance.
const STANDARD := ["easy","medium","hard"]
const BLACKOUT := "blackout"
const RATES := {"easy":1.5,"medium":1.0,"hard":0.70,"blackout":0.40}

static func from_profile(path: String) -> String:
    var suffix := path.get_slice("_",path.get_slice_count("_")-1)
    return suffix if RATES.has(suffix) else "medium"

static func adjust(stock: Dictionary, catalog: Dictionary, objective: String, run_seed: int, mode: String) -> void:
    if mode=="medium":
        return
    # Use the same rolls on Hard and Blackout. Never move the records or
    # change other systems' random sequences, equipment or carried loadout.
    var rng := RandomNumberGenerator.new()
    rng.seed = hash([run_seed,"difficulty"])
    var rate: float = RATES[mode]
    for items: Dictionary in stock.values():
        for id in items.keys():
            if id==objective:
                continue
            var amount := int(items[id])
            var count := amount if rate>1.0 else 0
            for i in amount:
                if rng.randf() < (rate-1.0 if rate>1.0 else rate):
                    count+=1
            if count==0:
                items.erase(id)
            else:
                items[id]=mini(count,maxi(amount,int(catalog[id].stack_limit)))
