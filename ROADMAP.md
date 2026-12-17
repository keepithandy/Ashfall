# ASHFALL — Master Roadmap

**Northline · Windows PC · Godot 4.7.2 · Solo first**

[Current work](#field-card) · [All phases](#phase-index) · [Deferred work](#deferred-work) · [Technical reference](#technical-reference) · [Pull requests](https://github.com/keepithandy/Ashfall/pulls) · [CI](https://github.com/keepithandy/Ashfall/actions)

## Field card

> [!IMPORTANT]
> **CURRENT KEYWORD: `AF00–AF02 CLOSEOUT`**
>
> Finish the existing repository and integrated playtest before starting AF03 DREAD. No new feature phases or side projects during closeout.

**Last reviewed:** December 15, 2026 · Baseline: [`8a7b101`](https://github.com/keepithandy/Ashfall/commit/8a7b1010802576b0e59ca81d4f7e4fe62b4f9f71).

| Order | Keyword | Remaining work | Status |
| :---: | :--- | :--- | :--- |
| 1 | `PR CLOSEOUT` | Complete and merge [#81 Movement V2.1](https://github.com/keepithandy/Ashfall/pull/81) and [#85 cooking presentation](https://github.com/keepithandy/Ashfall/pull/85); verify [#88](https://github.com/keepithandy/Ashfall/pull/88) package integrity. | Active |
| 2 | `AF00 ANCHOR` | Verify final integrated main, pin a clean Windows package and record strict CI results. | Verification |
| 3 | `AF01 EXTRACT` | E04 unassisted extraction and listening; E05 fix and independent retest from observations. | Acceptance |
| 4 | `AF02 RETURN` | R13 two expeditions, restart, survival preparation and intentional loss. | Acceptance |
| 5 | `AF03 DREAD` | Start the next major production phase only after all four above are accepted. | Locked |

### PR closeout

- [x] PRs #80, #82, #83 and #84 merged.
- [x] Remote branch inventory reviewed: 85 refs including main. 79 non-main branch heads match merged PR heads; four other non-main heads are already ancestors of main. At that audit only Movement V2.1 remained active; #85 and #86 were subsequently authorized.
- [x] #81 reconciled against the reviewed baseline; source and A01/A02 inventory gates passed, A03 integrated systems passed.
- [x] [#81 historical corrective-head CI](https://github.com/keepithandy/Ashfall/actions/runs/49658276884) passed; fresh reconciled-head CI and Windows movement acceptance remain required.
- [ ] #85 R07.2: fresh integrated CI, rendered kitchen evidence and Windows visual/listening review.
- [ ] Complete Windows movement feel, stairs/slopes and crouch transition review; resolve failures before merge.
- [ ] Merge #81 and #85 after acceptance, retaining #86 in draft until AF00–AF02 closeout; synchronize local checkout safely.

Do not merge abandoned historical branches merely because they still exist. Do not delete branches or overwrite local work or saves to achieve a clean count. The remote audit does not establish local working-tree state.

## Phase index

**Status key:** **Accepted** = exit evidence recorded; **Verification** = implemented, current candidate not fully proven; **Acceptance** = player/build evidence outstanding; **Locked** = not authorized to start; **Optional** = separate decision.

| Phase keyword | Focus | Status |
| :--- | :--- | :--- |
| [AF00 ANCHOR](#af00-anchor) | Stable technical foundation | Verification |
| [AF01 EXTRACT](#af01-extract) | First complete extraction | Acceptance |
| [AF02 RETURN](#af02-return) | Persistence, economy, survival and crafting | Acceptance |
| [AF03 DREAD](#af03-dread) | Horror, threat behavior and atmosphere | Locked — next major phase |
| [AF04 ROUTES](#af04-routes) | Village traversal and useful alternate routes | Locked — groundwork exists |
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

**Still needed:** final exact-revision CI, clean/warm import, rendered reception startup, controls and clean shutdown, pinned Windows package. The earlier baseline passed; current integrated code must be verified again. [Recovery ledger](docs/production/MASTER_RECOVERY_2026-12-15.md) · [Main CI](https://github.com/keepithandy/Ashfall/actions/runs/49653434738) · [Woodland CI](https://github.com/keepithandy/Ashfall/actions/runs/49653434802).

### Performance recovery — closeout blocker

Windows playtest reported severe stutter and FPS drops on December 16. Before expanding Crossroads scenery, follow [PERF-01–03: frame pacing recovery and scene production standard](docs/CROSSROADS_PERFORMANCE_STANDARD.md). The live meadow distance option is repaired; current rendered baseline, root-cause isolation and same-route retest remain outstanding. Do not mark this accepted from headless checks alone.

`PERF-03.0` — [production performance foundation](docs/performance/PERFORMANCE_MASTER_PLAN.md), [source audit](docs/performance/PERFORMANCE_AUDIT.md) and [asset standard](docs/performance/ASSET_PRODUCTION_STANDARD.md). First implementation candidate; rendered baseline and strict CI remain acceptance blockers.

## AF01 EXTRACT

**Implemented:** E01–E03.5 — reception and field-board extraction, cancellation/retry, recovery, no-pack audio, footsteps, threat cues and indoor acoustics.

**Still needed:** E04 — one uncoached first-time Windows run with normal threat and independent listening; E05 — correct observed problems and retest with another first-time player. Prove both exits, interruption, full pack and missing-records outcomes without duplicate rewards.

[Observer packet](docs/production/AF01_E04_PLAYTEST.md)

## AF02 RETURN

**Implemented:** R01–R12 — accounting, durable recovery, stash, purchases, repairs, food and cooking, reusable water, medical preparation, flashlight batteries, harness maintenance and 115-ID source reconciliation. Beans and meat models merged in #84. #85 physical cooking presentation is staged; acceptance pending.

**Still needed:** R13 — two actual expeditions across a restart; collect supplies, cook, eat, refill/treat water, prepare medical supplies, service equipment, choose a reason to redeploy, intentionally lose a run and reconcile stock and credits. Confirm interrupted crafts/writes and legacy profiles remain safe. Inspect the existing food assets without reopening new asset production.

[Return accounting](docs/production/AF02_RETURN_R01.md) · [Cooking](docs/production/AF02_R07_COOKING.md) · [Water](docs/production/AF02_R08_WATER.md) · [Equipment](docs/production/AF02_R10_EQUIPMENT.md) · [Sources](docs/production/AF02_R12_CURRENT_SOURCES.md)

> [!NOTE]
> AF00–AF02 close only with real evidence on a named candidate. Approval to work is not proof of a passed test. Existing implementation must be preserved, not rebuilt from scratch.

## AF03 DREAD

**Next major phase — locked until closeout.** One convincing threat: D01/D15.1 diagnostics and design decisions, D02/D03 first production batch, fair and readable encounters, navigation, original silhouette and animation, sound, tension and recovery. Prove three contrasting encounters and escape opportunities before adding enemies.

[Adopted DREAD production package](docs/production/AF03_DREAD_ENTRY_PACKAGE.md)

## AF04 ROUTES

Reconcile the existing Crossroads masterplan and cleared plots. Finish four useful route families, terrain/road/creek connections, landmarks and district access. Verify both directions, collision, threat movement and performance. [Masterplan V3](docs/CROSSROADS_VILLAGE_MASTERPLAN_V3.md)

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

**Working rule:** one active phase keyword, one clear next outcome. Engineers handle sub-tickets and CI details internally. Update this page when a gate changes; preserve technical evidence in the relevant production document. No AF03 work until PR closeout, ANCHOR, EXTRACT and RETURN are accepted.
