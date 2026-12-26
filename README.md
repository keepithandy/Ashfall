<div align="center">

# A S H F A L L

### N O R T H L I N E  &nbsp; / &nbsp;  G A M E  D E V E L O P M E N T

**ENTER THE QUIET. FIND WHAT REMAINS. MAKE IT HOME.**

![Genre: Extraction survival horror](https://img.shields.io/badge/GENRE-EXTRACTION%20HORROR-8b4c36?style=for-the-badge)
![Engine: Godot 4.7.2](https://img.shields.io/badge/GODOT-4.7.2-478cbf?style=for-the-badge&logo=godotengine&logoColor=white)
![Platform: PC](https://img.shields.io/badge/PLATFORM-PC-344238?style=for-the-badge)
![Stage: Environment production](https://img.shields.io/badge/STAGE-PLAYABLE%20SOLO%20ALPHA-b79a61?style=for-the-badge)

[![Acceptance workflow](https://github.com/keepithandy/Ashfall/actions/workflows/environment-foundation.yml/badge.svg?branch=main)](https://github.com/keepithandy/Ashfall/actions/workflows/environment-foundation.yml)
![Mode: Solo first](https://img.shields.io/badge/MODE-SOLO%20FIRST-39463c?style=flat-square)
![Renderer: Compatibility](https://img.shields.io/badge/RENDERER-COMPATIBILITY-53666b?style=flat-square)

**A realistic, first-person extraction survival horror game set in a quiet, increasingly dangerous rural world.**

[Overview](#01--the-game) · [Playtest](#02--enter-crossroads) · [World](#03--the-world) · [Dashboard](#04--development-intelligence) · [**Master roadmap**](ROADMAP.md) · [Documentation](#09--field-library)

</div>

**Development scenes** · [Scene guide](dev/README.md) · [Open Ashfall Labs.cmd](Open%20Ashfall%20Labs.cmd)

On Windows, double-click the launcher in your checkout. In Godot, open [dev/labs.tscn](dev/labs.tscn) and press **F6**. Choose a lab for a single subject or switch to **Existing reviews** for the station, kitchen, UI and environment. **F9** returns to the list.

> [!TIP]
> **[Open the master roadmap](ROADMAP.md)**
>
> [Current work](ROADMAP.md#field-card) · [All phases](ROADMAP.md#phase-index) · [Next tickets](ROADMAP.md#first-ten-tickets) · [Evidence and tests](ROADMAP.md#test-bench) · [Resume work](ROADMAP.md#restart-in-five-minutes)

---

> [!IMPORTANT]
> **Current playtest** · New Game starts on the southern road. Head north to [police reception](docs/ASHFALL_POLICE_MISSION_START.md) or the field board to start Operation 01. The [MP-04 reset](docs/masterplan/MP04_RESIDENTIAL_RESET.md) retired the twelve residential placements and reserved 30 plots. Six mission cases remain. The household counts, images and walkthrough targets below describe earlier builds.

## 01 · The Game

Ashfall is Northline’s PC-first extraction horror project. The intended experience is grounded in believable places: rural homes, overgrown boundaries, weathered infrastructure, quiet roads and the uncertainty of returning alive. Exploration should feel purposeful; the environment itself should communicate risk before any threat becomes visible.

| Production identity | Direction |
| :--- | :--- |
| **Studio** | Northline |
| **Perspective** | First person |
| **Genre** | Extraction looter / survival horror |
| **Art direction** | Realistic, restrained, readable |
| **Platform** | PC first; Windows playtest priority |
| **Multiplayer** | Single-player first; co-op after solo acceptance |
| **World structure** | Distinct expedition areas with an open-world feel |
| **Release direction** | A small, complete solo experience before expanding scope |

### Design pillars

| Pillar | Player experience |
| :--- | :--- |
| **01 / Atmosphere** | Silence, distant weather and believable human traces rather than constant spectacle. |
| **02 / Exploration** | Read the terrain, discover routes, use recognizable landmarks and choose where to risk going. |
| **03 / Consequence** | Tension between what can be recovered and what can be lost. |
| **04 / Return** | Persistent rewards and reasons to revisit locations. |
| **05 / Restraint** | Build a convincing small world before increasing map count, enemy variety or mechanical complexity. |

### Implemented first expedition loop — internal prototype

```mermaid
flowchart LR
    A["Prepare and brief"] --> B["Enter the region"] --> C["Explore and scavenge"]
    C --> D{"Continue or leave?"}
    D -->|"Risk more"| C
    D -->|"Extract"| E["Reach exit"] --> F["Return and retain rewards"] --> A
    D -->|"Failed run"| G["Resolve losses"] --> A
    classDef safe fill:#344238,color:#fff,stroke:#87917d;
    classDef danger fill:#713c31,color:#fff,stroke:#ba8062;
    class A,B,E,F safe;
    class D,G danger;
```

---

## 02 · Enter Crossroads

<table>
<tr><td><strong>BUILD PROFILE</strong></td><td><strong>PLAYTEST PROFILE</strong></td></tr>
<tr><td>Godot 4.7.2<br>GDScript / Godot scenes<br>Compatibility (OpenGL)<br>1280 × 720 default viewport</td><td>Single-player extraction prototype<br>First-person movement<br>Police reception and field briefing<br>One hostile, unarmed player</td></tr>
</table>

Open [`project.godot`](project.godot) in Godot 4.7.2, press **F5**, and choose **New Game** or **Load Game**. For a separate persistent save profile, use `tools/Play-Ashfall.ps1 -PlaytestProfile`. See the [Operation 01 rules](ROADMAP.md#operation-01-contract) and [earlier playtest notes](docs/PRODUCTION_ASSET_PASS_03.md).

### Windows — recommended

Install the project’s Godot version and Git. For a new checkout:

```powershell
git clone https://github.com/keepithandy/Ashfall.git
Set-Location Ashfall
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\Play-Ashfall.ps1 -Update
```

For an existing clean Git checkout, use the last command from its root. Set `GODOT_EXE` or provide the executable path when prompted. Close other Godot instances before launch. The `-Editor` switch opens the editor rather than the game.

> [!NOTE]
> If you downloaded a ZIP rather than cloning Git, omit `-Update`. A ZIP is not a Git repository and cannot run `git pull`. Open `project.godot` directly with Godot if preferred.

### Optional environmental audio

```powershell
python tools/install_crossroads_audio.py
```

The installer fetches eleven pinned recordings and verifies the downloaded bytes. The optional recordings augment the original shipped fallback mix; default no-pack audio remains part of acceptance. There are no runtime downloads. See [audio credits](assets/audio/CREDITS.md) and [source records](assets/audio/sources.json).

### Field controls

Open **Settings** from the intro or pause menu. Press **Ctrl+F** inside a category to find a setting or binding. The [player settings guide](docs/player_settings.md) covers graphics presets, motion comfort, gamepad controls, audio, field prompts and display recovery. The table below shows the default keyboard and mouse controls.

| Input | Action | Input | Action |
| :---: | :--- | :---: | :--- |
| `W A S D` | Move | Mouse | Look |
| `Shift` | Sprint | `C` | Crouch |
| `F` | Flashlight | `R` | Confirm abandonment / reset |
| `E` | Interact / search / extract | `Tab` | Field pack |
| `G` | Limited stone distraction | `Esc` | Field menu |
| Hold `T` | Read the wristwatch | `H` | Raise or lower the held item for inspection |
| `Q` | Cycle carried provisions and flashlight | `J` | Stow or draw the item |

### Try the field kit

1. Start **New Game** and follow the distance and direction to police reception. The flashlight is already in your right hand. **F** uses the existing beam and battery. Hold **T** to read the current sky time.
2. Take the assignment at reception or the field board. **Tab** shows a bearing to the former store while the pack is empty. Search the counter supply case with **E** and take canned beans and the small saucepan. Leave 0.90 kg for the records.
3. Drag a container item into the pack to take one, or choose **More** to select a quantity. In **Tab**, drag a stack freely and release over an available spot. **R** rotates it. **Esc**, right-click or releasing outside the grid cancels the move. Select **Hold** on beans, sprats, buckwheat, juice, pickles or noodles. Switching the light off brings back the selected provision. **List view** is also available.
4. Recover the records and extract. Aim at the hotplate in the police staff kitchen, press **E** and choose **Warm canned beans**. You can leave the counter for the 12 seconds it takes. **Cancel** preserves ingredients. The pan stays in storage.
5. Use **Stage** on the finished meal to reserve it for the next expedition. Once deployed and hungry, select **Eat half** or **Eat all** in the pack. A remaining half stays in the pack. Fill empty bottles at the working washroom tap and treat the water at the hotplate.

The gameplay HUD is hidden for this playtest. Press **Tab** for supplies and condition or **Esc** for the pause menu. For HUD review in Godot, enable **Show Field Hud** on Crossroads’ **FieldExpedition** node.

The 8 × 6 grid follows pack and storage quantities. Cell positions last for the current session. Recovery saves keep item quantities and credits. Only the arms are visible in the field. Full-body motion remains in the character lab.

[Crossroads playtest route and 1980 research](docs/research/1980/README.md) · [Movement, hand alignment and rendering measurements](docs/research/1980/measurements.md)

### Startup and troubleshooting

The lightweight startup scene displays loading feedback, requests level resources on a background thread, then constructs terrain and vegetation on the main thread. Compatibility is the current baseline; Forward+ is deferred until tested separately. Launch and import logs are recorded in `%LOCALAPPDATA%\Ashfall\Logs` by the Windows launcher. Report startup failures with the log, renderer, hardware, commit and steps to reproduce. A startup capture is not proof that every residence or route is traversable.

---

## 03 · The World

### Crossroads / Area 01

See the [current village plan](ROADMAP.md#village-plan) for the post-reset districts and route tests. The following snapshot and diagrams document the earlier twelve-home layout.

| World element | Authored scope |
| :--- | :--- |
| Central terrain | 360 × 420 m |
| Surrounding countryside envelope | Approximately 1.4 × 1.5 km |
| Homes | 12 instances using 5 house designs |
| Routes | 1 village road + 2 back tracks |
| House approaches | 12 |
| Sidewalks | 2 terrain-following strips |
| Item catalog | 100 definitions; new items trade-only |
| Search locations | 20 randomized + 1 fixed mission case |
| Initial furnishings | 36 bed, cabinet and table bodies |
| Household identities | 6 kitchen, 4 workyard, 2 quiet homes |
| Residential details | 12 chairs, 6 range and sink pairs, 12 ceiling fittings, 22 curtained windows |
| Village services | 14 utility poles, 13 spans, 5 unpowered streetlights |
| Landmarks | Entrance sign, bus shelter, mailboxes and household service props |
| Vegetation targets | At least 1,800 grass clumps and 15 orchard crowns in startup acceptance |
| Gardens and wood stores | 4 each |

Crossroads starts at 05:00. The [day and night cycle](docs/CROSSROADS_LIVING_COUNTRYSIDE.md#animated-sky-follow-up) takes 24 minutes of play and pauses while field menus are open. Sunlight, moonlight, shadows and distant haze follow the sky across the map.

Twelve household stories, three public abandonment scenes and three barricaded residences establish the horror direction. Visual realism passes refine roof drainage, window assemblies, plaster aging, textile shapes, grass, woodland, roads and vehicle wear. Subtle draft movement is authored for curtains in three selected houses. A Windows render review and bounded art-frame sample are recorded below; full art acceptance and gameplay performance remain open.

### Conceptual navigation — not a surveyed map

```mermaid
flowchart BT
    S["Southern arrival"] --> R["Village road"]
    R --> H["Residential approaches"]
    R --> N["Northern countryside"]
    H --> W["Back track A"]
    H --> E["Back track B"]
    W --> N
    E --> N
    classDef landmark fill:#4b5344,color:#fff,stroke:#9caa85;
    class S,R,H,N landmark;
```

### Briar Creek / Area 02

A planned logging district with dense forest, clearings, a creek, sawmill, worker cabins, depot and lookout. Briar Creek terrain resources are retained in the reusable library, but an accepted playable expedition is not claimed. Expansion follows the first proven Crossroads extraction run.

---

## 04 · Development Intelligence

The scene counts and readiness matrix below are historical. Use the [dated repository review](ROADMAP.md#repository-review) for current source evidence and open checks.

<div align="center">

| **39** | **12** | **3** | **11** |
| :---: | :---: | :---: | :---: |
| Reusable scenes | Crossroads homes | Village routes | Optional audio recordings |

</div>

### Reusable scene inventory

The [scene inventory](tests/reusable_scene_inventory.json) lists 43 scenes exercised by the environment check.

| Category | Scenes |
| --- | ---: |
| Nature | 13 |
| Items | 11 |
| Food | 7 |
| Development reviews | 4 |
| Equipment, props and terrain | 2 each |
| Buildings and player | 1 each |

The inventory includes review fixtures. The Windows game excludes those fixtures and the full-body player scene.

### Crossroads household identity

```text
Kitchen households   6  ██████   50.0%
Workyard households  4  ████     33.3%
Quiet households     2  ██       16.7%
```

### Production readiness matrix

| Workstream | State | Evidence / next gate |
| :--- | :---: | :--- |
| Reusable environment foundation | 🟢 Retained | 39 reusable scenes; re-run audit on current main |
| Crossroads terrain and road layout | 🟡 Candidate | Inspect seams, slopes and thresholds |
| First-person controls | 🟡 Candidate | Verify sprint, crouch, flashlight, reset |
| Residential interiors | 🟡 Candidate | Review each room and entrance |
| Village infrastructure | 🟡 Candidate | Inspect service details and collision |
| Grass, orchard and moonlit landscape | 🟡 Candidate | Review actual Windows rendering and frame times |
| Environmental audio | 🟡 Candidate | Install pack and conduct listening walkthrough |
| Windows startup and performance | 🟡 Open gate | Clean-launch and measured PC acceptance |
| First extraction mission | 🟡 Implemented | Operation 01 extraction and failure tests passed on 04137b2; continuous Windows mission remains open |
| Inventory, loot and persistence | 🟡 Implemented | Weighted pack, 100 item definitions, 20 randomized search locations plus fixed objective case, stash, loadout, trade and upgrades; latest acceptance pending |
| Threat and horror | 🟡 Implemented | One hearing/sight hostile, chase, damage and death; no player combat |
| Co-op | ⚪ Deferred | Only after solo progression is stable |

**Legend:** 🟢 Retained foundation; 🟡 Authored candidate or open gate; ⚪ Future work. These statuses describe evidence and scope, not estimated completion percentages. No FPS, release date or overall completion figure is asserted without measurements.

### Production Asset Overhaul

**December 7.** Crossroads now has continuous dark-green grass across the village and countryside. The **v0.3.0-playtest.1** intro and launcher remain the entry point. [Woodland report](docs/PRODUCTION_ASSET_PASS_09.md) · [Vehicle report](docs/PRODUCTION_ASSET_PASS_08.md) · [Current audit](docs/PRODUCTION_ASSET_OVERHAUL.md)

| Evidence-backed scope | Current result |
| :--- | :--- |
| Photographic materials | 14 CC0 sets and 56 verified 2K maps, including public-building materials and two gravel sets |
| Residential architecture | 12 homes: quieter plaster, ribbed roofs, bent flashings, open gutters and four corrected modular gable assemblies |
| Public architecture | 7 buildings with distinct wall finishes, fitted openings and 13 primary roof planes |
| Residential fittings | 6 kitchens with recessed sinks and reworked ranges, plus the refitted South White Yard bathroom |
| Terrain | South Road shoulder, Blue Sill bench and downhill return, with gravel and softer margins on 23 route surfaces |
| Furniture and joinery | Beveled parts, framed drawer fronts, curved pulls and opaque painted trim; 792 static furnishing draws merged |
| Vehicles | 7 parked vehicles, 28 shaped wheels, 6 visible cabins and a refitted farm tractor |
| Vegetation and lighting | Permanent dark-green grass, arching ferns, folded sedges, photographic bark, shared canopy geometry and corrected flashlight bias |
| Intro | Version, mission, controls, recent changes, Enter Crossroads and Quit; confirmed world starts after entry |
| Comparison archive | 148 matched pass-03 frames plus the intro. New comparison captures are on hold. |
| Preservation | Seven vehicle colliders and 28 wheel centres match the baseline. Earlier checks covered 203 public collision shapes and registered targets. |

![Playtest introduction](docs/production-assets/pass-03/00-intro.png)

[Vehicle fronts](docs/production-assets/pass-03/day-vehiclefronts.png) · [Wheels](docs/production-assets/pass-03/day-vehiclewheels.png) · [Cabins](docs/production-assets/pass-03/day-vehiclecabins.png) · [All cameras, sheets and hashes](docs/production-assets/pass-03/review-index.json) · [Residential archive](docs/production-assets/pass-02/review-index.json) · [First checkpoint archive](docs/production-assets/pass-01/review-index.json)

```mermaid
flowchart LR
    A["01: surfaces and foliage"] --> B["02: twelve residential refits"]
    B --> C["03: vehicle details and versioned intro"]
    C --> D["Blue Sill hillside loop"]
    D --> E["04: seven public buildings"]
    E --> F["05: shared foliage geometry and walking timings"]
    F --> G["06: kitchens and washroom fittings"]
    G --> H["07: gravel and route margins"]
    H --> I["08: parked vehicle bodies"]
    I --> J["09 · Woodland floor and understory"]
    J --> K["Local Windows checks"]
    K --> L["Remaining art and gameplay acceptance"]
    classDef verified fill:#35493c,color:#fff,stroke:#859b76;
    classDef open fill:#8b6c3d,color:#fff,stroke:#d4ad69;
    class A,B,C,D,E,F,G,H,I,J,K verified;
    class L open;
```

### Player-controller walking timings

```mermaid
xychart-beta
    title "Pass 05: median of three run medians"
    x-axis ["South Road", "General store", "West woodland"]
    y-axis "Frame time (ms)" 0 --> 16
    bar [14.051, 4.828, 9.266]
    bar [13.925, 4.284, 9.168]
```

For each route, the first bar is the baseline and the second is the foliage refit. Three controller walks at 1280 × 720 on the same Windows test machine cover each route before and after. The general store median was 11% lower. Road and woodland changes were small. Full-expedition timings remain open. [Method and receipts](docs/PRODUCTION_ASSET_PASS_05.md)

### Measured art-render cost / same Windows machine

```mermaid
xychart-beta
    title "Pass 03 arrival: median of three run metrics (ms)"
    x-axis ["Pass 03 baseline", "Checkpoint 03"]
    y-axis "Frame time (ms)" 0 --> 20
    bar [14.918, 14.269]
    line [16.517, 16.703]
```

Bars show the median of three per-run medians; the line shows the median of three per-run 95th percentiles. Baseline: **14.918 / 16.517 ms**. Checkpoint 03: **14.269 / 16.703 ms**. Tail timing does not improve consistently. Three consecutive baseline/current pairs each use 180 art-only frames after 30 warm-up frames, at 1280 × 720, Compatibility, VSync disabled, RTX 4080 SUPER / driver 610.60. Player and mission processing are frozen; environment animation remains live. These are separate run metrics, not pooled percentiles or gameplay FPS. All six runs are retained in the [timing summary](docs/production-assets/pass-03/validation.json). Session timing varies; older pass-02 measurements remain in its historical archive.

```mermaid
xychart-beta
    title "Pass 03 arrival draw calls (lower is better)"
    x-axis ["Pass 03 baseline", "Checkpoint 03"]
    y-axis "Draw calls" 0 --> 18000
    bar [14942, 13783]
```

Arrival draw calls fall **7.8%**, while submitted primitives rise **3.9%** with the refitted vehicle shapes. Static merging retains visibility ranges. Representative streets, rooms and woodland still need gameplay performance measurements.

### Latest local Windows evidence

Pass 09 passed 68 script parses, headless import, geometry, the 39-scene library, intro and startup, sky, ledger (1,732 assertions), persistent condition (103), monster (54) and Crossroads physics. Godot matched all 201 woodland trees and 64 plant placement groups. The controller completed the 258.4 m Blue Sill loop and 504 m extraction route. [Woodland and gameplay checks](docs/production-assets/pass-09/validation.json)

Pass 08 matched seven vehicle placements, 28 wheel centres and seven colliders. Pass 07 matched 28 route meshes and twelve collision sources. Pass 06 records the checks for six kitchens and 712 original home collision shapes. [Vehicle checks](docs/production-assets/pass-08/validation.json) · [Route checks](docs/production-assets/pass-07/validation.json) · [Residential fitting checks](docs/production-assets/pass-06/validation.json)

The optional audio recordings are absent in this run; listening acceptance, a continuous unaided mission, standalone export, full art acceptance and a new CI result remain open. Earlier CI revision [637f536](https://github.com/keepithandy/Ashfall/commit/637f536e7372359e8b92542b773df7776fb61c2f), [run 47603269869](https://github.com/keepithandy/Ashfall/actions/runs/47603269869), failed graphical editor import on Linux despite its other passing checks. The Windows result does not rewrite that historical result.

### Recent development milestones

| Date | Change | Reference |
| :--- | :--- | :--- |
| Dec 7, 2026 | Woodland litter, arching ferns and ditch sedges with 81 fewer plant mesh batches | [Woodland report](docs/PRODUCTION_ASSET_PASS_09.md) |
| Dec 7, 2026 | Seven parked vehicle bodies refitted and their colliders checked | [Vehicle report](docs/PRODUCTION_ASSET_PASS_08.md) |
| Dec 7, 2026 | Photographed gravel and eased margins across 23 route surfaces | [Gravel report](docs/PRODUCTION_ASSET_PASS_07.md) |
| Dec 7, 2026 | Six fitted kitchens, the South White Yard bathroom and all original home collision shapes checked | [Residential fittings](docs/PRODUCTION_ASSET_PASS_06.md) |
| Dec 7, 2026 | Shared grass geometry, indexed crowns and three walking benchmarks | [Foliage report](docs/PRODUCTION_ASSET_PASS_05.md) |
| Dec 7, 2026 | Seven public-building refits, collision comparison and Windows gameplay checks | [Public building report](docs/PRODUCTION_ASSET_PASS_04.md) |
| Dec 6, 2026 | South Road hillside, Blue Sill bench and downhill return on East Back Track | [Hillside playtest and comparisons](docs/CROSSROADS_HILLSIDE_PLAYTEST.md) |
| Dec 6, 2026 | v0.3.0-playtest.1: versioned intro, vehicle refit and owner playtest handoff | [Pass 03 notes](docs/PRODUCTION_ASSET_PASS_03.md) |
| Dec 6, 2026 | Twelve residential refits, joinery geometry and 364 matched render captures | [Pass 02 report](docs/PRODUCTION_ASSET_PASS_02.md) |
| Dec 6, 2026 | First photographic surface and foliage checkpoint, committed to local main as `fe7e651` | [Pass 01 archive](docs/production-assets/pass-01/validation.json) |
| Dec 5, 2026 | Visual realism across eight art workstreams | [PR #29](https://github.com/keepithandy/Ashfall/pull/29) |
| Dec 5, 2026 | Signs of Life, moonlight and randomized scavenging | [PR #28](https://github.com/keepithandy/Ashfall/pull/28) |
| Dec 5, 2026 | Living countryside, orchard and homestead candidate merged | [PR #26](https://github.com/keepithandy/Ashfall/pull/26) |
| Dec 5, 2026 | Village service script parse fix | [`24d7215`](https://github.com/keepithandy/Ashfall/commit/24d7215d17cc0ad833e58478a90ddd1ca695d2f8) |
| Dec 5, 2026 | Explicit script checks and future main-push validation | [`17495fc`](https://github.com/keepithandy/Ashfall/commit/17495fc6fe1a2b4de0d27b5bee0bdf9d31f58e8f) |
| Dec 5, 2026 | Muted neon grass to natural olive tones | [`5276a05`](https://github.com/keepithandy/Ashfall/commit/5276a057d8f19f7428297c7711ac80ae22c065a0) |
| Dec 5, 2026 | Animated clouds and visible sun | [`a7e2863`](https://github.com/keepithandy/Ashfall/commit/a7e286366270debd86da86ac325ac8ffe5e1491a) |
| Dec 5, 2026 | Softened sun disc and halo | [`5f616f6`](https://github.com/keepithandy/Ashfall/commit/5f616f600452fc67f303aa5637c0bf8db579adae) |

See [live workflow results](https://github.com/keepithandy/Ashfall/actions) for current CI rather than treating a historical success as a pass on the latest revision.

---

## 05 · Under the Hood

```mermaid
flowchart TD
    A["Versioned intro and resource loading"] -->|"Enter Crossroads"| B["Crossroads level"]
    B --> C["Terrain and collision"]
    B --> D["Architecture and household composition"]
    B --> E["Environment and deterministic vegetation"]
    B --> F["First-person player and HUD"]
    B --> G["Optional ambience and footsteps"]
    C --> E
    C --> F
    H["Reusable scene library"] --> C
    H --> D
    H --> E
```

| Layer | Implementation direction |
| :--- | :--- |
| Terrain | Matching origins, common height profiles, shared 2 m central-border vertices and terrain-following routes |
| Architecture | Furnished police station, shared materials and reusable props |
| Nature | Seeded placement, grouped geometry, individually shaped meadow blades and modeled orchard leaves |
| Player | Collision-aware movement and stance, sprint stamina, flashlight and arrival reset |
| Audio | Outdoor/woodland/interior crossfades and distance-driven recorded footsteps; optional install |
| Rendering | Compatibility baseline; Forward+ and measured hardware budgets pending |
| Loading | Intro menu, main-thread loading and staged world construction |

### Repository atlas

```text
Ashfall/
├── .github/workflows/       Acceptance automation
├── assets/                 Materials, models, audio and authoring sources
├── dev/                    Development labs, existing reviews and shared controls
├── docs/                   Production notes and acceptance criteria
├── scenes/
│   ├── buildings/          Crossroads police station
│   ├── equipment/          Flashlight and watch for Crossroads and lab checks
│   ├── food/               Food items
│   ├── items/              Kitchen items
│   ├── levels/             Startup and Crossroads
│   ├── nature/             Reusable natural props and generators
│   ├── player/             Existing rig for player checks
│   ├── props/              Transit shelter and register
│   └── terrain/            Terrain and countryside resources
├── scripts/                Runtime and authoring logic
├── tests/                  Audits and smoke tests
├── tools/                  Windows launcher and audio installer
├── project.godot           Engine configuration
└── README.md               Studio and development front page
```

### Asset stewardship

Crossroads uses first-person sleeves, gloves, held equipment and item models. The Windows preset excludes development scenes and the separate full-body [player rig](docs/player_labs.md).

<details>
<summary><strong>Authoring notes / non-destructive generation</strong></summary>

The [Blender source script](assets/crossroads_props/source/build_nature.py) reconstructs roots and fungi into the ignored `authoring_output/nature/` directory. Run it in a fresh Blender process with `--background --factory-startup --python`. Keep unsaved work in a separate session.

</details>

---

## 06 · Quality Gates

### Automated validation

```bash
python3 tests/audit_environment.py
```

| Gate | What it checks |
| :--- | :--- |
| [Static audit](tests/audit_environment.py) | GLB headers, embedded texture dependencies and literal resource paths |
| [Environment smoke](tests/smoke_environment.gd) | Reusable scene instantiation and resource validation |
| [Crossroads physics](tests/smoke_anchor_physics.gd) | Current plot access, terrain collisions and player traversal |
| [Development labs](tools/Check-Labs.ps1) | Scene navigation, player and grip checks, props and footstep playback |
| [Production geometry](tests/smoke_production_geometry.gd) | Outward faces, original bounds, retained merge topology, furniture visibility and moving parents |
| [Startup smoke](tests/smoke_anchor_startup.gd) | New Game, countryside arrival, ground lighting at noon, midnight, flashlight and brightness controls |
| [Pack layout](tests/smoke_pack_grid.gd) and [field kit](tests/smoke_field_kit.gd) | Stack placement, input, owned grips, flashlight, watch, transfers and accounting |
| [Staff kitchen](tests/smoke_field_kitchen.gd) | Hotplate interaction, unattended cooking, meal staging, deployment and half portions |
| [CI workflow](.github/workflows/environment-foundation.yml) | Imports, explicit script checks, smoke tests and render artifacts |

### Historical walkthrough acceptance targets

For the post-reset layout, follow the [route tests](ROADMAP.md#route-tests) and [first-time player protocol](ROADMAP.md#first-time-player-protocol).

The documented target includes 20 entrance round trips, 12 residences, 16 original side-room visits, at least 40 indoor/outdoor transitions, terrain seam probes and the expected furnishings and village details. The representative continuous route is southern arrival → main road → first homestead → interior → arrival; additional house tests use localized starts. These are test requirements, not current pass counts. Captures must be inspected for visual defects.

### Human playtest checklist

- [ ] Clean Windows startup; no persistent black screen or script errors.
- [ ] Watch the shadows move at the station. Check the road at sunrise and noon, the hills at sunset and the flashlight after dark.
- [ ] Walk front and rear entrances, side rooms and terrain seams; inspect clearance and collision.
- [ ] Test crouch, stamina, flashlight and reset in actual play.
- [ ] Inspect village landmarks, vegetation placement, interiors and asset scale.
- [ ] Install optional audio; listen to footsteps and environment transitions.
- [ ] Record hardware, renderer, resolution, FPS/frame times, log and commit.
- [ ] Review CI results and actual render artifacts; record manual acceptance of the existing playable mission.

> [!WARNING]
> Previous material-teardown diagnostics, startup regressions and PC performance require evidence-based acceptance. The new startup test is distinct from the longer traversal test. No known diagnostic should be silently waived. Interior wood-specific footsteps, door creaks, gravel variants and acoustic obstruction/reverb still need refinement.

---

## 07 · Production Roadmap

**[Ashfall master roadmap · Crossroads to 1.0 and beyond](ROADMAP.md)**

The [ANCHOR baseline](https://github.com/keepithandy/Ashfall/blob/e6f9603c07d578504d4cf3ba7f968f7fbceaf91e/docs/production/AF00_A05_CLEAN_BUILD.md) passed on PR #72 at `ae00c50`, including two Windows debug launches. [EXTRACT E01](https://github.com/keepithandy/Ashfall/blob/e6f9603c07d578504d4cf3ba7f968f7fbceaf91e/docs/production/AF01_E01_ROUTE.md) verified the reception and field board round trips in headless tests. [E02](https://github.com/keepithandy/Ashfall/blob/e6f9603c07d578504d4cf3ba7f968f7fbceaf91e/docs/production/AF01_E02_RETRY.md) verified cancellation and retry at both exits. E03 checks essential audio cues.

**Active environmental development direction — Crossroads Village Masterplan V3 (December 10):** [MP-00–MP-09 production roadmap](docs/CROSSROADS_VILLAGE_MASTERPLAN_V3.md). Owner-approved concept; proposed scope and measured in-engine acceptance remain distinct. Begin with the existing western creek candidate and preserve the live police mission while developing the terrain, route network and districts in staged batches.

```mermaid
flowchart LR
    P0["00 / Foundation cleanup"] --> P1["01 / Crossroads walkthrough"] --> P2["02 / First solo extraction"]
    P2 --> P3["03 / Persistent return"] --> P4["04 / Solo campaign"] --> P5["05 / Co-op prototype"]
    classDef retained fill:#35493c,color:#fff,stroke:#859b76;
    classDef current fill:#8b6c3d,color:#fff,stroke:#d4ad69;
    classDef planned fill:#39414a,color:#fff,stroke:#81909c;
    class P0 retained;
    class P1 current;
    class P2,P3 current;
    class P4,P5 planned;
```

| Phase | Scope | Exit gate | State |
| :--- | :--- | :--- | :---: |
| **00** | Clean legacy gameplay, retain reusable technology | Auditable environment package | Retained |
| **01** | First-person Crossroads walkthrough, interiors, terrain, audio, visual polish | Accepted Windows walkthrough and current automated gates | Implemented; acceptance open |
| **02** | Field briefing, one recoverable item, recognizable exit, success/failure | First-time player completes a solo extraction without coaching | Active playable milestone |
| **03** | Returned gear, supplies, loss rules, objectives and disk saves | Restart preserves results without duplicating rewards | Implemented prototype; acceptance open |
| **04** | Short solo expedition chain, threats, ending, Briar Creek when justified | Clean Windows build and measured PC readiness | Planned |
| **05** | Two-player co-op on the proven solo run | Consistent pickups, threat hearing and extraction outcomes | Deferred |

### Earlier production notes

**Phase 01 — Woodland Update:** Consolidate Crossroads landscape quality before the next residential integration pass. Mountain forests, irregular woodland edges, photographic ground transitions and village-edge vegetation are implemented as a candidate; visual, traversal and performance acceptance remain open. See [Woodland Update](docs/CROSSROADS_WOODLAND_UPDATE.md). The existing solo extraction remains playable scope; this historical woodland slice introduces no new neighborhoods.

**Internal alpha policy (December 8)** · Full acceptance runs manually. The development lab and whitespace checks run automatically on applicable changes to main.

The active milestone is a complete, understandable, repeatable Operation 01. The South Road safehouse now hosts loadout preparation, trade and permanent equipment unlocks; return after a successful extraction for credits and recovered supplies. Prioritize mission onboarding, continuous physical route testing, threatening encounters, useful loot, extraction and recovery feedback. Maintain the existing environment and fix material, collision and renderer defects that affect play. Do not require every decorative asset to be final before developing gameplay. The December 10 masterplan authorizes staged Crossroads district development while protecting Operation 01; additional areas and co-op remain deferred until solo acceptance. Release readiness and dates are not established. See [production backlog](docs/CROSSROADS_PRODUCTION_BACKLOG.md) and [Operation 01](docs/CROSSROADS_FIRST_EXPEDITION.md).

---

## 08 · Studio Standards

| Principle | Practice |
| :--- | :--- |
| **Playable before bigger** | Prefer a small complete experience to broad unfinished scope. |
| **Realism with readability** | Natural colors, plausible construction, navigable routes and meaningful environmental detail. |
| **Reusable technology** | Keep reusable assets independent of level-specific dressing. |
| **Evidence over claims** | Distinguish authored changes, automated checks and human acceptance. |
| **PC-first performance** | Measure actual builds before locking renderer, frame-rate goals or hardware requirements. |
| **Safe iteration** | Preserve source assets, use non-destructive authoring, and avoid unrelated changes. |

Development notes should identify the tested revision, changed systems, acceptance results and outstanding risks. Concept art is directional material, not proof that an asset, mission or map has been implemented.

## 09 · Field Library

| Resource | Purpose |
| :--- | :--- |
| [Production Asset Overhaul](docs/PRODUCTION_ASSET_OVERHAUL.md) | Current visual audit, before/after evidence, validation and remaining art requirements |
| [Residential pass 02](docs/PRODUCTION_ASSET_PASS_02.md) | Twelve house finishes, roof/gable construction, joinery and repeated arrival measurements |
| [Safehouse and recovery economy](docs/CROSSROADS_SAFEHOUSE.md) | New preparation, trade, persistent upgrades and progression |
| [Operation 01 — playable extraction](docs/CROSSROADS_FIRST_EXPEDITION.md) | Current mission, loot, recovery and failure rules |
| [Production backlog](docs/CROSSROADS_PRODUCTION_BACKLOG.md) | Evidence-backed task completion and current milestone |
| [Crossroads — Scene 01](docs/CROSSROADS_SCENE_01.md) | Initial layout, controls and environment intent |
| [World and player polish](docs/CROSSROADS_WORLD_PLAYER_POLISH.md) | Terrain, boundaries, movement and HUD |
| [Interior, terrain and audio walkthrough](docs/CROSSROADS_WALKTHROUGH.md) | Furnishings, seams, audio and acceptance requirements |
| [Living countryside](docs/CROSSROADS_LIVING_COUNTRYSIDE.md) | Meadow, orchard, household identity, infrastructure and sky |
| [Audio credits](assets/audio/CREDITS.md) | Recording sources and attribution |
| [GitHub Actions](https://github.com/keepithandy/Ashfall/actions) | Current automation results and captures |
| [Commit history](https://github.com/keepithandy/Ashfall/commits/main/) | Traceable development changes |
| [Issues](https://github.com/keepithandy/Ashfall/issues) | Track defects and development work |

---

<div align="center">

**N O R T H L I N E**

`ASHFALL / FIELD RECORD / 2026.12.06`

*The world is quiet. That does not mean it is safe.*

</div>
