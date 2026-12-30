extends RefCounted
## Search roles choose a single piece of joinery. Only the labels and the
## first supply roll vary by household. Open bookshelves are set dressing.
const DIR := "res://scenes/props/household/"
const ROLES := {
    "pantry":{"asset":"dresser","label":"Kitchen cupboard","choices":["buckwheat","canned_beans","instant_noodles"]},
    "wardrobe":{"asset":"wardrobe","label":"Bedroom wardrobe","choices":["scarf","wool_socks","fabric"]},
    "bedside":{"asset":"chest","label":"Bedside drawer","choices":["sewing_kit","matches"]},
    "linen":{"asset":"chest","label":"Linen chest","choices":["towel","fabric","wool_socks"]},
    "entry":{"asset":"chest","label":"Hall drawers","choices":["batteries","matches"]},
    "work":{"asset":"shelf_drawer","label":"Parts drawer","choices":["screws","duct_tape","batteries"]},
    "sideboard":{"asset":"shelf_drawer","label":"Sideboard drawer","choices":["matches","sewing_kit","towel"]},
    "bench":{"asset":"boot_bench","label":"Boot bench box","choices":["matches","batteries"]},
    "wash":{"asset":"washbasin","label":"Medicine cabinet","choices":["bandage","gauze","medical_tape"]},
}
const WRAPPED := {
    "fabric":"folded_towel","scarf":"folded_towel","towel":"folded_towel",
    "wool_socks":"folded_towel","sewing_kit":"sliding_case","screws":"sliding_case"
}

# Names and small personal finds in the three original homes. A new
# building can use any role without adding a plot to this dictionary.
const SUPPLIES := {
    "market":{
        "pantry":["Co-op food cupboard",["buckwheat","canned_beans","pickled_cucumbers"]],
        "entry":["Cash drawer",["batteries","matches"]],
        "sideboard":["Shop counter",["matches","fabric","towel"]],
        "work":["Dispatch drawer",["duct_tape","batteries","screws"]]},
    "millcoop":{
        "pantry":["Flour and preserves",["pickled_cucumbers","buckwheat","canned_beans"]],
        "entry":["Clerk’s drawer",["matches","sewing_kit"]],
        "sideboard":["Store ledger drawer",["batteries","fabric","towel"]]},
    "stmichael":{
        "linen":["Altar linen",["fabric","towel"]],
        "bench":["Candle box",["matches","batteries"]],
        "entry":["Offering box",["matches","sewing_kit"]],
        "sideboard":["Vestry cabinet",["bandage","gauze","towel"]]},
    "s04":{
        "pantry":["Bowl dresser",["buckwheat","canned_beans","pickled_cucumbers"]],
        "entry":["Shoe cupboard",["matches","batteries"]],
        "bedside":["Bedside drawer",["sewing_kit","matches"]],
        "wardrobe":["Shared wardrobe",["scarf","wool_socks"]],
        "wash":["Mirrored medicine cabinet",["gauze","medical_tape","bandage"]]
    },
    "c05":{
        "pantry":["Kitchen safe",["smoked_sprats","instant_noodles","canned_beans"]],
        "work":["Joiner's parts drawer",["screws","duct_tape","batteries"]],
        "linen":["Linen chest",["fabric","towel","wool_socks"]],
        "bench":["Boot bench box",["batteries","matches"]],
        "wash":["Washroom cabinet",["bandage","medical_tape","gauze"]]
    },
    "n04":{
        "pantry":["Preserving cupboard",["pickled_cucumbers","canned_meat","canned_beans"]],
        "bench":["Tile setter's box",["screws","batteries","duct_tape"]],
        "wardrobe":["Bedroom wardrobe",["fabric","scarf","wool_socks"]],
        "sideboard":["Lower sideboard drawer",["matches","sewing_kit","towel"]],
        "wash":["First aid cabinet",["gauze","medical_tape","bandage"]]
    }
}

static func model_path(role: String) -> String:
    return DIR+str(ROLES[role].asset)+".scn"

static func supply(plot: String,role: String) -> Dictionary:
    var overrides: Dictionary = SUPPLIES.get(plot.to_lower(),{})
    if overrides.has(role):
        return {"label":overrides[role][0],"choices":overrides[role][1]}
    return ROLES[role]

static func target_id(home: String,role: String,instance: String = "") -> String:
    return "store_ruin_"+home.to_lower()+"_"+role+("" if instance.is_empty() else "_"+instance.to_lower())
