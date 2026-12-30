extends RefCounted
## Single-expedition ledger. Integer grams avoid float boundary errors.
## The progression ledger settles recovery separately before this run closes.
const LOOT = preload("res://scripts/levels/crossroads_loot.gd")
const ECONOMY = preload("res://scripts/levels/crossroads_economy.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const CAPACITY_G := 8000
const WORKSHOP_RESERVE := "workshop_reserve"
const RESERVE_STOCK := {"radio_components":1,"circuit_board":1,"bearing":1}
const OBJECTIVE := "service_records"
const CRAFT_SUPPLIES := {
    "store_counter":{"canned_beans":1,"cookware":1,"smoked_sprats":1,"pickled_cucumbers":1},
    "store_stock":{"canned_soup":1,"instant_noodles":1,"canned_meat":1,"cereal":1,"buckwheat":1,"powdered_milk":1,"empty_bottle":1,"gauze":2,"medical_tape":1,"medical_scissors":1},
    "workshop_tools":{"duct_tape":1,"fabric":2,"sewing_kit":1},
    "equipment_stock":{"batteries":1,"fuse":1,"spare_bulb":1,"electrical_wire":1}
}
# A leftover is an ordinary counted item, never a new full meal or a random drop.
const MEAL_HALVES := {"prepared_beans":"half_beans","prepared_soup":"half_soup","prepared_noodles":"half_noodles","prepared_stew":"half_stew","prepared_meat_noodles":"half_meat_noodles","prepared_milk_cereal":"half_milk_cereal"}
const ITEMS := {
    "half_beans":{"id":"half_beans","name":"Prepared beans (half)","rarity":"Common","grams":215,"description":"Remaining half of a prepared meal. Restores 22.5 energy and 2.5 hydration.","category":"food","trade_value":4,"stack_limit":4,"behavior":"consumable","craft_only":true,"meal_parent":"prepared_beans"},
    "half_soup":{"id":"half_soup","name":"Prepared soup (half)","rarity":"Common","grams":210,"description":"Remaining half of a prepared meal. Restores 15 energy and 10 hydration.","category":"food","trade_value":4,"stack_limit":4,"behavior":"consumable","craft_only":true,"meal_parent":"prepared_soup"},
    "half_noodles":{"id":"half_noodles","name":"Prepared noodles (half)","rarity":"Common","grams":425,"description":"Remaining half of a prepared meal. Restores 25 energy and 12.5 hydration.","category":"food","trade_value":2,"stack_limit":4,"behavior":"consumable","craft_only":true,"meal_parent":"prepared_noodles"},
    "half_stew":{"id":"half_stew","name":"Meat and bean stew (half)","rarity":"Common","grams":385,"description":"Remaining half of a prepared meal. Restores 32.5 energy and 2.5 hydration.","category":"food","trade_value":10,"stack_limit":4,"behavior":"consumable","craft_only":true,"meal_parent":"prepared_stew"},
    "half_meat_noodles":{"id":"half_meat_noodles","name":"Meat noodles (half)","rarity":"Common","grams":595,"description":"Remaining half of a prepared meal. Restores 37.5 energy and 12.5 hydration.","category":"food","trade_value":8,"stack_limit":4,"behavior":"consumable","craft_only":true,"meal_parent":"prepared_meat_noodles"},
    "half_milk_cereal":{"id":"half_milk_cereal","name":"Milk cereal (half)","rarity":"Common","grams":670,"description":"Remaining half of a prepared meal. Restores 27.5 energy and 17.5 hydration.","category":"food","trade_value":11,"stack_limit":4,"behavior":"consumable","craft_only":true,"meal_parent":"prepared_milk_cereal"},
    "empty_bottle":{"id":"empty_bottle","name":"Empty water bottle","rarity":"Common","grams":100,"description":"Reusable bottle for collecting water at a working tap.","category":"household","trade_value":1,"stack_limit":4,"behavior":"trade_only"},
    "untreated_water":{"id":"untreated_water","name":"Untreated water bottle","rarity":"Common","grams":850,"description":"Collected water. Boil and cool before drinking; cannot be consumed untreated.","category":"food","trade_value":1,"stack_limit":4,"behavior":"trade_only","craft_only":true},
    "potable_water":{"id":"potable_water","name":"Treated water bottle","rarity":"Common","grams":850,"description":"Boiled and cooled water. Drinking restores hydration and retains the empty bottle.","category":"food","trade_value":1,"stack_limit":4,"behavior":"consumable","craft_only":true},
    "prepared_meat_noodles":{"id":"prepared_meat_noodles","name":"Meat noodles","rarity":"Common","grams":1190,"description":"Noodles with canned meat. Restores 75 energy and 25 hydration.","category":"food","trade_value":17,"stack_limit":4,"behavior":"consumable","craft_only":true},
    "prepared_milk_cereal":{"id":"prepared_milk_cereal","name":"Milk cereal","rarity":"Common","grams":1340,"description":"Cereal prepared with powdered milk and drinking water. Restores 55 energy and 35 hydration.","category":"food","trade_value":22,"stack_limit":4,"behavior":"consumable","craft_only":true},
    "prepared_stew":{"id":"prepared_stew","name":"Meat and bean stew","rarity":"Common","grams":770,"description":"Canned meat and beans cooked together. Restores 65 energy and 5 hydration.","category":"food","trade_value":20,"stack_limit":4,"behavior":"consumable","craft_only":true},
    "prepared_beans":{"id":"prepared_beans","name":"Prepared beans","rarity":"Common","grams":430,"description":"Prepared at the station. Restores 45 energy and 5 hydration.","category":"food","trade_value":8,"stack_limit":4,"behavior":"consumable","craft_only":true},
    "prepared_soup":{"id":"prepared_soup","name":"Prepared soup","rarity":"Common","grams":420,"description":"Prepared at the station. Restores 30 energy and 20 hydration.","category":"food","trade_value":8,"stack_limit":4,"behavior":"consumable","craft_only":true},
    "prepared_noodles":{"id":"prepared_noodles","name":"Prepared noodles","rarity":"Common","grams":850,"description":"Prepared at the station. Restores 50 energy and 25 hydration.","category":"food","trade_value":5,"stack_limit":4,"behavior":"consumable","craft_only":true},
    "food_tin":{"name":"Sealed food tin","rarity":"Common","grams":450,"description":"Shelf-stable provisions.","id":"food_tin","category":"food","trade_value":7,"stack_limit":6,"behavior":"consumable"},
    "water":{"name":"Water bottle","rarity":"Common","grams":850,"description":"Sealed drinking water.","id":"water","category":"food","trade_value":10,"stack_limit":4,"behavior":"consumable"},
    "bandage":{"name":"Field dressing","rarity":"Common","grams":120,"description":"Packed medical supplies.","id":"bandage","category":"medical","trade_value":12,"stack_limit":8,"behavior":"consumable"},
    "tool_kit":{"name":"Mechanic tool kit","rarity":"Uncommon","grams":1600,"description":"Compact hand tools.","id":"tool_kit","category":"utility","trade_value":55,"stack_limit":2,"behavior":"trade_only"},
    "spare_parts":{"name":"Mechanical parts","rarity":"Uncommon","grams":1250,"description":"Wrapped replacement parts.","id":"spare_parts","category":"mechanical","trade_value":32,"stack_limit":4,"behavior":"trade_only"},
    "seed_sack":{"name":"Seed sample","rarity":"Common","grams":1100,"description":"Sealed agricultural stock.","id":"seed_sack","category":"household","trade_value":20,"stack_limit":3,"behavior":"trade_only"},
    "wire_coil":{"name":"Cable coil","rarity":"Uncommon","grams":950,"description":"Insulated spare cable.","id":"wire_coil","category":"mechanical","trade_value":24,"stack_limit":4,"behavior":"trade_only"},
    "service_records":{"name":"Sealed service records","rarity":"Objective","grams":900,"description":"Required recovery objective.","id":"service_records","category":"objective","trade_value":0,"stack_limit":1,"behavior":"mission"},
    "canned_beans":{"id":"canned_beans","name":"Canned beans","rarity":"Common","grams":430,"description":"Can be eaten cold or used in cooking. Restores 35 energy and 5 hydration.","category":"food","trade_value":8,"stack_limit":6,"behavior":"consumable"},
    "canned_soup":{"id":"canned_soup","name":"Canned soup","rarity":"Common","grams":420,"description":"Can be eaten cold or used in cooking. Restores 20 energy and 15 hydration.","category":"food","trade_value":8,"stack_limit":6,"behavior":"consumable"},
    "canned_meat":{"id":"canned_meat","name":"Canned meat","rarity":"Uncommon","grams":340,"description":"Can be eaten cold or used in cooking. Restores 35 energy.","category":"food","trade_value":14,"stack_limit":5,"behavior":"consumable"},
    "smoked_sprats":{"id":"smoked_sprats","name":"Smoked sprats","rarity":"Common","grams":185,"description":"A shallow tin of smoked fish. Restores 25 energy.","category":"food","trade_value":10,"stack_limit":6,"behavior":"consumable"},
    "buckwheat":{"id":"buckwheat","name":"Roasted buckwheat","rarity":"Common","grams":515,"description":"A pouch of toasted buckwheat ready to eat. Restores 30 energy.","category":"food","trade_value":9,"stack_limit":4,"behavior":"consumable"},
    "pickled_cucumbers":{"id":"pickled_cucumbers","name":"Dill pickles","rarity":"Common","grams":665,"description":"A glass jar of cucumbers in dill brine. Restores 10 energy and 10 hydration.","category":"food","trade_value":8,"stack_limit":3,"behavior":"consumable"},
    "crackers":{"id":"crackers","name":"Crackers","rarity":"Common","grams":180,"description":"Ready to eat or drink. Restores 15 energy.","category":"food","trade_value":6,"stack_limit":6,"behavior":"consumable"},
    "cereal":{"id":"cereal","name":"Box of cereal","rarity":"Common","grams":320,"description":"Ready to eat or drink. Restores 25 energy.","category":"food","trade_value":9,"stack_limit":4,"behavior":"consumable"},
    "dried_fruit":{"id":"dried_fruit","name":"Dried fruit","rarity":"Uncommon","grams":150,"description":"Ready to eat or drink. Restores 20 energy.","category":"food","trade_value":12,"stack_limit":6,"behavior":"consumable"},
    "protein_bar":{"id":"protein_bar","name":"Protein bar","rarity":"Common","grams":65,"description":"Ready to eat or drink. Restores 25 energy.","category":"food","trade_value":7,"stack_limit":8,"behavior":"consumable"},
    "powdered_milk":{"id":"powdered_milk","name":"Powdered milk","rarity":"Uncommon","grams":280,"description":"Dry ingredient. Mix with cereal and drinking water at the hotplate.","category":"food","trade_value":15,"stack_limit":4,"behavior":"trade_only"},
    "soda":{"id":"soda","name":"Canned soda","rarity":"Common","grams":365,"description":"Ready to eat or drink. Restores 5 energy and 20 hydration.","category":"food","trade_value":6,"stack_limit":4,"behavior":"consumable"},
    "juice":{"id":"juice","name":"Juice carton","rarity":"Common","grams":260,"description":"Ready to eat or drink. Restores 10 energy and 25 hydration.","category":"food","trade_value":7,"stack_limit":4,"behavior":"consumable"},
    "instant_noodles":{"id":"instant_noodles","name":"Instant noodles","rarity":"Common","grams":110,"description":"Dry noodles. Prepare with drinking water and a saucepan at the hotplate.","category":"food","trade_value":5,"stack_limit":8,"behavior":"trade_only"},
    "emergency_rations":{"id":"emergency_rations","name":"Emergency rations","rarity":"Rare","grams":450,"description":"Ready to eat or drink. Restores 55 energy.","category":"food","trade_value":36,"stack_limit":3,"behavior":"consumable"},
    "gauze":{"id":"gauze","name":"Gauze roll","rarity":"Common","grams":45,"description":"Medical preparation material; combine with medical tape at the station.","category":"medical","trade_value":8,"stack_limit":8,"behavior":"trade_only"},
    "antiseptic":{"id":"antiseptic","name":"Antiseptic bottle","rarity":"Uncommon","grams":180,"description":"Recovered medical stock. Trade only; no treatment action yet.","category":"medical","trade_value":19,"stack_limit":4,"behavior":"trade_only"},
    "painkillers":{"id":"painkillers","name":"Sealed painkillers","rarity":"Rare","grams":35,"description":"Recovered medical stock. Trade only; no treatment action yet.","category":"medical","trade_value":26,"stack_limit":4,"behavior":"trade_only"},
    "medical_tape":{"id":"medical_tape","name":"Medical tape","rarity":"Common","grams":60,"description":"Medical preparation material; used to assemble field dressings.","category":"medical","trade_value":9,"stack_limit":8,"behavior":"trade_only"},
    "first_aid_kit":{"id":"first_aid_kit","name":"First-aid kit","rarity":"Rare","grams":560,"description":"Recovered medical stock. Trade only; no treatment action yet.","category":"medical","trade_value":48,"stack_limit":2,"behavior":"trade_only"},
    "disinfectant":{"id":"disinfectant","name":"Disinfectant","rarity":"Uncommon","grams":400,"description":"Recovered medical stock. Trade only; no treatment action yet.","category":"medical","trade_value":14,"stack_limit":3,"behavior":"trade_only"},
    "sterile_dressing":{"id":"sterile_dressing","name":"Sterile dressing","rarity":"Uncommon","grams":55,"description":"Sealed dressing for field treatment. Restores up to 35 health.","category":"medical","trade_value":16,"stack_limit":6,"behavior":"consumable"},
    "medical_scissors":{"id":"medical_scissors","name":"Medical scissors","rarity":"Uncommon","grams":90,"description":"Reusable tool for preparing field dressings; retained after crafting.","category":"medical","trade_value":18,"stack_limit":3,"behavior":"trade_only"},
    "screwdriver":{"id":"screwdriver","name":"Screwdriver","rarity":"Common","grams":120,"description":"Practical equipment for recovery and trade; no use action yet.","category":"utility","trade_value":9,"stack_limit":4,"behavior":"trade_only"},
    "wrench":{"id":"wrench","name":"Wrench","rarity":"Uncommon","grams":240,"description":"Practical equipment for recovery and trade; no use action yet.","category":"utility","trade_value":15,"stack_limit":3,"behavior":"trade_only"},
    "pliers":{"id":"pliers","name":"Pliers","rarity":"Uncommon","grams":210,"description":"Practical equipment for recovery and trade; no use action yet.","category":"utility","trade_value":14,"stack_limit":3,"behavior":"trade_only"},
    "hammer":{"id":"hammer","name":"Claw hammer","rarity":"Uncommon","grams":620,"description":"Practical equipment for recovery and trade; no use action yet.","category":"utility","trade_value":18,"stack_limit":2,"behavior":"trade_only"},
    "duct_tape":{"id":"duct_tape","name":"Duct tape","rarity":"Common","grams":190,"description":"Practical equipment for recovery and trade; no use action yet.","category":"utility","trade_value":12,"stack_limit":4,"behavior":"trade_only"},
    "rope":{"id":"rope","name":"Coiled rope","rarity":"Uncommon","grams":580,"description":"Practical equipment for recovery and trade; no use action yet.","category":"utility","trade_value":17,"stack_limit":2,"behavior":"trade_only"},
    "batteries":{"id":"batteries","name":"Sealed batteries","rarity":"Uncommon","grams":120,"description":"Four AA batteries. One pack fits automatically when the flashlight is empty. Protect a spare to keep it sealed.","category":"utility","trade_value":18,"stack_limit":5,"behavior":"trade_only"},
    "spare_flashlight":{"id":"spare_flashlight","name":"Spare flashlight","rarity":"Rare","grams":270,"description":"Practical equipment for recovery and trade; no use action yet.","category":"utility","trade_value":28,"stack_limit":2,"behavior":"trade_only"},
    "lighter":{"id":"lighter","name":"Lighter","rarity":"Common","grams":25,"description":"Practical equipment for recovery and trade; no use action yet.","category":"utility","trade_value":9,"stack_limit":5,"behavior":"trade_only"},
    "matches":{"id":"matches","name":"Box of matches","rarity":"Common","grams":20,"description":"Practical equipment for recovery and trade; no use action yet.","category":"utility","trade_value":5,"stack_limit":8,"behavior":"trade_only"},
    "measuring_tape":{"id":"measuring_tape","name":"Measuring tape","rarity":"Common","grams":190,"description":"Practical equipment for recovery and trade; no use action yet.","category":"utility","trade_value":12,"stack_limit":3,"behavior":"trade_only"},
    "electrical_wire":{"id":"electrical_wire","name":"Electrical wire","rarity":"Uncommon","grams":250,"description":"Practical equipment for recovery and trade; no use action yet.","category":"utility","trade_value":18,"stack_limit":4,"behavior":"trade_only"},
    "spare_bulb":{"id":"spare_bulb","name":"Spare bulb","rarity":"Common","grams":75,"description":"Practical equipment for recovery and trade; no use action yet.","category":"utility","trade_value":10,"stack_limit":4,"behavior":"trade_only"},
    "soap":{"id":"soap","name":"Bar of soap","rarity":"Common","grams":95,"description":"Ordinary household salvage for trade.","category":"household","trade_value":5,"stack_limit":6,"behavior":"trade_only"},
    "towel":{"id":"towel","name":"Hand towel","rarity":"Common","grams":170,"description":"Ordinary household salvage for trade.","category":"household","trade_value":6,"stack_limit":4,"behavior":"trade_only"},
    "cleaning_supplies":{"id":"cleaning_supplies","name":"Cleaning solution","rarity":"Common","grams":540,"description":"Ordinary household salvage for trade.","category":"household","trade_value":9,"stack_limit":2,"behavior":"trade_only"},
    "sponge":{"id":"sponge","name":"Cleaning sponge","rarity":"Common","grams":35,"description":"Ordinary household salvage for trade.","category":"household","trade_value":3,"stack_limit":6,"behavior":"trade_only"},
    "sewing_kit":{"id":"sewing_kit","name":"Sewing kit","rarity":"Uncommon","grams":115,"description":"Ordinary household salvage for trade.","category":"household","trade_value":14,"stack_limit":3,"behavior":"trade_only"},
    "kitchen_utensils":{"id":"kitchen_utensils","name":"Kitchen utensils","rarity":"Common","grams":210,"description":"Ordinary household salvage for trade.","category":"household","trade_value":8,"stack_limit":3,"behavior":"trade_only"},
    "candle":{"id":"candle","name":"Candle","rarity":"Common","grams":110,"description":"Ordinary household salvage for trade.","category":"household","trade_value":6,"stack_limit":5,"behavior":"trade_only"},
    "blanket":{"id":"blanket","name":"Wool blanket","rarity":"Uncommon","grams":950,"description":"Ordinary household salvage for trade.","category":"household","trade_value":22,"stack_limit":2,"behavior":"trade_only"},
    "fabric":{"id":"fabric","name":"Folded fabric","rarity":"Common","grams":240,"description":"Ordinary household salvage for trade.","category":"household","trade_value":9,"stack_limit":4,"behavior":"trade_only"},
    "cup":{"id":"cup","name":"Enamel cup","rarity":"Common","grams":170,"description":"Ordinary household salvage for trade.","category":"household","trade_value":7,"stack_limit":4,"behavior":"trade_only"},
    "cutlery":{"id":"cutlery","name":"Cutlery bundle","rarity":"Common","grams":160,"description":"Ordinary household salvage for trade.","category":"household","trade_value":9,"stack_limit":4,"behavior":"trade_only"},
    "cookware":{"id":"cookware","name":"Small saucepan","rarity":"Uncommon","grams":680,"description":"Reusable saucepan for hotplate cooking and water treatment. Retained after preparation.","category":"household","trade_value":19,"stack_limit":2,"behavior":"trade_only"},
    "scrap_metal":{"id":"scrap_metal","name":"Scrap metal","rarity":"Common","grams":500,"description":"Recoverable repair material or component for trade.","category":"mechanical","trade_value":10,"stack_limit":6,"behavior":"trade_only"},
    "screws":{"id":"screws","name":"Box of screws","rarity":"Common","grams":110,"description":"Recoverable repair material or component for trade.","category":"mechanical","trade_value":6,"stack_limit":8,"behavior":"trade_only"},
    "bolts":{"id":"bolts","name":"Box of bolts","rarity":"Common","grams":250,"description":"Recoverable repair material or component for trade.","category":"mechanical","trade_value":10,"stack_limit":5,"behavior":"trade_only"},
    "copper_wire":{"id":"copper_wire","name":"Copper wire","rarity":"Uncommon","grams":220,"description":"Recoverable repair material or component for trade.","category":"mechanical","trade_value":22,"stack_limit":4,"behavior":"trade_only"},
    "fuse":{"id":"fuse","name":"Electrical fuse","rarity":"Uncommon","grams":35,"description":"Recoverable repair material or component for trade.","category":"mechanical","trade_value":14,"stack_limit":6,"behavior":"trade_only"},
    "circuit_board":{"id":"circuit_board","name":"Circuit board","rarity":"Rare","grams":120,"description":"Recoverable repair material or component for trade.","category":"mechanical","trade_value":30,"stack_limit":4,"behavior":"trade_only"},
    "radio_components":{"id":"radio_components","name":"Radio components","rarity":"Rare","grams":180,"description":"Recoverable repair material or component for trade.","category":"mechanical","trade_value":35,"stack_limit":3,"behavior":"trade_only"},
    "bearing":{"id":"bearing","name":"Bearing","rarity":"Uncommon","grams":190,"description":"Recoverable repair material or component for trade.","category":"mechanical","trade_value":17,"stack_limit":4,"behavior":"trade_only"},
    "gear":{"id":"gear","name":"Steel gear","rarity":"Uncommon","grams":360,"description":"Recoverable repair material or component for trade.","category":"mechanical","trade_value":19,"stack_limit":3,"behavior":"trade_only"},
    "switch":{"id":"switch","name":"Electrical switch","rarity":"Common","grams":80,"description":"Recoverable repair material or component for trade.","category":"mechanical","trade_value":11,"stack_limit":5,"behavior":"trade_only"},
    "electrical_connector":{"id":"electrical_connector","name":"Electrical connector","rarity":"Common","grams":45,"description":"Recoverable repair material or component for trade.","category":"mechanical","trade_value":8,"stack_limit":6,"behavior":"trade_only"},
    "wristwatch":{"id":"wristwatch","name":"Wristwatch","rarity":"Rare","grams":85,"description":"Personal possession with recovery trade value.","category":"valuable","trade_value":48,"stack_limit":2,"behavior":"trade_only"},
    "jewelry":{"id":"jewelry","name":"Jewelry pouch","rarity":"Very Rare","grams":55,"description":"Personal possession with recovery trade value.","category":"valuable","trade_value":85,"stack_limit":2,"behavior":"trade_only"},
    "old_coins":{"id":"old_coins","name":"Old coins","rarity":"Rare","grams":75,"description":"Personal possession with recovery trade value.","category":"valuable","trade_value":55,"stack_limit":3,"behavior":"trade_only"},
    "collectible":{"id":"collectible","name":"Vintage collectible","rarity":"Rare","grams":140,"description":"Personal possession with recovery trade value.","category":"valuable","trade_value":42,"stack_limit":2,"behavior":"trade_only"},
    "camera":{"id":"camera","name":"Film camera","rarity":"Very Rare","grams":460,"description":"Personal possession with recovery trade value.","category":"valuable","trade_value":90,"stack_limit":1,"behavior":"trade_only"},
    "binoculars":{"id":"binoculars","name":"Binoculars","rarity":"Rare","grams":650,"description":"Personal possession with recovery trade value.","category":"valuable","trade_value":65,"stack_limit":1,"behavior":"trade_only"},
    "portable_radio":{"id":"portable_radio","name":"Portable radio","rarity":"Rare","grams":480,"description":"Personal possession with recovery trade value.","category":"valuable","trade_value":70,"stack_limit":1,"behavior":"trade_only"},
    "pocket_watch":{"id":"pocket_watch","name":"Pocket watch","rarity":"Very Rare","grams":100,"description":"Personal possession with recovery trade value.","category":"valuable","trade_value":110,"stack_limit":1,"behavior":"trade_only"},
    "silverware":{"id":"silverware","name":"Silverware set","rarity":"Rare","grams":310,"description":"Personal possession with recovery trade value.","category":"valuable","trade_value":65,"stack_limit":2,"behavior":"trade_only"},
    "personal_letter":{"id":"personal_letter","name":"Personal letter","rarity":"Common","grams":15,"description":"Recovered paper or personal record. Trade only; no mission action.","category":"documents","trade_value":5,"stack_limit":6,"behavior":"trade_only"},
    "photograph":{"id":"photograph","name":"Photograph","rarity":"Common","grams":10,"description":"Recovered paper or personal record. Trade only; no mission action.","category":"documents","trade_value":4,"stack_limit":6,"behavior":"trade_only"},
    "identification_card":{"id":"identification_card","name":"Identification card","rarity":"Uncommon","grams":8,"description":"Recovered paper or personal record. Trade only; no mission action.","category":"documents","trade_value":8,"stack_limit":4,"behavior":"trade_only"},
    "maintenance_record":{"id":"maintenance_record","name":"Maintenance note","rarity":"Uncommon","grams":30,"description":"Recovered paper or personal record. Trade only; no mission action.","category":"documents","trade_value":12,"stack_limit":4,"behavior":"trade_only"},
    "notebook":{"id":"notebook","name":"Notebook","rarity":"Common","grams":160,"description":"Recovered paper or personal record. Trade only; no mission action.","category":"documents","trade_value":7,"stack_limit":3,"behavior":"trade_only"},
    "local_map":{"id":"local_map","name":"Folded local map","rarity":"Uncommon","grams":45,"description":"Recovered paper or personal record. Trade only; no mission action.","category":"documents","trade_value":22,"stack_limit":2,"behavior":"trade_only"},
    "receipt":{"id":"receipt","name":"Old receipt","rarity":"Common","grams":5,"description":"Recovered paper or personal record. Trade only; no mission action.","category":"documents","trade_value":2,"stack_limit":8,"behavior":"trade_only"},
    "journal":{"id":"journal","name":"Personal journal","rarity":"Rare","grams":270,"description":"Recovered paper or personal record. Trade only; no mission action.","category":"documents","trade_value":28,"stack_limit":2,"behavior":"trade_only"},
    "work_gloves":{"id":"work_gloves","name":"Work gloves","rarity":"Common","grams":160,"description":"Recovered field clothing or equipment. Trade only; not equippable.","category":"clothing","trade_value":12,"stack_limit":3,"behavior":"trade_only"},
    "scarf":{"id":"scarf","name":"Wool scarf","rarity":"Common","grams":180,"description":"Recovered field clothing or equipment. Trade only; not equippable.","category":"clothing","trade_value":10,"stack_limit":3,"behavior":"trade_only"},
    "jacket":{"id":"jacket","name":"Work jacket","rarity":"Uncommon","grams":850,"description":"Recovered field clothing or equipment. Trade only; not equippable.","category":"clothing","trade_value":27,"stack_limit":1,"behavior":"trade_only"},
    "boots":{"id":"boots","name":"Work boots","rarity":"Uncommon","grams":1500,"description":"Recovered field clothing or equipment. Trade only; not equippable.","category":"clothing","trade_value":35,"stack_limit":1,"behavior":"trade_only"},
    "protective_eyewear":{"id":"protective_eyewear","name":"Protective eyewear","rarity":"Uncommon","grams":65,"description":"Recovered field clothing or equipment. Trade only; not equippable.","category":"clothing","trade_value":17,"stack_limit":2,"behavior":"trade_only"},
    "spare_backpack":{"id":"spare_backpack","name":"Spare backpack","rarity":"Rare","grams":760,"description":"Recovered field clothing or equipment. Trade only; not equippable.","category":"clothing","trade_value":48,"stack_limit":1,"behavior":"trade_only"},
    "raincoat":{"id":"raincoat","name":"Raincoat","rarity":"Uncommon","grams":520,"description":"Recovered field clothing or equipment. Trade only; not equippable.","category":"clothing","trade_value":22,"stack_limit":1,"behavior":"trade_only"},
    "wool_socks":{"id":"wool_socks","name":"Wool socks","rarity":"Common","grams":95,"description":"Recovered field clothing or equipment. Trade only; not equippable.","category":"clothing","trade_value":7,"stack_limit":4,"behavior":"trade_only"},
    "survey_meter":{"id":"survey_meter","name":"Survey meter","rarity":"Very Rare","grams":610,"description":"Unusual recoverable stock with high trade value; no use action yet.","category":"rare","trade_value":140,"stack_limit":1,"behavior":"trade_only"},
    "sealed_trauma_pack":{"id":"sealed_trauma_pack","name":"Sealed trauma pack","rarity":"Very Rare","grams":850,"description":"Unusual recoverable stock with high trade value; no use action yet.","category":"rare","trade_value":125,"stack_limit":1,"behavior":"trade_only"},
    "industrial_sensor":{"id":"industrial_sensor","name":"Industrial sensor","rarity":"Very Rare","grams":280,"description":"Unusual recoverable stock with high trade value; no use action yet.","category":"rare","trade_value":92,"stack_limit":1,"behavior":"trade_only"},
    "precision_caliper":{"id":"precision_caliper","name":"Precision caliper","rarity":"Rare","grams":220,"description":"Unusual recoverable stock with high trade value; no use action yet.","category":"rare","trade_value":78,"stack_limit":1,"behavior":"trade_only"},
    "handheld_receiver":{"id":"handheld_receiver","name":"Handheld receiver","rarity":"Exceptional","grams":340,"description":"Unusual recoverable stock with high trade value; no use action yet.","category":"rare","trade_value":180,"stack_limit":1,"behavior":"trade_only"},
    "emergency_beacon":{"id":"emergency_beacon","name":"Emergency beacon","rarity":"Exceptional","grams":420,"description":"Unusual recoverable stock with high trade value; no use action yet.","category":"rare","trade_value":165,"stack_limit":1,"behavior":"trade_only"},
    "sealed_power_cell":{"id":"sealed_power_cell","name":"Sealed power cell","rarity":"Very Rare","grams":600,"description":"Unusual recoverable stock with high trade value; no use action yet.","category":"rare","trade_value":120,"stack_limit":1,"behavior":"trade_only"},
    "optical_lens":{"id":"optical_lens","name":"Precision optical lens","rarity":"Very Rare","grams":190,"description":"Unusual recoverable stock with high trade value; no use action yet.","category":"rare","trade_value":105,"stack_limit":1,"behavior":"trade_only"},
    "calibration_module":{"id":"calibration_module","name":"Calibration module","rarity":"Exceptional","grams":320,"description":"Unusual recoverable stock with high trade value; no use action yet.","category":"rare","trade_value":155,"stack_limit":1,"behavior":"trade_only"},
    "archival_microfilm":{"id":"archival_microfilm","name":"Archival microfilm","rarity":"Very Rare","grams":65,"description":"Unusual recoverable stock with high trade value; no use action yet.","category":"rare","trade_value":95,"stack_limit":1,"behavior":"trade_only"},
    "collector_medallion":{"id":"collector_medallion","name":"Collector medallion","rarity":"Exceptional","grams":90,"description":"Unusual recoverable stock with high trade value; no use action yet.","category":"rare","trade_value":185,"stack_limit":1,"behavior":"trade_only"}
}
const SOURCES := {
    "store_counter":{"food_tin":3,"water":2},
    "store_stock":{"food_tin":2,"bandage":3},
    "depot_stock":{"seed_sack":2,"spare_parts":1},
    "workshop_tools":{"tool_kit":1,"spare_parts":2},
    "equipment_stock":{"wire_coil":2,"bandage":1},
    "utility_records":{"service_records":1}
}
# Contextual drops supplement the food, tools and medicine budgets.
const SOURCE_KINDS := {
    "store_counter":"general_supply",
    "store_stock":"general_supply",
    "depot_stock":"outdoor_storage",
    "workshop_tools":"toolbox",
    "equipment_stock":"utility_cabinet"
}
const LEGACY_IDS := ["food_tin","water","bandage","tool_kit","spare_parts","seed_sack","wire_coil","service_records"]
enum Phase { READY, ACTIVE, EXTRACTED, ABANDONED }
var phase := Phase.READY
var pack: Dictionary = {}
# Snapshot rather than mutation flags: callers can edit the public pack directly.
var _weight_pack_snapshot: Dictionary = {}
var _cached_weight_g: int = 0
var remaining: Dictionary = {}
var searched: Dictionary = {}
var recovered: Dictionary = {}
var recovered_grams := 0
var run_number := 0
var last_message := ""
# R01 observation ledger, session-only; never determines payout.
var accounting_staged: Dictionary = {}
var accounting_found: Dictionary = {}
var accounting_used: Dictionary = {}
var accounting_drink_returns: Dictionary = {}
var accounting_meal_halves: Dictionary = {}
var accounting_discarded: Dictionary = {}
var accounting_lost: Dictionary = {}
var accounting_stored: Dictionary = {}

func _count_units(target: Dictionary,id: String,quantity: int) -> void:
    target[id] = int(target.get(id,0))+quantity

func accounting_snapshot() -> Dictionary:
    var held: Dictionary = recovered if phase==Phase.EXTRACTED else pack
    var expected: Dictionary = accounting_staged.duplicate(true)
    for id in accounting_found:
        _count_units(expected,str(id),int(accounting_found[id]))
    for id in accounting_drink_returns:
        _count_units(expected,str(id),int(accounting_drink_returns[id]))
    for id in accounting_meal_halves:
        _count_units(expected,str(MEAL_HALVES[id]),int(accounting_meal_halves[id]))
    for removed in [accounting_used,accounting_discarded,accounting_lost,accounting_stored,held]:
        for id in removed:
            _count_units(expected,str(id),-int(removed[id]))
    var balanced := true
    for id in expected:
        if int(expected[id])!=0:
            balanced = false
    var snapshot := {"staged":accounting_staged.duplicate(true),"found":accounting_found.duplicate(true),"used":accounting_used.duplicate(true),"discarded":accounting_discarded.duplicate(true),"lost":accounting_lost.duplicate(true),"held":held.duplicate(true),"balanced":balanced}
    if not accounting_stored.is_empty():
        snapshot["stored"] = accounting_stored.duplicate()
    if not accounting_drink_returns.is_empty():
        snapshot["drink_returns"] = accounting_drink_returns.duplicate(true)
    if not accounting_meal_halves.is_empty():
        snapshot["meal_halves"] = accounting_meal_halves.duplicate(true)
    return snapshot

func begin(stock_seed: int=0) -> bool:
    if phase==Phase.ACTIVE:
        return false
    pack.clear()
    accounting_staged.clear()
    accounting_found.clear()
    accounting_used.clear()
    accounting_drink_returns.clear()
    accounting_meal_halves.clear()
    accounting_discarded.clear()
    accounting_lost.clear()
    accounting_stored.clear()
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

# These source IDs are supply budgets only. The game starts through
# begin_live, which distributes the complete pool before interaction opens.
func begin_supply_pool(expedition_seed: int, first_run: bool = false, reserve_authorized: bool = false) -> bool:
    # begin rejects an active run before either the stock or pack is changed.
    if not begin(0 if first_run else expedition_seed):
        return false
    for source in SOURCE_KINDS:
        var extra := LOOT.generate(expedition_seed,str(source),str(SOURCE_KINDS[source]),ITEMS,LEGACY_IDS)
        var stock: Dictionary = remaining[source]
        for id in extra:
            stock[id] = int(extra[id])
    # Cover pantry goods and craft supplies without doubling a random drop.
    for source in CRAFT_SUPPLIES:
        var supplies: Dictionary = remaining[source]
        for id in CRAFT_SUPPLIES[source]:
            supplies[id] = maxi(int(supplies.get(id,0)),int(CRAFT_SUPPLIES[source][id]))
    # Access follows a previously durably completed extraction, never a run number.
    if reserve_authorized:
        remaining[WORKSHOP_RESERVE] = RESERVE_STOCK.duplicate(true)
    return true

func begin_live(seed_value: int, furniture: Dictionary, plan: Dictionary, reserve_authorized: bool) -> bool:
    if phase==Phase.ACTIVE or not furniture.has(plan.get("records","")) or plan.records in plan.empty:
        return false
    if not begin_supply_pool(seed_value,false,reserve_authorized):
        return false
    remaining = LOOT.distribute(seed_value,furniture,plan,remaining,ITEMS,OBJECTIVE)
    return true

# Presentation-only ordering. Required records stay first; ties use IDs.
const INVENTORY_SORTS := ["Name","Sale value","Weight","Rarity"]
const INVENTORY_FILTERS := ["all","food","medical","utility","mechanical","household","valuable","documents","clothing","rare","objective"]
const FILTER_NAMES := ["All items","Food and drink","Medical","Utility","Mechanical","Household","Valuables","Documents","Clothing","Rare equipment","Mission records"]
const LOADOUT_PRESETS := {
    "light":{"food_tin":1,"water":1,"bandage":1},
    "extended":{"food_tin":2,"water":2,"bandage":2}
}

static func ordered_items(items: Dictionary,mode: int=0,category: String="all",query: String="") -> Array[String]:
    var ids: Array[String] = []
    var needle := query.strip_edges().to_lower()
    for id in items:
        if not ITEMS.has(id) or int(items[id])<=0:
            continue
        if id==OBJECTIVE or ((category=="all" or str(ITEMS[id]["category"])==category) and (needle.is_empty() or needle in str(ITEMS[id]["name"]).to_lower() or needle in str(id).to_lower())):
            ids.append(str(id))
    ids.sort_custom(func(a: String,b: String) -> bool:
        if a==OBJECTIVE or b==OBJECTIVE:
            return a==OBJECTIVE and b!=OBJECTIVE
        var left: Dictionary = ITEMS[a]
        var right: Dictionary = ITEMS[b]
        match mode:
            1:
                var av := int(ECONOMY.SELL.get(a,0))
                var bv := int(ECONOMY.SELL.get(b,0))
                if av!=bv:
                    return av>bv
            2:
                var ag := int(left["grams"])
                var bg := int(right["grams"])
                if ag!=bg:
                    return ag<bg
            3:
                var ar := LOOT.RARITIES.find(str(left["rarity"]))
                var br := LOOT.RARITIES.find(str(right["rarity"]))
                if ar!=br:
                    return ar>br
            _:
                var an := str(left["name"]).to_lower()
                var bn := str(right["name"]).to_lower()
                if an!=bn:
                    return an<bn
        return a<b
    )
    return ids

# Backpack sections are presentation only, not separate inventories or weight pools.
const PACK_SECTIONS := ["Mission documents","Ready-use supplies","Recovered salvage"]
const READY_USE_IDS := ["food_tin","water","bandage"]

static func pack_section(id: String) -> String:
    if id==OBJECTIVE:
        return PACK_SECTIONS[0]
    if ITEMS.has(id) and ITEMS[id]["behavior"]=="consumable":
        return PACK_SECTIONS[1]
    return PACK_SECTIONS[2]

static func organized_pack(items: Dictionary,mode: int=0,category: String="all",query: String="") -> Array[String]:
    var ordered := ordered_items(items,mode,category,query)
    var result: Array[String] = []
    for section in PACK_SECTIONS:
        for id in ordered:
            if pack_section(id)==section:
                result.append(id)
    return result

# Read-only report computed from the actual item ledger, including returned
# loadout. Sale estimates are never a deposit or a second mission reward.
static func recovery_summary(items: Dictionary) -> Dictionary:
    var result := {"units":0,"grams":0,"optional_units":0,"optional_grams":0,"sale_value":0,"categories":{},"records":false}
    var categories: Dictionary = result["categories"]
    for id in items:
        if not ITEMS.has(id) or int(items[id])<=0:
            continue
        var count := int(items[id])
        var mass := count*int(ITEMS[id]["grams"])
        result["units"] += count
        result["grams"] += mass
        if id==OBJECTIVE:
            result["records"] = count==1
            continue
        result["optional_units"] += count
        result["optional_grams"] += mass
        result["sale_value"] += count*int(ECONOMY.SELL.get(id,0))
        var category := str(ITEMS[id]["category"])
        categories[category] = int(categories.get(category,0))+count
    return result

# Exact selection edits are pure; the persistent profile is not touched.
# Return a distinct candidate dictionary on success, null on rejection.
# Maximum total quantity for one staged item, leaving the mission reserve intact.
# Both the live inventory and the legacy read-only preview use these rules.
static func max_loadout_quantity(stash: Dictionary,selected: Dictionary,id: String) -> int:
    if not ITEMS.has(id) or id==OBJECTIVE:
        return 0
    var remaining_capacity := CAPACITY_G-int(ITEMS[OBJECTIVE]["grams"])
    for other in selected:
        if other==id:
            continue
        if not ITEMS.has(other) or other==OBJECTIVE or not selected[other] is int or int(selected[other])<=0 or int(selected[other])>int(stash.get(other,0)):
            return 0
        remaining_capacity -= int(ITEMS[other]["grams"])*int(selected[other])
    return mini(maxi(0,int(stash.get(id,0))),floori(float(maxi(0,remaining_capacity))/float(ITEMS[id]["grams"])))

static func edit_loadout(stash: Dictionary,selected: Dictionary,id: String,delta: int) -> Variant:
    if not ITEMS.has(id) or id==OBJECTIVE or delta==0:
        return null
    var count := int(selected.get(id,0))+delta
    if count<0 or count>int(stash.get(id,0)):
        return null
    var candidate := selected.duplicate(true)
    if count==0:
        candidate.erase(id)
    else:
        candidate[id] = count
    var grams := 0
    for item_id in candidate:
        if not ITEMS.has(item_id) or item_id==OBJECTIVE or not candidate[item_id] is int or int(candidate[item_id])<=0 or int(candidate[item_id])>int(stash.get(item_id,0)):
            return null
        grams += int(ITEMS[item_id]["grams"])*int(candidate[item_id])
    if grams>CAPACITY_G-int(ITEMS[OBJECTIVE]["grams"]):
        return null
    return candidate

# Build a fresh selection from actual stored consumables. No save changes,
# purchases or generated supplies. A partial kit is legitimate and visible.
static func preset_loadout(stash: Dictionary,preset: String) -> Dictionary:
    var selected: Dictionary = {}
    if not LOADOUT_PRESETS.has(preset):
        return selected
    var requested: Dictionary = LOADOUT_PRESETS[preset]
    var free := CAPACITY_G-int(ITEMS[OBJECTIVE]["grams"])
    for id in ["bandage","water","food_tin"]:
        var grams := int(ITEMS[id]["grams"])
        var quantity := mini(int(requested[id]),mini(maxi(0,int(stash.get(id,0))),floori(float(free)/float(grams))))
        if quantity>0:
            selected[id] = quantity
            free -= quantity*grams
    return selected

func weight_g() -> int:
    if pack == _weight_pack_snapshot:
        return _cached_weight_g
    var total := 0
    for id in pack:
        total += int(ITEMS[id]["grams"])*int(pack[id])
    _weight_pack_snapshot = pack.duplicate()
    _cached_weight_g = total
    return total

func objective_carried() -> bool:
    return int(pack.get(OBJECTIVE,0))==1

func inspect(source: String) -> bool:
    if phase!=Phase.ACTIVE or not remaining.has(source):
        return false
    searched[source] = true
    return true

func _searched_source(source: String) -> bool:
    return phase==Phase.ACTIVE and searched.has(source) and remaining.has(source)

func take(source: String,id: String) -> bool:
    return take_many(source,id,1)

# Exact-quantity transfer: reject the entire request before mutating either
# dictionary. Individual pickup retains its original capacity behavior.
func take_many(source: String,id: String,quantity: int) -> bool:
    if not _searched_source(source) or not ITEMS.has(id):
        last_message = "Search a container first."
        return false
    var stock: Dictionary = remaining[source]
    if quantity<=0 or quantity>int(stock.get(id,0)):
        last_message = "Requested quantity unavailable."
        return false
    if id==OBJECTIVE and (quantity!=1 or int(pack.get(OBJECTIVE,0))!=0):
        last_message = "Required records already carried or invalid."
        return false
    var grams := int(ITEMS[id]["grams"])
    if quantity*grams>CAPACITY_G-weight_g():
        last_message = "Pack full. Discard optional supplies to make room."
        return false
    stock[id] = int(stock[id])-quantity
    if int(stock[id])==0:
        stock.erase(id)
    pack[id] = int(pack.get(id,0))+quantity
    _count_units(accounting_found,id,quantity)
    last_message = "Packed: "+str(ITEMS[id]["name"]) if quantity==1 else "Packed: %s x%d" % [ITEMS[id]["name"],quantity]
    return true

# Bulk convenience deliberately reserves the objective's weight until it is
# recovered. Single-item pickup is unchanged for players choosing otherwise.
func fitting_quantity(source: String,id: String) -> int:
    if not _searched_source(source) or not ITEMS.has(id):
        return 0
    var stock: Dictionary = remaining[source]
    var free := CAPACITY_G-weight_g()
    if id==OBJECTIVE:
        return 1 if int(pack.get(OBJECTIVE,0))==0 and int(stock.get(id,0))>0 and free>=int(ITEMS[id]["grams"]) else 0
    if not objective_carried():
        free -= int(ITEMS[OBJECTIVE]["grams"])
    return mini(int(stock.get(id,0)),floori(float(maxi(0,free))/float(ITEMS[id]["grams"])))

# Deterministic preview, records first and then item IDs in ascending order.
# Does not mutate the pack, searched state, stock or random generator.
func fitting_plan(source: String) -> Dictionary:
    var plan: Dictionary = {}
    if not _searched_source(source):
        return plan
    var stock: Dictionary = remaining[source]
    var free := CAPACITY_G-weight_g()
    if fitting_quantity(source,OBJECTIVE)>0:
        plan[OBJECTIVE] = 1
        free -= int(ITEMS[OBJECTIVE]["grams"])
    elif not objective_carried():
        free -= int(ITEMS[OBJECTIVE]["grams"])
    var ids: Array = stock.keys()
    ids.sort()
    for id in ids:
        if id==OBJECTIVE or not ITEMS.has(id):
            continue
        var grams := int(ITEMS[id]["grams"])
        var count := mini(int(stock[id]),floori(float(maxi(0,free))/float(grams)))
        if count>0:
            plan[id] = count
            free -= count*grams
    return plan

# Exact bounded knapsack: maximize potential sale proceeds from this
# searched container, never sacrifice required records or reserved space.
# Equal-value outcomes prefer the lighter load; sorted IDs resolve other ties.
func valuable_plan(source: String) -> Dictionary:
    var plan: Dictionary = {}
    if not _searched_source(source):
        return plan
    var stock: Dictionary = remaining[source]
    var free := CAPACITY_G-weight_g()
    if fitting_quantity(source,OBJECTIVE)>0:
        plan[OBJECTIVE] = 1
        free -= int(ITEMS[OBJECTIVE]["grams"])
    elif not objective_carried():
        free -= int(ITEMS[OBJECTIVE]["grams"])
    if free<=0:
        return plan
    var ids: Array = stock.keys()
    ids.sort()
    var units: Array[String] = []
    for id in ids:
        if id==OBJECTIVE or not ITEMS.has(id) or not ECONOMY.SELL.has(id):
            continue
        var grams := int(ITEMS[id]["grams"])
        var count := mini(int(stock[id]),floori(float(free)/float(grams)))
        for i in range(count):
            units.append(str(id))
    if units.is_empty():
        return plan
    # Each unit is considered once, in descending capacity order. Record
    # each stage's choice so reconstruction cannot accidentally reuse stock.
    var best := PackedInt32Array()
    best.resize(free+1)
    best.fill(-1)
    best[0] = 0
    var choices: Array[PackedByteArray] = []
    for id in units:
        var grams := int(ITEMS[id]["grams"])
        var value := int(ECONOMY.SELL[id])
        var chosen := PackedByteArray()
        chosen.resize(free+1)
        for weight in range(free,grams-1,-1):
            if best[weight-grams]<0:
                continue
            var candidate := best[weight-grams]+value
            if candidate>best[weight]:
                best[weight] = candidate
                chosen[weight] = 1
        choices.append(chosen)
    var weight := 0
    for i in range(1,free+1):
        if best[i]>best[weight]:
            weight = i
    for i in range(units.size()-1,-1,-1):
        if choices[i][weight]==1:
            var id: String = units[i]
            plan[id] = int(plan.get(id,0))+1
            weight -= int(ITEMS[id]["grams"])
    return plan

# A bulk command commits the entire validated plan or nothing. The UI
# cannot supply its own plan; both entry points recompute against live stock.
func bulk_preview(source: String,plan: Dictionary) -> Dictionary:
    var preview := {"valid":false,"units":0,"grams":0,"projected":weight_g(),"sale_value":0,"limit":CAPACITY_G,"reason":"Select items from a searched container."}
    if not _searched_source(source) or plan.is_empty():
        return preview
    var stock: Dictionary = remaining[source]
    var added_mass := 0
    var units := 0
    for id in plan:
        if not ITEMS.has(id) or not plan[id] is int:
            preview["reason"] = "Invalid item selection."
            return preview
        var count := int(plan[id])
        if count<=0 or count>int(stock.get(id,0)):
            preview["reason"] = "Selected quantity is no longer available."
            return preview
        if id==OBJECTIVE and (count!=1 or int(pack.get(OBJECTIVE,0))!=0):
            preview["reason"] = "Required records already carried or invalid."
            return preview
        added_mass += count*int(ITEMS[id]["grams"])
        units += count
    var limit := CAPACITY_G
    if not objective_carried() and not plan.has(OBJECTIVE):
        limit -= int(ITEMS[OBJECTIVE]["grams"])
    preview["units"] = units
    preview["grams"] = added_mass
    preview["projected"] = weight_g()+added_mass
    preview["sale_value"] = ECONOMY.salvage_value(plan)
    preview["limit"] = limit
    if int(preview["projected"])>limit:
        preview["reason"] = "Selection exceeds available mission capacity."
        return preview
    preview["valid"] = true
    preview["reason"] = ""
    return preview

func _apply_bulk(source: String,plan: Dictionary) -> int:
    var preview := bulk_preview(source,plan)
    if not bool(preview["valid"]):
        last_message = str(preview["reason"])
        return 0
    var stock: Dictionary = remaining[source]
    for id in plan:
        var count := int(plan[id])
        stock[id] = int(stock[id])-count
        if int(stock[id])==0:
            stock.erase(id)
        pack[id] = int(pack.get(id,0))+count
        _count_units(accounting_found,str(id),count)
    var units := int(preview["units"])
    last_message = "Packed %d items. %s remaining." % [units,"%.2f kg" % (float(CAPACITY_G-weight_g())/1000.0)]
    return units

func take_selected(source: String,plan: Dictionary) -> int:
    return _apply_bulk(source,plan)

func take_fitting(source: String) -> int:
    return _apply_bulk(source,fitting_plan(source))

func take_valuable(source: String) -> int:
    return _apply_bulk(source,valuable_plan(source))

func discard(id: String) -> bool:
    if phase!=Phase.ACTIVE or id==OBJECTIVE or int(pack.get(id,0))<=0:
        last_message = "Required records cannot be discarded." if id==OBJECTIVE else "Item unavailable."
        return false
    pack[id] = int(pack[id])-1
    if int(pack[id])==0:
        pack.erase(id)
    _count_units(accounting_discarded,id,1)
    # Discard destroys this unit; it is never returned to its source.
    last_message = "Discarded: "+str(ITEMS[id]["name"])
    return true

func consume(id: String,half: bool=false) -> bool:
    if phase!=Phase.ACTIVE or not ITEMS.has(id) or ITEMS[id]["behavior"]!="consumable" or int(pack.get(id,0))<=0:
        return false
    if half and not MEAL_HALVES.has(id):
        return false
    pack[id] = int(pack[id])-1
    if int(pack[id])==0:
        pack.erase(id)
    _count_units(accounting_used,id,1)
    if half:
        _count_units(pack,str(MEAL_HALVES[id]),1)
        _count_units(accounting_meal_halves,id,1)
    if id=="potable_water":
        _count_units(pack,"empty_bottle",1)
        _count_units(accounting_drink_returns,"empty_bottle",1)
    last_message = ("Ate half: " if half else "Used: ")+str(ITEMS[id]["name"])
    return true

# The last pack still obeys the 8 kg limit. Earlier physical deliveries
# count toward the cargo total, never toward the weight on the player.
static func delivery_manifest(carried: Dictionary,stored: Dictionary) -> Dictionary:
    var all := carried.duplicate()
    for id in stored:
        all[id] = int(all.get(id,0))+int(stored[id])
    return all

func returned_items() -> Dictionary:
    return delivery_manifest(recovered if phase==Phase.EXTRACTED else pack,accounting_stored)

func extract() -> bool:
    if phase!=Phase.ACTIVE or not objective_carried():
        last_message = "Recover the sealed service records before extracting."
        return false
    recovered = pack.duplicate(true)
    recovered_grams = weight_g()
    pack.clear()
    phase = Phase.EXTRACTED
    last_message = "Service records filed. Recovery report available."
    return true

func abandon() -> bool:
    if phase!=Phase.ACTIVE:
        return false
    accounting_lost = pack.duplicate(true)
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
