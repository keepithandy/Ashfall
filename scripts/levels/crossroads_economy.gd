extends RefCounted
## Internal recovery credits, not real money. One mission reward per durable
## extraction; returned loadout has no additional sale credit until sold.
const REWARD := 60
const MAX_CREDITS := 1000000000
const MAX_TRANSACTIONS := 10000000
const BUY := {"food_tin":15,"water":22,"bandage":25}
const SELL := {"half_beans":4,"half_soup":4,"half_noodles":2,"half_stew":10,"half_meat_noodles":8,"half_milk_cereal":11,"prepared_meat_noodles":17,"prepared_milk_cereal":22,"prepared_stew":20,"empty_bottle":1,"untreated_water":1,"potable_water":1,"prepared_beans":8,"prepared_soup":8,"prepared_noodles":5,"food_tin":7,"water":10,"bandage":12,"tool_kit":55,"spare_parts":32,"seed_sack":20,"wire_coil":24,
    "smoked_sprats":10,"buckwheat":9,"pickled_cucumbers":8,
    "canned_beans":8,"canned_soup":8,"canned_meat":14,"crackers":6,"cereal":9,"dried_fruit":12,"protein_bar":7,"powdered_milk":15,"soda":6,"juice":7,"instant_noodles":5,"emergency_rations":36,"gauze":8,"antiseptic":19,"painkillers":26,"medical_tape":9,"first_aid_kit":48,"disinfectant":14,"sterile_dressing":16,"medical_scissors":18,"screwdriver":9,"wrench":15,"pliers":14,"hammer":18,"duct_tape":12,"rope":17,"batteries":18,"spare_flashlight":28,"lighter":9,"matches":5,"measuring_tape":12,"electrical_wire":18,"spare_bulb":10,"soap":5,"towel":6,"cleaning_supplies":9,"sponge":3,"sewing_kit":14,"kitchen_utensils":8,"candle":6,"blanket":22,"fabric":9,"cup":7,"cutlery":9,"cookware":19,"scrap_metal":10,"screws":6,"bolts":10,"copper_wire":22,"fuse":14,"circuit_board":30,"radio_components":35,"bearing":17,"gear":19,"switch":11,"electrical_connector":8,"wristwatch":48,"jewelry":85,"old_coins":55,"collectible":42,"camera":90,"binoculars":65,"portable_radio":70,"pocket_watch":110,"silverware":65,"personal_letter":5,"photograph":4,"identification_card":8,"maintenance_record":12,"notebook":7,"local_map":22,"receipt":2,"journal":28,"work_gloves":12,"scarf":10,"jacket":27,"boots":35,"protective_eyewear":17,"spare_backpack":48,"raincoat":22,"wool_socks":7,"survey_meter":140,"sealed_trauma_pack":125,"industrial_sensor":92,"precision_caliper":78,"handheld_receiver":180,"emergency_beacon":165,"sealed_power_cell":120,"optical_lens":105,"calibration_module":155,"archival_microfilm":95,"collector_medallion":185
}
const UPGRADES := {
    "field_harness":{"name":"Field harness","cost":120,"description":"15% lower sprint stamina cost while equipped."},
    "ration_kit":{"name":"Field ration kit","cost":180,"description":"10% slower energy and hydration drain."}
}

# Building-only installations use recovered components rather than credits.
# They share the existing durable upgrades dictionary but never field tuning.
const FACILITY_UPGRADES := {
    "station_distribution":{"name":"Restore distribution","returns":1,"requires":"","parts":{"wire_coil":1,"fuse":1}},
    "station_water":{"name":"Restore kitchen water supply","returns":1,"requires":"station_distribution","parts":{"spare_parts":1,"duct_tape":1}},
    "station_task_lamp":{"name":"Permanent task lamp repair","returns":1,"requires":"station_distribution","parts":{"spare_bulb":1,"electrical_wire":1}}
}

static func facility_repair_error(data: Dictionary,id: String,selected: Dictionary={},protected: Dictionary={}) -> String:
    if not FACILITY_UPGRADES.has(id):
        return "Unknown facility installation."
    if bool(data.get("active",true)):
        return "Facility installation unavailable during an expedition."
    var spec: Dictionary = FACILITY_UPGRADES[id]
    var upgrades: Dictionary = data.get("upgrades",{})
    if upgrades.has(id):
        return "Installation already completed."
    if int(data.get("completed",0))<int(spec["returns"]):
        return "Complete a successful recovery first."
    var dependency := str(spec["requires"])
    if not dependency.is_empty() and not bool(upgrades.get(dependency,false)):
        return "Restore the distribution system first."
    var stash: Dictionary = data.get("stash",{})
    for part in spec["parts"]:
        if protected.has(part) or int(stash.get(part,0))-maxi(0,int(selected.get(part,0)))<int(spec["parts"][part]):
            return "Missing unselected, unlocked repair materials."
    return ""

# Potential safehouse sale proceeds, not a guaranteed extraction reward.
static func salvage_value(items: Dictionary) -> int:
    var value := 0
    for id in items:
        if SELL.has(id):
            value += int(SELL[id])*int(items[id])
    return value

static func stamina_multiplier(upgrades: Dictionary) -> float:
    return 0.85 if bool(upgrades.get("field_harness",false)) else 1.0

static func drain_multiplier(upgrades: Dictionary) -> float:
    return 0.90 if bool(upgrades.get("ration_kit",false)) else 1.0
