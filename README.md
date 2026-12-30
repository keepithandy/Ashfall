<div align="center">
<<<<<<< HEAD

# A S H F A L L

### N O R T H L I N E &nbsp; / &nbsp; G A M E &nbsp; D E V E L O P M E N T

**ENTER THE QUIET. FIND WHAT REMAINS. MAKE IT HOME.**

![Godot 4.7.2](https://img.shields.io/badge/GODOT-4.7.2-478cbf?style=for-the-badge&logo=godotengine&logoColor=white)
![Single-player PC](https://img.shields.io/badge/PC-SINGLE%20PLAYER-344238?style=for-the-badge)
![Playable alpha](https://img.shields.io/badge/STAGE-PLAYABLE%20ALPHA-b79a61?style=for-the-badge)

[**Survival update**](docs/ASHFALL_SURVIVAL_UPDATE.md) · [Play Verbove](#play-verbove) · [Crossroads lab](#play-crossroads) · [Controls](#controls) · [Station walkthrough](#station-walkthrough) · [Roadmap](ROADMAP.md) · [Crossroads archive](docs/archive/crossroads/README.md)

=======
  <img src="docs/roadmap-assets/readme-wordmark.png" alt="ASHFALL" width="520">
  <h2>Northline — Developer Handbook</h2>
  <p>Internal production reference · Windows PC · Godot 4.7.2 stable · GL Compatibility</p>
>>>>>>> 9bf5815729200ca8bb7074d67843233f0ea8400b
</div>

> [!IMPORTANT]
> **Review date: December 30, 2026.** Live gameplay baseline: [`11fb9956` — Integrate Verbove and the expanded Crossroads playtest](https://github.com/keepithandy/Ashfall/commit/11fb9956a2ae6625560bd2f124a460bc54a52e82). Subsequent README/branding changes do not establish a new gameplay baseline. This handbook is the daily navigation and operational reference; code, current branch heads, and revision-pinned test receipts are the authority for individual implementation claims.
>
> **Distribution decision:** maintain GitHub as the development/source repository; prepare an independently verified Windows build for itch.io. Repository privacy and publishing are separate owner actions. Do not ship the repository, source archive, development tools, or personal save data. This README contains no private credentials, keys, or unreleased story details and does not itself change access or publish a build.

## Contents

- [Daily developer dashboard](#daily-developer-dashboard) — current snapshot, priorities, rules
- [Local workflow](#local-workflow) — sync, run, entry points, diagnostics
- [World and level reference](#world-and-level-reference) — Verbove, Crossroads, terrain, authoring
- [Gameplay and systems](#gameplay-and-systems) — live loop, controls, inventory, survival, saves
- [Architecture and source ownership](#architecture-and-source-ownership) — what to edit
- [Development labs and visual tooling](#development-labs-and-visual-tooling) — isolated reviews and Post Lab
- [Production programs and open work](#production-programs-and-open-work) — historical gates and outstanding PRs
- [Verification and debugging](#verification-and-debugging) — commands, evidence, regression triage
- [Performance workflow](#performance-workflow) — measurement before optimization
- [Windows build and itch.io handoff](#windows-build-and-itchio-handoff) — candidate export and release gate
- [Reference captures](#reference-captures) — actual Verbove development frames
- [Documentation index and maintenance](#documentation-index-and-maintenance) — living references and update rules

## Daily developer dashboard

### Project identity and direction

| Item | Current contract |
| --- | --- |
| Studio / title | Northline / Ashfall |
| Game | First-person, single-player survival-horror extraction |
| Setting | Original fictional rural Ukrainian settlement inspired by 1980-era architecture and daily life |
| Design | Exploration on foot, environmental storytelling, limited information, physical equipment and meaningful return decisions |
| Platform | Windows x86_64 PC; desktop development first |
| Renderer | Godot GL Compatibility, not Forward+ |
| Pinned production engine | Official Godot **4.7.2 stable** + matching Windows export templates |
| Project version in source | `0.3.0-playtest.5-v7-masterplan` in [project.godot](project.godot); not an itch.io release number |
| Main playable village | **Verbove** (default from normal startup) |
| Secondary location | **Crossroads** — desk test range and earlier South Road campaign |
| Distribution status | Playable development alpha; no final release or human acceptance inferred |
| Scope boundary | Lore, new regions, major combat design and multiplayer are separate approvals, not completed features |

### What the latest integration changed

- Verbove became the default village; location selection and separate save namespaces are integrated.
- The new village has a surveyed road/terrain network, 60 home locations, agricultural parcels, civic landmarks, furnishings, streamed clutter and woodland dressing.
- A paper map uses the same survey and parcel data as the world; it supports landmark and gate bearings.
- Crossroads is retained rather than replaced. Its expanded playtest gives access to the older campaign, station loadout and development facilities.
- Shared movement, field kit, station, survival, settings, inventory and save/recovery systems remain the foundation.
- Post Lab and Windows launchers were expanded for the two-map workflow.
- The integration commit reports recovery, switching and Windows export checks. Main whitespace and Development labs both passed on that integration revision; those results do not prove a later revision, target-hardware FPS, or release acceptance.

### Current recommended order of work

This is a suggested operating sequence, not a new phase approval.

1. Pin the exact integrated revision and verify a clean Windows source launch and export.
2. Reconcile open AF01/AF02, routes, movement, performance and terrain branches with **Verbove-era main**. Avoid restoring retired Crossroads assumptions.
3. Reproduce only demonstrated bugs in the live game or a focused independent fixture. Fix the source, then rerun the relevant current-map checks.
4. Review visuals and navigation from a player's eye level: approach routes, house thresholds, clutter, lighting, effects, usable landmarks and station interiors.
5. Measure actual Windows frame times on matched routes before making or claiming optimization gains.
6. Finish the extraction/return/restart, threat, audio and accessibility acceptance on a named candidate.
7. Package and test a clean itch.io candidate. Keep source development on GitHub and public-facing material on itch.

### Non-negotiable production rules

- Work against current main or a deliberately selected PR revision; record the SHA before any change.
- **Audit before rebuilding.** Many systems already exist in a lab or on main. Reuse their contracts and distinguish source integration from a finished visual review.
- Preserve grounded, weathered rural architecture and natural vegetation. Avoid overly bright/cartoonish treatment, futuristic clutter and directly copied level layouts.
- Preserve a believable abandoned-world timescale. A prop must have a plausible former use and location. Keep evidence of human lives without explaining everything to the player.
- Preserve existing save authority, item IDs, control rebinding, collision/access routes and export isolation.
- Keep first-person interaction ownership in gameplay; do not allow prop presentation or a review scene to become a second gameplay ledger.
- Narrative and later-map changes require explicit owner approval. Do not implement draft lore merely because a plan exists.
- Do not mark a phase accepted from a merge, screenshot, headless fixture or prior-revision check alone.
- Never overwrite local changes, reset saves, or merge an unrelated PR as a side effect of a README/bug/asset task.

## Local workflow

### 1. Start of a work session

Open PowerShell **in the actual Ashfall Git checkout**, not a parent Desktop/source directory. Before pulling or editing:

```powershell
git status --short --branch
git remote -v
git branch --show-current
git rev-parse HEAD
git log -5 --oneline
```

If intentionally working on a clean `main` checkout:

```powershell
git switch main
git pull --ff-only origin main
git status --short --branch
```

If Git reports local edits or divergence, stop and inspect them rather than resetting. Use a separate clean checkout for package production and matched benchmarks when the normal editor checkout contains work.

Once the repository is private, use GitHub-authenticated access from your own machine. Do not place access tokens, personal paths containing credentials or account recovery data in the repository.

### 2. Engine and source launch

Set the executable to the local installed **4.7.2 stable** editor, preferably its console sibling for command output. Replace the example path with the installed path:

```powershell
$env:GODOT_EXE = 'C:\Path\To\Godot_v4.7.2-stable_win64_console.exe'
& $env:GODOT_EXE --version
.\tools\Play-Ashfall.ps1
```

The [launcher](tools/Play-Ashfall.ps1) checks the revision, imports assets, rejects logged errors and starts the normal startup scene. Options:

| Option | Use |
| --- | --- |
| `-GodotExe <path>` | Override the engine for this invocation |
| `-Editor` | Import and open the editor; press F5 to run the game |
| `-Update` | Fast-forward **clean main only** before launch |
| `-PlaytestProfile` | Separate persistent Crossroads playtest profile |
| `-LogDir <path>` | Change where import/game logs are written |

```powershell
.\tools\Play-Ashfall.ps1 -Editor
# Or, for normal source launch on clean main:
.\tools\Play-Ashfall.ps1 -Update
```

Do not run the package script with Godot open. A fresh import takes longer than a warm launch. A rewritten `.import` file is not automatically a meaningful asset change: inspect the diff and do not stage hundreds of sidecars blindly.

### 3. Entry points and launchers

| Entry | Result / use |
| --- | --- |
| [Play Ashfall.cmd](Play%20Ashfall.cmd) / F5 | Main menu, Verbove by default |
| [Play Verbove.cmd](Play%20Verbove.cmd) | Normal Verbove entry |
| [Play Crossroads Lab.cmd](Play%20Crossroads%20Lab.cmd) | Crossroads desk test range |
| [Play Crossroads Playtest.cmd](Play%20Crossroads%20Playtest.cmd) | Dedicated Windows Crossroads playtest launcher |
| `Play Ashfall.cmd --campaign` | Original Crossroads campaign, South Road start and campaign saves |
| [Open Verbove Post Lab.cmd](Open%20Verbove%20Post%20Lab.cmd) | Temporary Verbove review session |
| [Open Ashfall Station.cmd](Open%20Ashfall%20Station.cmd) | Standalone station review |
| [Open Ashfall Labs.cmd](Open%20Ashfall%20Labs.cmd) | Development scene catalog |
| [Open Godot Editor.cmd](Open%20Godot%20Editor.cmd) | Open editor |

Direct engine launch from the project root:

```powershell
& $env:GODOT_EXE --path . -- --verbove
& $env:GODOT_EXE --path . -- --crossroads --desk-playtest
& $env:GODOT_EXE --path . -- --campaign
& $env:GODOT_EXE --path . -- --verbove --post-lab
```

In the normal startup menu, select the location above **New Game**, or press **F2**. **Load Game** belongs to the selected location. **F5** starts the full project; **F6** runs the current editor scene and is principally for isolated reviews. Do not confuse F6 fixture success with live campaign success.

### 4. Logs and startup triage

Default source launcher output: `%LOCALAPPDATA%\Ashfall\Logs\import.log` and `playtest.log`. They are replaced on a new launch; copy a relevant receipt before running again.

```powershell
$logs = Join-Path $env:LOCALAPPDATA 'Ashfall\Logs'
Get-ChildItem $logs
Get-Content (Join-Path $logs 'playtest.log') -Tail 120
Select-String -Path (Join-Path $logs '*.log') -Pattern 'SCRIPT ERROR:|ERROR:|ASHFALL_LIVE_BUILD:|ASHFALL_PLAY_READY:|VERBOVE_READY:'
```

Readiness markers help identify which stage completed: import, world construction, expedition initialization and playable handoff. They do **not** establish a human playtest. On a blank or stuck startup, record the invoked launcher, location, exact SHA, engine version, selected save, elapsed time, last marker, error and whether the window responded. Do not delete a save to diagnose a startup problem before preserving it.

## World and level reference

### Verbove · Вербове

**Status:** primary playable location, integrated and retained in release-oriented startup. World measurements from [Verbove field guide](docs/VERBOVE.md), source and the integration checks:

| Metric | Integrated layout |
| --- | ---: |
| Survey footprint | 1,400 × 1,500 m |
| Survey area | 2.1 km² |
| Height/contact grid | 701 × 751 |
| Residential locations | 60 |
| Streets and paths | 67 |
| Bridges | 6 |
| Farm gates | 40 |
| Walk-in field buildings | 12 |
| Searchable locations | 419 |
| Civic/destination instances in capture-session startup | 10 |

The area outside the survey is cosmetic landscape, not extra playable terrain. The 60 independent houses adapt 30 measured plans; they are not 60 wholly unrelated base architecture designs. The rural land use, roads, fields, waterways, house access and landmarks must agree visually and spatially.

### First walk and high-value regression route

1. New Game begins at the market shelter. Orient toward the grocery east of the green and St Michael's church/cemetery to the north.
2. Open the map with **M**, choose **D** for the police station, close the map and follow the bearing. At reception, interact with the paperwork.
3. Walk one residential lane and approach a house's gate, threshold, main room, furniture and return route.
4. Take **C** on the map for the mill shop, follow Rye Lane into the west farmland, cross the creek and return using a different loop.
5. Follow Pear Lane to Barley Rise; inspect at least one numbered farm gate and an accessible barn, then take the water tower marker **J**. Test entering, holding on, climbing and descending the ladder without losing control.
6. Return to the station and use Records & Evidence. Close and relaunch the correct saved game.

| Verbove map input | Purpose |
| --- | --- |
| M | Open/close paper map (field); Esc also closes |
| Mouse drag / wheel | Pan / zoom |
| Home / 0 | Locate player / whole sheet |
| L | Toggle labels |
| Right click | Clear temporary bearing |
| C / D / J | Mill shop / police station / water tower from map index |
| Click gate ring / house pin / marked roof | Pin the entrance or doorway |
| Left stick / shoulder buttons, Enter or A | Controller map pan/zoom and centre marker |

### Rural content reference

| Area | Review focus |
| --- | --- |
| Market and grocery | Arrival clarity, plausible former activity, furnishings, road verges and signage |
| Church and cemetery | Timber construction, weathering, vegetation, access and sight lines |
| Police station | Front approach, reception, staff hall, storage, kitchen, utility access; safehouse contrast |
| Roads and lanes | Gradients, road support, footstep surface, drainage, paths and alternate return routes |
| Creek and bridges | Crossing collision, grades, approach clearance and banks |
| Long Stubble barn (Meadow Lane, field 09) | Failing loft, wagon opening and threshold |
| Lower rye byre (Old Sled Way, field 13) | Broken brick, feeding racks and milk room |
| North orchard barn (Ridge Way, field 17) | Hipped thatch, woven fence and walkable approach |
| Barley Rise / Pear orchard (fields 35 / 32) | Hay barn and slatted pear store |
| Rye Lane, Elm Road, Ferry Track, Hay Lane | Harness/sickle shed, bee shed, chalk shed, Birch Hollow tool shed |
| Old hop yard (Ridge Way, field 23) | Ventilated hop store and rural material treatment |

Loose farm tools and containers are scenery, not extra loot points. The current 419 count is a search ledger contract, not the count of all world props. Vehicles are disabled in Verbove.

### Crossroads

Crossroads is retained as an isolated playable historical campaign / test range with independent saves:

- Current integrated documentation describes 30 homes and 186 searchable locations; check the current scene if auditing a particular house or source.
- Desk playtest begins at police reception and exposes the field loadout for equipment, station and weapon presentation reviews.
- Original campaign starts on South Road with its campaign saves.
- Shared gameplay controllers and systems mean changes can affect both maps; review both when modifying shared code.
- Earlier terrain, C07 and deleted/reserved-plot fixtures are useful historical evidence, **not** automatically live Verbove acceptance.
- The historical Crossroads notes often describe old geometry, vegetation or objective routing; prioritize live source and the current map's actual objective prompts.

Primary references: [Crossroads developer guide](docs/CROSSROADS_DEVELOPER_GUIDE.md), [survival update](docs/ASHFALL_SURVIVAL_UPDATE.md), [station mission guide](docs/ASHFALL_POLICE_MISSION_START.md).

### Terrain and generated world authoring

| Source | Responsibility |
| --- | --- |
| [tools/verbove/plan.py](tools/verbove/plan.py) | Original streets, civic sites, home placements, bridges and creek |
| [tools/verbove/compile_plan.py](tools/verbove/compile_plan.py) | Fit elevations and generate road/gate/building placements |
| [tools/verbove/fields.py](tools/verbove/fields.py) | Named field polygons, crops, row bearings, approaches and gates |
| [scripts/verbove/land.gd](scripts/verbove/land.gd) / [verbove_relief.gd](scripts/terrain/verbove_relief.gd) | Shared survey height lookup/contact |
| [verbove_cropland.gd](scripts/terrain/verbove_cropland.gd) / [atlas.gd](tools/verbove/atlas.gd) | Field outlines and terrain/road/crop raster masks |
| [verbove_farmsteads.gd](scripts/terrain/verbove_farmsteads.gd) / [bake_farmsteads.gd](tools/verbove/bake_farmsteads.gd) | Farm footprints, orientations, entrances and generated collision |
| [tools/verbove](tools/verbove/) | Terrain, ground cover, map, water, public buildings, woods and detail generators |
| [scenes/levels/verbove.tscn](scenes/levels/verbove.tscn) | Live settlement and its generated scene instances |

**Coordinate convention:** X east, Z south, elevations in metres. Maintain stable field entry order so displayed field IDs remain meaningful. Farm access reserves a 4.5 m-wide approach from the route through the gate to 6.25 m beyond it. Keep poles, trunks, clutter, buildings and collisions out of the passage.

A full rebuild requires Python 3.11+, NumPy and Shapely 2, plus pinned Godot. It replaces generated data; preserve hand edits and run in a deliberate, clean authoring branch. The exact ordered rebuild commands are maintained in [Verbove — Rebuild from the checkout](docs/VERBOVE.md#rebuild-from-the-checkout). Do not rebake an entire settlement for a small source-only change without understanding its dependencies.

After a terrain/roads/field/house edit, check actual geometry and controller contact, roads/bridges/gates, map alignment, navigation, water, material and vegetation boundaries, collision and art framing. A slope-map value alone does not prove traversal.

## Gameplay and systems

### Current extraction and return loop

The documented station flow is a development regression route, not an irrevocable final narrative:

1. Arrive at the market (Verbove), reception (Crossroads desk playtest) or South Road (Crossroads campaign).
2. Condition and flashlight charge already matter; job acceptance must not silently replenish them.
3. Interact at reception paperwork, **Briefing → Accept**; existing field-board/dispatch entries remain part of the earlier campaign flow.
4. Search furnished rooms. The service records are relocated between expeditions, and supply availability varies.
5. Preserve the required records space. The current pack is 8 kg and the objective weighs 0.90 kg.
6. At **Records & Evidence**, use **Store 1** or **Store all** to bank optional goods while remaining on the trip.
7. Choose **File & store** and maintain focus for three seconds. An interruption must cancel safely and allow retry; a settled job must not pay twice (current documented reward: 60 credits).
8. Check stored supplies, final report, credits and condition. Prepare food/water/equipment and restart into a second expedition.
9. Test abandonment or shutdown mid-run in an isolated profile; only unbanked carried goods should be at risk. Confirm already-secured goods remain.

See [Operation 01 guide](docs/ASHFALL_POLICE_MISSION_START.md) for the exact current station walkthrough. Use a normal enabled threat run for acceptance, not an automated or threat-disabled visual review.

### Try the field kit

| System | Live reference | What to verify before accepting |
| --- | --- | --- |
| Field pack / stash | Tab, drag/drop grid, list view, filtering/sorting and rotation | Item identity, capacity, cancellation and accounting; UI actions do not duplicate stock |
| Flashlight | F; battery continuity; spares in pack/storage | 600,000 ms nominal full charge; three reception packs in a new save; no free refill on assignment or restart |
| Wristwatch | Hold T; time follows sky clock | Usable held/worn presentation, correct time, smooth return to previous item |
| Equipment | Q cycle; H inspect; stow when zooming | Grip, clipping, pickup sounds, continuity and animation; lab and live use are distinct |
| Survival | Health, food energy, hydration, stamina, pack load, battery | Full and depleted states, sprint consumption, damage, pause continuity |
| Food | Provisions, consumption, reusable/returned containers and prepared meals | Real recipe inputs, tool retention, half portions and no duplication across restart |
| Kitchen | Hotplate, cook/boil/rest, reusable saucepan; water refill at counter | Physical access, duration, leaving/returning, cancellation, output and persisted stock |
| Medical / repair | Preparation desk, useful gauze/tape/tools and equipment service | Input and output quantities, bounded restoration, reusable tools, missing requirements |
| Audio and tension | Ambience, footsteps, clothing, equipment, localized cues, patrol | Natural transitions, cue localization, fair threat and no developer audio switches |
| Weapon test range | Station equipment / separate lab | Existing test presentation and controls; not a final combat/progression commitment |

The live first-person kit uses shared gloved equipment presentation. The separate full-body rig remains in the dev lab; a full anatomical player-body reconstruction is not complete just because the equipment is usable.

### Play Crossroads

Use the desk playtest for the reception loadout, station weapons and repeatable short checks. Use the campaign launch for the historical South Road approach; do not share save profiles between them. For the full live loop, use F5 and explicitly select the intended village. This anchor is retained for [player checks](docs/player_labs.md).

### Controls (field defaults and context)

Actual input depends on saved bindings. Consult **Settings → Controls → Key bindings**, especially after migration.

| Input | Action | Input | Action |
| --- | --- | --- | --- |
| W A S D | Move | Mouse | Look |
| Shift | Sprint | C | Crouch |
| J | Toggle jog | Space | Jump |
| E | Interact / search | Tab | Pack |
| F | Flashlight | Hold T | Watch |
| Q | Cycle held items | H / hold V | Inspect / quick inspection |
| Hold middle mouse | 4× zoom when stowed | M | Verbove map |
| G | Throw stone | X | Stow/draw (check saved binding) |
| R | Reload in weapon context / rotate grid stack | Esc | Pause, close, cancel |
| F4 / Shift+F4 | Post Lab / clear overrides where available | F2 (menu) | Switch map |
| Right mouse / left mouse | Aim / fire in supported weapon context | Backspace (legacy) | Return/abandon context; check binding |

Settings include field-HUD customization, remapping, field of view, camera-motion comfort, gamepad, display recovery, alternate list inventory, independent audio channels and accessibility. Auto-walk can be enabled; default Z when enabled. Read [player settings](docs/player_settings.md) for full defaults, controller mapping and recovery behavior.

### Saves and state ownership

[Crossroads progress ledger](scripts/levels/crossroads_progress.gd) is shared, but the active map owns the namespace. It uses version 2 data, two checked snapshots (`<prefix>.0.json` and `<prefix>.1.json`) and a selection pointer. Migration/recovery must preserve earlier valid data. A rejected new-game handoff must not silently replace the selected Load Game pointer.

| Session | Default progress prefix (under `user://`) | New game prefix | Selection file |
| --- | --- | --- | --- |
| Verbove normal | `verbove_progress_v1` | `verbove_game_` | `verbove_selection.txt` |
| Verbove desk/test variant | `verbove_desk_progress_v1` | `verbove_desk_game_` | `verbove_desk_selection.txt` |
| Crossroads campaign | `crossroads_progress_v1` | `ashfall_game_` | `ashfall_current_profile.txt` |
| Crossroads desk playtest | `crossroads_playtest_progress_v1` | `ashfall_playtest_game_` | `ashfall_playtest_current_profile.txt` |

Settings are stored separately in `crossroads_options_v1.cfg` / `crossroads_playtest_options_v1.cfg`. On ordinary Windows project settings, `user://` corresponds to the project's Godot app_userdata directory under AppData; resolve it in the editor if uncertain. The source launcher's **logs** directory is different.

- Close the game before backing up/copying save files.
- Preserve both checked snapshots, pointer and options; do not edit or combine them manually when diagnosing a problem.
- Use a disposable QA profile or isolated playtest profile for failure, migration and reset work.
- `ASHFALL_EPHEMERAL_PROFILE`, `ASHFALL_HEADLESS_ACCEPTANCE`, `ASHFALL_DISABLE_THREAT` and other test switches are diagnostics, not normal-player settings.
- The map save-isolation runner creates a disposable project identity and data directory. Use it for automated map/pointer/recovery testing instead of touching the owner's actual saves.

## Architecture and source ownership

### Where to work

| Area | Entry point / owner |
| --- | --- |
| Project/renderer/version | [project.godot](project.godot) |
| Startup/menu and map switching | [ashfall_startup.tscn](scenes/levels/ashfall_startup.tscn), [ashfall_startup.gd](scripts/levels/ashfall_startup.gd), [ashfall_menu.tscn](scenes/levels/ashfall_menu.tscn) |
| Live worlds | [Verbove](scenes/levels/verbove.tscn), [Crossroads](scenes/levels/crossroads.tscn), [verbove.gd](scripts/verbove/verbove.gd), [crossroads_scene.gd](scripts/levels/crossroads_scene.gd) |
| Player input and locomotion | [exploration_player.gd](scripts/levels/exploration_player.gd), [natural_player.gd](scripts/levels/natural_player.gd), [ashfall_bindings.gd](scripts/levels/ashfall_bindings.gd) |
| Field orchestration | [crossroads_expedition.gd](scripts/levels/crossroads_expedition.gd), [expedition props](scripts/levels/crossroads_expedition_props.gd), [expedition sites](scripts/levels/crossroads_expedition_sites.gd) |
| Ledger, sources and variation | [crossroads_expedition_state.gd](scripts/levels/crossroads_expedition_state.gd), [crossroads_loot.gd](scripts/levels/crossroads_loot.gd), [crossroads_run_variation.gd](scripts/levels/crossroads_run_variation.gd) |
| Economy, saves and crafting | [crossroads_progress.gd](scripts/levels/crossroads_progress.gd), [crossroads_economy.gd](scripts/levels/crossroads_economy.gd), [crossroads_crafting_registry.gd](scripts/levels/crossroads_crafting_registry.gd) |
| Condition and inventory UI | [crossroads_field_condition.gd](scripts/levels/crossroads_field_condition.gd), [crossroads_pack_grid.gd](scripts/levels/crossroads_pack_grid.gd), [crossroads_inventory_icons.gd](scripts/levels/crossroads_inventory_icons.gd) |
| Settings and presentation | [crossroads_options.gd](scripts/levels/crossroads_options.gd), [UI scripts](scripts/ui/), [player scripts](scripts/player/), [equipment](scripts/equipment/) |
| Threat and atmosphere | [crossroads_threat.gd](scripts/levels/crossroads_threat.gd), [crossroads_threat_brain.gd](scripts/levels/crossroads_threat_brain.gd), [crossroads_horror_director.gd](scripts/levels/crossroads_horror_director.gd), [Verbove patrol](scripts/verbove/patrol.gd) |
| Map, traversal and streamed scenery | [field_map.gd](scripts/verbove/field_map.gd), [climber.gd](scripts/verbove/climber.gd), [dressing.gd](scripts/verbove/dressing.gd), [meadow.gd](scripts/verbove/meadow.gd), [woods.gd](scripts/verbove/woods.gd) |
| Sound | [crossroads_audio.gd](scripts/levels/crossroads_audio.gd), [field_acoustics.gd](scripts/levels/field_acoustics.gd), [production_audio_mix.gd](scripts/levels/production_audio_mix.gd) |
| Grading/tools | [scripts/post_lab](scripts/post_lab/), [assets/shaders](assets/shaders/), [Post Lab guide](docs/POST_LAB.md) |
| Authoring | [tools/art](tools/art/), [tools/verbove](tools/verbove/), [scene library](scenes/) |
| Test/review isolation | [dev](dev/), [tests](tests/), [tools](tools/), [export presets](export_presets.cfg) |

### Change boundaries

- **Scenes and assets:** author the source or generator first; verify instantiated world placement, collision and material state afterward. A generated `.scn` and reusable authoring scene are not interchangeable.
- **Items:** extend the existing stable registry, mass, category, icon, pickup, held visuals and recipe compatibility. Do not invent a second inventory system or change an ID only to redesign packaging.
- **Movement:** isolate controller changes from scenery; test stairs, slope, crouch, ceiling, acceleration, braking, foothold, input and floor contact with controlled fixtures and a real route.
- **UI:** bind to authoritative ledger and settings state. Interface drag/reorder must be reversible, not a second persistence system.
- **Audio:** alter cue balance and spatial presentation without corrupting transactions or adding hidden mandatory dependencies. Track provenance and redistribution limits.
- **Narrative:** do not turn historical text, prototypes, concept art or draft lore into implemented canon without approval.
- **Exports:** only runtime content ships. `dev/`, `tests/`, `docs/`, `tools/`, source assets, diagnostics, authoring and optional recordings stay out of the package per the preset filters and pack check.

## Development labs and visual tooling

### Isolated labs

Open the [catalog](dev/labs.tscn) with F6 or use Open Ashfall Labs.cmd. **F9** returns to the same selection, **F1** hides interface, **F4** resets a lab. Use the [developer-scene guide](dev/README.md) and [catalog source](dev/catalog.gd).

| Lab | Scene / use |
| --- | --- |
| Character | [character.tscn](dev/labs/character/character.tscn) — rig, individual joints and pose review |
| First-person equipment | [equipment.tscn](dev/labs/equipment/equipment.tscn) — hands, flashlight, watch, held food |
| Guns | [guns.tscn](dev/labs/guns/guns.tscn) — station weapon test presentation |
| Props | [props.tscn](dev/labs/props/props.tscn) — accurate scale and material comparison |
| Movement | [movement.tscn](dev/labs/movement/movement.tscn) — Natural/Classic, 0–8 kg, stairs, slopes, braking and clearance |
| Threat model | [threat.tscn](dev/labs/threat/threat.tscn) — isolated idle/walk presentation |
| Lighting | [lighting.tscn](dev/labs/lighting/lighting.tscn) — transit shelter light/shadow |
| Foley | [foley.tscn](dev/labs/foley/foley.tscn) — matched surface/distance listening |
| Station walkthrough | [police_station_full_review.tscn](dev/reviews/station/police_station_full_review.tscn) — E fixtures, N night, P repair stages |
| Other review scenes | [Review catalog](dev/reviews/README.md) — kitchen, field UI, door, vegetation, woodland |

Lab work is component evidence. A live gameplay change requires testing the intended village, including shared-system regressions in the other village when relevant.

### Post Lab (field visual review)

Verbove defaults to **Cold Hearth**. Ordinary release builds keep the village look without the editing dashboard; debug/editor and designated playtest builds expose the tool.

| Control | Behavior |
| --- | --- |
| F4 | Pause and open; return to the exact player position with F4/Esc |
| Shift+F4 | Clear overrides during walk |
| H | Hide controls for a clean frame |
| P | Save PNG plus matching JSON of look/camera/clock |
| B / L | Bypass look / isolated preview flashlight |
| Right mouse + WASD, Q/E, Shift | Fly inspection camera, vertical movement, faster travel |
| Wheel / Recenter | Inspection FOV / reset |
| Split, Pin A, Original A | Matched baseline vs candidate comparison |
| Ctrl+F, Ctrl+Z, Ctrl+Y | Find effect, undo, redo |

Useful presets: Market bend, St Michael's, Market interior, Mill co-op, M08 interior, Bell bridge, River sunset, Village from above, Granary street, Quarry ridge, Mill fields and Barley Rise aerial, Pear orchard, Rye bank, West hay and six field-building views. The source [Verbove camera registry](scripts/verbove/verbove.gd) is authoritative if older guide counts differ.

For every visual pass: frame the same location and camera, pin reference A, change one variable/group, save B with settings JSON, inspect day and night, then compare actual walking performance. The aerial cameras deliberately extend tree range/reduce haze. Do not interpret them as normal player draw distance or change the map to match a concept image.

Review targets: exposure and highlight rolloff, shadows, wet ground, natural muted palette, vegetation silhouette/density, atmospheric depth, restrained grain, useful darkness, realistic interiors and readable interactions. Compatibility limitations are explained in [POST_LAB.md](docs/POST_LAB.md#renderer-notes). Paused scene timing is not the same as a moving gameplay benchmark.

## Production programs and open work

### Status language

| Label | Meaning |
| --- | --- |
| Implemented | Source exists in the selected live revision |
| Lab / prototype | Isolated review; not necessarily reachable in the live game |
| Merged | Code is integrated; may still have outstanding gates |
| Automated pass | Named fixture completed on a specific revision/environment |
| Acceptance pending | Windows, hardware, manual, independent or other exit evidence missing |
| Accepted | Scope's actual exit criteria and owner review recorded |
| Proposed / locked | Do not implement without separate authorization |

### Program map

The [master roadmap](ROADMAP.md) is the formal historical phase index. Its field card is explicitly reviewed December 21, before the December 29 integration. Do not use it as the current village inventory without reconciliation.

| Program | Focus | Current treatment |
| --- | --- | --- |
| AF00 ANCHOR | Source audit, startup/physics, resource separation, clean export | Technical foundations exist; pin and repeat applicable checks on integrated main |
| PERF | Frame time, memory, streaming, renderer costs and packaging | Prior refactor done; current Windows and Verbove measurements still needed |
| AF01 EXTRACT | Mission, audio, return, retry and exactly-once settlement | Live loop exists; E04 uncoached route/listening and evidence-led E05 remain acceptance work |
| AF02 RETURN | Persistent stash, economy, preparation, cooking, water, medicine and repair | Core merged; R13 two expeditions/restart/preparation/loss evidence remains |
| AF03 DREAD | Threat, darkness, acoustic cues, vulnerability, environment and uncertainty | Foundation merged; current integrated Windows/human G01–G16 review outstanding |
| AF04 ROUTES | World survey, access routes, bridges, path alternatives and defects | Initial foundation merged; old Crossroads audit must be reconciled with new Verbove |
| AF05 HOMES / world content | Residential and furnished environment, terrain/roads, believable parcels | Actual expanded homes exist; formal phase and new-map acceptance need reconciliation |
| PLAYER / movement | Controller, input, body/grip/animation and equipment presentation | Gloved kit live; separate body and movement workstreams open |
| ASSET / presentation | Reusable props, textures, held/preview assets, attribution, cooking visuals | Integrated registry/asset passes exist; final runtime/hardware art reviews not implied |
| LORE | Regional identity and narrative | Draft/audit only; no new canon implementation without approval |
| AF06–AF12 | Representative slice, linked operations, content, alpha/beta, gold, care | Historical roadmap later scope; do not treat as delivered or authorize from this table |
| AX01 / AX02 | Additional area / co-op | Optional, separate decision |

### Open pull request queue — snapshot December 30

These were the nine open PRs at review time. They refer to older branches: compare against current `main` before copying fixes or checking off phases. A non-draft PR is not necessarily approved to merge.

| PR / branch | State | Next decision / reconciliation |
| --- | --- | --- |
| [#123](https://github.com/keepithandy/Ashfall/pull/123) `feature/village-terrain-s05-pilot` | Draft | S05/Blue Sill slope pilot on older map; decide if applicable to Verbove; actual controller route still needed |
| [#122](https://github.com/keepithandy/Ashfall/pull/122) `docs/af01-af02-current-roadmap` | Open | Compare AF01/AF02 audit and proposed field card against current two-map loop |
| [#121](https://github.com/keepithandy/Ashfall/pull/121) `docs/performance-current-crossroads-reconciliation` | Open | Reconcile performance assumptions with restored/expanded world, then measure new baseline |
| [#120](https://github.com/keepithandy/Ashfall/pull/120) `research/movement-phase-1-baseline` | Open | Review stair/controller correction and actual current-map fixture/acceptance before merge |
| [#119](https://github.com/keepithandy/Ashfall/pull/119) `draft/lore-01-regional-foundation` | Draft | Documentation and regional audit only; preserve explicit narrative approval boundary |
| [#118](https://github.com/keepithandy/Ashfall/pull/118) `docs/windows-playtest-log-guide` | Draft | Check latest launchers then retain useful diagnostic instructions |
| [#114](https://github.com/keepithandy/Ashfall/pull/114) `maint-02-test-inventory` | Open | Reconcile test inventory and obsolete lighting assertions with the current integration |
| [#112](https://github.com/keepithandy/Ashfall/pull/112) `player-02-physical-embodiment` | Draft | Separate architecture/rig work; verify live held-item boundary and owner approval |
| [#110](https://github.com/keepithandy/Ashfall/pull/110) `af04/routes-01-world-audit` | Draft | Preserve historical audit; replace stale expectations with current world survey |

Before resuming any program, inspect the [live pull request list](https://github.com/keepithandy/Ashfall/pulls) and latest head, diff the target branch against main, identify what is already integrated, and update the plan. Do not merge this entire list or mark a program complete simply to clear the queue.

## Verification and debugging

### Quick check matrix

Use official 4.7.2 stable for production acceptance, from a clean imported checkout. Test-specific fixtures may set disposable data automatically; inspect the fixture before executing it, particularly a save or real-world route test. Run graphical checks with a real renderer; headless cannot prove visually correct frames.

```powershell
& $env:GODOT_EXE --version
& $env:GODOT_EXE --headless --editor --import --path .
python tests/audit_environment.py
.\tools\Check-Labs.ps1 -Import
```

For routine focused smoke runs after import:

| Area | GDScript test under `tests/` |
| --- | --- |
| Default startup/menu | `smoke_verbove_startup.gd`, `smoke_startup.gd`, `smoke_intro_menu.gd` |
| Current Verbove landscape, routes, map, field buildings | `smoke_verbove.gd` (pass `-- --verbove`) |
| Tower traversal | `smoke_verbove_ladder.gd` (pass `-- --verbove`) |
| Environment/streamed details | `smoke_clutter.gd`, `smoke_barns.gd` |
| Shared movement | `smoke_player_movement.gd` |
| Station/interaction | `smoke_police_station_asset.gd`, `smoke_interaction_motion.gd` |
| Mission, pack, ledger and persistence | `smoke_field_kit.gd`, `smoke_expedition_state.gd`, `smoke_pack_grid.gd`, `smoke_crossroads_progress.gd`, `smoke_return_balance.gd` |
| Kitchen and craft | `smoke_field_kitchen.gd`, `smoke_crafting_registry.gd`, `smoke_cooking_playtest.gd` |
| Flashlight | `smoke_flashlight_maintenance.gd` |
| Threat and acoustics | `smoke_crossroads_threat.gd`, `smoke_patrol_briefing.gd`, `smoke_audio_acoustics.gd` |
| Settings and Post Lab | `smoke_settings.gd`, `smoke_post_lab.gd` (Post Lab uses `-- --desk-playtest`) |

Examples explicitly documented for this current project:

```powershell
& $env:GODOT_EXE --headless --path . --script res://tests/smoke_verbove_startup.gd
& $env:GODOT_EXE --headless --fixed-fps 60 --path . --script res://tests/smoke_verbove.gd -- --verbove
& $env:GODOT_EXE --headless --fixed-fps 60 --path . --script res://tests/smoke_verbove_ladder.gd -- --verbove
& $env:GODOT_EXE --headless --fixed-fps 60 --path . --script res://tests/smoke_post_lab.gd -- --desk-playtest
python tests/run_map_save_isolation.py --godot "$env:GODOT_EXE"
.\tools\Check-Labs.ps1 -Only 'character'
```

The four-process map-save runner verifies seed, switch, interrupted recovery and restart using isolated project identity and externally compared file bytes. It is particularly important after startup, selection or persistence changes.

Use [tests/test_disposition.json](tests/test_disposition.json) and [reusable scene inventory](tests/reusable_scene_inventory.json) to distinguish live, fixture, replace and retire classifications. Those files contain older reviewed revisions; reconcile statuses against the changed source instead of assuming all tests remain live or passing.

### GitHub Actions

| Workflow | Trigger / purpose |
| --- | --- |
| [Main whitespace check](https://github.com/keepithandy/Ashfall/actions/workflows/main-whitespace.yml) | Every main push; checks changed line whitespace only |
| [Development labs](https://github.com/keepithandy/Ashfall/actions/workflows/labs.yml) | Source/lab-specific push and PR path filters, manual dispatch; imports and headless lab checks |
| [Environment foundation](https://github.com/keepithandy/Ashfall/actions/workflows/environment-foundation.yml) | Explicit full acceptance dispatch; static, visual, movement, station, persistence, threat and route gates |
| [ANCHOR A01](https://github.com/keepithandy/Ashfall/actions/workflows/anchor-a01.yml) | Focused technical baseline on applicable revision |
| [Grass](https://github.com/keepithandy/Ashfall/actions/workflows/grass-coverage.yml), [material](https://github.com/keepithandy/Ashfall/actions/workflows/material-candidates.yml), [woodland](https://github.com/keepithandy/Ashfall/actions/workflows/woodland-v1.yml) | On-demand specialized acceptance; assess applicability to changed map/content |

A documentation-only push may trigger only the whitespace check. A green badge is not a comprehensive QA result. Check the exact run, branch, SHA, job/step output, relevant artifacts and limitations.

### Regression triage playbook

| Symptom | Inspect first | Required evidence |
| --- | --- | --- |
| Startup hangs or Load Game wrong | Startup scene, selection pointer, profile and ready markers | Cold/warm import, correct map and rejected-startup recovery |
| Stuck at door, stairs or terrain | Player collision, foundation, contact/slope, step clearance and access geometry | Reproduce exact transform/heading/controller; focused fixture plus live walk |
| Asset floating/clipping | Actual instanced transform, origin, mesh and collision; not just isolated model | Matched screenshot and physical route or interaction |
| Wrong item/duplicated stock | Registry ID, pack mass, stash/ledger, transaction path | Before/after manifest, cancellation/retry, restart and conservation |
| Dark/washed-out scene | Exposure, sky clock, grade, material, flashlight settings and renderer | Matched day/night captures with exact look/settings JSON |
| FPS/stutter | Current frame-time route; draw/stream resource changes; CPU/GPU constraints | Repeated before/after timings on identical configuration |
| Sound absent or too harsh | Source path, bus, optional pack, attenuation and settings | Normal/no-pack listening and real hardware output |
| Export error | Version/templates, clean source, resource inclusion, pack audit | Import/export/pack logs and manifest; fresh Windows launch |

### Minimum manual acceptance on one named Windows candidate

- [ ] Record SHA, project version, engine, source/export, GPU/CPU, resolution, settings, save mode and audio pack choice.
- [ ] Cold/warm startup, menu input/settings and load correct village after selecting it; no rejected-selection corruption.
- [ ] Verbove market to station, alternate route, house threshold/search, bridge, farm gate and ladder.
- [ ] Crossroads desk/campaign spot check where shared systems changed.
- [ ] One uncoached extraction with normal threat and independent listening; retry interruption and one correct payout.
- [ ] Two actual expeditions across restart; store, cook/eat, refill/boil/drink, first aid/repair, return, failure and ledger reconciliation.
- [ ] Flashlight, watch, hand/held presentation, stance/movement, pack/store, bindings and gamepad/accessibility review.
- [ ] Matched rendered FPS/frame time, memory cycles and stutter evidence on target PC; note route and weather/time.
- [ ] Verified Windows package launch, clean close/restart, exported resources and credits; no dev tools or test flags in ordinary release.
- [ ] Record defects and limitations; owner acceptance on the exact candidate, not a neighboring commit.

## Performance workflow

- **Baseline before optimization.** Main has changed substantially since earlier Crossroads-only and trimmed-vegetation benchmarks. Prior figures are historical, not expected current Verbove numbers.
- Keep comparative runs in clean separate checkouts and record revision, resolution, renderer, MSAA, grass/vegetation range, grade, VSync/FPS limit, audio, time and route.
- Separate cold import/shader preparation from warm gameplay, CPU physics/controllers from rendering and streaming, and diagnostic routes from normal human play.
- Measure median, p95, p99 and worst frame time; 1% low FPS, hitch count (including >50 ms), resource/memory changes and actual traversal. Average FPS alone is inadequate.
- For effects, compare A/B from an identical camera; for world streaming use a repeated moving route. A paused Post Lab p95 is a different measurement from a moving benchmark.
- The Crossroads benchmark runner is specific to its diagnostic/guided/woodland routes; it is not a Verbove benchmark. Develop a matched Verbove route before claiming map-wide gains.

Example from a **clean Crossroads checkout**, with a recorded candidate SHA:

```powershell
.\tools\Measure-CrossroadsWalk.ps1 -GodotExe $env:GODOT_EXE -ReceiptName 'crossroads-baseline' -Runs 3 -Grass '1.0' -Msaa 0 -Resolution '1280x720'
```

Its logs, manifest and segment JSON go under `receipts/overhaul/<receipt-name>/`. Normal audio, guided mode and woodland approach are explicit alternative flags, not interchangeable baselines. Preserve receipts outside the ignored folder when they are needed for review.

Reference: [Performance master plan](docs/performance/PERFORMANCE_MASTER_PLAN.md), [performance audit](docs/performance/PERFORMANCE_AUDIT.md), [current runtime hot paths](docs/performance/PERF_04_RUNTIME_HOT_PATHS.md), [performance standard](docs/CROSSROADS_PERFORMANCE_STANDARD.md), [asset production standard](docs/performance/ASSET_PRODUCTION_STANDARD.md). Open PR #121 is an older-source documentation reconciliation, not a current benchmark result.

## Windows build and itch.io handoff

This section is a production checklist, not an assertion that a candidate is approved or uploaded. Keep the source repository and release distribution separate.

### Export presets

[export_presets.cfg](export_presets.cfg) defines Windows x86_64, non-embedded PCK output and exclusions.

| Preset | Purpose | Notes |
| --- | --- | --- |
| Windows Development | Normal review build; used by script for debug or release export | No custom playtest feature; a debug binary can expose Post Lab |
| Crossroads Playtest | Dedicated Crossroads test package | Custom `crossroads_playtest` feature |
| Verbove Playtest | Dedicated Verbove test package | Custom `crossroads_playtest,verbove` features; developer tooling enabled |

For a normal public-facing candidate, review the actual intended release preset/feature selection and verify that the dashboard is not available. Do not accidentally ship the debug/test export as a normal release. Install matching official export templates first.

### Clean local candidate

The existing [Build-Ashfall.ps1](tools/Build-Ashfall.ps1) requires a versioned, clean checkout, Godot closed, and an exact official 4.7.2 version. It checks import and export logs, EXE/PCK presence and development-resource exclusion. It accepts only unstaged tracked `.import` EOL-only differences, not arbitrary asset edits.

```powershell
git status --short --branch
git rev-parse HEAD
.\tools\Build-Ashfall.ps1 -GodotExe $env:GODOT_EXE
# After review, a separate release-mode local candidate:
.\tools\Build-Ashfall.ps1 -GodotExe $env:GODOT_EXE -Release
```

Output default: `%LOCALAPPDATA%\Ashfall\Builds\<12-character-sha>-debug` or `-release`. It creates a separate `<directory>-receipts` folder; it refuses existing output directories rather than overwriting. The candidate contains **Ashfall.exe**, **Ashfall.pck**, **FIELD-FOLEY-CREDITS.txt** and **build-manifest.json**. The manifest still records `releaseApproved=false` and `windowsLaunchVerified=false`. Exporting does not confer approval.

The [package verifier](tools/verify_windows_candidate.py) is specifically an A05 **debug-candidate** verifier. It requires a full SHA and checks root members, file sizes and SHA-256 against that manifest; it must not be presented as a release-mode validator.

```powershell
$revision = git rev-parse HEAD
$debugDir = Join-Path "$env:LOCALAPPDATA\Ashfall\Builds" ($revision.Substring(0,12) + '-debug')
python .\tools\verify_windows_candidate.py "$debugDir" --revision "$revision"
```

For a release-mode candidate, compare actual hashes to its manifest and separately review the release package contract; the existing debug-only verifier will intentionally reject a release-mode manifest. Keep its matching EXE and PCK beside one another. Never substitute a PCK from another revision.

### Asset and credit review

- Read [Verbove model credits](assets/models/verbove/CREDITS.md), [environment direction/references](docs/VERBOVE_REFERENCES.md), [audio credits](assets/audio/CREDITS.md), [field foley credits](assets/audio/field_foley/CREDITS.txt), [firearms sound credits](assets/audio/firearms/CREDITS.md), [font license](assets/ui/fonts/OFL.txt), and [ground clutter sources](scenes/props/ground_clutter/SOURCES.md).
- Verify every redistributed model, texture, font, cue and music recording, including third-party asset licenses and required credit files. Ownership of source access is not the same as redistribution permission.
- Optional recorded sound pack is excluded by the current packaging flow; keep it excluded unless redistribution rights and revised package requirements are confirmed. Do not distribute raw external reference photographs or private concept/reference files as game assets.
- Confirm the export pack excludes `dev/`, documentation, tests, tools, source files and diagnostic assets. Never upload `.git/`, editor cache, build logs, credentials or personal saves.

### Itch.io release checklist

- [ ] Change repository visibility intentionally, with access/backups checked; do not rely on private status until verified. Previously public copies may still exist.
- [ ] Pin the chosen clean candidate SHA and project/export version; resolve any release blockers.
- [ ] Export the intended normal Windows release build, not the source ZIP or test range package.
- [ ] Verify package contents, manifest/hashes, license/credit inclusion, clean launch and return/restart in a fresh test folder on Windows with no local Godot project.
- [ ] Assemble a player-facing ZIP with the matching EXE/PCK and required credits. Keep internal QA receipts separate.
- [ ] Create the itch.io game page with separate public gameplay description, current screenshots, accurate supported platform and controls/known issues. Do not copy the internal handbook or open PR list into the store page.
- [ ] Upload the verified package to a restricted/draft test listing first; download and extract the uploaded file independently and test that copy.
- [ ] Record exact uploaded filename, hash, version, candidate SHA, release notes and observed results. Promote publication only when explicitly approved.
- [ ] After a bugfix, create a new revision-specific package; preserve prior release record and provide an accurate changelog rather than silently replacing history.

Historical handoff: [AF00 Windows Playtest Handoff](docs/production/AF00_WINDOWS_PLAYTEST_HANDOFF.md). Its December 12 receipt is historical. Current Verbove starts at the market, not the earlier reception or South Road location.

## Reference captures

Actual in-engine frames captured on December 30 from the integrated Verbove source at `96858b1` (gameplay equivalent to `11fb9956`), using Godot **4.8 stable** and software Mesa GL Compatibility because 4.7.2 was not available in the capture environment. The village reported playable readiness, 60 homes, 67 roads/paths and 419 sources. Capture cameras are built-in Post Lab views with **Cold Hearth**, HUD hidden, an ephemeral profile, threat disabled and 1280 × 720 output; the aerial camera changes range/haze for survey. The capture environment reported GL texture-leak diagnostics during shutdown; the target engine/renderer has not been checked against those diagnostics. These are visual references only, not Windows hardware, normal-player traversal or release acceptance. WebP copies are compressed from the actual rendered frames.

| Market bend / arrival | St Michael's church |
| --- | --- |
| ![Verbove market shelter and road](docs/screenshots/verbove/market-bend.webp) | ![Verbove St Michael's church](docs/screenshots/verbove/church.webp) |
| **M08 abandoned-house interior** | **Village survey overview** |
| ![Overgrown furnished house interior in Verbove](docs/screenshots/verbove/abandoned-home.webp) | ![Verbove aerial survey of roads, creek and parcels](docs/screenshots/verbove/village-overview.webp) |
| **Long Stubble barn** | **Older Crossroads references** |
| ![Walk-in Long Stubble threshing barn](docs/screenshots/verbove/long-stubble-barn.webp) | [Crossroads survival captures](docs/ASHFALL_SURVIVAL_UPDATE.md) · [December 20 screenshot index](docs/screenshots/2026-12-20-crossroads/README.md) |

Use these as initial visual baselines. Later captures should specify map, scene/camera, time, grade, build/SHA, engine, render resolution and graphics settings. Do not replace dated evidence with unlabelled concept art.

## Documentation index and maintenance

| Topic | Authoritative / useful reference |
| --- | --- |
| Phase gates | [Master roadmap](ROADMAP.md) · [AF00 recovery ledger](docs/production/MASTER_RECOVERY_2026-12-15.md) |
| World | [Verbove](docs/VERBOVE.md) · [Environment references](docs/VERBOVE_REFERENCES.md) · [Crossroads developer guide](docs/CROSSROADS_DEVELOPER_GUIDE.md) |
| Route audit | [AF04 entry](docs/production/AF04_ROUTES_ENTRY.md) · [Source survey](docs/production/AF04_SOURCE_SURVEY.md) · [Route reconciliation](docs/production/AF04_ROUTE_RECONCILIATION.md) |
| Mission | [Station mission guide](docs/ASHFALL_POLICE_MISSION_START.md) · [AF01 route](docs/production/AF01_E01_ROUTE.md) · [Retry](docs/production/AF01_E02_RETRY.md) · [Uncoached playtest](docs/production/AF01_E04_PLAYTEST.md) |
| Survival | [Survival update](docs/ASHFALL_SURVIVAL_UPDATE.md) · [Return accounting](docs/production/AF02_RETURN_R01.md) · [Crafting](docs/production/AF02_R06_CRAFTING.md) · [Cooking](docs/production/AF02_R07_COOKING.md) · [Water](docs/production/AF02_R08_WATER.md) · [Medical](docs/production/AF02_R09_MEDICAL.md) · [Equipment](docs/production/AF02_R10_EQUIPMENT.md) |
| Horror and audio | [DREAD entry](docs/production/AF03_DREAD_ENTRY_PACKAGE.md) · [Windows acceptance packet](docs/production/AF03_DREAD_WINDOWS_ACCEPTANCE.md) · [AF01 audio](docs/production/AF01_E03_AUDIO.md) |
| Access, player and labs | [Player settings](docs/player_settings.md) · [Player labs](docs/player_labs.md) · [Development scenes](dev/README.md) |
| Post processing | [POST Lab](docs/POST_LAB.md) |
| Performance | [Performance plan](docs/performance/PERFORMANCE_MASTER_PLAN.md) · [Audit](docs/performance/PERFORMANCE_AUDIT.md) · [Asset standard](docs/performance/ASSET_PRODUCTION_STANDARD.md) |
| Windows preflight | [Windows handoff](docs/production/AF00_WINDOWS_PLAYTEST_HANDOFF.md) · [Presets](export_presets.cfg) · [Build script](tools/Build-Ashfall.ps1) · [Verifier](tools/verify_windows_candidate.py) |
| Source/test status | [Test disposition](tests/test_disposition.json) · [Resource inventory](tests/reusable_scene_inventory.json) · [Actions](https://github.com/keepithandy/Ashfall/actions) · [PRs](https://github.com/keepithandy/Ashfall/pulls) · [Commits](https://github.com/keepithandy/Ashfall/commits/main/) |

### Record for each new work package

Copy this template into the relevant phase/bug/asset document or PR rather than accumulating every test log in this README:

```text
Work ID / title:
Date:
Owner approval / scope:
Base SHA / branch:
Candidate SHA:
Existing implementation audited:
Changed files / contracts:
Commands and exact environment:
Automated results / evidence:
Rendered captures (map, pose, look, settings):
Manual/hardware results:
Known defects / unverified areas:
Acceptance decision:
Next smallest task:
```

### Keep this handbook current

After a meaningful gameplay integration, update the review date/live SHA, default launch profile, current world counts and exact current PR snapshot. Revise commands only after verifying the relevant script/scene/preset exists. Mark previous baseline measurements historical; preserve old captures and evidence with their dates. Move detailed phase evidence to its dedicated document. Avoid unrelated rewrites, unsupported claims of completion or duplicate plans.

**GitHub is the engineering record. Itch.io is the player-facing distribution record.** The owner approves what crosses from one to the other.
