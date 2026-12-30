# Verbove · Вербове

Verbove is the playable village. Crossroads remains available for house, movement and equipment tests. Choose the location above **New Game** or press **F2** on the menu. **Load Game** follows the selected location.

| Entry | Result |
| --- | --- |
| `Play Ashfall.cmd`, `Play Verbove.cmd` or F5 | Verbove, starting by the market green |
| `Open Verbove Post Lab.cmd` | Temporary village session with the Barley Rise aerial camera |
| `Play Crossroads Lab.cmd` or `-- --crossroads --desk-playtest` | Crossroads test range with the reception loadout |
| `Play Ashfall.cmd --campaign` or `-- --campaign` | Original Crossroads campaign and saves |

A built Windows copy needs its companion **Ashfall.pck** beside the executable. The **Verbove Playtest** export preset includes the developer tools. Ordinary releases keep the village grade without the editing interface. Existing Crossroads campaign and desk slots are separate from the `verbove_` save selection and snapshots.

## First walk

1. Start at the shelter on the market green. The grocery is to the east. The church and its overgrown cemetery stand across the green to the north.
2. Press **M** and choose **D** for the police station. Close the map to follow the bearing. At reception, use **E** on the paperwork and accept a briefing. One patroller is active during an expedition. Vehicles are disabled.
3. Try **C** for the mill shop and follow Rye Lane into the west fields. On the other bank, follow Pear Lane past the fruit rows to Barley Rise. The loop roads leave more than one way back.
4. At the water tower **J**, use **E** to take the ladder and the movement keys to climb or descend. Releasing the movement keys holds position. Continue onto the roof, or use the ladder from above for the return.

## Map and preview

The paper map uses the same height survey and parcel outlines as the world. Drag to pan, turn the wheel to zoom, press **Home** to locate the player, **0** to see the whole sheet and **L** to hide or show labels. Right-click clears the temporary bearing. The left stick and shoulder buttons also pan and zoom. Enter or A places a centre marker.

At higher zoom a field shows its number, then its name. Hovering shows the crop and area where space allows. The small rings are entrances. Click a ring for the gate or place a precise pin inside a field. House pins lead to the gate. Field numbers follow the register in `tools/verbove/fields.py`.

Use **F4** at any time outside a modal screen. Select **Mill fields / Aerial** or **Barley rise / Aerial**, then **H** to hide the controls. The player stays where they were. The survey cameras temporarily extend visible tree range and reduce haze. Return to the player view or close the lab to restore the normal range. See the [Post Lab guide](POST_LAB.md).

## The field buildings

Follow the small brown roof marks on **M**. Zoom in for building names and click a roof to pin its doorway. All twelve structures have walk-in ground floors. The open doors are fixed in place and the broken lofts are overhead scenery. Loose tools and containers are scenery, so the search ledger stays at 419 locations.

| Lane | Nearby field | Look for |
| --- | --- | --- |
| Meadow Lane | 09 Long stubble | Threshing barn with a failing loft between two grain fields |
| Old Sled Way | 13 Lower rye | Broken brick byre with feeding racks and a small milk room |
| Ridge Way | 17 North orchard | Hipped thatched barn behind woven fences |
| Barley Road | 35 Barley rise and 32 Pear orchard | Hay barn and slatted pear store |
| Rye Lane | 07 Wagon meadow and 08 Rye bank | Harness shed near the mill and a separate sickle shed |
| Elm Road | 19 Bee pasture | Bee shed on the Distant terraces side of the lane |
| Ferry Track | 27 Lower chalk | Half-roofed chalk shed |
| Hay Lane | 40 Birch hollow | Lean-to tool shed |
| Ridge Way | 23 Old hop yard | Ventilated hop store |

**F4** adds six field views after West hay. Try Long Stubble barn, Sled Way byre, Orchard barn, Barley hay barn, Harness shed or Byre / Interior. **Wet surfaces** controls the damp ground, exposed metal and darkening around timber footings.

## Editing the layout

The world spans 1,400 × 1,500 m with a 701 × 751 contact grid. X runs east and Z south. Elevation is in metres. A cosmetic landscape beyond the boundary continues the valley. It has no walkable routes.

