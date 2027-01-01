# Verbove · Вербове

Verbove is the playable village. Crossroads remains available for house, movement and equipment tests. Choose the location above **New Game** or press **F2** on the menu. **Load Game** follows the selected location.

| Entry | Result |
| --- | --- |
| `Play Ashfall.cmd`, `Play Verbove.cmd` or F5 | Verbove, starting by the market green |
| `Play Verbove Storm.cmd` | Temporary session at the market, with a storm building over six seconds |
| `Play Verbove Dawn.cmd` | Watch the morning fog gather and burn off in about a minute |
| `Play Verbove Dusk.cmd` | Watch the sun set and the moon light the river mist from Bell Bridge |
| `Play Verbove Stealth.cmd` | Temporary market road practice with one non-damaging patrol |
| `Open Verbove Post Lab.cmd` | Temporary village session with the Barley Rise aerial camera |
| `Play Crossroads Lab.cmd` or `-- --crossroads --desk-playtest` | Crossroads test range with the reception loadout |
| `Play Ashfall.cmd --campaign` or `-- --campaign` | Original Crossroads campaign and saves |

A built Windows copy needs its companion **Ashfall.pck** beside the executable. The **Verbove Playtest** export preset includes the developer tools. Ordinary releases keep the village grade without the editing interface. Existing Crossroads campaign and desk slots are separate from the `verbove_` save selection and snapshots.

## First walk

1. Start at the shelter on the market green. The grocery is to the east. The church and its overgrown cemetery stand across the green to the north.
2. Press **M** and choose **D** for the police station. Close the map to follow the bearing. At reception, use **E** on the paperwork and accept a briefing. One patroller is active during an expedition. Vehicles are disabled.
3. Try **C** for the mill shop and follow Rye Lane into the west fields. On the other bank, follow Pear Lane past the fruit rows to Barley Rise. The loop roads leave more than one way back.
4. At the water tower **J**, use **E** to take the ladder and the movement keys to climb or descend. Releasing the movement keys holds position. Continue onto the roof, or use the ladder from above for the return.

## Fog, sunlight and moonlight

As the sun drops in the late afternoon, mist starts collecting in low ground along the river. It deepens through sunset, settles overnight and thickens again before dawn. On a calm, clear morning the last wisps disappear around 9:15 AM. Wet ground feeds the fog, clouds slow the burn-off and stronger wind or downpours disperse it. Pausing the game stops both the field clock and the drift.

- **Play Verbove Dusk.cmd** starts at 4 PM on Bell Bridge. Watch the light fade behind the willows on the left and the moon rise on the right. The clock stops at 8:39 PM, about 74 seconds later.
- **Play Verbove Dawn.cmd** starts at 5:27 AM facing the rising sun at the market. The clock stops at 9:30 AM.

Both previews use a temporary profile, speed up the sky and hold the front clear. God rays start at full strength and injury flashes stay off. **F1** replays the transition, **F2** holds or resumes the sky and **F3** steps through the stages. You can still walk around and use the weather shortcuts below.

**God rays** appear where sunlight or moonlight reaches ground fog, low mist or a local fog bank. As the sun slips below the horizon, the warm shafts fade. Softer, cooler beams take their direction from the rising moon. Turn sideways or put the light behind you. The beams stay in the gaps between trees. Clear air, dense cloud, rain and solid shelter suppress the effect.

To isolate a manual bank in F4, set the time to noon and **Low mist** to zero. Open **Local fog**, select **Place fog 12 m ahead** and raise **Fog density**. Try 0.08, 0.22 and 0.56. Choose **Clear** to remove the bank. These controls leave the weather alone. Distance fog still softens the horizon on its own.

Use **Settings → Graphics → Shadows & distance → God rays** to switch them off and release the light maps. The Fast preset turns them off. In the F4 debug dashboard, use **Daylight & weather → God rays** to vary strength from 0 to 1. The Graphics switch takes priority over the slider. God rays work with **Reduce injury flash** enabled. Save preferences in regular play. The storm preview keeps changes in memory.

## Rain and thunderstorms

Clear daylight shows blue between moving clouds. Ordinary rain closes the sky. Thunderstorms deepen the overcast, shut off direct sunlight and suppress lens streaks and sunbeams. Lightning can briefly illuminate the cloud base.

Each visit starts with at least four minutes of dry play. After that, storm clouds can arrive at any time. A whole village day can pass without rain. Each time the sky clears, the game rolls a fresh dry spell with the same four-minute minimum. Pausing stops the weather clock.

Clouds move in before the first drops. A light shower can pass on its own or build into steady rain and a thunderstorm. Wet roads, window beads and roof drips fade more slowly than the rain. Loading the village starts a new forecast.

For a quick comparison, run **Play Verbove Storm.cmd**. This session reads your settings and keeps progress and changes in memory. It starts in manual storm mode. The storm, dawn, dusk and stealth previews enable the weather shortcuts.

| Key | Effect |
| --- | --- |
| F5 | Clear the sky and let surfaces dry |
| F6 | Cycle steady → heavy → light rain without lightning |
| F7 | Thunderstorm |
| F8 | Resume automatic changes |
| F10 | Request a strike ahead once the storm has arrived and the previous peal has sounded |

Step under the tiled bus shelter to hear the roof and gutter. Look back at the road for reflections, then walk to the market windows. Only remaining glass collects beads. Some houses and barns have real openings in their roofs. At night, switch the flashlight on to see drops in its beam.

