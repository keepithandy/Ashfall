# AF02 RETURN / R12 — Ingredient and loot-source audit

Status: **source reconciliation draft; runtime and fallback implementation pending.** Audited PR #80 at `33bfedb2073c3e22c66a9984d8b63c9ad3a44a41` (14 December 2026 ET). R06/R07 must not depend on an unavailable ingredient.

## Scope and evidence

Read [catalog and live ledger](../../scripts/levels/crossroads_expedition_state.gd), [generator](../../scripts/levels/crossroads_loot.gd), [sites](../../scripts/levels/crossroads_expedition_sites.gd), [economy](../../scripts/levels/crossroads_economy.gd) and [building clearance](../CROSSROADS_BUILDING_CLEARANCE.md). The six outdoor caches remain; residential and shed source maps are empty. Legacy maps do not count as live. The generator can return empty stock, and eligibility is not a guaranteed roll. Fixed quantities shown are first-run values; later seeded runs may reduce a quantity but retain at least one of each authored ID. Reserve stock requires a prior durable return.

- 100 IDs; 41 Common, 30 Uncommon, 1 Objective, 15 Rare, 9 Very Rare, 4 Exceptional.
- 96 trade-classified, 3 consumable, 1 mission; facility parts can already be consumed by repairs.
- 8 fixed IDs; 67 contextual-roll eligible IDs; 3 reserve IDs (overlap contextual eligibility); 75 distinct IDs with a defined field or reserve source; 25 unplaced IDs (valuable, documents, clothing).
- Market sells three basic supplies to the player; a sale price is not a purchase route. No cookware or recipe ingredient purchase fallback except water.
- Source eligibility only: no Godot execution, actual cache visits, drop distribution measurement or recipe implementation in this audit.

## R06/R07 source gate

| Input | Current path | Proposed deterministic fallback (not implemented) |
| --- | --- | --- |
| Canned beans | General supply | One fixed unit at store_counter |
| Canned soup | General supply | One fixed unit at store_stock |
| Instant noodles | General supply | One fixed unit at store_stock |
| Water | Fixed store_counter; 22 CR purchase | Retain existing authored stock |
| Cookware | General supply / outdoor storage, uncommon roll | One fixed reusable saucepan at store_counter |
| Heat | No crafting station contract yet | Police kitchen heat source; prove access before requiring it; basic cooking must not require a rare repair roll |

Proposed implementation: merge a minimum authored quantity into live stock without overwriting a larger contextual roll or changing existing fixed IDs, objective, reserve authorization, weights, trade values, capacity, or payout. Apply the fallback only to the live expedition path; preserve deterministic legacy fixtures. The same caches can be revisited after failure with a zero-credit/zero-stash profile. No new building, currency or mandatory crafting. Avoid free station restocking and do not grant cookware on every craft. Validate the actual kitchen station and its utility assumptions before wiring recipes.

## Full ID register

Current uses appear before proposed R07–R10 candidates. Unlisted future uses are deferred; trade remains available only if the player has the item. The 25 unplaced IDs retain their definitions for saves and future authored locations; do not silently inject them into generic supply tables.

