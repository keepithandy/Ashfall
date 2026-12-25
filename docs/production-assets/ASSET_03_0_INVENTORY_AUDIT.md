# ASSET-03.0 — Inventory Asset Audit & Reconstruction Priority

> **Historical inventory.** Paths and counts refer to the audited revision. The grid prototype has been retired. See the [current scene inventory](../../tests/reusable_scene_inventory.json) for reusable scenes.

Baseline: 958e733dd3ce24761d35a071722722d7d97b8a56 (main, after PR #116). Static audit only; no runtime or visual acceptance.

## Findings

- 115 registry IDs; 13 explicit 3D preview mappings; 102 fallback pictograms in the grid lab. Missing mapping does not prove absence of a model elsewhere.
- Four food scenes have authored packaging; batteries use an imported GLB; duct tape uses procedural mesh/shader; seven other mapped scenes use primitive meshes.
- Batteries already have a dedicated model; prioritize acceptance over redundant reconstruction.
- Grid previews use UPDATE_ALWAYS and fixed orthographic size 0.18; investigate caching and bounds-based framing before expanding 3D coverage.
- Live production placement and icon consumers not fully traced. Do not equate lab coverage with live coverage.
- Root AGENTS.md unavailable (404); ROADMAP.md governs priority per existing PICKUP_LAB_AUDIT.md.

| Category | IDs | Mapped | Fallback |
|---|---:|---:|---:|
| food | 28 | 5 | 23 |
| household | 14 | 0 | 14 |
| medical | 9 | 3 | 6 |
| utility | 14 | 5 | 9 |
| mechanical | 13 | 0 | 13 |
| objective | 1 | 0 | 1 |
| valuable | 9 | 0 | 9 |
| documents | 8 | 0 | 8 |
| clothing | 8 | 0 | 8 |
| rare | 11 | 0 | 11 |

## Proposed priority

1. ASSET-03.1: verify existing battery GLB, duct tape, food scenes; fix preview framing/caching only after measurement.
2. ASSET-03.2: water bottle family (sealed, empty, untreated, potable), saucepan and prepared meal representations; share geometry where appropriate.
3. ASSET-03.3: field dressing, gauze, medical tape, sterile dressing, medical scissors, antiseptic and first aid.
4. ASSET-03.4: sewing kit, fabric, tool kit, spare parts and repair tools.
5. ASSET-03.5: remaining packaged food, household, mechanical, clothing, valuables, documents and rare items, in gameplay-frequency order.

Acceptance: real-scale standalone scene, valid dependencies, distinguishable silhouette, grounded material, inventory and world screenshots, Godot import/runtime check, no registry or economy changes. Crafted states may share base meshes. No new loot or equipment behavior.

## Per-ID mapping register

Source: scripts/levels/crossroads_expedition_state.gd, scripts/prototypes/grid_inventory_playtest.gd, scripts/levels/crossroads_inventory_icons.gd. Icon key is declared override or category fallback, not a unique image guarantee.

| ID | Category | Crafted only | Lab scene | Icon key |
|---|---|---|---|---|
| half_beans | food | yes | unmapped | tin |
| half_soup | food | yes | unmapped | tin |
| half_noodles | food | yes | unmapped | pouch |
| half_stew | food | yes | unmapped | tin |
| half_meat_noodles | food | yes | unmapped | pouch |
| half_milk_cereal | food | yes | unmapped | carton |
| empty_bottle | household | no | unmapped | bottle |
| untreated_water | food | yes | unmapped | bottle |
| potable_water | food | yes | unmapped | bottle |
| prepared_meat_noodles | food | yes | unmapped | pouch |
| prepared_milk_cereal | food | yes | unmapped | carton |
| prepared_stew | food | yes | unmapped | tin |
| prepared_beans | food | yes | unmapped | tin |
| prepared_soup | food | yes | unmapped | tin |
| prepared_noodles | food | yes | unmapped | pouch |
| food_tin | food | no | unmapped | tin |
| water | food | no | scenes/prototypes/water_bottle.tscn | bottle |
| bandage | medical | no | scenes/prototypes/field_dressing.tscn | dressing |
| tool_kit | utility | no | unmapped | case |
| spare_parts | mechanical | no | unmapped | mechanical |
| seed_sack | household | no | unmapped | bag |
| wire_coil | mechanical | no | unmapped | wire |
| service_records | objective | no | unmapped | objective |
| canned_beans | food | no | scenes/food/canned_beans.tscn | tin |
| canned_soup | food | no | unmapped | tin |
| canned_meat | food | no | scenes/food/canned_meat.tscn | tin |
| crackers | food | no | unmapped | pouch |
| cereal | food | no | unmapped | carton |
| dried_fruit | food | no | unmapped | pouch |
| protein_bar | food | no | unmapped | pouch |
| powdered_milk | food | no | unmapped | carton |
| soda | food | no | unmapped | tin |
| juice | food | no | scenes/food/juice_carton.tscn | carton |
| instant_noodles | food | no | scenes/food/instant_noodles.tscn | pouch |
| emergency_rations | food | no | unmapped | pouch |
| gauze | medical | no | scenes/prototypes/gauze.tscn | dressing |
| antiseptic | medical | no | unmapped | bottle |
| painkillers | medical | no | unmapped | tablet |
| medical_tape | medical | no | scenes/prototypes/medical_tape.tscn | duct_tape |
| first_aid_kit | medical | no | unmapped | medical |
| disinfectant | medical | no | unmapped | bottle |
| sterile_dressing | medical | no | unmapped | dressing |
| medical_scissors | medical | no | unmapped | scissors |
| screwdriver | utility | no | unmapped | screwdriver |
| wrench | utility | no | unmapped | wrench |
| pliers | utility | no | unmapped | pliers |
| hammer | utility | no | unmapped | hammer |
| duct_tape | utility | no | scenes/prototypes/duct_tape.tscn | duct_tape |
| rope | utility | no | scenes/prototypes/rope.tscn | wire |
| batteries | utility | no | scenes/prototypes/batteries.tscn | battery |
| spare_flashlight | utility | no | scenes/prototypes/spare_flashlight.tscn | flashlight |
| lighter | utility | no | unmapped | lighter |
| matches | utility | no | scenes/prototypes/matches.tscn | matches |
| measuring_tape | utility | no | unmapped | duct_tape |
| electrical_wire | utility | no | unmapped | wire |
| spare_bulb | utility | no | unmapped | lightbulb |
| soap | household | no | unmapped | soap |
| towel | household | no | unmapped | blanket |
| cleaning_supplies | household | no | unmapped | bottle |
| sponge | household | no | unmapped | sponge |
| sewing_kit | household | no | unmapped | case |
| kitchen_utensils | household | no | unmapped | spoonfork |
| candle | household | no | unmapped | candle |
| blanket | household | no | unmapped | blanket |
| fabric | household | no | unmapped | blanket |
| cup | household | no | unmapped | cup |
| cutlery | household | no | unmapped | spoonfork |
| cookware | household | no | unmapped | pan |
| scrap_metal | mechanical | no | unmapped | metal |
| screws | mechanical | no | unmapped | screw |
| bolts | mechanical | no | unmapped | screw |
| copper_wire | mechanical | no | unmapped | wire |
| fuse | mechanical | no | unmapped | fuse |
| circuit_board | mechanical | no | unmapped | circuit_board |
| radio_components | mechanical | no | unmapped | circuit_board |
| bearing | mechanical | no | unmapped | bearing |
| gear | mechanical | no | unmapped | mechanical |
| switch | mechanical | no | unmapped | switchplate |
| electrical_connector | mechanical | no | unmapped | plug |
| wristwatch | valuable | no | unmapped | watch |
| jewelry | valuable | no | unmapped | ring |
| old_coins | valuable | no | unmapped | coins |
| collectible | valuable | no | unmapped | valuable |
| camera | valuable | no | unmapped | camera |
| binoculars | valuable | no | unmapped | binoculars |
| portable_radio | valuable | no | unmapped | radio |
| pocket_watch | valuable | no | unmapped | watch |
| silverware | valuable | no | unmapped | spoonfork |
| personal_letter | documents | no | unmapped | envelope |
| photograph | documents | no | unmapped | photo |
| identification_card | documents | no | unmapped | idcard |
| maintenance_record | documents | no | unmapped | notebook |
| notebook | documents | no | unmapped | notebook |
| local_map | documents | no | unmapped | map |
| receipt | documents | no | unmapped | receipt |
| journal | documents | no | unmapped | notebook |
| work_gloves | clothing | no | unmapped | glove |
| scarf | clothing | no | unmapped | blanket |
| jacket | clothing | no | unmapped | clothing |
| boots | clothing | no | unmapped | boots |
| protective_eyewear | clothing | no | unmapped | glasses |
| spare_backpack | clothing | no | unmapped | backpack |
| raincoat | clothing | no | unmapped | clothing |
| wool_socks | clothing | no | unmapped | sock |
| survey_meter | rare | no | unmapped | meter |
| sealed_trauma_pack | rare | no | unmapped | medical |
| industrial_sensor | rare | no | unmapped | meter |
| precision_caliper | rare | no | unmapped | caliper |
| handheld_receiver | rare | no | unmapped | radio |
| emergency_beacon | rare | no | unmapped | radio |
| sealed_power_cell | rare | no | unmapped | battery |
| optical_lens | rare | no | unmapped | bearing |
| calibration_module | rare | no | unmapped | circuit_board |
| archival_microfilm | rare | no | unmapped | bearing |
| collector_medallion | rare | no | unmapped | ring |