**Reduce injury flash** suppresses the injury overlay, lightning bolt and light pulse while keeping thunder and daylight rays. **Reduced motion** reduces airborne drops and disables storm-driven sway, sliding beads and animated surface waves. The ambience controls also apply to the storm. Weather causes no direct damage.

### Moving past a patrol

Heavy rain and thunderstorms shorten the patrol's view across open ground by up to 40%. A standing player on the market road is visible from about 22 m in clear weather and 13 m in a downpour. Crouching still helps. A flashlight can reveal you, and the patrol can still spot you at close range. Covered parts of a sightline are unaffected.

Stay behind a wall or beneath a roof for the **lightning flash**. For up to 0.4 seconds a patrol looking your way can pick out an exposed silhouette through the rain. A nearby bolt can briefly restore the full 24 m standing or 13 m crouching range. Distant flashes have less effect. A roof protects the person beneath it, so a guard in a doorway can still see an exposed player. When the flash ends, a guard that saw you remembers that position.

A flash gives you no sound cover. Your steps carry normally until the **sound of thunder** arrives, unless a previous roll is still loud enough to mask them. You can still be seen during a new flash even if an earlier rumble covers your steps. The loud part of a nearby clap cuts the patrol's footstep hearing range by up to 80% for about two seconds, then fades. A distant rumble gives less cover and may peak later. Sheltered patrols hear more of your footsteps. Sprinting is still louder than walking. Landings, gunshots, thrown stones, doors and searches keep their usual ranges.

Watch your footing in the rain. Step in a puddle and your boots can leave up to eight **muddy prints** on open ground. The first prints are the clearest. A patrol already searching or investigating can follow fresh prints it can see, even after you stop moving. It still needs to see you to give chase. A downpour washes the trail away in about 20 seconds.

Enable **Field captions** to see **LIGHTNING / OPEN GROUND LIT** at a strike and **THUNDER / STEPS MUFFLED** during the loud part of the roll. They describe the weather, so a caption gives no information about whether a patrol saw or heard you. Injury and contact warnings take priority. With **Reduce injury flash** on, the field HUD gives a steady text cue instead of a lightning flash. Muting the game and reducing flashes leave enemy perception unchanged.

Run **Play Verbove Stealth.cmd** for a repeatable comparison. The practice session uses temporary progress and your audio and accessibility preferences. Starting an assignment removes the practice patrol and disables the comparison keys.

- Press **F1** to start under the bus shelter. Walk forward immediately and the flash can give you away. Try again and leave just after the flash to hear how the patrol responds to a footstep in the gap. On the next run, stay under the roof until thunder sounds, then walk forward. Press **F1** to retry.
- Press **F11** and stand still. The patrol starts 18 m away and walks toward you in heavy rain. Press **F11** again for clear conditions. The readout records the distance when the patrol gives chase.
- Press **F12** and wait for the thunder, then walk toward the retreating patrol. Press **F12** again to repeat the walk in the same rain without thunder. Compare the first sound the patrol hears with the on-screen footstep range.

The storm preview shows relative sight and footstep ranges on open ground while the shortcuts are visible. For a practice patrol, face along a clear road, press backtick, enter `spawn patrol 1 18` and close the console. Use `clear patrols` to remove practice actors. They are separate from the assignment patrol.

Verbove uses one local light volume in the Compatibility renderer. A camera aligned with the sun or moon records terrain, building and foliage shadows. Each fog sample scatters the light that reaches it, with denser mist absorbing more light along the path. Scattering stops at the first opaque surface and fades out by 60 m. The renderer reuses the light map when you turn, blends small changes in angle and rebuilds the map at moonrise and sunrise. It uses nearby tree geometry without tracking every leaf in the wind.

The rain cover atlas records the highest sampled roof or bridge surface at 12.5 cm intervals. Rebuild it after moving structures. This approximation does not model water flowing between rooms or around moving doors. Reflections use visible geometry and a sky fallback.

```powershell
& $env:GODOT_EXE --headless --script res://tools/verbove/bake_rain_cover.gd -- --verbove
& $env:GODOT_EXE --headless --script res://tests/smoke_cloud_lead.gd
& $env:GODOT_EXE --headless --script res://tests/smoke_verbove_weather.gd
& $env:GODOT_EXE --fixed-fps 60 --script res://tests/smoke_verbove_clock.gd -- --verbove
& $env:GODOT_EXE --headless --fixed-fps 60 --script res://tests/smoke_verbove_stealth.gd -- --verbove
& $env:GODOT_EXE --fixed-fps 60 --script res://tests/smoke_verbove_mud.gd -- --verbove
& $env:GODOT_EXE --fixed-fps 60 --script res://tests/smoke_verbove_practice.gd -- --verbove --verbove-storm
& $env:GODOT_EXE --fixed-fps 60 --script res://tests/smoke_verbove_weather.gd -- --verbove --verbove-storm
& $env:GODOT_EXE --fixed-fps 60 --script res://tests/smoke_verbove_sun.gd -- --verbove --verbove-storm
```

Eight original Sound effects in `assets/audio/verbove` provide outdoor rain, heavy rain, roof patter, runoff, wind and three thunder distances. Loop beds use crossfaded joins. Boot splashes reuse the game's shallow-water foley. Speed, direction and footing affect the spray. Both boots leave short waves in puddles, even after the rain stops.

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
