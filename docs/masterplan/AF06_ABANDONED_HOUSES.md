# Crossroads • Abandoned houses and gardens

All **30 residential plots** have playable houses. C07 retains its original assets, placement and grounds. The other 29 houses range from vacant homes to open shells. Open the main game with **Play Ashfall.cmd**. From the station, head north on the main road.

## The three original abandoned houses

| House | How to find it | What to look for | AF06 reference |
| --- | --- | --- | --- |
| S04 • Sunday bowls | West side of the south road, near (−31, 141) | Follow the wild hop through the green sash into Grandmother’s room. Examine the rain bowl beside the split chair. Three bowls remain in the dining room. | A15, A16, A43, A64 and original pages 83–87 |
| C05 • The clamped chair | Turn east onto Centre East Lane at Z 27. Look north near (32, 9). | A birch rises through the iron bed above a collapsed plinth. Follow the left passage to the rear workroom to examine the chair rail. | A19, A44, A57 and original pages 146–150 |
| N04 • The brick dust | Leave the main road going west at Z −50. Follow West Cart Track north, turn east at Z −184 and look north near (−65, −200). | The red gable vent lies in the weeds. Turn through the left passage to reach the aspens and examine the cup outlines on the middle cupboard shelf. | A20, A48 and original pages 107–111 |

Coordinates are approximate world X and Z in metres. Use the usual interact key (default **E**) for doors and the three optional keepsakes. These readings are free and take no pack space. Closing an entry blocks a pursuing patrol. The kitchen exit stays available to the player.

## Furniture and supplies

Accept an assignment at the field board or reception. Aim at a moving front or the mirror above a sink, then press **E**. The drawer, door or mirror slides aside before the ordinary inventory opens. Choose **Take 1** or drag the find into the pack. Close the panel to return to the room. Reduced motion opens the compartment immediately. The search sound can attract a nearby patrol.

| Plot | Kitchen | Hall or living area | Bedroom or workshop | Washroom |
| --- | --- | --- | --- | --- |
| S04 | Bowl dresser | Shoe cupboard | Shared wardrobe and bedside drawer beside the reading chair | Mirrored medicine cabinet |
| C05 | Kitchen safe | Boot bench box | Linen chest and joiner’s parts drawer | Washroom cabinet |
| N04 | Preserving cupboard | Tile setter’s box and drawer below the five cup marks | Bedroom wardrobe | First aid cabinet |

The town contains **186 searches**. The 26 later houses contribute 169. S04, C05 and N04 have five each. C07 keeps its original pantry and wardrobe. The assignment rolls occupied and empty compartments and places the service records among eligible containers. An empty compartment stays empty during the assignment. The player can leave supplies at the Records & Evidence desk with **Store 1** or **Store all**. Face that desk and choose **File & store** with the records in the pack to complete the trip. Reception supplies and storage at the station are separate from field loot.

## Shared scenes

Use the same source for each type of furniture. Change the placement, finish, missing panels, nearby clutter and surrounding vegetation for each location. The old C07 joinery is the source for the shared pantry and wardrobe. Its original game scene and search IDs stay in place.

| Need | Scene folder | Contents |
| --- | --- | --- |
| Plain household furniture | [household](../../scenes/props/household/) | 38 pieces, including the existing sinks, stove, seats, beds, bathroom pieces and damaged variants |
| Plain station furniture | [civic](../../scenes/props/civic/) | Seven pieces from the lobby, offices, archive, staff kitchen and washroom with no service or loot bindings |
| Existing fixtures | [props](../../scenes/props/) | Use the pedestal sink, cast iron radiator, notes and pen, and shop till directly from their existing scenes |
| Working furniture | [searchable](../../scenes/props/searchable/) | Nine presets instancing six of the household models |
| Room arrangements | [layouts](../../scenes/props/layouts/) | 30 measured house arrangements and five small public building sets |
| Garden and verge planting | [reclaimed](../../scenes/nature/reclaimed/) | Six tree forms, two climbers and nine ground covers or leaf patches |

For decoration drag a `.scn` into the room. Household pieces face local +Z. Place the centre of the footprint on the floor, wall pieces at their hanging point, and small props on a support. The kitchen tiles begin at worktop height. Put the washbasin at floor level against the wall. `Frame` contains the fixed mesh, `Contact` the physical shapes and `Slide` the moving front where fitted. The root records footprint and travel in metres. Raw furniture has no search target. The open bookshelf is always dressing.

