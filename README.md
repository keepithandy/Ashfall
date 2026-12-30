<div align="center">
  <img src="docs/roadmap-assets/readme-wordmark.png" alt="ASHFALL" width="520">

  <h3>N O R T H L I N E &nbsp; / &nbsp; G A M E &nbsp; D E V E L O P M E N T</h3>

  <p><strong>ENTER THE QUIET. FIND WHAT REMAINS. MAKE IT HOME.</strong></p>

  ![Windows PC](https://img.shields.io/badge/PLATFORM-WINDOWS%20PC-343b39?style=flat-square)
  ![Single-player](https://img.shields.io/badge/MODE-SINGLE%20PLAYER-343b39?style=flat-square)
  ![Playable alpha](https://img.shields.io/badge/STAGE-PLAYABLE%20ALPHA-8f7954?style=flat-square)
  ![Godot 4.7.2](https://img.shields.io/badge/ENGINE-GODOT%204.7.2-478cbf?style=flat-square&logo=godotengine&logoColor=white)

  [The world](#the-world) · [Survival](#how-ashfall-plays) · [Playtest](#playtest) · [Controls](#controls) · [Development](#development)
</div>

---

Ashfall is a first-person, single-player survival-horror extraction game by **Northline**, set in a fictional Ukrainian settlement inspired by the rural landscapes, architecture and everyday life of the 1980s.

The roads are quiet. The houses have been left behind. Familiar objects remain where people once used them, and the safest route home is rarely the one you intended to take.

Explore on foot, search abandoned buildings, manage dwindling supplies and return to the police station with what you recover. Ashfall is designed around grounded environments, physical interaction, limited information and the tension of deciding whether to press farther into the unknown.

> **In active development.** This is a playable alpha, not a finished campaign. Features described as development or test-range work are not promises of release content.

## The world

### Verbove · Вербове

**The main playable village.** Verbove is the default location from the main menu following the December 29 integration. It begins at the market green, with roads branching into residential streets, working farmland and wooded outskirts.

| World detail | Current Verbove layout |
| --- | --- |
| Survey footprint | 1,400 × 1,500 m (2.1 km²) |
| Residential survey | 60 home locations |
| Agricultural access | 40 farm gates |
| Walk-in field buildings | 12 |
| Searchable locations | 419 |

The village includes the market and grocery, church and overgrown cemetery, police station, mill shop, water tower, creek crossings, orchards, barns and field lanes. The interactive paper map follows the actual terrain survey and parcel boundaries, with field names, building entrances, gates and custom bearings.

Built around a coherent rural settlement rather than a collection of disconnected arenas, the environment is intended to feel like a real place abandoned over time.

[Explore the Verbove field guide →](docs/VERBOVE.md) · [Environment direction and references →](docs/VERBOVE_REFERENCES.md)

### Crossroads

**A separate playable test range and earlier campaign.** Crossroads remains available for evaluating housing, movement, equipment, station interaction and the extraction loop. Its progress is kept separate from Verbove.

The integrated housing layout contains 30 homes and 186 searchable locations according to the current playtest documentation. The reception loadout is available in the desk playtest; the original South Road campaign remains separately accessible.

<sub>Both locations are work in progress. The surveyed dimensions and content counts describe this development snapshot, not the eventual scope of Ashfall.</sub>

## How Ashfall plays

- **Explore:** Follow roads, farm tracks and footpaths, or use the paper map to find another route.
- **Search:** Open cupboards, wardrobes, chests and drawers. New expeditions redistribute supplies and service records without moving the village itself.
- **Survive:** Food, hydration, stamina, health, pack capacity and flashlight charge matter before as well as during an assignment.
- **Prepare:** Recover provisions, manage the pack and station storage, use the kitchen and prepare for the next trip.
- **Return:** Recover the mission records and file them at the station. Stored goods and expedition progress feed into later runs.
- **Stay alert:** A patrol is active during assignments. Sound, visibility, equipment and the choice of route matter. The horror and encounter systems remain under development.

<details>
<summary><strong>Field equipment and systems</strong></summary>

- First-person movement, sprinting, crouching, adjustable camera motion and hold-to-zoom.
- A battery-powered flashlight, wristwatch synchronized to the sky clock, gloved held-item presentation and inventory inspection.
- Drag-and-drop pack and stash grids, alternate list view, sorting and capacity limits.
- Field provision consumption, the station kitchen, medical preparation and equipment maintenance foundations.
- Dynamic day/night lighting, environmental ambience, and adjustable field HUD.
- Station weapon test loadouts in the Crossroads desk playtest. This is not a statement of the final combat or progression design.

The broader survival, horror and persistence systems still require integrated human and Windows hardware acceptance.

</details>

## Latest integration

The [December 29, 2026 integration](https://github.com/keepithandy/Ashfall/commit/11fb9956a2ae6625560bd2f124a460bc54a52e82) substantially expands the playable world:

- Verbove becomes the default destination, with separate village saves and menu-based location switching.
- Furnished homes, public buildings, agricultural structures, terrain, roads and scenery expand the rural environment.
- Paper-map travel includes named fields, entrances and navigational bearings.
- Field equipment, Crossroads playtest tooling and Windows launchers are integrated.
- The Post Lab gains village inspection views and environmental grading controls.
- Asset and test inventories are reconciled; the integration commit reports map-switching, recovery, export and attribution checks.

Recent work also includes independent menu-music volume, configurable accessibility and HUD settings, survival drain continuity, first-person equipment, the station refit and physical stone distractions.

## Playtest

**Target platform:** Windows PC · **Engine:** Godot 4.7.2 stable · **Renderer:** GL Compatibility

### From a prepared Windows playtest

Keep `Ashfall.exe` and its matching `Ashfall.pck` together. Start the executable and choose **New Game** or **Load Game** for the selected location. Use the location selector above New Game (or **F2** from the menu) to switch villages.

### From a development checkout

Open [project.godot](project.godot) with Godot 4.7.2, allow the initial asset import to finish, then press **F5**. Alternatively, use the Windows launchers below with `GODOT_EXE` pointing to your Godot executable if it is not installed at the expected path.

| Launcher | Purpose |
| --- | --- |
| [Play Ashfall.cmd](Play%20Ashfall.cmd) | Main game menu; Verbove by default |
| [Play Verbove.cmd](Play%20Verbove.cmd) | Verbove |
| [Play Crossroads Lab.cmd](Play%20Crossroads%20Lab.cmd) | Crossroads desk playtest |
| [Open Verbove Post Lab.cmd](Open%20Verbove%20Post%20Lab.cmd) | Temporary Verbove grading and survey session |
| [Play Crossroads Playtest.cmd](Play%20Crossroads%20Playtest.cmd) | Dedicated Crossroads playtest launcher |

For the original Crossroads campaign and its saves, run `Play Ashfall.cmd --campaign` or pass `-- --campaign` to Godot.

The [PowerShell launcher](tools/Play-Ashfall.ps1) also supports an explicit Godot executable and a clean-checkout fast-forward update. Build presets are defined in [export_presets.cfg](export_presets.cfg); the designated playtests expose development tools that ordinary releases exclude.

### Play Verbove

Start at the market shelter. Press **M** to unfold the village map. Select **D** for the police station, then close the map and follow your bearing. **E** interacts with the reception paperwork and other usable objects. The [Verbove field guide](docs/VERBOVE.md) describes landmarks, map controls and navigation without requiring the editor.

### Play Crossroads

Use the desk playtest for the reception equipment and shooting test, or the original campaign for the South Road approach. The [survival update](docs/ASHFALL_SURVIVAL_UPDATE.md) explains condition indicators, flashlight continuity and station changes. The [station mission guide](docs/ASHFALL_POLICE_MISSION_START.md) covers the existing extraction workflow.

### Try the field kit

Open the pack with **Tab**. Use **F** to operate the flashlight, hold **T** to read the watch, and hold middle mouse to zoom when the firearm is stowed. Search a building, bring supplies to **Records & Evidence**, and try storing them before filing the mission records. Use the station hotplate between trips and check the available preparation options.

## Controls

| Input | Action | Input | Action |
| --- | --- | --- | --- |
| **W A S D** | Move | **Mouse** | Look |
| **Shift** | Sprint | **C** | Crouch |
| **J** | Toggle jog | **Space** | Jump |
| **E** | Interact / search | **Tab** | Pack |
| **F** | Flashlight | **Hold T** | Watch |
| **Q** | Cycle held items | **H** | Inspect |
| **Hold middle mouse** | 4× zoom | **M** | Verbove map |
| **G** | Throw stone | **X** | Stow / draw |
| **Esc** | Pause / close menu | **F4** | Post Lab, where available |

Keyboard and mouse bindings are configurable. Controller input, independent sound levels, reduced motion, optional HUD guidance and inventory list view are available in Settings. Weapon-specific inputs and older-profile bindings are covered in the [player settings guide](docs/player_settings.md).

## Development

Ashfall is being developed in Godot with dedicated review scenes and revision-pinned testing. The full-body player rig remains a lab asset; live gameplay uses first-person equipment presentation.

| Area | Resources |
| --- | --- |
| Village world | [Verbove field guide](docs/VERBOVE.md) · [Crossroads developer guide](docs/CROSSROADS_DEVELOPER_GUIDE.md) |
| Visual direction | [Post Lab](docs/POST_LAB.md) · [Environment references](docs/VERBOVE_REFERENCES.md) |
| Equipment and movement | [Development labs](dev/README.md) · [Player checks](docs/player_labs.md) |
| Production | [Master roadmap](ROADMAP.md) · [Performance plan](docs/performance/PERFORMANCE_MASTER_PLAN.md) |
| Attribution | [Verbove model credits](assets/models/verbove/CREDITS.md) · [Audio credits](assets/audio/CREDITS.md) |

### Station walkthrough

For a standalone building review, use [Open Ashfall Station.cmd](Open%20Ashfall%20Station.cmd) or open the [station review scene](dev/reviews/station/police_station_full_review.tscn) in the editor with **F6**. For broader development previews, open [Ashfall Labs](Open%20Ashfall%20Labs.cmd). Use **F5** for the live game.

### In-game captures

The following existing captures document the earlier Crossroads survival pass, rather than the new Verbove environment.

| Crossroads road | Station kitchen |
| :---: | :---: |
| ![Crossroads road and field HUD](docs/screenshots/survival/road.png) | ![Police station kitchen](docs/screenshots/survival/kitchen.png) |

[More Crossroads survival screenshots and notes](docs/ASHFALL_SURVIVAL_UPDATE.md)

### Verification

[![Development labs](https://github.com/keepithandy/Ashfall/actions/workflows/labs.yml/badge.svg?branch=main)](https://github.com/keepithandy/Ashfall/actions/workflows/labs.yml)
[![Main whitespace check](https://github.com/keepithandy/Ashfall/actions/workflows/main-whitespace.yml/badge.svg?branch=main)](https://github.com/keepithandy/Ashfall/actions/workflows/main-whitespace.yml)

The December 29 integration passed both of the push workflows above. Those receipts do **not** establish final visual quality, hardware performance or independent player acceptance. See the guides for the available village, ladder, field-kit, lab and Post Lab checks. The [master roadmap](ROADMAP.md) is an engineering ledger; its December 21 field card is historical and should not be treated as the current live-world inventory.

---

<div align="center">
  <strong>ASHFALL</strong> &nbsp; / &nbsp; NORTHLINE<br>
  <sub>Playable alpha · Built in Godot · Under active development</sub>
</div>