* `tools/verbove/plan.py` defines streets, bridges, the creek, civic sites and the 60 home locations. The housing pass adapts 30 measured house plans to their own independent scenes, garden orientations and wear. The source Crossroads houses stay in place.
* `compile_plan.py` fits the elevation and writes road, gate and building placements. `survey.gd` installs the binary grid. `verbove_relief.gd` and `land.gd` expose it to the walking controller, stream, footsteps and map.
* Edit **BLOCKS** in `fields.py` to move stakes or change the row bearing and end bends. Keep an interior seed on the intended bank. Stakes can extend beyond the road so the survey clips them against the actual verge. It subtracts the floodplain, other fields, reserves and building sites, then validates the result. Keep entry order stable for the displayed field IDs. A new field count requires updating the map legend and the survey test.
* `verbove_cropland.gd` indexes the outlines. `atlas.gd` rasterizes street distances and crop classes. The ground shader uses the local row coordinate and signed edge distance. Cover, hedges, fruit tree rows, straw stacks and the map all consume this shared survey.
* `scripts/terrain/verbove_farmsteads.gd` places the outbuildings. Each entry stores its field, footprint, local +Z door, angle in degrees and approach from the lane. `bake_farmsteads.gd` packs the structure and collision. `field_scatter.gd` contributes tools, plants and debris to the streamed detail bake. After relocating a building, rebuild the atlas, terrain, ground cover, woods, farmsteads and details, then check the preview coordinates and walking tests.
* `bake_public.gd` handles the civic structures, `bake_streets.gd` the public furniture, `bake_woods.gd` the larger vegetation and hay, and `bake_details.gd` the streamed clutter. Change those sources before replacing their generated scenes.

## Rebuild from the checkout

Playing does not require Python. For a full layout rebuild use Python 3.11 or later with NumPy and Shapely 2, plus Godot 4.7.2 stable. Run from the project root with `GODOT_EXE` set to the console binary. The scripts replace generated Verbove data. Save any hand edits to these resources first.

```powershell
$grade = Join-Path $env:TEMP 'ashfall-verbove.bin'
python tools/verbove/plan.py $grade
python tools/verbove/fields.py $grade
& $env:GODOT_EXE --headless --editor --import --path .
& $env:GODOT_EXE --headless --path . --script res://tools/verbove/survey.gd -- install $grade
foreach ($task in 'atlas','bake_terrain','bake_cover','bake_map','bake_river') {
    & $env:GODOT_EXE --headless --path . --script "res://tools/verbove/$task.gd"
    if ($LASTEXITCODE) { throw "$task failed" }
}
& $env:GODOT_EXE --headless --path . --script res://tools/art/bake_village.gd -- --verbove
foreach ($task in 'bake_public','bake_streets','bake_woods','bake_farmsteads','bake_details') {
    & $env:GODOT_EXE --headless --path . --script "res://tools/verbove/$task.gd"
    if ($LASTEXITCODE) { throw "$task failed" }
}
& $env:GODOT_EXE --headless --path . --script res://tools/verbove/clutter/bake.gd -- --map-only
```

For a field-only change on the same survey, rebuild the field data, atlas, terrain, cover, map, street furniture, woods and details. The approach to each farm reserves a 4.5 m wide passage from the route to 6.25 m past the gate. The street and woods generators keep poles, trunks and haystacks clear of it. To inspect without installing, run `python tools/verbove/fields.py $grade --review $env:TEMP/verbove-fields.json` after creating the grade. This outputs named polygons, approaches, gates and row polylines.

## Verification

```powershell
& $env:GODOT_EXE --headless --path . --script res://tests/smoke_clutter.gd
& $env:GODOT_EXE --headless --path . --script res://tests/smoke_verbove_startup.gd
& $env:GODOT_EXE --headless --fixed-fps 60 --path . --script res://tests/smoke_verbove.gd -- --verbove
& $env:GODOT_EXE --headless --fixed-fps 60 --path . --script res://tests/smoke_verbove_ladder.gd -- --verbove
& $env:GODOT_EXE --headless --fixed-fps 60 --path . --script res://tests/smoke_post_lab.gd -- --desk-playtest
```

The village checks use temporary progress. They compare the terrain mask with field rows, measure road support, check all home gates, drive the controller through the 40 farm gates, all 12 farm buildings in both directions, public entrances and bridges, test map input and preview restoration, and exercise patrol circuits. For visual changes, also check the [reference notes](VERBOVE_REFERENCES.md) and inspect the result from street level in the Compatibility renderer.