| ID | Rarity | Current use / proposed use | Fixed first-run source | Random eligible live sources | Reserve | Buy | Sell | Placement |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `food_tin` | Common | Consumable | store_counter ×3, store_stock ×2 | — | — | 15 CR | 7 CR | Source defined |
| `water` | Common | Consumable; R07 ingredient / R08 potable stock | store_counter ×2 | — | — | 22 CR | 10 CR | Source defined |
| `bandage` | Common | Consumable | store_stock ×3, equipment_stock ×1 | — | — | 25 CR | 12 CR | Source defined |
| `tool_kit` | Uncommon | Trade; R10 reusable tool candidate | workshop_tools ×1 | — | — | — | 55 CR | Source defined |
| `spare_parts` | Uncommon | Trade; Repair: station_water | depot_stock ×1, workshop_tools ×2 | — | — | — | 32 CR | Source defined |
| `seed_sack` | Common | Trade | depot_stock ×2 | — | — | — | 20 CR | Source defined |
| `wire_coil` | Uncommon | Trade; Repair: station_distribution | equipment_stock ×2 | — | — | — | 24 CR | Source defined |
| `service_records` | Objective | Mission | utility_records ×1 | — | — | — | — | Source defined |
| `canned_beans` | Common | Trade; R07 ingredient | — | store_counter, store_stock | — | — | 8 CR | Source defined |
| `canned_soup` | Common | Trade; R07 ingredient | — | store_counter, store_stock | — | — | 8 CR | Source defined |
| `canned_meat` | Uncommon | Trade | — | store_counter, store_stock | — | — | 14 CR | Source defined |
| `crackers` | Common | Trade | — | store_counter, store_stock | — | — | 6 CR | Source defined |
| `cereal` | Common | Trade | — | store_counter, store_stock | — | — | 9 CR | Source defined |
| `dried_fruit` | Uncommon | Trade | — | store_counter, store_stock | — | — | 12 CR | Source defined |
| `protein_bar` | Common | Trade | — | store_counter, store_stock | — | — | 7 CR | Source defined |
| `powdered_milk` | Uncommon | Trade | — | store_counter, store_stock | — | — | 15 CR | Source defined |
| `soda` | Common | Trade | — | store_counter, store_stock | — | — | 6 CR | Source defined |
| `juice` | Common | Trade | — | store_counter, store_stock | — | — | 7 CR | Source defined |
| `instant_noodles` | Common | Trade; R07 ingredient | — | store_counter, store_stock | — | — | 5 CR | Source defined |
| `emergency_rations` | Rare | Trade | — | store_counter, store_stock | — | — | 36 CR | Source defined |
| `gauze` | Common | Trade; R09 material | — | store_counter, store_stock | — | — | 8 CR | Source defined |
| `antiseptic` | Uncommon | Trade; R09 material candidate | — | store_counter, store_stock | — | — | 19 CR | Source defined |
| `painkillers` | Rare | Trade | — | store_counter, store_stock | — | — | 26 CR | Source defined |
| `medical_tape` | Common | Trade; R09 material | — | store_counter, store_stock | — | — | 9 CR | Source defined |
| `first_aid_kit` | Rare | Trade | — | store_counter, store_stock | — | — | 48 CR | Source defined |
| `disinfectant` | Uncommon | Trade | — | store_counter, store_stock | — | — | 14 CR | Source defined |
| `sterile_dressing` | Uncommon | Trade; R09 treatment candidate | — | store_counter, store_stock | — | — | 16 CR | Source defined |
| `medical_scissors` | Uncommon | Trade; R09 reusable tool | — | store_counter, store_stock | — | — | 18 CR | Source defined |
| `screwdriver` | Common | Trade; R10 tool candidate | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 9 CR | Source defined |
| `wrench` | Uncommon | Trade; R10 tool candidate | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 15 CR | Source defined |
| `pliers` | Uncommon | Trade; R10 tool candidate | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 14 CR | Source defined |
| `hammer` | Uncommon | Trade | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 18 CR | Source defined |
| `duct_tape` | Common | Trade; Repair: station_water; R10 material candidate | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 12 CR | Source defined |
| `rope` | Uncommon | Trade | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 17 CR | Source defined |
| `batteries` | Uncommon | Trade; R10 charge candidate | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 18 CR | Source defined |
| `spare_flashlight` | Rare | Trade; R10 equipment candidate | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 28 CR | Source defined |
| `lighter` | Common | Trade | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 9 CR | Source defined |
| `matches` | Common | Trade | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 5 CR | Source defined |
| `measuring_tape` | Common | Trade | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 12 CR | Source defined |
| `electrical_wire` | Uncommon | Trade; Repair: station_task_lamp | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 18 CR | Source defined |
| `spare_bulb` | Common | Trade; Repair: station_task_lamp | — | store_counter, store_stock, depot_stock, workshop_tools, equipment_stock | — | — | 10 CR | Source defined |
| `soap` | Common | Trade | — | store_counter, store_stock, depot_stock | — | — | 5 CR | Source defined |
| `towel` | Common | Trade | — | store_counter, store_stock, depot_stock | — | — | 6 CR | Source defined |
| `cleaning_supplies` | Common | Trade | — | store_counter, store_stock, depot_stock | — | — | 9 CR | Source defined |
| `sponge` | Common | Trade | — | store_counter, store_stock, depot_stock | — | — | 3 CR | Source defined |
| `sewing_kit` | Uncommon | Trade; R10 reusable tool candidate | — | store_counter, store_stock, depot_stock | — | — | 14 CR | Source defined |
| `kitchen_utensils` | Common | Trade | — | store_counter, store_stock, depot_stock | — | — | 8 CR | Source defined |
| `candle` | Common | Trade | — | store_counter, store_stock, depot_stock | — | — | 6 CR | Source defined |
| `blanket` | Uncommon | Trade | — | store_counter, store_stock, depot_stock | — | — | 22 CR | Source defined |
| `fabric` | Common | Trade; R10 material candidate | — | store_counter, store_stock, depot_stock | — | — | 9 CR | Source defined |
| `cup` | Common | Trade; R08 container candidate | — | store_counter, store_stock, depot_stock | — | — | 7 CR | Source defined |
| `cutlery` | Common | Trade | — | store_counter, store_stock, depot_stock | — | — | 9 CR | Source defined |
| `cookware` | Uncommon | Trade; R07 reusable tool | — | store_counter, store_stock, depot_stock | — | — | 19 CR | Source defined |
| `scrap_metal` | Common | Trade | — | depot_stock, workshop_tools, equipment_stock | — | — | 10 CR | Source defined |
| `screws` | Common | Trade | — | depot_stock, workshop_tools, equipment_stock | — | — | 6 CR | Source defined |
| `bolts` | Common | Trade | — | depot_stock, workshop_tools, equipment_stock | — | — | 10 CR | Source defined |
| `copper_wire` | Uncommon | Trade | — | depot_stock, workshop_tools, equipment_stock | — | — | 22 CR | Source defined |
| `fuse` | Uncommon | Trade; Repair: station_distribution | — | depot_stock, workshop_tools, equipment_stock | — | — | 14 CR | Source defined |
| `circuit_board` | Rare | Trade | — | depot_stock, workshop_tools, equipment_stock | Post-return reserve ×1 | — | 30 CR | Source defined |
| `radio_components` | Rare | Trade | — | depot_stock, workshop_tools, equipment_stock | Post-return reserve ×1 | — | 35 CR | Source defined |
| `bearing` | Uncommon | Trade | — | depot_stock, workshop_tools, equipment_stock | Post-return reserve ×1 | — | 17 CR | Source defined |
| `gear` | Uncommon | Trade | — | depot_stock, workshop_tools, equipment_stock | — | — | 19 CR | Source defined |
| `switch` | Common | Trade | — | depot_stock, workshop_tools, equipment_stock | — | — | 11 CR | Source defined |
| `electrical_connector` | Common | Trade | — | depot_stock, workshop_tools, equipment_stock | — | — | 8 CR | Source defined |
| `wristwatch` | Rare | Trade | — | — | — | — | 48 CR | Deferred placement |
| `jewelry` | Very Rare | Trade | — | — | — | — | 85 CR | Deferred placement |
| `old_coins` | Rare | Trade | — | — | — | — | 55 CR | Deferred placement |
| `collectible` | Rare | Trade | — | — | — | — | 42 CR | Deferred placement |
| `camera` | Very Rare | Trade | — | — | — | — | 90 CR | Deferred placement |
| `binoculars` | Rare | Trade | — | — | — | — | 65 CR | Deferred placement |
| `portable_radio` | Rare | Trade | — | — | — | — | 70 CR | Deferred placement |
| `pocket_watch` | Very Rare | Trade | — | — | — | — | 110 CR | Deferred placement |
| `silverware` | Rare | Trade | — | — | — | — | 65 CR | Deferred placement |
| `personal_letter` | Common | Trade | — | — | — | — | 5 CR | Deferred placement |
| `photograph` | Common | Trade | — | — | — | — | 4 CR | Deferred placement |
| `identification_card` | Uncommon | Trade | — | — | — | — | 8 CR | Deferred placement |
| `maintenance_record` | Uncommon | Trade | — | — | — | — | 12 CR | Deferred placement |
| `notebook` | Common | Trade | — | — | — | — | 7 CR | Deferred placement |
| `local_map` | Uncommon | Trade | — | — | — | — | 22 CR | Deferred placement |
| `receipt` | Common | Trade | — | — | — | — | 2 CR | Deferred placement |
| `journal` | Rare | Trade | — | — | — | — | 28 CR | Deferred placement |
| `work_gloves` | Common | Trade | — | — | — | — | 12 CR | Deferred placement |
| `scarf` | Common | Trade | — | — | — | — | 10 CR | Deferred placement |
| `jacket` | Uncommon | Trade | — | — | — | — | 27 CR | Deferred placement |
| `boots` | Uncommon | Trade | — | — | — | — | 35 CR | Deferred placement |
| `protective_eyewear` | Uncommon | Trade | — | — | — | — | 17 CR | Deferred placement |
| `spare_backpack` | Rare | Trade | — | — | — | — | 48 CR | Deferred placement |
| `raincoat` | Uncommon | Trade | — | — | — | — | 22 CR | Deferred placement |
| `wool_socks` | Common | Trade | — | — | — | — | 7 CR | Deferred placement |
| `survey_meter` | Very Rare | Trade | — | equipment_stock | — | — | 140 CR | Source defined |
| `sealed_trauma_pack` | Very Rare | Trade | — | equipment_stock | — | — | 125 CR | Source defined |
| `industrial_sensor` | Very Rare | Trade | — | equipment_stock | — | — | 92 CR | Source defined |
| `precision_caliper` | Rare | Trade | — | equipment_stock | — | — | 78 CR | Source defined |
| `handheld_receiver` | Exceptional | Trade | — | equipment_stock | — | — | 180 CR | Source defined |
| `emergency_beacon` | Exceptional | Trade | — | equipment_stock | — | — | 165 CR | Source defined |
| `sealed_power_cell` | Very Rare | Trade | — | equipment_stock | — | — | 120 CR | Source defined |
| `optical_lens` | Very Rare | Trade | — | equipment_stock | — | — | 105 CR | Source defined |
| `calibration_module` | Exceptional | Trade | — | equipment_stock | — | — | 155 CR | Source defined |
| `archival_microfilm` | Very Rare | Trade | — | equipment_stock | — | — | 95 CR | Source defined |
| `collector_medallion` | Exceptional | Trade | — | equipment_stock | — | — | 185 CR | Source defined |