### Adding a working container

1. Under a building root with a stable, unique name, create a direct child named `Storage`. Use one of the following **.tscn presets** as a child of that node. A loose preset in a gallery has no live search. Use the raw household scene when dressing a shelf or a broken cabinet.
2. Keep the default node name for the first instance of a role. Give repeats a permanent `instance_id` such as `upstairs`. A custom node name also supplies a suffix when that field is blank. Use a uniform building scale of one and resize just the preset to fit its space. Leave a clear approach and room for the drawer.
3. The expedition controller finds houses under `Houses` and other building roots in the group `field_loot_building` in the current level. Add the group to the node that directly owns `Storage`. An opted-in building needs at least one valid compartment. Register its shell, plot and walkable routes with the map before activating the site. Avoid binding the police station to field loot.
4. At runtime the controller registers each moving front once. The stock key combines building, role and optional instance ID. Keep these stable across releases. The ledger decides contents and empty slots. Use the existing inventory and record rules. Never copy supplies or service IDs onto the asset.

| Preset under `res://scenes/props/searchable/` | Shared scene under `res://scenes/props/household/` | Interaction |
| --- | --- | --- |
| `pantry.tscn` | `dresser.scn` | Kitchen cupboard |
| `wardrobe.tscn` | `wardrobe.scn` | Bedroom wardrobe |
| `bedside.tscn`, `linen.tscn`, `entry.tscn` | `chest.scn` | Upper drawer with a location-specific label |
| `work.tscn`, `sideboard.tscn` | `shelf_drawer.scn` | Lower drawer, including the C05 parts drawer and N04 sideboard |
| `bench.tscn` | `boot_bench.scn` | Under-seat box. Add the separate coat rail above it when needed |
| `wash.tscn` | `washbasin.scn` | Sliding mirror and medicine shelf |

[Storage catalog](../../scripts/levels/reclamation/storage_catalog.gd) selects the model by role. The three existing houses supply optional labels and first finds. [Container](../../scripts/levels/reclamation/container.gd) mounts the same hardware, collision face, travel and shelf for baked rooms and placed presets. Each copy owns its own motion and sample. The two damaged wardrobe fronts in C05 and S04's second bedroom remain scenery.

### Starting a building

Open a [layout](../../scenes/props/layouts/) by house ID or site name. These scenes are **furniture only**. They reference common assets and include no shell, lighting, patrol, plot or player. Never stack a layout on a furnished building. C07 is a reference arrangement. Keep its live implementation intact. The five public arrangements cover the general store, agricultural depot, motor workshop, utility station and equipment shed. Their plots remain reserved.

[Blueprints](../../tools/art/household/blueprints.json) and [plans](../../tools/art/reclamation/plans.gd) supply 678 measured furniture rows over 33 floors. Dimensions and offsets use centimetres from the rear left. [Schedule](../../tools/art/household/schedule.gd) maps the 31 kinds onto the kit, dividing long runs into modules. [Layouts](../../tools/art/household/layouts.gd) fits, orients and names the individual instances. Together the 35 layouts have 196 possible searches. The 186 residential searches join the field expedition. The ten public building examples remain in the layout library. Each garden uses its two scheduled plants as accents in the shared meadow and shrub layers.

[Collection](../../tools/art/household/collection.gd) extracts C07 furniture, the Crossroads cabinet and crate. [Damage](../../tools/art/household/damage.gd) keeps the split armchair and bare springs. [Fittings](../../tools/art/reclamation/fittings.gd) and [placement](../../tools/art/reclamation/placement.gd) fit the same sources into the 29 abandoned homes. Static surfaces are merged for rendering. Rebuild affected houses after changing a model. [Weather](../../tools/art/reclamation/weather.gd) keeps the wall finishes, water damage and exposed brick local to each building. [Traces](../../tools/art/reclamation/traces.gd) separates inspectable objects from supplies.

## Editing

The level instances all 30 properties under `Houses`. The 29 abandoned houses use compressed scenes. Their origins are the inside rear-left floor corners. The plot registry uses wall centres. In local space, +Z points towards the street. Keep both gate alignments when changing a plot. The public gravel ends at the front gate. The house owns its ramps, stair treads, paving, planting and fence.

Edit [plans.gd](../../tools/art/reclamation/plans.gd) for S04, C05 and N04. The builders beside it create damage, windows, hardware, furnishings, rubble, foliage, distant views and collision. The ceiling and indoor audio use the same exposure polygons. The stationary surfaces and patrol clearance grid are generated offline. The runtime [house controller](../../scripts/levels/reclamation/house.gd) attaches interactive doors. C07 supplies shared primitives and door behaviour. Keep the new material overrides local to these scenes.

