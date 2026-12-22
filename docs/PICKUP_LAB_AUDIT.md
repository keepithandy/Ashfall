# Pickup laboratory audit

The permanent laboratory is a catalog exploration scene, not an implementation of production loot, crafting, saves or equipment. ROADMAP.md governs priority and acceptance.

## Sources reviewed

- `ROADMAP.md`: AF02 RETURN covers food, water, medical supplies, equipment maintenance, crafting and optional sources. Additional FAP food art is deferred until closeout.
- `docs/production/AF02_R12_CURRENT_SOURCES.md`: source and production-chain inventory for the 115-ID live catalog; it does not certify an in-world walk.
- `docs/CROSSROADS_PRODUCTION_BACKLOG.md`: inventory work includes condition, equipment slots, physical drops, packs and discovery history. These are feature categories, not an enumerated list of new items.
- `docs/ASHFALL_DECORATIVE_WORLD_PROP_BACKLOG.md`: decorative objects explicitly are not loot and are excluded from pickup conversion.
- `scripts/levels/crossroads_expedition_state.gd`: current item identifiers, category, description, weight and behavior are authoritative for this lab.

## Scope and status

The lab creates one pickup per current registry entry automatically. It uses the beans, meat, noodles and juice scenes directly. The water bottle, field dressing and duct tape are simple prototypes. Entries without models use temporary 2D inventory pictograms. Some entries represent crafted outputs, mission items or trade-only stock; their appearance in this lab does not imply an approved production spawn or use action. Item footprints are provisional. Unspecified future roadmap categories are not invented as specific items. The laboratory does not implement crafting, item use, equipment, save persistence, or production source placement.

The Utility table and inventory preview both use [Sealed batteries](../scenes/prototypes/batteries.tscn). The four AA cells form a single 120 g pack that occupies one slot. In Crossroads, the station maintenance counter consumes one recovered pack to restore flashlight charge.

The [spare flashlight](../scenes/prototypes/spare_flashlight.tscn) shares one model between the Utility table and the 1×2 inventory preview. It weighs 270 g and can be recovered for trade. The [equipped flashlight](../scenes/equipment/flashlight.tscn) handles the beam and battery charge separately.

The [box of matches](../scenes/prototypes/matches.tscn) sits partly open on the Utility table. Its 40 wooden matches form one 20 g trade item that occupies a single slot. The inventory centers the box and uses a closer view for its small footprint.

The source audit enumerates the following IDs (refer to the source for their individual source and crafting status):

- `antiseptic`
- `archival_microfilm`
- `bandage`
- `batteries`
- `bearing`
- `binoculars`
- `blanket`
- `bolts`
- `boots`
- `calibration_module`
- `camera`
- `candle`
- `canned_beans`
- `canned_meat`
- `canned_soup`
- `cereal`
- `circuit_board`
- `cleaning_supplies`
- `collectible`
- `collector_medallion`
- `cookware`
- `copper_wire`
- `crackers`
- `cup`
- `cutlery`
- `disinfectant`
- `dried_fruit`
- `duct_tape`
- `electrical_connector`
- `electrical_wire`
- `emergency_beacon`
- `emergency_rations`
- `empty_bottle`
- `fabric`
- `first_aid_kit`
- `food_tin`
- `fuse`
- `gauze`
- `gear`
- `half_beans`
- `half_meat_noodles`
- `half_milk_cereal`
- `half_noodles`
- `half_soup`
- `half_stew`
- `hammer`
- `handheld_receiver`
- `identification_card`
- `industrial_sensor`
- `instant_noodles`
- `jacket`
- `jewelry`
- `journal`
- `juice`
- `kitchen_utensils`
- `lighter`
- `local_map`
- `maintenance_record`
- `matches`
- `measuring_tape`
- `medical_scissors`
- `medical_tape`
- `notebook`
- `old_coins`
- `optical_lens`
- `painkillers`
- `personal_letter`
- `photograph`
- `pliers`
- `pocket_watch`
- `portable_radio`
- `potable_water`
- `powdered_milk`
- `precision_caliper`
- `prepared_beans`
- `prepared_meat_noodles`
- `prepared_milk_cereal`
- `prepared_noodles`
- `prepared_soup`
- `prepared_stew`
- `protective_eyewear`
- `protein_bar`
- `radio_components`
- `raincoat`
- `receipt`
- `rope`
- `scarf`
- `scrap_metal`
- `screwdriver`
- `screws`
- `sealed_power_cell`
- `sealed_trauma_pack`
- `seed_sack`
- `service_records`
- `sewing_kit`
- `silverware`
- `soap`
- `soda`
- `spare_backpack`
- `spare_bulb`
- `spare_flashlight`
- `spare_parts`
- `sponge`
- `sterile_dressing`
- `survey_meter`
- `switch`
- `tool_kit`
- `towel`
- `untreated_water`
- `water`
- `wire_coil`
- `wool_socks`
- `work_gloves`
- `wrench`
- `wristwatch`

