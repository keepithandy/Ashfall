# Ashfall · Ground clutter

Edit [nature and ground clutter in Blender](../../../dev/blender/ground_clutter/) with the packed Blender library, individual GLBs and a labeled preview.

## Place a group

In Godot, drag a `.scn` from `res://scenes/props/ground_clutter/` into a level. Every asset works outside Verbove. The separate placement layer in `res://scenes/levels/verbove_clutter.scn` belongs to that map.

Place the root at ground height. Local **+Y** points up and **+Z** usually faces the spill. Rotate the root around Y. Keep the scale uniform. The groups use metres and a floor pivot. On slopes align the root to the surface normal.

Each group is scenery. A player can pass through it. A visible tin, tool or bottle does not become a pickup. Use a separate gameplay object for loot or a blocking prop.

## Inspector controls

| Control | Effect |
| --- | --- |
| Wear pattern | Choose a number from 0 to 99 to shift rust, stains and grain. |
| Weathering | Vary oxidation and surface wear from 0 to 1. |
| Dampness | Darken damp material and soften roughness from 0 to 1. |
| Ground marks | Hide the soil patch and contact shading when placing on hard floors. |
| Loose litter | Hide the extra leaf and chip layer. |
| Low growth | Hide the separate weed layer. Plants integral to a pot or brush pile stay with the prop. |

Changes apply only to the selected root. The groups share underlying meshes and textures. The wider grass depression and terrain palette are specific to Verbove.

## Scene index

| Scene | Group | Setting |
| --- | --- | --- |
| [pantry_spill.scn](pantry_spill.scn) | Pantry spill | Yard |
| [kitchen_step.scn](kitchen_step.scn) | Kitchen step | Yard |
| [wash_day.scn](wash_day.scn) | Wash day | Yard |
| [fallen_chair.scn](fallen_chair.scn) | Fallen chair | Yard |
| [rain_barrel.scn](rain_barrel.scn) | Rain barrel | Yard |
| [bin_spill.scn](bin_spill.scn) | Split refuse bin | Yard |
| [garden_pots.scn](garden_pots.scn) | Garden pots | Orchard |
| [apple_crate.scn](apple_crate.scn) | Bruised windfalls | Orchard |
| [milk_round.scn](milk_round.scn) | Last milk round | Farm |
| [field_tools.scn](field_tools.scn) | Abandoned tools | Farm |
| [broken_hurdle.scn](broken_hurdle.scn) | Broken hurdle | Farm |
| [roof_sheets.scn](roof_sheets.scn) | Torn roofing | Farm |
| [tool_chest.scn](tool_chest.scn) | Open tool chest | Workshop |
| [fuel_stain.scn](fuel_stain.scn) | Fuel stain | Workshop |
| [brick_fall.scn](brick_fall.scn) | Crumbled brickwork | Ruin |
| [stove_ash.scn](stove_ash.scn) | Stove sweepings | Ruin |
| [newspapers.scn](newspapers.scn) | Wet newspapers | Verge |
| [bottle_cache.scn](bottle_cache.scn) | Roadside bottles | Verge |
| [cold_fire.scn](cold_fire.scn) | Cold campfire | Woods |
| [birch_fall.scn](birch_fall.scn) | Birch windfall | Woods |
| [leaf_drift.scn](leaf_drift.scn) | Leaf drift | Woods |
| [rotting_logs.scn](rotting_logs.scn) | Forgotten firewood | Woods |
| [flood_line.scn](flood_line.scn) | Flood line | River |
| [bank_stones.scn](bank_stones.scn) | Mossy bank | River |
| [crate_stack.scn](crate_stack.scn) | Market returns | Verge |
| [kitchen_cabinet.scn](kitchen_cabinet.scn) | Broken cupboard | Yard |
| [drum_dump.scn](drum_dump.scn) | Leaking drums | Workshop |
| [brush_heap.scn](brush_heap.scn) | Dead bracken | Woods |
| [paper_trail.scn](paper_trail.scn) | Lost notices | Scatter |
| [pottery_scatter.scn](pottery_scatter.scn) | Shattered clay | Scatter |
| [gutter_leaves.scn](gutter_leaves.scn) | Gutter leaves | Scatter |
| [mossy_rubble.scn](mossy_rubble.scn) | Moss and rubble | Scatter |

See [SOURCES.md](SOURCES.md) for the scans and credits.

## Rebuild Verbove

The composition recipes are in `tools/verbove/clutter/groups.gd`. The placement rules and seed are in `layout.gd`. The level binds the leaf texture and grass pressure map through `scripts/verbove/ground_clutter.gd`. Runtime batches read the baked group transforms and share meshes. No placement logic runs while the player moves.

Run these commands from the project root after the source files have imported. Rebuilding overwrites generated scenes. Give hand-edited variants a new filename.

```sh
godot --headless --path . --script res://tools/verbove/clutter/bake.gd
godot --headless --path . --script res://tests/smoke_clutter.gd
```

Append `-- --map-only` to update placements, `-- --library-only` to rebuild just the models or `-- --keep-stock` to reuse processed scan meshes. After changing a group’s footprint, regenerate placements to refresh clearances and the grass mask.

The terrain shader keeps the existing autumn, rain, verge and road-wear controls. The map uses one 8-bit grass mask at two samples per metre. Each camera cell is 28 metres across. The nearest five by five cells supply visible batches, and survey views at 105 metres or higher unload them.
