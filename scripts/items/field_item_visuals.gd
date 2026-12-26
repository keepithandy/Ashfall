extends RefCounted
## Resolve a field item or preview ID without loading any models. Call
## set_item_id(id) on bottles and servings to select the correct variant.

const SERVINGS := [
    "prepared_beans", "prepared_soup", "prepared_noodles", "prepared_stew",
    "prepared_meat_noodles", "prepared_milk_cereal",
    "half_beans", "half_soup", "half_noodles", "half_stew",
    "half_meat_noodles", "half_milk_cereal",
]

static func scene_path(id: String) -> String:
    match id:
        "flashlight": return "res://scenes/equipment/flashlight.tscn"
        "spare_flashlight": return "res://scenes/items/spare_flashlight.tscn"
        "batteries": return "res://scenes/items/batteries.tscn"
        "bandage": return "res://scenes/items/field_dressing.tscn"
        "gauze": return "res://scenes/items/gauze.tscn"
        "medical_tape": return "res://scenes/items/medical_tape.tscn"
        "matches": return "res://scenes/items/matches.tscn"
        "rope": return "res://scenes/items/rope.tscn"
        "duct_tape": return "res://scenes/items/duct_tape.tscn"
        "cookware": return "res://scenes/items/saucepan.tscn"
        "water", "empty_bottle", "untreated_water", "potable_water":
            return "res://scenes/items/water_bottle.tscn"
        "canned_beans": return "res://scenes/food/canned_beans.tscn"
        "canned_meat": return "res://scenes/food/canned_meat.tscn"
        "juice": return "res://scenes/food/juice_carton.tscn"
        "instant_noodles": return "res://scenes/food/instant_noodles.tscn"
        "smoked_sprats": return "res://scenes/food/smoked_sprats.tscn"
        "buckwheat": return "res://scenes/food/buckwheat_pouch.tscn"
        "pickled_cucumbers": return "res://scenes/food/pickled_cucumbers.tscn"
    if id in SERVINGS:
        return "res://scenes/items/prepared_meal.tscn"
    return ""
