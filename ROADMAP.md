# ASHFALL — Master Roadmap

**Northline · Windows PC · Godot 4.7.2 · Solo first**

[Current work](#field-card) · [All phases](#phase-index) · [Deferred work](#deferred-work) · [Technical reference](#technical-reference) · [Pull requests](https://github.com/keepithandy/Ashfall/pulls) · [CI](https://github.com/keepithandy/Ashfall/actions)

## Field card

> [!IMPORTANT]
> **CURRENT DRAFT: `AF04 ROUTES — ROUTES-01 Current World Audit & Spatial Mapping`**
>
> [PR #110](https://github.com/keepithandy/Ashfall/pull/110) contains the survey implementation. Source work through `ROUTES-01.5.4` is authored. Runtime execution and acceptance remain open. Keep the PR unmerged until authorized.

**Updated:** December 24, 2026.

| Keyword | Work | Status |
| --- | --- | --- |
| `ROUTES-01.1` | Existing survey and repository reconciliation | Source reconciled |
| `ROUTES-01.2` | Terrain and elevation inventory | Sampler authored; execution pending |
| `ROUTES-01.3` | Road, sidewalk and pathway inventory | Sampler authored; execution pending |
| `ROUTES-01.4` | Creek and crossing inventory | Tools authored through 01.4.8; verification pending |
| `ROUTES-01.5` | Buildings, districts and landmarks inventory | 01.5.1–01.5.4 authored; execution pending |
| `ROUTES-01.6` | Wilderness spawn and extraction mapping | Pending |
| `ROUTES-01.7` | Collision and traversal assessment | Pending current controller evidence |
| `ROUTES-01.8–01.10` | Maps, defects and final reconciliation | Pending |

### Creek inventory implementation

- `01.4.1` — Creek geometry and water elevation sampler.
- `01.4.2` — Northern and southern terminal sampling.
- `01.4.3` — Bank gradient screening.
- `01.4.4` — Pedestrian bridge geometry and collision survey.
- `01.4.5` — Agricultural crossing, ramp grade and water clearance survey.
- `01.4.6` — Bank-trail collision support, grades and junction proximity survey.
- `01.4.7` — Water depth and clearance screening.
- `01.4.8` — Authored creek network SVG and evidence-based defect register generator.

Run the tools on a pinned candidate before accepting results. Generated map geometry is authored source; missing survey outputs remain unknown. Controller traversal, visual continuity and Windows review remain open. Preserve existing geometry, missions and saves.

### Building inventory

`ROUTES-01.5.1–01.5.4` are approved and authored. Reserved plot inventory records all 30 authored IDs, district counts, oriented footprints, road anchors, approach lengths and sampled terrain relief; vacancy and buildability are not established. `tools/survey_af04_building_inventory.gd` inventories building candidates and resolves the police station and reception through the live expedition safehouse provider. It records station bounds, center offset, collision and door candidates, and service/infrastructure presence. Runtime execution, functional services, extraction and traversal remain unverified. District connectivity screening records reservation envelopes and nearest authored route distances for plot anchors and route endpoints. These are not official boundaries or proven traversable connections. `01.5.5–01.5.7` remain pending.

### Next keyword

`ROUTES-01.5.5 — Landmark Inventory & Orientation Assessment`

Earlier AF00–AF03 acceptance and performance gates remain independently open. See the phase sections below for their evidence requirements.

## Phase index

**Status key:** **Accepted** = exit evidence recorded; **Verification** = implemented, current candidate not fully proven; **Acceptance** = player/build evidence outstanding; **Locked** = not authorized to start; **Optional** = separate decision.

| Phase keyword | Focus | Status |
| :--- | :--- | :--- |
| [AF00 ANCHOR](#af00-anchor) | Stable technical foundation | Verification |
| [AF01 EXTRACT](#af01-extract) | First complete extraction | Acceptance |
| [AF02 RETURN](#af02-return) | Persistence, economy, survival and crafting | Acceptance |
| [AF03 DREAD](#af03-dread) | Horror, threat behavior and atmosphere | Draft #86 — D16.3 verification, acceptance pending |
| [AF04 ROUTES](#af04-routes) | Village traversal and useful alternate routes | Owner-approved entry draft — survey pending |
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

Windows playtest reported severe stutter and FPS drops on December 16. Before expanding Crossroads scenery, follow [PERF-01–03: frame pacing recovery and scene production standard](docs/CROSSROADS_PERFORMANCE_STANDARD.md). The live meadow distance option is repaired; current rendered baseline, root-cause isolation and same-route retest remain outstanding. Do not mark this accepted from headless checks alone.

`PERF-03.0` — [production performance foundation](docs/performance/PERFORMANCE_MASTER_PLAN.md), [source audit](docs/performance/PERFORMANCE_AUDIT.md) and [asset standard](docs/performance/ASSET_PRODUCTION_STANDARD.md). Merged via #94 with its automated gates green. Actual rendered baseline, matched-route frame pacing, memory cycles and Windows hardware acceptance remain open.

## AF01 EXTRACT

**Current place: E04 — Unassisted extraction playtest.** E01–E03.5 are implemented on main. E04 was owner-approved and has an observer packet; no independent player acceptance is recorded. E05 follows the actual observations, not speculative changes.

| Package | Current place | Remaining evidence / work |
| :--- | :--- | :--- |
| E01 — Extraction routes and mission completion | Merged; automated route controls | First-time navigation from reception to outdoor records case and both exits on the packaged build |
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

**Exit sequence:** close outstanding #81/#85 integration and ANCHOR/PERF preflight; pin and verify one integrated Windows package; run E04 without coaching; implement only evidence-driven E05 corrections; independently retest and record both exits, interruption, missing records, full pack and exactly-once settlement. Automated routes are controlled fixtures, not human success.

[Route evidence](docs/production/AF01_E01_ROUTE.md) · [Retry evidence](docs/production/AF01_E02_RETRY.md) · [Audio and listening contract](docs/production/AF01_E03_AUDIO.md) · [Observer packet](docs/production/AF01_E04_PLAYTEST.md) · [Windows package handoff](docs/production/AF00_WINDOWS_PLAYTEST_HANDOFF.md)

## AF02 RETURN

**Current place: R13 — Integrated survival and recovery playtest (after AF01 acceptance).** Core R01–R08 merged through #80; R09–R12 merged through #83. R07.2 presentation is a separately reconciled draft in #85, with CI green but Windows review and merge outstanding. No new production system is required to run the planned acceptance.

| Package | Current place | Remaining evidence / work |
| :--- | :--- | :--- |
| R01 — Accounting and durable reports | Merged #80 | Compare gross pickups, staged/used/discarded/returned stock and credits against saved report |
| R02 — Second expedition and reserve | Merged #80 | Successful return, restart, workshop reserve access, no refill and failed second run |
| R03 — Save and recovery | Merged #80 | Windows relaunch, interrupted write/run, legacy migration and no repeated settlement |
| R04 — Meaningful upgrades and repairs | Merged #80 | Show a purchase and repair consequence; compare harness and ration-kit effects on matched routes |
| R05 — Optional cargo balance | Merged #80 | Validate 3 kg non-mission cargo rule and exact-threshold, consumed/discarded and loadout-only cases |
| R06 / CR01 — Crafting registry and transactions | Merged #80 | Tool/stock/capacity controls, canceled/failed writes and committed craft reload |
| R07 / CR02 — Cooking and prepared meals | Merged #80 | Collect cookware/ingredients, cook and consume on live route; retained cookware and bounded effects |
| R07.1 — Physical cooking and interruption | Merged #80 | Hotplate ray, heat/power cancellation and no stock loss or duplicate output |
| R07.2 — Cooking presentation and animation | **Draft #85, prior CI passed** | Windows visual/listening and physical station review; merge after acceptance |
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

**Exit sequence:** finish AF01 E04/E05 and upstream PR acceptance; on a named verified Windows package recover supplies, cook/eat, collect/treat water, prepare dressing, service battery/harness, choose a reason to redeploy, restart, complete a second expedition and exercise intentional failure (an additional attempt if necessary). Record exact starting/ending inventories, credits, history, canceled/failed crafts and persistence. Preserve the current source/recipe/economy contracts and existing save authority. Do not mark RETURN accepted from a standalone cooking lab or automated ledger tests.

[Return accounting](docs/production/AF02_RETURN_R01.md) · [Crafting](docs/production/AF02_R06_CRAFTING.md) · [Cooking](docs/production/AF02_R07_COOKING.md) · [Cooking lab](docs/production/AF02_COOKING_PLAYTEST.md) · [Water](docs/production/AF02_R08_WATER.md) · [Medical](docs/production/AF02_R09_MEDICAL.md) · [Equipment](docs/production/AF02_R10_EQUIPMENT.md) · [Sources](docs/production/AF02_R12_CURRENT_SOURCES.md)

> [!NOTE]
> AF00–AF02 close only with real evidence on a named candidate. Approval to work is not proof of a passed test. Existing implementation must be preserved, not rebuilt from scratch.

## AF03 DREAD

**D16.3 — Final verification and merge readiness.** One threat. The table records automated evidence from [60f1068](https://github.com/keepithandy/Ashfall/actions/runs/50147615004) and [woodland](https://github.com/keepithandy/Ashfall/actions/runs/50147615145). Recheck every new head. Use the [Windows acceptance packet](docs/production/AF03_DREAD_WINDOWS_ACCEPTANCE.md) for G01–G16 on one candidate. No Windows or human result is inferred from CI.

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

**Integration order.** #85 includes #81. The two upstream commits missing from 60f1068 changed only this roadmap. Retain the newer DREAD status when reconciling. After upstream acceptance and merge, compare against main again and rerun validation if the candidate changes. Record the package revision and hash before testing. Require five independent players with at least four unaided explanations, performance and memory measurements, defect dispositions, technical and creative review, and owner approval.

**PR #86 closeout:** preserve existing branches and PERF-03.0; finish D16, reconcile any new main changes, close #81/#85 and AF00–AF02 gates, verify all strict exact-head checks and G01–G16 evidence, record one clean Windows package and hardware/playtest results. No open S0/S1 or waived gates. Merge only after acceptance. [Historical D01–D16 / G01–G16 specifications](https://github.com/keepithandy/Ashfall/blob/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71/ROADMAP.md).

[Adopted DREAD production package](docs/production/AF03_DREAD_ENTRY_PACKAGE.md)

## AF04 ROUTES

Begin with the [entry and current-world survey plan](docs/production/AF04_ROUTES_ENTRY.md), reconciling the existing Crossroads masterplan and cleared plots. Finish four useful route families, terrain/road/creek connections, landmarks and district access. Verify both directions, collision, threat movement and performance. [Masterplan V3](docs/CROSSROADS_VILLAGE_MASTERPLAN_V3.md)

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

## Deferred work

| Workstream | When to revisit |
| :--- | :--- |
| Movement V2.2+ (terrain/traversal, fatigue, feedback, tactical movement) | After V2.1 closeout; align with DREAD/ROUTES as appropriate |
| R07.2 cooking animations and presentation | Active in #85; Windows review and merge before closeout |
| FAP-03 onward — additional food art and live integration | Owner resumes after closeout |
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

**Working rule:** one active phase keyword, one clear next outcome. Engineers handle sub-tickets and CI details internally. Update this page when a gate changes; preserve technical evidence in the relevant production document. Owner-approved AF03 draft engineering is separate from acceptance; no final merge or AF04 entry before PR closeout, ANCHOR, EXTRACT, RETURN and PERF gates.