### The 26 later houses

[Site data](../../tools/art/reclamation/village/sites.json) supplies the openings, access paths, damage and exact surveyed positions. [Village plans](../../tools/art/reclamation/village/plans.gd) pair these with the household furniture schedule by floor. C04 has an upstairs landing. W04 has an attic and a cellar. S05 has a return stair to its back garden. In N07, step inside the bedroom and close the inward opening door to reach the drawer behind it.

[Planting](../../tools/art/reclamation/village/planting.gd) uses the same meadow and shrub builders as N04. [Vines](../../tools/art/reclamation/village/vines.gd) follows the standing walls, window reveals, exposed masonry and rails. E01, E04 and W03 have saplings in the open rooms. [Garden](../../scripts/levels/reclamation/garden.gd) batches each foliage layer at load time. It instantiates the six shared tree forms with their own physical trunks and levels of detail. The patrol clearance bake uses the same trunk shapes.

[Village grade](../../scripts/terrain/village_grade.gd) cuts the existing ground mesh under the approaches and foundations. It also leaves an opening for the W04 cellar. After changing the grade or footprint, check the street approach, both gates, ground contacts and the cellar opening before rebuilding the field groves.

### Rebuild and check

Use Godot 4.7.2 from the project root. The checked-in scenes are playable without a bake.

```sh
godot --headless --path . --script res://tools/art/bake_household.gd
godot --headless --path . --script res://tools/art/bake_station_props.gd
godot --headless --path . --script res://tools/art/bake_room_sets.gd
godot --headless --path . --script res://tools/art/bake_yard_props.gd
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_building_kit.gd
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_storage_presets.gd
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_household_library.gd
godot --headless --path . --script res://tools/art/bake_reclamation.gd
godot --headless --path . --script res://tools/art/bake_village.gd
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_village_growth.gd
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_village.gd
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_household_storage.gd
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_reclamation.gd
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_reclamation_threat.gd
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_c07_pilot.gd
```

Append `-- divan` to the household bake to refresh one piece. Append `-- C05` to the house bake to rebuild just C05. Append `-- W04 E01` to the village bake or walk to limit it to those sites. The village walk uses a disposable profile and checks street and back gates, door movement, stairs, the real interaction ray and every new compartment. The growth test checks cover, grounded trunks, patrol routes and resource reuse. The library test loads each piece in an empty world. The building kit test checks shared sources, all template search rays and stock displays. The preset test uses two trial rooms and the real controls. The storage test walks the live rooms, takes the items through the inventory, files the service records and checks the resulting stash and next expedition. `-- --quick` skips contact shading for previews. Run a full bake for distribution. The movement tests use a temporary profile. The patrol test checks the front approach, interior, exit, closed door and rear escape.

To compare frames at fixed camera positions, run the following command with a graphics device. Append `--distance` after the output option to compare the distant mesh.

```sh
godot --path . --fixed-fps 60 --resolution 1920x1080 --script res://tools/art/capture_reclamation.gd -- --out=receipts/abandoned
```

## Field trees

The south road has remnants of pear orchards. Birch groups stretch past Centre East Lane and young aspens follow the west bank and northern cottages. The 88 groups contain 61 pears, 189 birches and 201 aspens beyond the private gardens. C07 and its grounds stay clear. Reloading a save keeps the trees in the same places.

[Planting](../../tools/art/reclamation/planting.gd) holds the positions, local seeds and clearance rules. [Nursery](../../tools/art/reclamation/nursery.gd) uses the house tree builder to make six shared variants. [Verge](../../tools/art/reclamation/verge.gd) lays out leaf litter, saplings and grass along the field edges. The six placeable tree scenes share their near and middle distance meshes with the groves. The scene lives under `LocalNature/FieldGroves`. The broader playtest vegetation switches are unchanged.

Rebuild the groves after editing the paths, terrain, plot locations or trees. For a field layout change using existing tree geometry, append `-- --field-only` to the grove bake. The test checks all the trunks on the actual terrain, road and plot clearances, story sites, collisions and the links between the three levels of detail.

```sh
godot --headless --path . --script res://tools/art/bake_groves.gd
godot --headless --path . --fixed-fps 60 --script res://tests/smoke_crossroads_groves.gd
```