## Required proof before recipe promotion

1. Catalog coverage: all IDs have a classification; no unknown ingredients/tools/outputs; every mandatory input has a deterministic accessible source or reusable station tool.
2. Seed-independent fallback: zero-stock fixture, first and later live runs, empty contextual rolls, repeated runs, no duplicate addition; six original case IDs and objective remain intact.
3. Physical route: packaged Windows candidate, zero stash/credits, locate required caches without coaching, return, access heat, cook, cancel and retry; verify cookware retained and water consumed only as specified.
4. Durable craft: missing/locked/staged inputs, capacity and failed writes leave stock unchanged; successful output persists once; reconcile ledger and restart.
5. Economy: compare repeat recovery and sale against records-only baseline; no hidden bonus or mandatory rare roll. Do not declare R12 accepted until actual routes and fallback are proven.

## Handoff

Next: R06/R07 transaction contract and first cooking slice, using this audit as a constraint. R08–R11 source and station decisions remain provisional. AF01 E04/E05 human acceptance and R01–R05 Windows player observation remain open.

## R08 source addendum

The historical 100-ID register above predates the three prepared meals and three water/container IDs (106 live catalog entries). R07 implemented the cooking minima; R08 extends them with an empty bottle in store stock, duct tape in the workshop case and a fuse in the equipment case. Existing wire coils and spare parts support the distribution/pump installation recipes. These are live minimums, not additive grants, and legacy deterministic fixtures remain unchanged. Empty bottles also participate in contextual household loot; untreated and potable bottles are recipe-only. Physical routes and full updated source audit remain R12 acceptance work.

## R07.3.1 food behavior addendum

Six existing catalog IDs changed from trade-only to direct consumables: canned_beans, canned_soup, canned_meat, cereal, soda, emergency_rations. The earlier source table is historical; all source categories, weights, rarity and trade values stay unchanged. Canned ingredients still support cooking; powdered milk and dry noodles are preparation-only. Current live catalog remains 107 IDs. No source additions in this increment.

## R07.3.2 source addendum

Two craft-only meal IDs (prepared_meat_noodles, prepared_milk_cereal) bring the live catalog to 109 entries. Existing contextual food sources supply canned meat, cereal and powdered milk; guaranteed basic cooking supplies and water remain unchanged. Optional recipes do not require new guaranteed loot. No random finished meals, new trade-stock sources or price changes to existing items.

## R07.3.3 portion addendum

Six half-meal IDs are produced only by consuming half of a full meal. They are craft-only for random loot exclusion, have no recipe or authored case source, and are transferable in the existing inventory. Catalog now 115 IDs; unchanged raw ingredient sources. Full R12 live audit still pending.
