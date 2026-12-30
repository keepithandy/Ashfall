> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads production backlog — approved scope

Owner approved work on all eleven areas. This is a production tracker, not a claim that all 114 tasks have been completed. Crossroads is the only level under active modification. Final art, audio, UX and balance decisions are reserved for Windows playtesting. Main is the owner-authorized internal playtest branch. It is not a release-approved build; the December 10 owner-approved [Village Masterplan V3](CROSSROADS_VILLAGE_MASTERPLAN_V3.md) authorizes staged Crossroads environment planning and development alongside solo mission stabilization; preserve playable main and existing release gates. Area 02 remains deferred until the first solo mission has passed acceptance. Gameplay implementation and environment stabilization proceed in parallel.

## Current authority

15 December recovery: [ROADMAP.md](../ROADMAP.md#field-card) is the sole active development plan. The December 8 CI suspension below is historical and superseded by the owner’s master-recovery instruction to maintain strict CI and regression coverage. The workstream tables retain historical evidence; they do not reopen merged work or authorize competing production order. See the [recovery ledger](production/MASTER_RECOVERY_2026-12-15.md).

## Acceptance model

December 8 owner directive: automatic full CI and green-CI merge requirements are suspended during internal alpha; manual acceptance remains available. Implemented changes are not accepted by merge alone. Continue independent development without routine owner approvals, preserving the solo-first sequence and release gates. Residential V2 begins with a standalone cottage candidate; live replacement and other house layouts remain open.

December 6 checkpoint: [Production Asset Overhaul pass 01](PRODUCTION_ASSET_OVERHAUL.md) records 92 before/after frames, four new photographic material sets, foliage and groundcover replacements, rounded tyres, corrected flashlight shadows, local Windows Godot checks and source-preservation hashes. This is an environment checkpoint on the active overhaul. The eight art workstreams and their remaining requirements are tracked in that report; broader backlog and release items below remain open unless independently accepted.

- **Implemented:** code/assets authored and committed; not necessarily verified.
- **Verified:** named revision and actual receipt support the claim.
- **Open:** remaining design, development or manual acceptance work.
- **Release gate:** full CI pass on exact head, a continuous first-time Windows mission, repeat recovery/restart and failure tests, measured frame times and memory, audio rights review, a clean standalone Windows package and owner acceptance.

## Eleven workstreams

| Area | New implementation in this cycle | Remaining work |
| --- | --- | --- |
| 01 Technical stabilization | Matching compatibility import cache, explicit headless renderer; clean import/game exit receipts | Latest full CI and continuous Windows playtest; startup/CPU/GPU memory measurements; production merge |
| 02 Environment | Sparse grade-sampled shoulder aggregate in spatial batches; adjustable meadow render distance | Architecture texture variation, forests, distant landscape, civilian vehicles, storage structures, window materials and final lighting |
| 03 Interiors | Twelve operable top drawers with checked extension collision; 36 decorative outlet/switch details | Working doors, real bathroom layouts, expanded furniture, searchable household stock, full interior visual review |
| 04 Audio | Four original short procedural spatial effects (case, stone, hostile windup, injury) | Recorded distinct surface footsteps, localized birds/insects, creaks, breathing and creature sound production |
| 05 Enemy | Repeat-run patrol start variation, last-known-position search sweep, repeated-nearby sound timeout handling | Skeletal art/animations, navigation mesh, full indoor route acceptance, encounter balance |
| 06 Horror | Three finite stone distractions per run, hostile windup cue, failure interface | Actual hiding mechanic, event system, disturbing discoveries, tension and encounter tuning |
| 07 Loot/inventory | Seeded variation of existing optional stock quantities after first run; item classifications and descriptions | Expanded catalog, item icons and condition, equipment slots, physical drops, packs, discovery history and economy |
| 08 Survival | Explorer, Standard, Survivor, Hardcore (per-run tuning); weight-dependent mobility and sprint cost | Bleeding, durability, batteries, exposure and medical variety; balance |
| 09 Extraction/progression | Optional 3 kg recovery target shown in completed report; repeat-run variation; abandonment confirmation | Validate Operation 01, new missions/extractions, reward economy, full history, safehouse, trading and upgrades |
| 10 UI | Pause/settings/failure/confirmation menus; sensitivity, volume, FOV, meadow range, reduced flash, optional performance counters | Main menu, inventory icons, remapping, accessibility pass, mission selection and final HUD |
| 11 Production | Versioned Windows export preset and local candidate packaging/manifest; updated developer documentation | Actual export template installation, clean PC export/launch, asset catalog and concept art library, reproducible benchmarks, release packaging and itch.io distribution |

## Night horror candidate (December 5, 2026)

Authored on a review branch: coordinated moonlit visual/lighting sky, darker ambient and fog, flashlight tuning, and two terrain-following concrete sidewalk strips with generated collision. Existing daytime shader fixture coverage is retained and nighttime assertions are added. The startup brightness and continuous traversal gates are unchanged. No threat, mission or recovery files changed in the environment slice. A second candidate slice expands the existing catalog to 100 definitions (92 additions), adds sale prices and a deterministic 12-category weighted generator, with ledger smoke assertions. Live expeditions now generate supplemental stock once in the five existing optional cases, using the durable run number and case ID; the dedicated records case and existing modeled onboarding supplies remain intact. New items are trade-only and represented in the existing textual inventory panel; dedicated icons, matching individual physical item models and functional actions remain open. The 12 table types are authored, but only four distinct types are mapped to the five optional cases; residential furniture integration, full replacement of legacy fixed stock, and end-to-end verification remain open. Rendered acceptance, sidewalk traversability, practical lighting, environmental storytelling/audio and searchable residential furniture are still open. Do not count these candidate changes as verified or merge until the existing acceptance gates pass.

Residential horror candidate adds three short-range warm porch lamps, dim safehouse task lighting, twelve dressed residential rooms (letters, unfinished packing, photographs and toys), and six sparse positional procedural sound emitters. All twelve existing collision-enabled residential storage drawers now receive contextual expedition stock using stable IDs and existing interaction UI. Drawer stocks do not reroll on reopening. Original authored cases, required records, safehouse persistence and threat code are retained. This is still a candidate: verify drawer access, prop intersections, lighting, acoustics, and continuous traversal in the existing CI and Windows acceptance. Real recorded creaks, additional furniture types, icon art, and broader exterior abandonment remain open.

Signs of Life candidate: adds individual written evacuation traces in twelve homes; low-profile terrain-sampled yard litter; missing and shortened boards on three selected properties (existing rails and boundary collision retained); three existing shed shelf boxes now have solid ray targets and contextual seeded stock. No new level, threat code or save schema. Existing field case and residential tests are retained; added exterior counts, story-note presence and shed ledger checks. Shed interaction accessibility, text legibility, visual intersections and exact-head acceptance remain unverified.

Earlier candidate 74108e7 passed ledger (1610/1610), recovery, threat, sky and continuous traversal (504 m) in run 47601450855. Full gate failed because graphical import reported missing desktop portal accent-color service and rendered startup timed out (124); do not count that run as a full pass. No gate bypassed.

Landmark story pass: south bus shelter missed evacuation, community hall interrupted roll call, north shelter last waiting passenger, and three boarded residential windows. Additions use existing surfaces and leave the original traversal collision intact. The startup probe now retains the first actual post-draw frame with a ready expedition controller rather than unconditionally requesting a second render; the visible-frame and scene checks are unchanged. Authored candidate, visual composition and exact-head acceptance pending.

Visual realism pass A: level-local roof drainage and photographic roof finishes for eleven residences (benchmark already has custom drainage); wall-face weathering batched from actual plaster geometry, retaining underlying PBR maps and openings; rounded woven-textile meshes on all twelve beds; weathered timber and household-scale details. All new architecture detail is visual-only; existing collision, loot and threat remain unchanged. New exact-head receipt assertions, renderer/playtest pending.

Visual realism pass B: two deterministic crown variants per woodland species, more irregular branch silhouettes and muted foliage; 1,600 additional targeted grass placement attempts at neglected verges, preserving sidewalks and route clearance and using a nearer fine-detail LOD; terrain shader actual road-center alignment, warped texture patches, slope/runoff visual variation (no height changes); slab joints, subtle worn route vertex color; weathered six-vehicle paint, dirty wheel arches and ten wiper assemblies; less saturated moonlight/fog and more localized flashlight/porch falloff. Uses retained photographic texture sets and procedural details, no new external assets or threat changes. All counts are authored targets pending exact-head validation; no claim of visual acceptance.

Visual realism pass C: mount-specific head flashing and window casing, using the actual window assembly rather than covering openings; complete photographic roof resource on modular roof visuals; tapered eight-sided bin geometry with hinges and moulded grips; irregular alternate hedgerows and local shrubs; separate vehicle paint roughness noise; drawer fasteners and real rounded textile mesh/material checks. Existing source meshes, collision, save and threat code remain in place. No external asset acquisition, no claim of photorealism or measured frame rate; human visual review is required.

Visual realism audit: restored matched albedo/normal/roughness/AO sets on architectural plaster, wood and modular ceilings; constrained micro-detail draw distance and shadows; corrected tapered bin clockwise outward winding and UVs; closer first directional shadow split while maintaining full shadow distance. Prior main 637f536 validation run 47603269869 passed 1732/1732 ledger assertions, headless physics, rendered startup (88/96 lit samples; 0.13955 contrast), sky, recovery, threat and library. Graphical editor import still aborts with 134; all original gates preserved. Source textures are the retained project sets, not newly acquired photographs. Latest visual-realism exact-head CI and actual PC art approval still open.

Visual refinement follow-up: selected three non-barricaded households receive restrained shader-driven curtain movement, anchored at the rod and limited to a 2.2 cm maximum hem displacement. No physics, sound or threat stimulus changes. README reconciled with current night setting, item scope, realism dashboard and verified historical baseline. Existing acceptance gates retained; current renderer and Windows art approval remain open.

## Western creek and village landscape candidate (December 10)

The owner approved the illustrated V3 village direction. The [Village Masterplan V3 roadmap](CROSSROADS_VILLAGE_MASTERPLAN_V3.md) now governs staged expansion of terrain, hydrology, roads, districts, residential growth and environment quality under workstream 02, with explicit technical and gameplay acceptance gates. Start with MP-00 and stabilize the existing PR #63 candidate; no existing backlog item is marked complete by this plan.

Environment workstream 02 continuation: six compact local ridge landforms, gentle bends on the western back track retaining its original anchor coordinates, a terrain-carved seasonal creek, bank and water materials, a walkable timber crossing and two footpaths, plus targeted wooded ridge and meadow growth. Existing civic/mission buildings and the main road are not relocated. See [Creek district](CROSSROADS_CREEK_DISTRICT.md). Implementation candidate; exact-head import, collision, frame time and Windows art review remain open. This is not a release gate sign-off.

## Backlog inventory

The approved immediate backlog is retained below. An item stays open until implementation AND its appropriate verification/owner acceptance are complete. Checked items below are narrowly scoped implemented mechanics or production foundations with automated evidence on the named earlier revision, not final polish or an exact-head release sign-off. Broader visual, balance and manual acceptance items remain open. Reopen an item if subsequent tests regress.

### 01 — Technical stabilization (10)

- [ ] Resolve Godot resource leaks.
- [ ] Resolve renderer initialization errors.
- [ ] Complete all automated acceptance tests.
- [x] Audit script dependencies and runtime errors.
- [ ] Measure startup and loading.
- [ ] Measure CPU, GPU and memory.
- [ ] Optimize vegetation and draw calls.
- [ ] Verify terrain and building collision.
- [ ] Complete an uninterrupted extraction playtest.
- [ ] Establish stable main release.

### 02 — Environment and world quality (12)

- [ ] Improve exterior textures.
- [ ] Differentiate properties.
- [ ] Improve building terrain transitions.
- [ ] Refine roadside vegetation.
- [ ] Improve forest density and tree variety.
- [ ] Refine distant landscape.
- [ ] Add abandoned civilian vehicles.
- [ ] Add roadside debris and deterioration. Includes the archived 16-prop expansion specification in [Decorative world prop backlog](ASHFALL_DECORATIVE_WORLD_PROP_BACKLOG.md) (former issue #3); implementation and asset-quality acceptance remain open.
- [ ] Improve commercial entrances.
- [ ] Add accessible exterior storage structures.
- [ ] Improve window reflection/transparency.
- [ ] Refine lighting and shadows.

### 03 — Interior development (10)

- [ ] Expand furniture.
- [ ] Improve kitchens, bedrooms and living spaces.
- [ ] Add realistic bathrooms. Owner observation (December 8, 2026): several existing homes lack bathrooms. Prioritize new house-model floor plans with dedicated bathroom, kitchen, bedroom and living spaces; validate access and fixture placement before replacing existing shells. South White Yard wet-room is a candidate only, not village-wide completion.
- [ ] Add electrical outlets, switches and fixtures.
- [ ] Add working doors.
- [x] Add functional cabinets and drawers.
- [ ] Add searchable household containers.
- [ ] Improve interior materials.
- [ ] Tell stories through belongings.
- [ ] Differentiate every building.

### 04 — Environmental audio (10)

- [ ] Improve wind and forest ambience.
- [ ] Add spatial birds and insects.
- [ ] Add building creaking.
- [ ] Introduce unexplained environmental noises.
- [ ] Improve indoor/outdoor transitions.
- [ ] Add surface-specific footsteps.
- [ ] Add door/container sounds.
- [ ] Develop original hostile sounds.
- [ ] Add directional pursuit audio.
- [ ] Add player breathing/exhaustion.

### 05 — Enemy development (12)

- [ ] Improve RoadPatroller model.
- [ ] Develop skeletal animation.
- [ ] Improve walk/run animation.
- [ ] Improve attack animation.
- [ ] Implement reliable navmesh pathfinding.
- [ ] Improve indoor pursuit.
- [ ] Improve search behavior.
- [ ] Improve obstacle avoidance.
- [ ] Introduce patrol variations.
- [ ] Prevent permanent stalls.
- [ ] Improve detection/disengagement.
- [ ] Balance encounters around objectives.

### 06 — Horror mechanics (9)

- [ ] Establish horror atmosphere.
- [ ] Introduce tension without constant encounters.
- [ ] Develop hiding.
- [x] Add sound distractions.
- [ ] Add disturbing discoveries.
- [ ] Add unpredictable events.
- [ ] Improve injury feedback.
- [x] Develop failure screen.
- [ ] Add localized danger zones.

### 07 — Loot and inventory (11)

- [ ] Expand catalog.
- [ ] Introduce rarity and condition.
- [ ] Randomize container contents.
- [ ] Create item icons.
- [ ] Improve inventory controls.
- [ ] Introduce backpack capacities.
- [ ] Add equipment slots.
- [ ] Add physical dropping.
- [ ] Introduce valuable recovery items.
- [ ] Add persistent discovery records.
- [ ] Balance loot.

### 08 — Survival (8)

- [ ] Balance hunger/hydration.
- [ ] Introduce bleeding/injuries.
- [ ] Expand medical supplies.
- [ ] Add equipment durability.
- [ ] Add flashlight batteries.
- [x] Couple weight to mobility/stamina.
- [ ] Add exposure.
- [x] Implement three survival tiers and Hardcore.

### 09 — Extraction and progression (12)

- [ ] Validate Operation 01.
- [ ] Add extraction locations.
- [ ] Develop second mission.
- [ ] Add optional objectives.
- [ ] Randomize recovery objectives.
- [ ] Add mission rewards.
- [ ] Expand history.
- [ ] Develop safehouse.
- [ ] Add stash upgrades.
- [ ] Add acquisition/trading.
- [ ] Establish long-term incentives.
- [ ] Balance risk/reward.

### 10 — UI (11)

- [ ] Establish visual identity.
- [ ] Redesign main menu.
- [ ] Improve HUD.
- [ ] Redesign inventory.
- [ ] Add mission selection.
- [ ] Improve reports.
- [x] Add graphics settings.
- [x] Add audio settings.
- [ ] Add customizable controls.
- [x] Add pause and confirmation.
- [ ] Add accessibility.

### 11 — Production (9)

- [ ] Establish concept art library.
- [ ] Maintain asset catalog.
- [x] Create reusable architecture/prop libraries.
- [ ] Maintain documentation.
- [ ] Establish versioned Windows playtests.
- [ ] Automate release packaging.
- [x] Maintain regression testing.
- [ ] Establish performance benchmarks.
- [ ] Prepare itch.io release.

## Release sequencing

Do not advance to public release or claim a complete second mission before the current first mission is accepted. Main is currently an internal playtest target only by owner authorization; do not promote a failed candidate to public release. Capture actual frame times, memory, renderer and hardware from the Windows build; the overlay provides FPS, draw calls and static engine memory only, not a GPU benchmark. Optional recorded third-party audio is excluded from the local export preset until rights are verified. Export templates and packaged launch are external prerequisites, not completed results.


## Evidence review and rendering correction

Run 47586754300, revision 108e94c: actual logs record 92/92 expedition, 68/68 recovery, 54/54 threat assertions and ASHFALL_CROSSROADS_PHYSICS: PASS. Matching headless import and script validation succeeded. The raw log records a real compatibility editor SIGSEGV (exit 134) and rendered startup timeout (exit 124); the final enforce gate failed. Use raw receipts, not just individual step status summaries. The newest revision reduces redundant meadow draw batches by choosing one of three existing silhouette meshes per cell while retaining individual randomized placement, scale, muted colors and all grass placement checks. The startup gate still samples the actual rendered production frame and applies the original luminance thresholds; it waits for deferred scene readiness instead of twelve redundant rendered physics ticks, with physics tested separately. Software review resolution is 480x270 and the time budget is 420 s. These are proposed fixes, not a measured FPS improvement or proof the importer crash is solved. Preserve the owner's separate main README changes; candidate-specific developer guide lives at CROSSROADS_DEVELOPER_GUIDE.md.


## Rendering and regression follow-up

Run 47587290320 (be13163) logs: 117/117 ledger, 76/76 recovery and condition, 54/54 threat assertions; the Crossroads walkthrough printed PASS, but reported three resources still in use at exit. The real editor import crashed (134) and startup timed out (124). Overall acceptance failed. The current patch separates the static lighting radiance gradient from the animated visible sky. The visual quad writes far depth, retains original cloud noise/drift and sun brightness, and follows the existing directional light. No TIME variable is evaluated by the lighting sky; its radiance map is 64 px, quality mode. Renderer cache now initializes headlessly before the graphical editor verification; both gates remain enforced. An independent real-rendered fixture checks visible sun contrast, cloud phase changes and foreground occlusion; production startup still requires the original frame luminance/range and complete scene checks. Added scene regression checks exercise three valid distractions, invalid sky aim, cooldown, depletion, repeat replenishment, pause condition freeze, active difficulty and actual movement scaling, and cancel/confirm abandonment. Scene teardown explicitly frees the level and releases test-owned resources before deferred exit; verbose physics logs identify remaining leaks. These are corrective changes requiring new CI evidence, not a verified resolution. No new game systems, save schema changes, main changes or release.


## Phase 1 completion hold — December 5, 2026

Owner requested completion of earlier work before more village infill. No additional neighborhoods, missions, or content categories in this corrective pass. Completed intermediate revision 9d52f9b (run 47590910490) generated 6 vehicles / 24 wheels, 3 shelters, 76 hedgerow placements, 216 leaf patches, 4 bicycles and 6 bins. Visible startup and physics PASS markers were present, but graphical editor import exited 134 and physics gate exited 1 on diagnostics; overall acceptance failed. Later orphan allocation correction 82d140c has passed the graphical import and script checks, with full results pending at review time. The dfdf0ef public-space revision needs its own acceptance. Corrective pass adds real shelter threshold ramps, closes community hall gables, and adds actual in/out player-controller walkthroughs and audio checks for all three shelters and hall. Prior phase acceptance remains open until exact-revision CI and owner Windows visuals, performance and continuous walkthrough are verified. Full backlog remains open; bathrooms, working doors, higher-quality source art, recorded audio variety and additional progression systems are not finished.


## Research-led material quality hold

Phase 1 cannot be accepted from geometry population counts. See CROSSROADS_PHASE1_ART_STANDARD.md for source research, specific asset debts, material mapping rules and the review checklist. This pass uses existing credited photographic PBR map sets and checks actual runtime material assignments; it does not claim newly acquired asphalt, bark or clean roof textures. Do not expand the map until Operation 01 is accepted. Continue gameplay within Crossroads while resolving the existing asset categories.

## December 5 — Game-first milestone reconciliation

Current production direction: single-player extraction horror, not an environment-only project. Phase 00 retained. Phase 01 walkthrough and art foundation implemented; acceptance open. Phase 02 first solo extraction is active, and Phase 03 persistence is already implemented as a prototype. Phase 04 campaign and Phase 05 co-op remain deferred. Continue gameplay without waiting for every prop to meet final visual quality.

Evidence: completed revision [04137b2](https://github.com/keepithandy/Ashfall/commit/04137b2b26f7475fc7394f42b803f7cf4f841e8f), [run 47595340047](https://github.com/keepithandy/Ashfall/actions/runs/47595340047), reported 117/117 ledger, 76/76 recovery/condition and 54/54 threat assertions, one extraction, 11 interaction checks, two hostile hits and an abandoned run; physics and 39-scene library passed. Startup and graphical import failed on this revision. The earlier 414508a run passed 10 of 11 final acceptance gates, failing graphical editor import. Neither run is an exact-head release pass. Checked 11 of the original 114 backlog items as tested prototype mechanics/foundations; 103 remain open, and no overall percentage of game completion is inferred. Settings are existing controls, not a final accessibility or UX pass. Regression suite maintenance remains ongoing even though its initial foundation is checked.

### Playable milestone checklist (separate from 114-item backlog)

- [x] First-person movement, stance and flashlight.
- [x] Physical briefing and acceptance of Operation 01.
- [x] Search six supply cases with actual ray focus and weighted item transfers.
- [x] Recover records and complete timed extraction; canceled extraction rejects loss of focus.
- [x] Hostile perception, chase, injury and fatal failure.
- [x] Recovery stash, selected loadout, loss rules and saved report.
- [x] Difficulty selection, condition, consumables and distraction mechanic.
- [ ] Continuous arrival-to-objective-to-exit physical player route on exact head (new regression authored).
- [ ] First-time Windows player completes the mission without guidance, with threat enabled.
- [ ] Repeated meaningful progression, risk/reward balance and measured standalone Windows performance.

### Next execution order

1. Make mission guidance, pack constraints, optional recovery target and extraction feedback clear. Run continuous player-controlled automated route without teleporting between acceptance and extraction. Keep separate threat tests and human threat-enabled run.
2. Resolve editor import/startup reliability and current regression failures; verify photographic candidates rather than treating pending acquisition as successful. Material acquisition run 47596230683 failed with KeyError 'diff'; no bark/asphalt assets were acquired or integrated.
3. Improve real encounter play: readable threat behavior, hiding/breaking contact, tension, safe-versus-risky loot choices. Build and test repeatable missions before a campaign expansion.
4. Complete a compact progression loop, standalone Windows export, measured performance, then a second mission/ending and only later co-op.

## Playable alpha: South Road safehouse and recovery economy

Implemented candidate: a grounded physical staging shelter, trade and loadout panels, 60-credit payment per successful durable extraction, sale of seven optional recovered item types, three purchasable survival supplies, two permanent equipment upgrades and v1-to-v2 additive migration in the existing two-slot ledger. The original objective, 8 kg capacity, hostile and loss rules are preserved. No additional mission or new region; upgrades are stamina/drain modifiers rather than weapons. Keep safehouse, reward, trading and progression backlog items open pending exact-revision tests and balance/Windows acceptance. New tests cover old saves, transactional rewards, no double settlement, active-run trade rejection, stale writes, failed saves, persisted upgrades, physical desk interaction and walking in/out. Prior 538591e CI passed startup, physics and library, but failed graphical editor import. Candidate materials workflow failed and no new source maps are claimed. Phase 2 remains active; do not mark completed until full acceptance.

Completed previous roadmap revision c13840e, run 47596893516, reported CROSSROADS_CONTINUOUS_EXPEDITION: PASS direct_road_round_trip_m=504.0, all 12 residences, 20 entrance round trips and 16 side-room visits. Startup succeeded. The physics gate still failed overall because four OggPacketSequence resources remained in use at exit; graphical editor import also failed. New explicit audio shutdown stops beds, spatial voices and footstep playback, clears streams and allows mixer time before test teardown. No diagnostics have been waived. Safehouse menu navigation and open shelf visibility corrected before playtest; fresh receipts required.

### Consolidated interior production — December 9

Shared kitchen fixtures now have framed cabinetry, hinge plates, soap trays and restrained wash articles. Shared upholstery receives woven textiles, curved welting and tufted button details. Worn White V2 gains a hollow formed enamel bathtub, actual beveled floor and wall tile courses, mirror trim, paper holder and room-specific skirting. Bedroom quilt elevation corrected against mattress height; the V2 suitcase and book are lifted accordingly. All new details are visual only and reuse existing physical furniture, stock and door contracts. Existing bathroom floor, bath and cabinet collision proxies are retained. This does not create bathrooms in the ten older houses without dedicated wet rooms. Materials use existing photo timber and original procedural fabric/ceramic, not new scans. Focused and legacy smoke assertions extended; no runtime results. Continue replacing incomplete floor plans and verify actual rendering, circulation, performance and intersections before acceptance.

### Commercial interior fitout — December 9

The five existing destinations receive purpose-specific fitted visual details: store counter joinery and sales ledger, depot dispatch records, workshop pegboard and tools, utility meter faces (unpowered), and equipment rack hooks. Shared shelves gain braces, footplates and stock tags; produce crates gain fastening details. All details are fitted to current geometry with no new physics bodies, stock sources, lights, or layout changes. Shared photographic timber and existing iron materials reused; labels and small forms are original procedural geometry. Legacy counters and stock counts are preserved. Regression assertions cover all five fitouts. Godot visual and traversal acceptance remain outstanding; no execution claimed. Residential floor-plan replacement remains open.
