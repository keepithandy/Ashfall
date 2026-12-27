# ASHFALL — Master Roadmap

**Northline · Windows PC · Godot 4.7.2 · Solo first**

[Current work](#field-card) · [All phases](#phase-index) · [Deferred work](#deferred-work) · [Technical reference](#technical-reference) · [Pull requests](https://github.com/keepithandy/Ashfall/pulls) · [CI](https://github.com/keepithandy/Ashfall/actions)

## Field card

> [!IMPORTANT]
> **CURRENT FOCUS: current Crossroads verification, movement, performance and village terrain planning**
>
> AF01 and AF02 contain substantial merged systems, but both remain open for current-build verification and player acceptance. The [AF01/AF02 completion audit](docs/production/AF01_AF02_CURRENT_COMPLETION_AUDIT.md) separates implemented work from missing evidence. AF04 route inventory continues in [draft PR #110](https://github.com/keepithandy/Ashfall/pull/110); movement [#120](https://github.com/keepithandy/Ashfall/pull/120) and performance-plan reconciliation [#121](https://github.com/keepithandy/Ashfall/pull/121) are separate open work.

**AF01/AF02 and field card reviewed:** December 26, 2026 · Main source baseline: [`fade63d`](https://github.com/keepithandy/Ashfall/commit/fade63d16517058c583e8a59ad5d911db6671219) · Other historical phase details retain their original review dates.

| Work | Remaining outcome | Status |
| :--- | :--- | :--- |
| `AF04 ROUTES-01` | Reconcile the current-world inventory and collect maps, defects and controller evidence in #110. | Active draft; not accepted |
| Village terrain | Plan incremental natural slopes and plot transitions informed by the earlier Blue Sill hillside pass; survey the current map first. | Planning; no terrain changes yet |
| Movement / performance | Continue movement Phase 1 in #120 and establish a matched current-build Windows baseline; performance-plan update is in #121. | Open; acceptance pending |
| `AF00 ANCHOR / PERF` | Verify the integrated candidate, pin a clean Windows package, establish rendered performance baseline and investigate stutter. | Verification |
| `AF01 EXTRACT` | Verify current South Road route, then E04 unassisted play and listening; E05 evidence-led correction and independent retest. | Implemented in part; acceptance open |
| `AF02 RETURN` | Verify live sources and station services, then R13 two expeditions, restart, preparation and intentional loss. | Implemented in part; acceptance open |
| `AF03 DREAD` | Repeat applicable checks on the selected integrated revision and complete G01–G16 Windows, hardware and human evidence. | Merged; acceptance pending |

### Integration and review

- [x] Movement [#81](https://github.com/keepithandy/Ashfall/pull/81), cooking presentation [#85](https://github.com/keepithandy/Ashfall/pull/85) and DREAD [#86](https://github.com/keepithandy/Ashfall/pull/86) merged December 18. Initial AF04 [#95](https://github.com/keepithandy/Ashfall/pull/95) merged into the DREAD branch and reached main with that integration.
- [x] Windows package verification [#88](https://github.com/keepithandy/Ashfall/pull/88) and performance foundation [#94](https://github.com/keepithandy/Ashfall/pull/94) merged. Earlier [movement](https://github.com/keepithandy/Ashfall/actions/runs/50102599453) and [cooking](https://github.com/keepithandy/Ashfall/actions/runs/50102939810) CI receipts apply only to their recorded revisions.
- [ ] Review the merged movement feel, stairs/slopes and crouch transitions, and the kitchen presentation, physical cooking and independent listening on Windows; resolve and retest observed defects.
- [ ] Record current exact-revision CI and clean package evidence, then complete the remaining AF01–AF03 player and hardware acceptance. Merging is not evidence of these passes.
- [ ] Finish #110's survey and review its revision-pinned evidence. The PR states it must not be merged until authorized.

The December 15 remote branch inventory is historical. Preserve existing branches, local work and saves; the inventory does not establish the local working-tree state.

## Phase index

**Status key:** **Accepted** = exit evidence recorded; **Verification** = implemented, current candidate not fully proven; **Acceptance** = player/build evidence outstanding; **Locked** = not authorized to start; **Optional** = separate decision.

| Phase keyword | Focus | Status |
| :--- | :--- | :--- |
| [AF00 ANCHOR](#af00-anchor) | Stable technical foundation | Verification |
| [AF01 EXTRACT](#af01-extract) | First complete extraction | Acceptance |
| [AF02 RETURN](#af02-return) | Persistence, economy, survival and crafting | Acceptance |
| [AF03 DREAD](#af03-dread) | Horror, threat behavior and atmosphere | Merged #86 — verification and acceptance pending |
| [AF04 ROUTES](#af04-routes) | Village traversal and useful alternate routes | Entry merged; audit draft #110 active, acceptance pending |
| [AF05 HOMES](#af05-homes) | Residential architecture and interiors | Locked |
| [AF06 SLICE](#af06-slice) | One polished representative expedition | Locked |
| [AF07 CHAIN](#af07-chain) | Linked operations and consequences | Locked |
| [AF08 PRODUCE](#af08-produce) | Complete campaign content | Locked |
| [AF09 ALPHA](#af09-alpha) | Feature-complete campaign | Locked |
| [AF10 BETA](#af10-beta) | Stability, performance and accessibility | Locked |
| [AF11 GOLD](#af11-gold) | Release candidate and distribution | Locked |
| [AF12 CARE](#af12-care) | Post-launch support | Locked |
| [AX01 BRIAR](#ax01-briar) | Area 02 | Optional |
| [AX02 LINK](#ax02-link) | Co-op | Optional |

## AF00 ANCHOR

**Implemented:** A01–A05 technical baseline, resource and test audits, current map/physics checks, startup and packaging gates.

**Still needed:** final exact-revision CI, clean/warm import, rendered reception startup, controls and clean shutdown, pinned Windows package. The earlier baseline passed; current integrated code must be verified again. [Recovery ledger](docs/production/MASTER_RECOVERY_2026-12-15.md) · [Reviewed main CI](https://github.com/keepithandy/Ashfall/actions/runs/50102489217) · [Woodland CI](https://github.com/keepithandy/Ashfall/actions/runs/50102489124). Both passed on `74ffcb135547da3d3b80a2a54b9dbbc90e9281db`; this is not the final integrated candidate.

### Performance recovery — closeout blocker

Windows playtest reported severe stutter and FPS drops on December 16. Before expanding Crossroads scenery, follow the active [P01–P06 performance roadmap](docs/performance/PERFORMANCE_MASTER_PLAN.md) and its [technical standard](docs/CROSSROADS_PERFORMANCE_STANDARD.md). The live meadow distance option is repaired; current rendered baseline, root-cause isolation and same-route retest remain outstanding. Do not mark this accepted from headless checks alone.

`PERF-03.0` — [production performance foundation](docs/performance/PERFORMANCE_MASTER_PLAN.md), [source audit](docs/performance/PERFORMANCE_AUDIT.md) and [asset standard](docs/performance/ASSET_PRODUCTION_STANDARD.md). Merged via #94 with its automated gates green. P01 baseline remains open: the [performance roadmap](docs/performance/PERFORMANCE_MASTER_PLAN.md) records a December 25 South Road sample on an older revision; the trimmed current build still needs matched representative runs. [#97](https://github.com/keepithandy/Ashfall/pull/97) merged grass/startup changes with isolated fixture results, not an integrated performance pass; [#98](https://github.com/keepithandy/Ashfall/pull/98) records the proposed PERF-04 hot-path work. Root-cause isolation, matched-route comparisons, ten genuine memory cycles and Windows hardware acceptance remain open.

## AF01 EXTRACT

**Current place: verify the current build, then E04 — unassisted extraction playtest.** The mission, two exits and associated systems are present, but historical E01–E03.5 receipts do not establish full functionality on the current candidate. The [December 26 survival notes](docs/ASHFALL_SURVIVAL_UPDATE.md) report automated routes through both exits with threat disabled, interruption/retry and one payout. No independent first-time player acceptance was found in the reviewed records. E05 follows actual observations. See the [current completion audit](docs/production/AF01_AF02_CURRENT_COMPLETION_AUDIT.md).

| Package | Current place | Remaining evidence / work |
| :--- | :--- | :--- |
| E01 — Extraction routes and mission completion | Merged; automated route controls | First-time navigation from South Road through assignment, outdoor records case and both exits on the packaged build |
| E02 — Cancellation, interruption and recovery | Merged; automated retry/settlement controls | Break focus near 2.9 s, cancel, retry, test missing records/full pack and failed write; no duplicate reward |
| E03 — Environmental audio foundation | Merged; no-pack stream and fallback checks | Independent pack/no-pack listening, audible direction and masking |
| E03.1 — Physical interaction audio | Merged | Door, drawer, case, pickup and switch clarity; preserve hearing and transactions |
| E03.2 — Environmental ambience | Merged | Forest, wind, room and creek transitions, distance fades and night-route listening |
| E03.2a — Player footstep and movement audio | Merged candidate | Compare material levels, walk/crouch/sprint and safehouse parity; audition masters are not assumed promoted |
| E03.2b — Breathing, clothing and equipment audio | Merged | Winded/recovery and landing cues; independent in-game balance |
| E03.3 — Monster audio | Merged #78 | Independent identification, localization and reset/silence review |
| E03.4 — Indoor acoustics | Merged #79 | Real doorway/occlusion listening and essential cue clarity |
| E03.5 — Production mixing | Merged #79 | Final normal/no-pack output listening, masking and harshness; source peaks alone are not output clipping |
| E04 — Unassisted extraction playtest | **Current — approved, human test outstanding** | Record one first-time, uncoached attempt with normal threat and independent listening |
| E05 — Evidence-led correction and retest | Pending E04 | Fix the most serious observed misunderstanding, rerun affected checks, repeat with another first-time player |

**Exit sequence:** complete the remaining movement/cooking reviews and ANCHOR/PERF preflight; pin and verify one integrated Windows package; run E04 without coaching; implement only evidence-driven E05 corrections; independently retest and record both exits, interruption, missing records, full pack and exactly-once settlement. Automated routes are controlled fixtures, not human success.

[Route evidence](docs/production/AF01_E01_ROUTE.md) · [Retry evidence](docs/production/AF01_E02_RETRY.md) · [Audio and listening contract](docs/production/AF01_E03_AUDIO.md) · [Observer packet](docs/production/AF01_E04_PLAYTEST.md) · [Windows package handoff](docs/production/AF00_WINDOWS_PLAYTEST_HANDOFF.md)

## AF02 RETURN

**Current place: reconcile the current source and station, then R13 — integrated survival and recovery playtest.** Core R01–R08 merged through #80; R09–R12 through #83; R07.2 presentation through #85. The current build starts survival before assignment and uses the refitted station. Earlier source ledgers and tests must be checked against the selected candidate; live access, Windows review and R13 remain open. See the [current completion audit](docs/production/AF01_AF02_CURRENT_COMPLETION_AUDIT.md).

| Package | Current place | Remaining evidence / work |
| :--- | :--- | :--- |
| R01 — Accounting and durable reports | Merged #80 | Compare gross pickups, staged/used/discarded/returned stock and credits against saved report |
| R02 — Second expedition and reserve | Merged #80 | Successful return, restart, workshop reserve access, no refill and failed second run |
| R03 — Save and recovery | Merged #80 | Windows relaunch, interrupted write/run, legacy migration and no repeated settlement |
| R04 — Meaningful upgrades and repairs | Merged #80 | Show a purchase and repair consequence; compare harness and ration-kit effects on matched routes |
| R05 — Optional cargo balance | Merged #80 | Validate 3 kg non-mission cargo rule and exact-threshold, consumed/discarded and loadout-only cases |
| R06 / CR01 — Crafting registry and transactions | Merged #80 | Tool/stock/capacity controls, canceled/failed writes and committed craft reload |
| R07 / CR02 — Cooking and prepared meals | Merged #80 | Collect cookware/ingredients, cook and consume on live route; retained cookware and bounded effects |
| R07.1 — Physical cooking and interruption | Merged #80 | Hotplate ray, explicit cancellation and power behavior, unattended cooking after start, and no stock loss or duplicate output |
| R07.2 — Cooking presentation and animation | Merged #85; prior CI passed | Windows visual/listening and physical station review on the chosen build |
| R07.3 — Simple food expansion | Merged #80 | Ready-to-use provisions and meat/bean stew; exact inputs/effects |
| R07.3.1 — Food catalog activation | Merged #80 | Direct consumption, cooking compatibility and effect caps |
| R07.3.2 — Multi-ingredient recipes | Merged #80 | Meat noodles and milk cereal; sealed/treated water, reusable tools and cancellation |
| R07.3.3 — Portions and leftovers | Merged #80 | Half/full portions, stored leftovers, restart and second return without duplication |
| R07.3.4 — Cooking menu and ingredient availability | Merged #80 | Ready recipes, missing/protected/owned counts and planner agreement; read-only inspection |
| R07 playtest — Cooking laboratory | Implemented #80 | F6 walkthrough of pickup, hotplate, tap, tasting and leftovers; not a substitute for live R13 |
| R08 / CR03 — Reusable water cycle | Merged #80 | Refill, treat, drink, preserve container and persisted stock; unavailable-utility controls |
| R09 / CR04 — Medical preparation | Merged #83 | Gauze/tape and reusable scissors, dressing use and bounded health recovery |
| R10 / CR05 — Equipment maintenance | Merged #83 | Flashlight charge/batteries, harness condition, retained repair tools and migration |
| R11 / CR06 — Physical station integration | Merged #83 | Live kitchen, medical, washroom and workbench access; clear feedback and unaffected routes |
| R12 — Source reconciliation | Merged #83; 115-ID audit baseline | Reach current deterministic inputs/tools and optional stock in actual play; no mandatory rare roll |
| Food assets / FAP | Existing assets merged, including #84 beans and meat; production separate | Inspect current art and live use; do not reopen FAP-03+ during closeout |
| R13 — Integrated survival and recovery | **Next — human test outstanding** | Two actual expeditions across restart, complete preparation chain and intentional loss; reconcile stash, credits and history |

**Exit sequence:** finish AF01 E04/E05 and the relevant integrated reviews; on a named verified Windows package recover supplies, cook/eat, collect/treat water, prepare dressing, service battery/harness, choose a reason to redeploy, restart, complete a second expedition and exercise intentional failure (an additional attempt if necessary). Record exact starting/ending inventories, credits, history, canceled/failed crafts and persistence. Preserve the current source/recipe/economy contracts and existing save authority. Do not mark RETURN accepted from a standalone cooking lab or automated ledger tests.

[Return accounting](docs/production/AF02_RETURN_R01.md) · [Crafting](docs/production/AF02_R06_CRAFTING.md) · [Cooking](docs/production/AF02_R07_COOKING.md) · [Cooking lab](docs/production/AF02_COOKING_PLAYTEST.md) · [Water](docs/production/AF02_R08_WATER.md) · [Medical](docs/production/AF02_R09_MEDICAL.md) · [Equipment](docs/production/AF02_R10_EQUIPMENT.md) · [Sources](docs/production/AF02_R12_CURRENT_SOURCES.md)

> [!NOTE]
> AF00–AF02 close only with real evidence on a named candidate. Approval to work is not proof of a passed test. Existing implementation must be preserved, not rebuilt from scratch.

## AF03 DREAD

**D16.3 — Integrated verification and acceptance.** [#86](https://github.com/keepithandy/Ashfall/pull/86) merged on December 18; acceptance remains open. One threat. The table records automated evidence from [60f1068](https://github.com/keepithandy/Ashfall/actions/runs/50147615004) and [woodland](https://github.com/keepithandy/Ashfall/actions/runs/50147615145). Recheck every new head. Use the [Windows acceptance packet](docs/production/AF03_DREAD_WINDOWS_ACCEPTANCE.md) for G01–G16 on one candidate. No Windows or human result is inferred from CI.

| Package | Verified in automation | Remaining evidence |
| :--- | :--- | :--- |
| D01 / D15.1 — Encounter diagnostics | Quiet, distraction and retreat traces replayed consistently | Measure baseline and fairness at player viewpoint |
| D02 — Threat intelligence | Perception and memory checks passed | Hidden movement and cover on actual routes |
| D03 — Physical pursuit | Navigation and world patrol checks passed | Traversal, stalls and retreat across terrain |
| D04 — Creature | Rendered poses and animation checks passed | Art review and decision on deferred D04.1 Blender work |
| D05 — Creature acoustics | Acoustic checks passed | Windows speakers and headphones, normal and no-pack |
| D06 / D06.1 — Environmental tension | Ambience and phase checks passed | Compare quiet and normal routes |
| D07 — Environmental storytelling | Story checks passed | Uncoached discovery and legibility |
| D08 — Darkness and visibility | Visibility and world checks passed | Lighting balance on Windows |
| D09 — Indoor horror | Standalone interior fixture passed | Unscripted retreat in fixture, no restored live building |
| D10 — Vulnerability | Movement and vulnerability checks passed | Prepared and depleted escape |
| D11 — Director | Director and world checks passed | Full route outcomes across 32+ seeds and worst cases |
| D12 — Persistent uncertainty | Persistence, patrol and ambience checks passed | Human route comparisons |
| D13 — Safehouse contrast | Boundary and safehouse checks passed | Quiet return and preparation across restart |
| D14 — Accessibility | Reset, preset and typed settings passed. Matched brightness increased at 35 of 45 sampled points with mean gain 0.041 | Low resolution, reduced flash, mute and cue clarity |
| D15.2 — Tooling | Two 60-tick replay receipts with zero dropped records | Verify export exclusion on final build and measure target hardware |
| D16 — Integration | A01–A04, world matrix and woodland passed | Reconcile all receipts through A05 and D16 on final head, then complete Windows and human review |

**Acceptance after integration.** Reconcile the merged game against the chosen current main candidate and rerun relevant validation for its exact revision. Record the package revision and hash before testing. Require five independent players with at least four unaided explanations, performance and memory measurements, defect dispositions, technical and creative review, and owner approval.

**DREAD closeout:** preserve PERF-03.0, complete AF00–AF02 gates, verify strict exact-revision checks and G01–G16 evidence, and record a clean Windows package and hardware/playtest results. No open S0/S1 or waived gates. [Historical D01–D16 / G01–G16 specifications](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md).

[Adopted DREAD production package](docs/production/AF03_DREAD_ENTRY_PACKAGE.md)

## AF04 ROUTES

The [entry survey](docs/production/AF04_ROUTES_ENTRY.md) and initial route reconciliation from [#95](https://github.com/keepithandy/Ashfall/pull/95) reached main through #86. Earlier survey and controller receipts are revision-specific: the initial survey flagged four plot approaches, and route choice, threat-enabled traversal, integrated expedition and visual review remain open.

**Current audit: [ROUTES-01 / #110](https://github.com/keepithandy/Ashfall/pull/110).** The owner approved 01.1–01.7 on December 21. Source reconciliation is recorded; terrain, road and creek samplers are committed in the draft but parser/runtime execution and results are pending. Creek bank-gradient screening is also authored. Building/landmark, spawn/extraction and collision/traversal inventories remain to be completed; 01.8–01.10 mapping, defects and reconciliation are pending. Current evidence must be revision-pinned. Historical routes and source coordinates are not current runtime passes.

Complete a scaled map and route, plot and defect ledgers. Assess actual buildings and 30 reserved plots, both crossings and police access; test route families in both directions with the real controller, including survival load, darkness and threat, and record collision, visibility and performance. Finish four useful route families and resolve or explicitly retain identified issues. Full phase acceptance remains open. [Masterplan V3](docs/CROSSROADS_VILLAGE_MASTERPLAN_V3.md) · [Survey reconciliation](docs/production/AF04_ROUTE_RECONCILIATION.md)

### Village terrain improvement — planning workstream

**Goal:** Give the village believable elevation and drainage, taking the earlier [Blue Sill hillside pass](docs/CROSSROADS_HILLSIDE_PLAYTEST.md) as a design reference: a road that follows the land, a level house bench, a sloped working yard and a low drainage swale. That report documents an earlier build; the current profile has no active residential homes or terraces. Do not assume that house or its measured slopes still exist.

1. **Survey the current village.** Pin the revision and map actual terrain, station approach, roads, creek, crossings and reserved plots. Review the Blue Sill landform and identify what remains before selecting a small pilot area.
2. **Design one representative slope.** Shape a natural shoulder and gradual road/footpath transition; reserve a plausible level foundation bench and drainage route for a future house. Keep the station, mission cases, spawn and extraction access usable. Do not restore archived houses or treat plot reservations as built homes.
3. **Build and inspect the pilot.** Use the shared visible and collision terrain, blend edges into existing land, and avoid abrupt shelves or repetitive mounds. Check day/night sightlines and grounded textures, and capture matched before/after views.
4. **Walk and measure.** Traverse uphill and downhill with the actual controller, including crouch and normal survival load. Measure road, path, yard and foundation grades; verify collision, water flow direction, thresholds, sightlines and mission routes. Compare performance on a pinned build.
5. **Expand deliberately.** After reviewing the pilot, select other village areas one at a time. Vary slopes and yard treatments by location; coordinate with ROUTES-01 and the future homes plan.

**Exit evidence:** revision-pinned survey and captures, actual controller traversal, collision/route checks, daylight and flashlight review, and a matched performance comparison. Existing historical grade figures are references, not current acceptance or a universal slope target. This is a roadmap addition; no terrain has been changed by this audit.

## AF05 HOMES

Build four to six complete residential pilots before batch production. Distinct layouts, believable rooms, usable doors and furniture, purposeful loot and environmental storytelling; measure cost and physical access. Preserve the police station and current reserved plots.

## AF06 SLICE

Deliver one polished end-to-end Windows expedition: briefing, traversal, a finished interior, fear, extraction, recovery and a visible consequence after restart. Meet the established performance and usability budgets.

## AF07 CHAIN

Prove two linked operations with distinct choices, meaningful consequences, safe migration and replayable recovery.

## AF08 PRODUCE

Finish the scoped solo campaign using measured asset and operation production rates. Integrate the finale, author remaining content and maintain a costed inventory.

## AF09 ALPHA

Feature lock. A fresh profile can play the full campaign to its ending. Every remaining defect or content gap has an owner.

## AF10 BETA

Content lock. Independent packaged playtests, supported hardware, performance, accessibility, localization, save compatibility and regression fixes.

## AF11 GOLD

Approved release package, rights/credits, hashes, distribution, update rehearsal and rollback/recovery plan. Ship only the tested revision.

## AF12 CARE

Stable patches, save protection, player support and evidence-led investment after launch.

## AX01 BRIAR

Optional Area 02 experiment. Revisit only after the solo Crossroads production loop and costs are proven.

## AX02 LINK

Optional co-op experiment. Requires stable solo persistence, proven demand, separate engineering/QA budget and an explicit owner decision.

## Other open review and separate work

| Workstream | Current state and remaining review |
| :--- | :--- |
| UI and HUD | Field UI [#60](https://github.com/keepithandy/Ashfall/pull/60), intro [#101](https://github.com/keepithandy/Ashfall/pull/101) and UI-02 [#108](https://github.com/keepithandy/Ashfall/pull/108) merged. Full Crossroads visual and Windows play review remains open for #108. The older [UI quality roadmap](docs/ASHFALL_UI_QUALITY_ROADMAP.md) contains proposed Q01–Q08 work and stale PR status; reconcile it before treating every pass as current or accepted. |
| Environment visuals | Grass and night sky/terrain changes [#103](https://github.com/keepithandy/Ashfall/pull/103), [#104](https://github.com/keepithandy/Ashfall/pull/104), [#105](https://github.com/keepithandy/Ashfall/pull/105) and [#99](https://github.com/keepithandy/Ashfall/pull/99) merged; applicable current-revision rendered and Windows visual review remains open. The [December 20 gallery](docs/screenshots/2026-12-20-crossroads/) is a partial capture on a local build and is not current-revision acceptance. |
| Player and inventory labs | Grid inventory [#102](https://github.com/keepithandy/Ashfall/pull/102) and player/equipment labs [#106](https://github.com/keepithandy/Ashfall/pull/106), [#107](https://github.com/keepithandy/Ashfall/pull/107) merged as prototypes. Review the latest inventory layout and run player/equipment tests; production inventory/save integration, final art, exact hand contact and beam alignment are not established. |
| Police reconstruction | The separate [F6 art roadmap](docs/ASHFALL_POLICE_RECONSTRUCTION_ROADMAP.md) lists furniture, fixtures and visual acceptance still to review. Its status needs reconciliation; it does not automatically change the live station or override the main production order. |
| Windows playtest release | [#100](https://github.com/keepithandy/Ashfall/pull/100) merged into `release/crossroads-playtest-v0.1`, not main. Its recorded export and package work had not been run or published at that review. Verify the release branch and current evidence before claiming a build, upload or release. |

## Deferred work

| Workstream | When to revisit |
| :--- | :--- |
| Movement V2.2+ (terrain/traversal, fatigue, feedback, tactical movement) | After V2.1 closeout; align with DREAD/ROUTES as appropriate |
| R07.2 cooking animations and presentation | Merged #85; Windows physical, visual and listening review remains open |
| Food asset production and live integration | FAP-03 asset merged in #90; import/rendered review and any further production or integration remain separate work |
| Residential/civic building restoration | ROUTES/HOMES, from approved plots |
| New threats, renderer changes, Area 02, co-op | Separate decision; do not expand current closeout |

## Technical reference

The detailed historical plan, research, ticket specifications, test matrices, budgets, templates and decisions are preserved in the [full roadmap at the previous revision](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md). This shorter file is the sole active production sequence; the previous version is reference material, not a competing task queue.

<details>
<summary>Technical documents and earlier roadmap sections</summary>

- [First ten tickets](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md#first-ten-tickets)
- [Full phase playbook](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md#phase-playbook)
- [Player promise and release scope](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md#player-promise)
- [Repository review](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md#repository-review)
- [Village plan](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md#village-plan)
- [Campaign pitch](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md#campaign-pitch)
- [Code map](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md#code-map)
- [Discipline standards](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md#discipline-standards)
- [Test bench and save matrix](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md#test-bench)
- [Performance budgets](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md#performance-budgets)
- [Capacity and forecast](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md#capacity-and-years)
- [Risk register and release checks](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md#risk-register)
- [Developer guide](docs/CROSSROADS_DEVELOPER_GUIDE.md) · [UI roadmap](docs/ASHFALL_UI_QUALITY_ROADMAP.md) · [Grass QA](docs/ASHFALL_GRASS_QA.md)

</details>

**Working rule:** AF04 ROUTES-01 is the current authorized engineering keyword. Update this page when a gate changes and preserve detailed evidence in its production document. AF00–AF03 and performance acceptance remain open alongside the approved survey; do not infer acceptance from a merge.
