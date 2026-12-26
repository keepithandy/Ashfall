# Sound, survival and playtesting

[Back to the plan](README.md) · [Measured results](measurements.md)

<a id="study-12"></a>

## 12 · Hearing the ground, the kitchen and the threat

**Fix the material name reaching the player mix first.** Crossroads has enough recorded sounds for a useful blind test today. The following findings come from the checkout. Listening acceptance on Windows with Godot 4.7.2 remains open. The Godot references describe the stable API and may track a newer release.

### What ships

The 51 tracked Ogg files in `assets/audio/field_foley/` include four contacts each for grass, gravel, wood, metal, concrete and shallow water. In `scripts/levels/crossroads_audio.gd`, the default mix also plays wind, forest and room recordings. The creek has its own spatial loop. Asphalt, wet soil and generic stone and soil use synthesized contacts. Correct the obsolete silence claim in `assets/audio/CREDITS.md`.

The eleven optional files in `assets/audio/sources.json` are absent here and excluded by `export_presets.cfg`. They can replace three ambient loops and supply generic sand and stone contacts. These can displace synthesized asphalt and wet soil while the six recorded materials retain priority. Judge the export first.

### Keep movement and hearing separate

`EnvironmentalAudio` chooses a clip correctly, then `group.get_slice("_",0)` turns `shallow_water_R` into `shallow`. That loses the −2 dB adjustment in `scripts/levels/player_foley_mix.gd`. Strip only the side with `group.trim_suffix("_L").trim_suffix("_R")`. This preserves compound names and the actual fallback bank. [Godot String methods](https://docs.godotengine.org/en/stable/classes/class_string.html)

Extend `tests/smoke_extract_e01.gd` to check both sides through the production gain calculation. At walking pace with zero variation, require −24 dB for shallow water and −22 dB for wet soil. These are source settings before effects and distance attenuation.

Use `stride_length()` from `scripts/levels/exploration_player.gd` in the audio controller to eliminate duplicate distances. Preserve one gameplay `field_noise` emission per grounded step before clip selection. Keep clothing, load-sensitive gear and winded breathing cosmetic in `scripts/levels/player_physical_foley.gd`. The threat’s surface strikes and heavier contact layer share `ThreatObstruction`. Three rays sampled every 0.12 seconds can reduce playback by 12 dB and filter to 1.8 kHz. AI hearing uses separate range and obstruction rules. Keep warning and injury cues on their existing direct route.

`scripts/levels/field_acoustics.gd` ramps the player’s indoor reverb from dry to 0.13 wet in about a third of a second. Forest and wind beds fade at 12 dB per second. Check both during short doorway reversals. If wind seems trapped inside, adjust the ambient fade independently of the room effect.

### Give each sound a physical source

Under `scripts/architecture/`, `police_station_cooking_heat.gd` places simmer and cookware cues on `InteractionMix` with respective ranges of 4 and 3.5 metres. Godot applies a linear distance limit alongside the attenuation model. Test from the doorway before raising gain. [Godot positional audio](https://docs.godotengine.org/en/stable/classes/class_audiostreamplayer3d.html)

`police_station_ambience.gd` and `police_station_infrastructure.gd` currently leave hum, creak, pump and water on Master. Try routing the first pair to `WorldAmbience` and the operated utilities to `InteractionMix`. Check the existing bus trims and create parent buses first because sends travel left. [Godot audio buses](https://docs.godotengine.org/en/stable/tutorials/audio/audio_buses.html)

The station hum and pump use 60/120 Hz while the hotplate uses 50 Hz. Soviet standard 721-77, effective July 1978, covers general 50 Hz networks above 1,000 V. [Official GOST catalogue](https://protect.gost.ru/gost/details/fbf27cd2-8975-4532-9997-9390f23c61cf) Audition 50/100 Hz for the electrical components as a design inference. The standard cannot establish a particular Ukrainian pump’s sound. Keep rural creaks tied to the existing timber bench and shelter roof in `scripts/levels/crossroads_night_audio.gd`.

### Listening route

1. In `dev/labs/foley/foley.tscn`, select wood with **A**, **3**, copy with **C**, then toggle **R** on B. Repeat from A for concrete with **5**. Keep the dry level constant and vary only the reverberated return. [Godot reverb controls](https://docs.godotengine.org/en/stable/classes/class_audioeffectreverb.html) In a controlled synthesis study, listeners often identified reverberant wood as concrete. [Nordahl, Turchet and Serafin, experiment 1](https://vbn.aau.dk/ws/files/58485705/NORDAHL_IEEE_TVCG_VOL_17_NO._9_SEPTEMBER_2011.pdf#page=7) Randomize all four takes per material in both conditions. Log a blind listener’s guesses across the 16 trials.
2. With a disposable recovery profile, working utilities, cookware and untreated water, start a 25-second boil. Step beyond four metres and return. Cancel and repeat to completion. Fail on lingering simmer or a success cue after cancellation.
3. Start an expedition. Leave reception for the asphalt, cross the gravel approach to `SouthWhiteYard`, then follow the western creek from the concrete farm crossing at z = 79 to the wooden bridge at z = −20. Check shallow contacts off the trail. Have a listener facing away identify surfaces and approaching footsteps. Repeat with **Quiet background ambience** at the same volume, load and gait. Fail on a missed warning, persistent indoor reverb outdoors or changed AI hearing for identical movement and threat placement.

<a id="study-13"></a>

## 13 · Inventory controls and save ownership

**First, let players take a tin from a case, rearrange it and return to the field using just a keyboard or controller.** Keep field placements local to the expedition. Remember the preferred view first. Persistent stash positions introduce extra failure cases when quantities or model footprints change.

### What Crossroads already owns

In `scripts/levels/crossroads_expedition.gd`, `_bind_inventory_grid()` feeds the full `ledger.pack` or `profile.data["stash"]` into separate models. During looting, search filters the container while the grid shows the carried pack. `scripts/levels/crossroads_pack_grid.gd` splits counts by registry stack limit, preserves surviving stacks by item ID and stack ordinal, and adds 8×6 pages. Filtered stacks still occupy cells. Page space never changes the 8,000 g limit. `_accept()` clears pack placement for a new run.

`scripts/ui/crossroads_pack_grid_view.gd` already handles arrows, lift, drop, rotation, page changes and cancellation once focused. Tab opens the pack, but `_open()` focuses `return_to_field`. The expedition’s keyboard-only `_input()` closes on Tab, consumes Space and intercepts plain R whenever the grid is visible outside text entry. The board can show a selected item while another control owns focus. Godot processes this callback before GUI input, so changing the board alone cannot resolve those conflicts. [Godot 4.7 input dispatch](https://docs.godotengine.org/en/4.7/tutorials/inputs/inputevent.html)

### Build one keyboard and controller path

1. Bind a remappable pack action to Tab in the field and the controller View button. While open, let Tab and Shift+Tab traverse the toolbar, contents, item actions and Return. Explicitly connect focus neighbours at board edges. Restore focus after `_render_panel()` rebuilds rows using container, item ID, stack and action. Fall back to a visible item or the layout switch. Godot can lose focus on hide and otherwise guesses neighbours geometrically. [Keyboard and controller navigation](https://docs.godotengine.org/en/4.7/tutorials/ui/gui_navigation.html)
2. Give the focused board arrows or D-pad for movement, Enter or south face for lift and place, R or west face for rotation, and Page Up/Down or shoulders for pages. Escape or east face cancels a lift first, then backs out. Leave typing to search and quantity inputs. Switching views cancels the lift, retains the filter and focuses the matching list row. Keep Use, Hold, Discard and staging on their existing validated paths.
3. Label the drawn board and list actions. Give a visible status label an `accessibility_live` mode. Announce item, quantity, page, row, column and blocked placement on meaningful changes. [Control accessibility properties](https://docs.godotengine.org/en/4.7/classes/class_control.html) Test actual speech with NVDA on Windows, including long Ukrainian item names. [Screen reader integration](https://docs.godotengine.org/en/4.7/tutorials/ui/creating_applications.html)

Cancel pending placement on `Window.focus_exited`. [Window focus signals](https://docs.godotengine.org/en/4.7/classes/class_window.html) Do the same when the active controller disconnects. Keep movement locked while the panel is open because polling sees global input even after event consumption. [Input and device signals](https://docs.godotengine.org/en/4.7/classes/class_input.html) Revalidate ownership before acting. If a transfer or use removes the last unit, clear stale selection and revoke the held model through `_sync_held_item()`.

### Save boundaries and failure tests

Store the view preference through `scripts/levels/crossroads_options.gd`. Preserve the two verified snapshots in `scripts/levels/crossroads_progress.gd`. Its reader normalizes v1 in memory before the next transaction publishes v2. A normal reopen abandons an interrupted expedition. A layout change must never advance that ledger revision or recover carried goods.

If players need remembered stash positions, trial a separate versioned file per profile. Save only placement keys, page, coordinates and orientation. Verify a temporary copy before replacing the previous layout. Validate finite integral coordinates, duplicates, overlap, bounds and current stack membership after parsing. Godot accepts some permissive JSON inputs. [JSON parser behaviour](https://docs.godotengine.org/en/4.7/classes/class_json.html) Rebuild from current stock on stale or invalid data.

Extend `tests/smoke_pack_grid.gd`, `tests/smoke_field_kit.gd` and `tests/smoke_crossroads_progress.gd` with isolated fixtures. Seed storage with 96 wristwatches in 48 stacks, then add one dressing. It must appear on page two.

On Windows Godot 4.7.2, retrieve a tin from the former store. Rotate, filter, change views, unplug mid-lift and reopen. Interrupt a layout write and load an old profile. Fail on unreachable controls, unintended field movement, resurrected items or any change to counts, mass or campaign revision caused by rearrangement alone. These are proposed checks pending a hardware run.

<a id="study-14"></a>

## 14 · Is the saucepan worth carrying?

Keep the first expedition’s advice consistent. During integration, `_item_details()` called the saucepan trade-only. The playtest now identifies it as a reusable staff hotplate tool. Check whether players choose to keep the 19 CR pan and learn to use it. Preserve the option to sell it.

### What the player risks

These are calculations from the Windows Godot 4.7.2 Compatibility checkout. Continuous unaided play remains unverified. Paths below use `scripts/levels/` unless specified.

- In `crossroads_expedition_state.gd`, `begin_live()` guarantees a 680 g pan and 430 g canned beans in the outdoor `store_counter` case. Its first search emits an 11 m base noise event from `crossroads_threat_brain.gd`. Hostile movement, hunger and thirst pause while inspecting the case. The exposure comes from the detour, opening the case and carrying the weight.
- The 8,000 g pack needs 900 g for `service_records` from the `utility_records` case. Bulk pickup reserves that space. Taking individual items can force a discard. With records alone, `crossroads_run_rules.gd` gives 0.980× mobility and 1.039× sprint cost. Add pan and beans and the 2,010 g load gives 0.955× and 1.088× on a fresh profile.
- Keep reception or the field board in focus for 3 seconds after interacting. `crossroads_progress.gd` commits 60 CR and banks optional cargo. The 3 kg side target includes carried-in stock and pays nothing extra. Abandonment forfeits the pack, including deployed supplies.

### What carries forward

Each deployment resets energy and hydration to 100. Standard drains 0.035 and 0.055 points per active second respectively, doubled during sprints. After five minutes walking without consuming anything, deficits are 10.5 and 16.5. Cold beans restore up to 35 energy and 5 hydration. Warming raises the energy benefit to 45, preserving weight and the 8 CR sale value. At five minutes either whole serving restores just 10.5 energy and 5 hydration. The immediate advantage is splitting the prepared meal and recovering a 215 g half for later.

Stew is a weaker bargain. Eaten separately, canned meat and beans yield 70 energy. Sold separately, they bring 22 CR. The 18-second stew yields 65 energy and sells for 20 CR at the same combined 770 g. Both options provide 5 hydration. See `crossroads_field_condition.gd` and `crossroads_economy.gd`.

Between runs, face `FacilityServices/CookingHotplate` and press E. The default breaker supplies it before any repairs. `crossroads_crafting_registry.gd` sets warming to 12 seconds. `_tick_cooking()` lets players walk away. Staged or protected stock can block cooking. Power loss cancels without spending ingredients. Stage the serving for the next run and leave the reusable pan at home.

Keep water infrastructure optional. On run one, the counter has two sealed bottles. Refilling an empty bottle from `store_stock` requires one recovery, distribution repair using a coil and fuse from `equipment_stock`, then pump repair using parts and tape from `workshop_tools`. Those repairs consume 2,425 g worth 82 CR in potential sales. Start the pump, open the tap, fill for 4 seconds and boil for 25. See `scripts/architecture/police_station_infrastructure.gd`.

### One first-run experiment

Embark connects immediate loot use to workshop value after extraction. [ARC Raiders developer overview](https://arcraiders.com/news/everything-you-need-to-know) In Crytek’s larger lobbies, early deaths rose, balances fell and players pursued alternative rewards. [Hunt developer test report](https://www.huntshowdown.com/news/developer-insight-increased-lobby-survey-results) These multiplayer examples suggest tracking what players give up. Contextual instructions improved progress in only one of three games studied. [Andersen et al., CHI 2012](https://grail.cs.washington.edu/wp-content/uploads/2015/08/andersen2012tio.pdf)

Randomize 24 new Standard players at their first saucepan inspection in the counter case, 12 per arm, threat enabled, seed 73939, no coaching. Keep the corrected reusable-tool description in both. Only B adds “After extraction, warm canned beans in the staff kitchen. The pan stays there. You can eat half next run.” Count noninspectors separately to assess reach. Keep the existing briefing, stock and prices fixed.

Log bulk versus manual pickup, rejected records pickups, deaths, settlement, completed warming and staging. Ask afterward what influenced their choice. Count all assigned players. Keep B for wider testing if at least three more finish warming within three minutes of settlement before redeployment, with at most one fewer extraction. Otherwise cut the hint. These pilot thresholds cannot establish statistical significance. Verify one completed job consumes one can, retains the pan, adds one serving and leaves credits unchanged. Reject any discrepancy. `tests/smoke_field_kitchen.gd` checks staging with seeded supplies and the threat disabled, leaving this decision untested.

<a id="study-15"></a>

## 15 · Make one Crossroads pursuit readable

Start with one patrol on the approach to the outdoor records case. Test whether a player can explain what gave them away and evade the next strike. Keep the existing controller for this pilot. A second pursuer would make mistakes in perception, navigation and warning timing harder to isolate.

### What the player can influence

In `scenes/levels/crossroads.tscn`, `FieldExpedition` creates one `RoadPatroller`. During active play, `scripts/levels/crossroads_threat_brain.gd` moves between patrol, investigation, pursuit, search and return. From zero exposure, acquisition takes 0.35 seconds standing or 0.65 crouched. After 2.2 seconds without sight, pursuit gives way to search. New sounds can redirect the search while preserving the last seen position.

`scripts/levels/crossroads_audio.gd` emits a gameplay event on each grounded stride before choosing an audio clip. Base hearing radii are 4.5 m crouching, 14 m walking and 32 m sprinting. Interiors multiply these by 0.82 and obstruction by 0.35. Load and exhaustion increase locomotion noise. Surface names appear in diagnostics but currently carry no hearing multiplier. Keep that behavior stable while testing changes to stride length.

`scripts/levels/crossroads_scene.gd` scales sight by distance from the road. At least 24 m laterally from its centerline, the multiplier is 0.65. This gives 8.45 m crouched and 15.6 m standing. Aiming `Player/Head/Flashlight` at the patroller restores the 13 m and 24 m limits within the lamp's 15 m reach. The clearest difference is therefore crouching. The configured 33° is measured from the beam axis to its edge. Attenuation can make the visible pool shorter than its logical range. [Godot 4.7 spotlight geometry](https://docs.godotengine.org/en/4.7/classes/class_spotlight3d.html)

### First experiment

Extend `tests/smoke_crossroads_threat.gd` with a partial-cover case. Its current test lamp has zero lateral offset and a 25° half-angle. Add a run with the field lamp's 0.16 m offset and 33° half-angle. In `scripts/levels/crossroads_threat.gd`, the beam test checks angle and distance, while the visibility ray ends on the player's body. A doorframe could hide the lamp alone. Reproduce that case first. Where exposure would change detection, require a clear ray from the eye to the lamp as well. Use the existing layer mask and body exclusions during the physics tick. [Godot 4.7 ray queries](https://docs.godotengine.org/en/4.7/tutorials/physics/ray-casting.html)

1. Reset between trials. Hold the patroller facing a stationary crouched player 9.5 m away at 0.65 exposure. Compare lamp off, aimed away, aimed clear, lamp alone blocked and body blocked. Only the clear aimed trial should acquire. Repeat with brightness changed.
2. At 8 m outdoors with an empty pack and rested player, isolate one footstep per stance. With a clear path, walking and sprinting should register. Behind solid cover only sprinting should register. Verify the hearing event independently of pursuit.
3. Walk from the road toward `utility_records` near X 18, Z −83. Recheck sight at the actual exposure along the route. Use editor diagnostics with `ASHFALL_DREAD_DIAGNOSTICS=1` and F9 before the 4,096-record cap. Compare route retries, lost sight, damage and controller p95 time using `tools/dread/encounter_recorder.gd`. No hardware budget has been established here.

Reject damage through a closed door, beyond 1.65 m horizontally, across a vertical gap of 1.25 m or more, or before the 0.35-second windup finishes. Repeat muted. In `scripts/levels/crossroads_expedition.gd`, injury text lasts 2.5 seconds and overrides the warning. A repeat strike can start after 1.4 seconds. Require a visible cue for each windup, even during injury.

### Where navigation should expand

`scripts/levels/crossroads_destinations.gd` builds outdoor cache anchors. The front-door planner only handles marked interiors. Test entry, retreat and a blocked front leaf separately in `dev/reviews/threat/dread_interior_fixture.tscn`. Its offset rear escape is available to the player. Keep the patrol inside X ±55 and Z −146 to 118, including its capsule.

If open routes repeatedly stall, compare local steering against a small navigation mesh baked from static collision. Paths describe the agent center. [Godot 4.7 navigation meshes](https://docs.godotengine.org/en/4.7/tutorials/navigation/navigation_using_navigationmeshes.html) Match the 0.29 m radius, 1.94 m height and 0.26 m step, checking voxel rounding at thresholds. Godot 4.7 flags this resource as experimental. Verify clearance on the project's 4.7.2 build. [Godot 4.7 bake settings](https://docs.godotengine.org/en/4.7/classes/class_navigationmesh.html)

For a later two-agent trial, reserve the doorway for one agent and hold the other clear of the retreat path. Reject overlapping capsules or an indefinitely blocked exit. Godot's local avoidance operates separately from collision and pathfinding. [Godot 4.7 agent avoidance](https://docs.godotengine.org/en/4.7/tutorials/navigation/navigation_using_navigationagents.html)

<a id="study-16"></a>

## 16 · Proving the Crossroads playtest build

The local Windows executable launched and both exported data packs passed focused checks. Keep a separate acceptance pass for unevaluated human play, listening and timed travel. The GitHub workflow described below still needs to run against the committed revision.

### 1. Catch regressions before packaging

`project.godot` starts `scenes/levels/ashfall_startup.tscn`, which leads to `scenes/levels/crossroads.tscn`. Check the first-person `Player/Head/Arms`, `FieldWatch` and `Flashlight` there. The full-body character stays in the labs. Automatic `.github/workflows/labs.yml` runs lab checks and skips changes confined to `tests/smoke_*.gd`. The broader `.github/workflows/anchor-a01.yml` requires manual dispatch.

On gameplay and test pull requests, reuse the existing A03 import and four headless checks for `pack_grid`, `field_kit`, `field_kitchen` and `exchange_ui`. Keep the slower rendered runs and both `tests/smoke_extract_e01.gd` routes, desk and board, mandatory for candidates. Pin official Godot 4.7.2 and matching templates. The 4.7 manual describes headless operation with dummy audio and fixed frame rates without real-time synchronization. Measure frame times and listen separately on Windows. [Godot command-line options](https://docs.godotengine.org/en/4.7/tutorials/editor/command_line_tutorial.html)

A03 checks those four logs. `tools/dread/check_candidate.py` now requires all four in the final evidence, including a positive grid item count and zero failures. A local fixture with the four live logs passed. Sixteen invalid variants covering missing, duplicated, malformed and error-bearing results failed as expected.

### 2. Test what the mouse can reach

`tests/smoke_field_kit.gd` sends viewport mouse motion, press and release via `root.push_input()` to lift, rotate, drop and cancel. Rendered runs against the release PCK passed at 1280 × 720 and 1920 × 1080. The test opens a case directly and disables the threat. `tests/smoke_field_kitchen.gd` aims at the actual hotplate with seeded supplies. The kitchen review scene is a separate fixture. Include a rendered field run in A04 with a fresh capture folder, check the eleven frames including the three inspection angles and verify each of six food grips and six meals separately. Check input propagation and real hardware during the guided session. [Godot 4.7 viewport input](https://docs.godotengine.org/en/4.7/classes/class_viewport.html#class-viewport-method-push-input)

### 3. Freeze and launch the Windows build

A05 launches Linux project scripts twice, exports Windows debug and checks the isolated PCK. Verify the downloaded folder with `python tools/verify_windows_candidate.py <folder> --revision <full-SHA>`. Launch its paired `Ashfall.exe` and `Ashfall.pck` outside the checkout. [Godot Windows export](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_windows.html) Save logs separately with workflow run, hashes, Windows version, GPU, driver, resolution, input, audio and time to control. Before shipping, extend the debug-only verifier with an explicit expected mode and repeat on the exact `tools/Build-Ashfall.ps1 -Release` output. Debug and release use different templates. [Godot export modes](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_projects.html)

### 4. Observe two distinct sessions

Follow `docs/production/AF01_E04_PLAYTEST.md`. Use a disposable Windows account throughout. Startup writes a profile pointer under persistent `user://`. [Godot data paths](https://docs.godotengine.org/en/4.7/tutorials/io/data_paths.html)

1. Obtain permission for anonymous notes. Keep normal threats, no overlays or optional audio. Invite a newcomer to play until the trip feels over and stop whenever they like. Record first choice, wrong turns, audible cues, records pickup and outcome. Mark any hint as assistance. Ask what they kept, lost and would do next. Preserve fair losses.
2. Then guide a separate run. Walk to the former-store cases, take beans and saucepan, leave 0.90 kg for records, extract and restart. Match quantities and credits to the report. Grid positions are session-only. Warm beans, step away for 12 seconds, verify one meal and retained pan. Stage it, deploy, eat half when hungry, abandon and reload. Block promotion on crashes, blocked interaction, duplicate settlement or unexplained stock changes. Fix the smallest reproducible issue and retest discovery with a new player.

Keep encounter acceptance separate. `docs/production/AF03_DREAD_WINDOWS_ACCEPTANCE.md` requires at least five independent participants and at least four who explain the encounter and response unaided. Leave outstanding listening, performance and approval decisions open until recorded.
