# Ashfall master roadmap

<a name="the-master-roadmap--crossroads-to-10-and-beyond"></a>
**Crossroads to 1.0 and beyond** · [README](README.md) · [Issues](https://github.com/keepithandy/Ashfall/issues) · [Pull requests](https://github.com/keepithandy/Ashfall/pulls) · [Actions](https://github.com/keepithandy/Ashfall/actions)

Northline’s first-person extraction survival horror game for Windows PC. Solo first.<br>
`Godot 4.7.2` · `GDScript` · `GL Compatibility`

[Current work](#field-card) · [All phases](#phase-index) · [Next tickets](#first-ten-tickets) · [Evidence and tests](#test-bench) · [Resume work](#restart-in-five-minutes)

## Field card

> [!IMPORTANT]
> **Next gate · `AF01 EXTRACT / E04` (approved; human evidence pending)**<br>
> Get [ANCHOR](https://github.com/keepithandy/Ashfall/actions/runs/49452982639) and [Woodland](https://github.com/keepithandy/Ashfall/actions/runs/49452982612) green on the same main revision, then pin its Windows export. Review [#82](https://github.com/keepithandy/Ashfall/pull/82) first: it passed on its branch and addresses Crossroads scene readiness, but has not been merged or verified on main. Then use the [observer packet](docs/production/AF01_E04_PLAYTEST.md) for one uncoached normal-threat run. Record the actual build manifest in place of the packet’s historical #79 candidate. Independent listening is still open. Choose E05 from the observation.

![Chapter — CURRENT ORDERS](docs/roadmap-assets/orders.svg)

| Pin this above the backlog | Working decision |
| :--- | :--- |
| **NOW** | [EXTRACT · E04](#af01-extract) · E01 routes and E02 interruption/retry have automated Windows evidence. E03 through E03.3 shipped in [#78](https://github.com/keepithandy/Ashfall/pull/78); E03.4 indoor acoustics and E03.5 production mixing shipped in [#79](https://github.com/keepithandy/Ashfall/pull/79). Recheck the current build before observation and independently listen to the default no-pack mix. |
| **NEXT** | Use E04 findings to choose one E05 correction and retest with a new player. [AF02 RETURN](#af02-return) R01–R08 merged in [#80](https://github.com/keepithandy/Ashfall/pull/80), with R07.2 presentation deferred. Integrated Windows acceptance remains open. |
| **ALONGSIDE** | Use the [standalone F6 cooking lab](docs/production/AF02_COOKING_PLAYTEST.md) for focused checks without touching campaign saves. [Movement V2.1 #81](https://github.com/keepithandy/Ashfall/pull/81) and [R09 medical preparation #83](https://github.com/keepithandy/Ashfall/pull/83) are separate drafts. [Food art #84](https://github.com/keepithandy/Ashfall/pull/84) is a two-asset lab candidate; visual acceptance and exact-revision CI remain open. FAP-03 is parked. Preserve the cleared Crossroads route and the merged creek/woodland baseline. |
| **PARKED** | Area 02, co-op, additional threats, a renderer switch and a larger campaign need their own decisions. No release date is assumed. |
| **Stop the line for** | An unreadable save, duplicate settlement, blocked mandatory route, startup failure or critical regression in the candidate. Fix the smallest reproducible cause first. |
| **Review again** | At the first continuous settlement trace or if the candidate changes. QA should watch for a brief road view during the handoff to reception. |

**Field card updated 15 December 2026 (ET)** · Reviewed [`main` at `379fdc8`](https://github.com/keepithandy/Ashfall/commit/379fdc8a5cf0326f93ca8a0b9f4631eef7c8a1fc). The [original source review](#repository-review) remains a dated baseline. Future targets are plans, not release or spending approval.

### Shipped work and open acceptance

| Area | On main | What still needs proof |
| :--- | :--- | :--- |
| ANCHOR and EXTRACT | [ANCHOR #72](https://github.com/keepithandy/Ashfall/pull/72), [E01 routes #73](https://github.com/keepithandy/Ashfall/pull/73) and [E02 retry #75](https://github.com/keepithandy/Ashfall/pull/75) landed. The [test-inventory reconciliation](https://github.com/keepithandy/Ashfall/commit/0789fe06e66468c0c275ba7772e71ae29e6222c2) cleared the old A02 fingerprint blocker. | On `379fdc8`, [ANCHOR](https://github.com/keepithandy/Ashfall/actions/runs/49452982639) passed A01 but failed A03's live Crossroads registry check; A04 and A05 were skipped, so no matching Windows export was produced. [Woodland](https://github.com/keepithandy/Ashfall/actions/runs/49452982612) failed its assembled-scene check. [#82](https://github.com/keepithandy/Ashfall/pull/82) is an open candidate, not a pass on main. |
| Audio | [#78](https://github.com/keepithandy/Ashfall/pull/78) landed field contacts, ambience, interaction, player and creature foley. [#79](https://github.com/keepithandy/Ashfall/pull/79) landed indoor reflections, obstruction and production mixing; its merge passed [ANCHOR](https://github.com/keepithandy/Ashfall/actions/runs/49204403523) and [Woodland](https://github.com/keepithandy/Ashfall/actions/runs/49204403454). The [optional safehouse room recording](https://github.com/keepithandy/Ashfall/commit/99efccb5) was restored separately. | E03 Windows listening, including player footstep balance, doorway transitions and critical-cue clarity. Comparison WAVs are not shipped replacements. E04 human observation and E05 follow-up remain open. |
| Crossroads world | [Woodland V1–V7 #71](https://github.com/keepithandy/Ashfall/pull/71), [creek-path and bridge-junction smoothing](https://github.com/keepithandy/Ashfall/commit/3dcd5a9a), and [civic building clearance](docs/CROSSROADS_BUILDING_CLEARANCE.md) shipped. Police reception stays; five former civic sites now host six outdoor recovery cases. The 30 residential reservations are not homes. | Human route and visual acceptance on current terrain; the cleared buildings stay out. |
| Polish and reliability | [Startup, construction and interaction hardening](https://github.com/keepithandy/Ashfall/commit/7a73bc4f); [flashlight range shortened from 27 m to 15 m](https://github.com/keepithandy/Ashfall/commit/fbc9676e); [AR-01 rural mailbox model and source](https://github.com/keepithandy/Ashfall/commit/496a8b81) integrated into the services generator. | Latest-head regression and in-game review still matter. The mailbox asset does not restore residential placements. |
| RETURN and DREAD | [#80](https://github.com/keepithandy/Ashfall/pull/80) merged R01–R08: recovery accounting, progression, cooking through R07.3.4 and reusable water. The [standalone cooking lab](docs/production/AF02_COOKING_PLAYTEST.md) and its [pantry script fix](https://github.com/keepithandy/Ashfall/commit/379fdc8a5cf0326f93ca8a0b9f4631eef7c8a1fc) are on main. [AF03 DREAD](#af03-dread) has an expanded production plan only. | Windows lab walkthrough and two-expedition acceptance are open. R07.2 cooking animation and presentation remain deferred; current feedback is the hotplate indicator and countdown. [#83](https://github.com/keepithandy/Ashfall/pull/83) is draft medical prep. DREAD implementation remains planned. |

### How to use this guide

| If you have… | Read | Leave with |
| :--- | :--- | :--- |
| 30 seconds | [Phase index](#phase-index) | One keyword and the proof it asks for |
| A development session | [First ten tickets](#first-ten-tickets) · [Scope filter](#scope-filter) · [Task brief](#copyable-task-brief) | One change small enough to verify and undo |
| A design meeting | [Player promise](#player-promise) · [Village plan](#village-plan) · [Campaign pitch](#campaign-pitch) | A decision about what the player will actually do |
| A systems or art pass | [Code map](#code-map) · [Discipline standards](#discipline-standards) | The owner of the behavior, a reference scene and a regression test |
| A candidate build | [Test bench](#test-bench) · [Performance](#performance-budgets) · [Release checks](#release-checks) | A defensible pass, failure or open question |
| A new quarter | [Capacity](#capacity-and-years) · [Risk register](#risk-register) · [Maintenance](#keeping-this-guide-alive) | A revised forecast, cut list and handoff |

## Phase index

**Read down for the recommended production sequence.** Click a keyword to jump. A phase closes when its evidence holds together on one named candidate. Earlier work can already exist in later rows. Preserve it and test it when due.

| ID | Keyword | Question that keeps the work focused | Proof to advance |
| :--- | :--- | :--- | :--- |
| AF00 | [![AF00 ANCHOR](docs/roadmap-assets/af00.svg)](#af00-anchor) | Are we testing the game we have? | Reproducible import, current map checks, honest failure list |
| AF01 | [![AF01 EXTRACT](docs/roadmap-assets/af01.svg)](#af01-extract) | Can a stranger make it home? | Unassisted live run plus both exits and interruption tests |
| AF02 | [![AF02 RETURN](docs/roadmap-assets/af02.svg)](#af02-return) | What changes on the second night? | Two trips, restart, practical crafting and preparation, meaningful unlock, correct loss and payout |
| AF03 | [![AF03 DREAD](docs/roadmap-assets/af03.svg)](#af03-dread) | Can I understand fear and act on it? | Readable encounters, escape and recovery in the packaged mix |
| AF04 | [![AF04 ROUTES](docs/roadmap-assets/af04.svg)](#af04-routes) | Why would I take the long way? | Four useful route families and coherent district access |
| AF05 | [![AF05 HOMES](docs/roadmap-assets/af05.svg)](#af05-homes) | Does this house change how I play? | Four to six complete pilot homes and a measured production cost |
| AF06 | [![AF06 SLICE](docs/roadmap-assets/af06.svg)](#af06-slice) | What does finished Ashfall feel like? | One representative, polished Windows expedition at budget |
| AF07 | [![AF07 CHAIN](docs/roadmap-assets/af07.svg)](#af07-chain) | Can the same systems carry a different story? | Two linked operations, distinct choices, safe migration |
| AF08 | [![AF08 PRODUCE](docs/roadmap-assets/af08.svg)](#af08-produce) | Can we finish the promised game repeatedly? | Costed batches, integrated finale and content ledger |
| AF09 | [![AF09 ALPHA](docs/roadmap-assets/af09.svg)](#af09-alpha) | Can a new profile reach the ending? | Full game playable, feature lock, all gaps owned |
| AF10 | [![AF10 BETA](docs/roadmap-assets/af10.svg)](#af10-beta) | Can unfamiliar players finish on supported PCs? | Content lock, independent runs, accessibility and performance evidence |
| AF11 | [![AF11 GOLD](docs/roadmap-assets/af11.svg)](#af11-gold) | Can we distribute, support and recover this build? | Approved package, update rehearsal, recovery plan |
| AF12 | [![AF12 CARE](docs/roadmap-assets/af12.svg)](#af12-care) | Are players and their saves safe after launch? | Stable patches, support ownership, explicit next investment |
| AX01 | [![AX01 BRIAR](docs/roadmap-assets/ax01.svg)](#ax01-briar) | Does a second region justify its cost? | Optional, separately funded region prototype |
| AX02 | [![AX02 LINK](docs/roadmap-assets/ax02.svg)](#ax02-link) | Does sharing the risk improve the game? | Optional, isolated two-player experiment with a stop rule |

`ANCHOR → EXTRACT → RETURN → DREAD → ROUTES → HOMES → SLICE`<br>
`SLICE → CHAIN → PRODUCE → ALPHA → BETA → GOLD → CARE`

**Short callouts for issues, commits and review notes**<br>
`[AF01 EXTRACT][UX][E02] Explain an interrupted extraction`<br>
`[AF04 ROUTES][MP-02][WORLD] Walk the farm crossing both ways`<br>
`[AF02 RETURN][SAVE][R03] Reject repeat settlement after relaunch`

Use one primary keyword per task. Add the applicable masterplan or discipline label as a second tag. A release hotfix can reopen an earlier guarantee without renumbering anything.

### Short prompts for future sessions

Copy one line into a task, meeting agenda or development chat. Read `ROADMAP.md` first and replace the example keyword with the active one. These are plain-language requests.

| Intent | Reusable prompt |
| :--- | :--- |
| **Resume** | `RESUME ANCHOR — Check the current revision and latest evidence. Identify the first unverified exit check and the smallest task that will resolve it.` |
| **Build** | `BUILD EXTRACT E02 — Reproduce the interruption first. Change only what explains or prevents that issue. Test both exits and report what remains unverified.` |
| **Review** | `REVIEW RETURN — Compare the candidate with the save matrix. List regressions, missing evidence and the exact next test. Keep this review read-only.` |
| **Check drift** | `CHECK ROUTES — For each proposed change, name the route decision it improves. Park unrelated changes with a revisit trigger.` |
| **Cut scope** | `CUT HOMES — Reforecast from accepted pilot costs. Protect complete interiors and safe access. Rank what can be deferred and explain the player impact.` |
| **Close a phase** | `GATE SLICE — Match each exit check to evidence for this build. Mark passed, failed or untested. Recommend whether to advance and identify any decision still needed.` |

### Existing names still matter

| Existing project language | How to file new work |
| :--- | :--- |
| README 00 / 01 · foundation and walkthrough | `ANCHOR`, `ROUTES`, `HOMES`. Retain useful scene fixtures and the asset library. |
| README 02 / 03 · first expedition and persistence | `EXTRACT`, `RETURN`, `DREAD`. These are already implemented in part. |
| README 04 / 05 · campaign and possible co-op | `SLICE` through `CARE` for the solo game. `LINK` is optional. |
| [Village Masterplan V3](docs/CROSSROADS_VILLAGE_MASTERPLAN_V3.md) · MP-00 through MP-09 | Location and environment packages. MP-08 mission and MP-09 performance checks start early and repeat after changes. |
| [ER](docs/ASHFALL_ENVIRONMENT_REALISM_INTEGRATION.md), [V7 / PS](docs/ASHFALL_SAFEHOUSE_V7.md), [Q](docs/ASHFALL_UI_QUALITY_ROADMAP.md), grass versions and art passes | Discipline histories. Preserve their identifiers and attach them to the player outcome they serve. |
| Version, Git revision, release name | Record separately. A playtest version may span many commits. A phase may span many versions. |

---

![Chapter — THE PLAYER PROMISE](docs/roadmap-assets/promise.svg)

## Player promise

> **The lights at the station are behind me. The road is quiet. I know where the records are. I can still turn back.**<br>
> The game earns its horror when the player has something worth bringing home and enough information to choose what to risk.

`PREPARE → LEAVE → READ THE LAND → SEARCH → RISK MORE OR TURN BACK → EXTRACT → LIVE WITH THE RESULT`

| Pillar | Build for this player behavior | Reject the change when… |
| :--- | :--- | :--- |
| **Atmosphere** | Stop at an ordinary place because one detail feels wrong. | Every room demands attention and silence disappears. |
| **Exploration** | Recognize a junction from a silhouette and choose a way home. | The route works only by watching a distance counter. |
| **Consequence** | Leave something valuable behind to preserve a return. | The optimal answer is always “take all” or always “ignore it.” |
| **Return** | See what survived the trip and name a reason to go back. | The only evidence is a larger number on a menu. |
| **Restraint** | Learn the settlement deeply enough to anticipate danger. | Another mechanic merely adds a mandatory chore. |

### The first release worth defending

**Proposed 1.0 envelope** · One complete, authored Crossroads campaign with a beginning, escalation and ending. Start planning with **three operations**, one polished threat, one persistent police safehouse, replayable expeditions, meaningful optional recoveries and four useful ways through the village. Keep solo offline play viable. Preserve the fixed moonlit identity. Decide campaign length from measured sessions and the actual cost of one polished return trip.

| Protect through cuts | Grow only after the slice proves it | Separate investment decision |
| :--- | :--- | :--- |
| Responsive movement, clear interaction, a credible place, fair danger, accurate saves, a satisfying ending, accessible menus and reliable launch | More completed parcels, contrasting return conditions, additional stories, higher production audio, more language coverage | Area 02, co-op, console ports, dynamic seasons, continuous open world, a new rendering baseline or any change to the unarmed premise |

**The AAA bar for this project** is consistency at walking speed. A door looks operable when it is, the sound agrees with the material, the player fits through the opening, the threat behaves plausibly near it, the UI describes what happened, and the return report survives a reboot. Apply that standard from the smallest threshold to the ending.

---

## Repository review

**Historical snapshot: 11 December 2026.** The findings below describe the original review revision, not today's shipped status. See the [field card](#field-card) for what superseded them.

**What was examined** · GitHub default branch, recent pull requests and workflow history, local committed source, tests, export tooling and development notes. GitHub `main` and local `HEAD` pointed to [`b9eef71e598edfcb52efaf1e6306e3700bff4e78`](https://github.com/keepithandy/Ashfall/commit/b9eef71e598edfcb52efaf1e6306e3700bff4e78). The local working tree also had scene, project and import changes. Treat local output and committed-source observations separately.

| Evidence label | Meaning in this guide |
| :--- | :--- |
| **Source** | Present in the reviewed files. Runtime behavior still needs a test. |
| **Observed** | An actual command result with the scope stated. |
| **Staged** | Exists on a separate candidate. Keep it out of baseline counts. |
| **Proposal** | A design, target, task or policy to evaluate. |
| **Accepted** | Reserved for a specific revision, environment, evidence link and reviewer decision. |

### Findings in priority order

| Priority | Finding and consequence | First response |
| :--- | :--- | :--- |
| **01 · Observed** | `python tests/audit_environment.py` exited **1** in the working checkout. **35** tracked paths match legacy exclusions, **one** gallery reference trips the removed-dependency check and **one** optional `indoor.ogg` reference is missing. These are 37 diagnostics, some related. | Reproduce cleanly. Classify the [household set](assets/decorative_interiors/HOUSEHOLD_30.md), [props](scenes/props) and [optional recording](scripts/levels/safehouse_audio.gd). Keep broken references detectable. |
| **02 · Source** | The [reset](docs/masterplan/MP04_RESIDENTIAL_RESET.md) and [terrain profile](scripts/terrain/crossroads_profile.gd) have **zero live old homes**, empty residential terraces and **30 plot reservations**. Earlier 12-home walkthroughs describe a different map. | Use a current world fixture. Keep the old houses independently testable. A plot is a reservation, never a finished home. |
| **03 · Source** | [Startup](tests/smoke_startup.gd) still expects Worn White and 11 other interiors. [Physics](tests/smoke_crossroads.gd) expects 12 homes. [Ledger smoke](tests/smoke_expedition_state.gd) expects 12 residential sources. [Masterplan smoke](tests/smoke_crossroads_masterplan.gd) compares terrace coverage to home count minus one, now −1. | Split historical coverage from current acceptance. Run the [MP-04 test](tests/smoke_crossroads_mp04_plots.gd) alongside the integrated route. A loop over zero homes can silently test nothing. |
| **04 · Source** | The existing continuous extraction helper starts at the field board with the threat disabled. The [normal entry](docs/ASHFALL_POLICE_MISSION_START.md) starts at police reception. A station preview also has its own scene. | Keep the deterministic route. Add a full reception route and a human threat-enabled test. Label each result accurately. |
| **05 · Source** | [Grass integration](docs/ASHFALL_GRASS_COVERAGE.md) replaced fixed passes with one streamed world layer. Old population assertions or review cameras may describe retired rendering. [PR #70](https://github.com/keepithandy/Ashfall/pull/70) merged. [PR #71](https://github.com/keepithandy/Ashfall/pull/71) was a **draft** woodland change at review. | Check live exclusions, streaming and route cost on main. Evaluate woodland on its own revision. Preserve the draft’s separate review and merge decision. |
| **06 · Source** | The [catalog](scripts/levels/crossroads_expedition_state.gd) contains 100 definitions. The current case tables leave **25 IDs outside this loot path**. A player can see a design promise in a menu that has no corresponding find in the field. | Inventory the reachable set before pricing a quest, repair or trade objective. Defer unplaced items explicitly. |
| **07 · Source** | The [Windows preset](export_presets.cfg) excludes the optional review recordings (tracked field foley is shipped). The [threat controller](scripts/levels/crossroads_threat.gd) loads optional recorded footsteps only when found. A review setup can give players cues a packaged copy lacks. | Listen to a clean export early. Provide a cleared or original fallback for critical cues and test without the optional pack. |
| **08 · Source** | [Expedition orchestration](scripts/levels/crossroads_expedition.gd) is 2,448 lines at the reviewed revision, mixing interaction, presentation and transactions. The [profile validator](scripts/levels/crossroads_progress.gd) assumes one specific objective and reward. | Extract read-only presentation first when touched. Put a tested compatibility boundary around settlement before adding Operation 02. |

**What the loot check means.** Join the five keys in `SOURCE_KINDS` to the permitted categories in [`LOOT.TABLES`](scripts/levels/crossroads_loot.gd). Include the fixed stock and the workshop reserve, then compare IDs against `ITEMS`. The uncovered groups are nine valuables, eight ordinary documents and eight clothing items. The required `service_records` are separately fixed. This is a static eligibility check. It says nothing about drop frequency, old stashes or whether a physical case is reachable. A proposed radio clue would need an authored source.

**What remains unverified.** The [full environment workflow](.github/workflows/environment-foundation.yml) is manually dispatched. The [grass workflow](.github/workflows/grass-coverage.yml) also covers selected PR paths. No matching push, pull-request or manual run was returned for the reviewed merge SHA during this review. A branch run can still exist. No Godot execution, Windows playthrough, frame capture or export was performed for this roadmap. Historical test totals stay with their original revisions.

### Operation 01 contract

| Moment | Behavior to preserve and verify |
| :--- | :--- |
| **Launch** | [Startup](scripts/levels/ashfall_startup.gd) → ENTER SAFEHOUSE → full Crossroads → police reception. Use F5 or the launcher. Direct F6 road arrival and standalone asset review are separate fixtures. |
| **Commit** | Select briefing at reception or dispatch. Stage owned supplies. On acceptance, reserve the loadout durably, set the run tier, seed stock once and begin the expedition. Three distractions are available at start. |
| **Find** | The labels are former sites, not enterable buildings: store `store_counter` and `store_stock`, depot `depot_stock`, workshop `workshop_tools`, equipment shed `equipment_stock`, utility site `utility_records`. All six cases are [outdoors after the clearance](docs/CROSSROADS_BUILDING_CLEARANCE.md); the records case is the fixed objective. |
| **Carry** | **8,000 g** maximum. **900 g** records. Staging and fitting transfers preserve the space. Manual single-item pickup can use it. Warn the player and let them discard optional goods. The briefing’s **3 kg** supplies target is optional. |
| **Leave** | With records, press **E** at police reception or the South Road field board. Keep the same target in focus for **3 seconds**. Losing focus interrupts the attempt. Confirm the actual input behavior before changing prompts. |
| **Settle** | Save first, then report success. One **60-credit** base reward, non-objective items deposited, records in the report. Estimated sale value, returned loadout and new loot need distinct explanations. |
| **Lose** | Death, confirmed abandonment or an interrupted active run cost the carried loadout. Prior secured supplies survive. Normal profile opening resolves the interrupted run. Tell players before they commit or quit. |
| **Return** | A durable prior success authorizes the mechanic’s reserve on future trips. It is a compartment in the tool-case flow. The physical workshop key and kitchen radio remain [design proposals](docs/CROSSROADS_RETURN_EXPEDITIONS.md). |

[↑ Phase index](#phase-index) · [Jump to implementation](#code-map)

---

## Scope filter

When an idea arrives, write one sentence. **“In `[phase]`, when `[situation]`, the player can `[action]`, and we can see it in `[test]`.”** An engineering task may name a failure it prevents instead. If you cannot finish the sentence, put the idea in the parking lot.

| Decision | Use it when | Example |
| :--- | :--- | :--- |
| **DO** | It directly closes the active gate or removes a reproducible blocker. | Returning to reception sometimes loses focus on the desk. Reproduce and correct the ray target. |
| **PAIR** | Already-authorized work is independently reversible and can share the same verification route. | Test a verge change against current road masks and the utility approach. |
| **PROBE** | A high-cost assumption needs a small experiment. Give it a time limit, discard plan and deciding observation. | Try two silhouette treatments at one junction for a session. Retain the one players recognize unaided. |
| **PARK** | It belongs to a later phase or lacks a player consequence. Give it a revisit trigger. | A new district waits for the measured cost and distinct play of the first one. |
| **CUT** | It duplicates an existing system or creates a commitment the team cannot maintain. | A separate inventory for the station preview would create two versions of ownership. |

**Default work limit** · One main player outcome and one bounded supporting task per developer. If the supporting task starts consuming the main session, record it as a blocker or park it. Any addition to locked scope names something of comparable cost to remove, or records a funded change in capacity.

### First ten tickets

These are proposed issue IDs local to this guide. No GitHub issues have been opened. Work top to bottom within each dependency. The first five establish the baseline. The next five make it usable for human review.

| ID · owner role | Smallest useful change | Depends on | Evidence to attach |
| :--- | :--- | :--- | :--- |
| ✓ **A01 · Build** | Reproduce the 37 local diagnostics on a clean checkout. Separate tracked library content, removed legacy paths and optional audio. Add a negative fixture for a genuinely missing required asset. | Reviewed revision | Before/after log, asset disposition list, failing negative control |
| ✓ **A02 · QA** | Inventory every test relying on houses, terraces, cabinets, former sheds, back tracks or retired grass batches. Mark each **live**, **fixture**, **replace** or **retire with reason**. | Can start independently | File, assertion, new owner, replacement test and rationale per row |
| ✓ **A03 · World** | Promote MP-04 checks into the integration path. Assert unique reservations, real accesses, six case bindings, current civic anchors and no phantom residential loot. | A02 | Registry dump plus a deliberately broken ID caught by the test |
| ✓ **A04 · QA** | Split intro, police spawn and rendered frame checks from historical house captures. Keep the old asset tests isolated. Restore terrain and route assertions against the new layout. | A02–A03 | Separate logs for current startup, live physics and historical assets |
| ✓ **A05 · Build** | Repeat import in a clean project copy. Launch twice, close twice, run focused tests and make a debug export with matching templates. Classify every remaining warning. | A01, A03, A04 | Revision, logs, visible frame, shutdown results, manifest or precise export blocker |
| ✓ **E01 · Gameplay** | Walk from the F5 intro through reception to the utility case and back. Run the field board separately. | A05 live baseline | [Both routes, prompts and settlements](https://github.com/keepithandy/Ashfall/blob/e6f9603c07d578504d4cf3ba7f968f7fbceaf91e/docs/production/AF01_E01_ROUTE.md) · no repositioning after start |
| ✓ **E02 · UX** | Check both exits at 2.9 seconds, manual cancellation, missing records and a full pack. | E01 | [Recording and ledger before and after retry](https://github.com/keepithandy/Ashfall/blob/e6f9603c07d578504d4cf3ba7f968f7fbceaf91e/docs/production/AF01_E02_RETRY.md) |
| **E03 · Audio** | Listen to the no-pack build at the road, outdoor shop/utility caches and station. If an essential cue vanishes, supply a cleared baseline cue. | A05 package | Side-by-side cue list, source record and independent listener note |
| **E03.1 · Physical foley** | Verify recorded doors, drawers, cases, pickup and switches; preserve existing hearing and transactions. | E03 candidate | Cue routing, clean shutdown and independent listening |
| **E03.2 · Environmental ambience** | Verify shipped forest, wind, room and river loops; distance fades and indoor transitions. | E03.1 candidate | Loop and emitter checks, independent night-route listening |
| **E03.2a · Player audio polish** | Owner playtest: footsteps too loud and unpolished. Remaster actual clips, match perceived levels across surfaces, refine walk/crouch/sprint contacts and first-person mix; audit standalone safehouse parity. Do not change gameplay hearing. | E03.2 candidate | Before/after captures, clip peak and level report, movement and indoor/outdoor listening acceptance |
| **E03.2b · Player physical presence** | Quiet cloth and equipment, winded breathing, landing contacts; audition the player masters before promotion. | E03.2a | Bounded idle/recovery, clean reset, in-game listening |
| **E03.3 · Monster audio** | Merged in #78: creature contact textures, sparse breathing and grunts, local emitters and silence/reset. | E03.2b | Independent identification and localization |
| **E03.4 · Indoor acoustics** | Merged in #79: bounded room reverb, three-ray wall/doorway obstruction for creature and interaction audio, critical-cue bypass. | E03.3 merged | Physics fixture, both E01 routes, doorway and occlusion listening evidence |
| **E03.5 · Production mix** | Merged in #79: separate world, threat, interaction and UI mixes, Master safety limiter and full shipped-bank source audit. | E03.4 merged | Final audio regression, exported build and independent listening |
| **E04 · Research** | Owner approved; observer packet prepared. Observe a first-time player without route hints. Record first wrong turn, first risky choice, extraction attempt and recall of the loss rules. | E01–E03 | Anonymous notes and timestamps, including any coaching |
| **E05 · Design** | Fix the most frequent or most severe misunderstanding with one change. Repeat on someone new and rerun affected checks. | E04 | Comparable outcomes and the next unresolved question |

> [!TIP]
> **If you have one evening** · Record the first point where a player loses the trail from reception to the utility case. Save the position and prompt before changing route guidance.

---

![Chapter — THE PHASE PLAYBOOK](docs/roadmap-assets/phases.svg)

## Phase playbook

Each phase has a **start condition**, ordered work, an **exit** and a boundary. Checkboxes are proposed review actions, initially open. Keep detailed evidence on a named build. Use the [gate receipt](#gate-receipt) to record what actually passed.

### AF00 ANCHOR

[↑ Index](#phase-index) · [First ten tickets](#first-ten-tickets) · [EXTRACT →](#af01-extract)

**Purpose** · Give everyone the same answer to “what is live?” Start from a named revision and preserve any local experiments separately.

1. **Build** · Record engine, renderer, OS, Git revision, import settings and whether optional audio is installed. Compare project and launcher version text with the README. Keep old captures dated.
2. **QA** · Complete A01–A04. Replace broad path-prefix assumptions with explicit package boundaries. Prove a removed dependency is still rejected. Keep the three prop scene tests and household gallery review available.
3. **World** · Diff the scene tree at normal startup against the terrain, case and interaction registries. Count actual nodes separately from definitions and placement attempts. Check no inactive ID appears on a board or prompt.
4. **Release engineering** · Complete A05. Keep cold import, warm load, first interactive frame and exit diagnostics separate. Archive an early debug build to expose missing export assets while changes are cheap.

**Exit · verified 12 December 2026 on PR #72 at `ae00c50`**

[Run 49032080939](https://github.com/keepithandy/Ashfall/actions/runs/49032080939) passed all four jobs. [Build and Windows evidence](https://github.com/keepithandy/Ashfall/blob/e6f9603c07d578504d4cf3ba7f968f7fbceaf91e/docs/production/AF00_A05_CLEAN_BUILD.md) records the package hashes, two launches, controls, shutdown and remaining observations. The uncoached mission belongs to EXTRACT.

- [x] A clean checkout can import, show the title, enter the live police station, hand over control and shut down twice without unexplained errors.
- [x] Static audit and current-layout checks pass. Historical assets have explicit fixtures or documented retirement. The broken-ID and missing-resource controls fail as expected.
- [x] A baseline log identifies any remaining external packaging dependency and its owner. A working debug export is needed before the packaged player test in `EXTRACT`.

**Hold** · No wholesale refactor, mass asset deletion or turning off checks to get a green result. If import breaks, isolate the first failing resource before profiling the world.

### AF01 EXTRACT

[↑ Index](#phase-index) · [Player protocol](#first-time-player-protocol) · [RETURN →](#af02-return)

**Purpose** · A first-time player can complete Operation 01 and explain why the trip mattered. Start with a usable `ANCHOR` build.

1. **First minute** · Observe title → reception → briefing. Make the desk distinguishable from nearby drawers. Show the records destination, two valid returns, reserve and loss rule where they affect a choice.
2. **Outbound** · Test the direct road before alternatives. At each fork, face the player away from the next landmark and ask whether they can recover their bearings. Check the signed station against the direct-distance cue.
3. **Search** · Test the visible case from ordinary standing and crouched positions. Compare deliberate pickup, selected transfer, take-fitting and discard. Ensure reopening never refills stock.
4. **Homeward** · Trigger each exit with records. Break focus at roughly 2.9 seconds, step away, retry and reopen the report. Repeat without records. Distinguish a failed write from a successful recovery.
5. **Human proof** · Run E01–E05. Use the real launcher or standalone build with normal threat and no developer overlay. Record when a player needed help even if they later finished.

**Exit**

- [ ] One uninterrupted first-time Windows completion with no route coaching and the threat active. Preserve the build ID and observations.
- [ ] Both valid exits succeed independently. Focus loss, no records, full pack and cancellation have understandable outcomes. A canceled attempt grants nothing.
- [ ] The player can describe the goal, a risky decision and what came home. A second person can reproduce the critical path on the packaged build.

**Hold** · No second mission to solve confusion in the first. If players get lost, change one landmark, one prompt or one approach per test.

### AF02 RETURN

[↑ Index](#phase-index) · [Save matrix](#save-and-economy-matrix) · [DREAD →](#af03-dread)

**Purpose** · Preserve trust across sessions and give the player a specific reason to redeploy. Start with a proven extraction.

1. **R01 · Accounting** · [Merged PR #80](https://github.com/keepithandy/Ashfall/pull/80) · [Implementation and audit](docs/production/AF02_RETURN_R01.md) · [Review example](docs/production/AF02_RETURN_R01.md#review-example). The report separates gross pickups, used goods, discards and deposits. Stash and credit balances include staging, losses, trades, upgrades and repairs. Automated checks compare the live report and history with the save. Capture the packaged Windows run for review.
2. **R02 · Second run** · Automated coverage in [PR #80](https://github.com/keepithandy/Ashfall/pull/80) verifies a successful return, restart, reserve pickup, reopening without refill, failed second run and surviving authorization. A packaged Windows walk through the briefing and outdoor workshop cache remains to be observed.
3. **R03 · Recovery** · [PR #80](https://github.com/keepithandy/Ashfall/pull/80) covers [SV01–SV11](#save-and-economy-matrix) with disposable profiles. A03 records the automated results. Capture the packaged Windows player walkthrough separately. SV12 belongs to CHAIN.
4. **R04 · Meaning** · Follow one credit purchase and one station repair from discovery to visible consequence. Compare the harness on the same loaded walk and the ration kit on the same detour. Listen for the player’s explanation before revealing numbers.
   - [Automated comparison](tests/smoke_return_balance.gd) on Standard with a 2,600 g pack, 98 seconds walking and two seconds sprinting. The harness reduced stamina spent from 40.095 to 34.081. The ration kit reduced energy spent from 3.570 to 3.213 and hydration spent from 5.610 to 5.049. After reload, the repaired task lamp followed station power.
   - Open player observation: have the player find a purchase and a repair, repeat the loaded route and explain what changed before showing the measurements.
5. **R05 · Balance** · Retain the current 3 kg non-mission cargo rule: carried-in supplies count, consumed/discarded items and the 900 g records do not. No extra payout. Briefing, field guidance, settlement and saved history now describe the same rule; show gram precision around the threshold. [Six deterministic comparisons](tests/smoke_return_balance.gd) exercise cautious, scavenging, exact-target, loadout-only, consumed and discarded cases; [Draft-head Windows CI passed](https://github.com/keepithandy/Ashfall/actions/runs/49390353137) at `33bfedb`. [R05 comparison contract](docs/production/AF02_RETURN_R01.md#r05--optional-cargo-balance).
   - Open player observation: compare actual cautious, scavenging and optional-target routes on the same packaged Windows candidate. Record time, exposure, consumption, cargo, resale and the player's explanation of what counts. Keep the optional goal descriptive until observed evidence justifies changing the economy.

### Survival and crafting expansion: R06–R08 merged, player acceptance open

Owner direction, 13 December 2026: everyday common and uncommon loot should have believable practical uses. Extend RETURN rather than introduce a parallel progression phase. The static catalog audit at `fef2c2b` identified 100 definitions (41 common, 30 uncommon, 15 rare, 9 very rare, 4 exceptional, 1 objective), 96 trade-classified entries, three consumables and one mission item. Some trade entries already serve facility repairs. The 25 IDs outside the current loot path require reconciliation before becoming required ingredients. These are source observations, not runtime acceptance.

| Ticket | Deliverable | Acceptance evidence |
| :--- | :--- | :--- |
| R06 / CR01 | Owner-approved; [registry and stock planner merged](docs/production/AF02_R06_CRAFTING.md). Stable IDs, tools, station, duration and output contract; durable transaction, cancellation and production catalog wired in R07. Reuse existing inventory and save ownership. | Reject missing tools, insufficient stock, reserved materials and invalid output capacity; failed writes and canceled jobs do not consume inputs or duplicate outputs. Reload a committed craft exactly once. |
| R07 / CR02 | Owner-approved; [cooking ledger, prepared meals, field effects and deterministic supply minimums merged](docs/production/AF02_R07_COOKING.md). Dedicated staff-room hotplate, powered heat gate, timed cancellation and history UI landed; Windows acceptance pending. | Recover ingredients and cookware on a live route, prepare and consume a meal, verify energy/hydration changes and retained cookware. |
| R07.1 | [Physical cooking and interruption hardening](docs/production/AF02_R07_COOKING.md#r071--physical-cooking-and-interruption-hardening): separate hotplate target, heat indicator, live ray, protected stock and stale-save checks. | Verify physical ray and power loss; no consumption or output after interruption; existing maintenance target and routes unchanged. |
| R07.2 | Deferred by owner: cooking presentation, animation, steam and environmental audio are not needed now. Continue core survival systems. | Revisit only if requested; retain existing functional feedback. |
| R07.3 | Simple food expansion: four existing ready-to-use provisions, one meat-and-bean stew recipe, consistent ready-use organization. | Verify exact ingredients, retained saucepan, bounded effects and no duplicated food; no new survival subsystems. |
| R07.3.1 | Activate six existing provisions: cold canned beans, soup and meat, cereal, soda and emergency rations. Keep dry ingredients and cookware preparation-only. | Check direct consumption, existing cooking compatibility, effect caps and settlement. No new items or systems. |
| R07.3.2 | Two combined meals: meat noodles and milk cereal, each using sealed or treated water. Retain saucepan and treated-water bottle. | Verify exact inputs, canceled and completed jobs, capped field effects, no resale gain or duplication. |
| R07.3.3 | Eat half or all of six prepared meals; store and redeploy leftovers as ordinary counted items with half mass and effects. | Reject repeated splitting, forged receipt and duplicated stock; verify restart and second return. No spoilage or new appliances. |
| R07.3.4 | Ready recipes first; all missing, staged and protected ingredients/tools shown with owned and usable counts, outputs and stored leftovers. | Menu and planner agree; no stock mutations, no loot-rate changes. Retest serialized water receipts. |
| R07 playtest | Standalone [cooking lab](docs/production/AF02_COOKING_PLAYTEST.md) for direct ingredient pickup, hotplate cooking, tap collection and tasting/leftovers. Uses a memory-only test profile. | Open scene and run F6; headless fixture is in source; manual walkthrough is unverified on the reviewed revision. |
| R08 / CR03 | [Reusable bottle cycle merged](docs/production/AF02_R08_WATER.md): empty/untreated/treated stock, restored pump and running tap collection, hotplate treatment, reusable container return on drinking and alternate noodle recipe. | Refill, treat, drink and persist remaining water; reject unavailable utilities and prevent free duplication. |
| R09 / CR04 | [Draft PR #83](https://github.com/keepithandy/Ashfall/pull/83) uses existing gauze, tape and reusable scissors for field dressing preparation at the existing medical station. | Treatment consumes the correct supplies and changes an implemented health condition; no unsupported injury simulation required. |
| R10 / CR05 | Equipment condition and repair, sewing materials, batteries and tool maintenance where supported. | Repair a supported item using actual materials; condition and charge survive reload; old saves migrate safely. |
| R11 / CR06 | Physical police station kitchen and utility/workbench interactions; medical preparation location as scope permits. | Reach and operate stations in the live scene, with clear feedback and no blocked mission route. Preserve existing facility repair IDs and consequences. |
| R12 | [100-ID source audit](docs/production/AF02_R12_SOURCE_AUDIT.md) drafted: 8 fixed, 67 contextual, 25 unplaced; three reserve IDs overlap contextual stock. Authored cooking and water/repair fallback committed; physical route proof and expanded catalog reconciliation pending. | Every required ingredient has a reachable source; no mandatory rare roll or unrecoverable zero-stash state. Preserve common/uncommon emphasis. |
| R13 | Integrated two-expedition survival playtest, restart and intentional failure. | Recover supplies, cook, consume, prepare a second trip, verify remaining stash and failed-run loss against the ledger. Record Windows evidence and player explanation. |

**Delivery order and acceptance:** R01–R08 are on main; R07.2 presentation and animation remain deferred. R09 is a draft. Keep R10–R12 scoped to supported equipment, physical stations and reachable ingredient sources. With AF01 acceptance and a green exact-revision Windows candidate, run R13 as one integrated two-expedition playtest before closing RETURN. Historical automated passes and the standalone cooking lab do not replace that run.

**Initial planning targets (not acceptance by count alone):** 125 item definitions, 20 consumables, 15 recipes, two physical crafting stations, six facility repairs and basic supported equipment condition. Prefer activating existing items over catalog growth. Longer-term 500+ items, 150+ recipes and additional stations remain optional post-slice expansion, subject to measured cost and usefulness.

**Design constraints:** ordinary real-world objects and understandable uses; reusable tools are not ingredients; no mandatory crafting grind, separate currency or second stash; no new threat behavior, region or co-op. Use physical stations and readable contextual interactions without eliminating exploration mystery. Preserve both extraction targets, protected staged stock, 8 kg carry limit and one-time settlement. Do not make basic survival depend on a rare random drop.

#### AF02 RETURN — Food & Consumable Asset Production

**Purpose** · Replace the geometric food pickups with recognizable, believable everyday provisions. Give common and uncommon supplies a consistent visual identity at player eye height and in inventory. This is an art-production workstream within RETURN, not a new survival subsystem or a reopening of deferred R07.2 cooking animations.

**Starting point, 15 December 2026** · [Draft PR #84](https://github.com/keepithandy/Ashfall/pull/84) introduces the first reusable canned-beans prop and RIVER label, used by the standalone [F6 cooking lab](docs/production/AF02_COOKING_PLAYTEST.md). The lab's remaining geometric pickups are placeholders; the bean model and updated photographic-style label require exact-revision import and in-game visual acceptance. Do not describe lab integration as campaign-wide asset coverage.

| Ticket | Asset scope | Status / acceptance |
| :--- | :--- | :--- |
| FAP-01 · Canned beans | `canned_beans`: life-size steel tin, rolled rims, lid detail, original distressed RIVER label with realistic food imagery. | Owner approved 15 December 2026 at `71de932` in draft #84. Technical verification of import, label seam, readability, material response, table contact and pickup ray in F6 remains open. |
| FAP-02 · Canned meat | `canned_meat`: distinct tin proportions and product-specific packaging. | Owner authorized production 15 December 2026 and requested merge of #84. FAP-02.2 replaces the illustrated label with generated photographic-style NORTH FIELD artwork (288 × 96 JPEG review texture); high-resolution source import and in-engine visual acceptance remain open. A01 legacy-path audit passed after relocation; subsequent A02 fingerprint failure addressed by reviewing and updating the cooking smoke-test disposition. Exact-revision CI is not yet verified. |
| FAP-03 · Canned soup | `canned_soup`: appropriate tin silhouette and distinct soup label. | Planned. |
| FAP-04 · Boxed and dry foods | `cereal`, `instant_noodles`, `powdered_milk`, `crackers`, `dried_fruit`, `protein_bar`, `emergency_rations`. | Planned; one item per review, believable cardboard, foil and packet construction. |
| FAP-05 · Drinks and reusable containers | `water`, `empty_bottle`, `untreated_water`, `potable_water`, `soda`, `juice`. | Planned; visibly distinguish existing water states without adding new IDs. |
| FAP-06 · Cookware | `cookware`: small saucepan with handle, interior, rim and worn metal. | Planned; retain existing reusable-tool behavior. |
| FAP-07 · Prepared meals | Existing six full meal IDs and corresponding half portions; ordinary serving vessels and visible contents. | Planned; match ledger states without adding new food simulation. |
| FAP-08 · Legacy tin and inventory art | `food_tin`; consistent icons for accepted food, drinks, cookware and prepared meals. | Planned; reconcile legacy visual references, do not delete or rename item IDs. |
| FAP-09 · Production integration | Reuse accepted assets in applicable live loot visuals and inventory; confirm availability in the Windows export. | Planned; preserve authored sources, loot rates and interaction ownership. |

**Art standard** · Grounded rural Eastern European packaging with fictional branding, realistic product photography or photographic-style art, readable typography, appropriate package proportions, localized wear and restrained colors. Model in real-world units, keep the reusable asset separate from its enlarged lab presentation, and preserve editable source files and texture provenance. A Blender-authored model may be used where available; Godot-native assets are acceptable if they meet the same visual and performance bar. Use consistent texel density, practical mesh budgets and shared resources where appropriate; do not introduce real brand artwork without appropriate rights.

**Per-asset acceptance** · Review a close-up and normal walking-distance screenshot in the F6 lab under its inspection lighting, then check the intended night/flashlight conditions when integrated. Inspect silhouette, UV orientation and seam, legibility, tabletop contact, collision/ray reach, material response, import/export dependencies and existing pickup/stock behavior. Record revision, source/rights and screenshot evidence. Automated checks are necessary but not a substitute for the owner’s visual approval.

**Next order** · FAP-01 owner approval recorded. FAP-02.2 photographic-style review texture integrated; owner requested merge and return to the master roadmap. Keep FAP-01/FAP-02 technical and in-game review open and hold FAP-03 until separately resumed. Return to the field card's AF01 EXTRACT / E04 acceptance gate, then E05 from observed evidence and AF02 RETURN integration. Do not change recipes, effects, mass, prices, stock, saves, loot distribution or the R13 integrated survival acceptance gate. Cooking animations remain deferred under R07.2.

**Exit**

- [ ] A two-trip sequence across a process restart and one intentional failure reconciles to the unit and credit. A second settlement attempt changes nothing.
- [ ] A player volunteers a destination or preparation change for the next trip. A zero-stash player can still attempt recovery.
- [ ] Old-save fixtures, interruption, protected materials, corrupt slots and stale writes have repeatable results. The loss rule is clear before departure.

- [ ] The R06–R13 survival loop passes on a named Windows candidate, including a failed craft/write, old-save migration, restart and intentional expedition loss. A player can explain why an ordinary recovered object matters on the next trip.

**Hold** · No parallel stash, grind tree or new currency. If the existing reserve is ignored, test discoverability and usefulness before adding another reward.

### AF03 DREAD

[↑ Index](#phase-index) · [Audio and animation](#sound-animation-and-horror-direction) · [ROUTES →](#af04-routes)

**Purpose** · Make one threat memorable, understandable and technically reliable. Start with a repeatable loop whose consequences are clear.

1. Define three encounter beats on the same route. **Anticipation** at a blind corner, **recognition** near a familiar public landmark, **relief** when the player regains a clear route. Include long quiet intervals.
2. Instrument the existing patrol, investigate, pursue, search and return states in a developer-only view. Record target changes, stalled movement and recovery. Verify doorways, curbs, alleys and route limits with live geometry.
3. Direct an original silhouette and a coherent movement set. Block out weight shifts, turns, starts, stops and lost-contact behavior. Align footfalls with planted feet and tune animation transitions on slopes. Test readability from the player’s camera in motion.
4. Test a player who waits, one who makes noise and one who breaks contact. Keep a reasonable retreat opportunity. Compare repeat visits so learning feels useful while exact timing remains uncertain.
5. Treat important footsteps, exertion and nearby interaction sounds as launch content. Check speakers, headphones, mute and optional cues. Ensure ambient decoration cannot accidentally drive gameplay events.

**Exit**

- [ ] Three contrasting scenarios are repeatable from recorded starts. No persistent stall, implausible shortcut, unavoidable arrival failure or confusing transition across an occupied doorway.
- [ ] In a proposed panel of five, at least four can describe the event that changed their plan and one response they could try next. Record dissent and actual counts.
- [ ] The no-pack export carries the essential feedback. A quiet stretch still feels believable and separate encounters have time to resolve.

**Hold** · No second enemy type until the first is convincing. Change navigation technology only after a repeatable route failure shows local steering is insufficient.

#### Production expansion — roadmap scope adopted 14 December 2026

**Status:** PLANNED / IMPLEMENTATION PENDING / PHASE ENTRY NOT YET ACCEPTED. The owner requested direct integration of the DREAD production plan into main on 14 December 2026. The original AF03 requirements above remain the minimum; the D01–D16 packages and G01–G16 gates below define the expanded delivery and acceptance standard. Roadmap inclusion is not implementation acceptance, approval to skip upstream gates, or a release decision.

Main baseline: [`534b3766`](https://github.com/keepithandy/Ashfall/commit/534b3766f39f340cae47064c8981edcf424e13c7). AF01 E04/E05 human acceptance and audio listening remain open in the reviewed documents. [AF02 PR #80, still draft at the time of this review](https://github.com/keepithandy/Ashfall/pull/80) is separate; its R01–R05 implementation evidence is not a completed RETURN gate. No Godot runtime or CI was run for this design review.

#### Player promise

The village should be frightening even when the hostile is absent. The player learns a real place and reliable physical rules, not a scripted sequence. They can misunderstand the history of Crossroads, but should be able to understand why a door failed, why an action made noise, how they might escape and what they stand to lose. Recovery at the police station is a meaningful contrast to danger outside it.

Retain one threat, solo offline play, a moonlit rural setting, common/uncommon practical salvage, the unarmed premise and two functional extraction routes. No surprise damage from decorative sounds, hidden difficulty escalation, mandatory jumpscares, global omniscience or scripted teleport attacks. Never make mandatory recovery depend on an unlucky pacing seed or rare ingredient.

#### Source audit and first risks

| Source on main | Existing foundation | Proposed improvement / verification |
|---|---|---|
| `scripts/levels/crossroads_threat_brain.gd` | Five deterministic states; 2.2 s loss of contact, 8 s search, attack windup and cancellation. Noise can refine last-known position; sight requires exposure. | Preserve existing behavior fixtures; distinguish heard and seen evidence, confidence, freshness and reachable investigation; verify no hidden position updates. |
| `scripts/levels/crossroads_threat.gd` | Six authored patrol Z entries; bounded local steering; fixed search offsets; single-ray perception; blocked/stall counters; run-number-based starting variation. | Trace current live terrain and both exits; deterministic route scenario seeds; bounded fallback; compare richer perception against baseline and profile cost. |
| `scripts/levels/crossroads_threat_portal.gd` | Single-entry commercial-site portal planner. | Live civic structures are cleared; retain legacy fixture coverage, do not assume live buildings exist. Use a small separate interior fixture and validate against retained station boundary. |
| `scripts/levels/crossroads_threat_model.gd` | Procedural workwear/covered-face model with articulated gait. | Review silhouette at actual exposure, original production art/rig, planted footfalls, readable starts/stops, contact telegraph and terrain transitions. |
| `scripts/levels/crossroads_threat_audio.gd`, `field_acoustics.gd` | Positional contact/voice cues, three-ray listener obstruction and reverb; optional recordings with baseline footstep fallback in controller. | Preserve separate perception and playback, align shared material/obstruction meaning, independently calibrate gameplay hearing and mix; verify no-pack export. |
| `scripts/levels/crossroads_expedition.gd` | 2,461 lines at reviewed source; owns field noise bridge, threat tick, distractions, condition, HUD, extraction and transactions. | Use narrowly scoped adapters; avoid adding all horror systems into this orchestration file. Audit behavior when inventory/menu is open and define it deliberately. |
| `scripts/levels/crossroads_field_condition.gd`, `crossroads_run_rules.gd` | Energy, hydration, health, consumables; encumbrance reduces mobility and raises stamina cost; four run tiers. | Integrate with accepted RETURN interfaces; balance risk of ordinary salvage; no duplicate inventory, condition or save authority. |
| `scripts/levels/crossroads_progress.gd` | Version 2 checked snapshots and durable settlement; active runs forfeited on exit. | Avoid new persistent data unless repeated-trip variation needs it; use existing run identity first; migration and failure matrix for any new fields. |
| `docs/CROSSROADS_BUILDING_CLEARANCE.md` | Police station retained, civic sites now outdoor recovery anchors; six cases preserved. | Author DREAD examples for current terrain, not retired houses. Preserve all six cases, creek, bridges and cleared collision. |

These are source observations, not reproduced defects or runtime claims. Main may advance; re-read source and accepted AF01/AF02 evidence before implementation.

#### Integration into production sequence

AF03 remains after RETURN and before ROUTES. AF01 and AF02 proceed unchanged. Planning, asset research and fixture specifications may be drafted before entry; gameplay changes depend on accepted upstream interfaces and a named baseline. AF04 consumes the tested route/threat contract; AF05 consumes the validated indoor horror fixture and authoring kit; AF06 retests the integrated experience.

| Stage | Focus | Packages |
| :--- | :--- | :--- |
| I | Horror architecture and diagnostic foundation | D01, D15.1 |
| II | Intelligence and perception | D02–D03 |
| III | Creature identity and acoustics | D04–D05 |
| IV | Psychological and environmental horror, lighting and interiors | D06–D09 |
| V | Survival integration, pacing, variation, safehouse and accessibility | D10–D14 |
| VI | Tooling completion, integrated stabilization and acceptance | D15.2, D16 |

Ticket state: proposed → designed → implemented → technically verified → playtested → polished → accepted. Record evidence at each applicable transition; no skipped or untested requirement is accepted. Keep phase entry, design acceptance and implementation acceptance separate. No schedule, staffing or cost commitment is made.

#### Work packages and dependency order

All tickets start PROPOSED. Estimates and thresholds are design proposals, not measured costs. Deliver each package as an inspectable increment with baseline, diff, positive and negative tests, packaged evidence where required, defect list and rollback plan. A ticket can be partial; do not equate merged code with acceptance. D15 tools start early and mature throughout DREAD.

| Ticket | Dependency | Implementation / measurable deliverable | Required acceptance |
|---|---|---|---|
| D01 Horror architecture | AF01/AF02 baselines | Define fair danger, ambiguity, quiet intervals, authored encounter cards, boundaries and baseline traces; agree on player promise and budgets. | Review three contrasting scenarios, one quiet route, scope limits and named baseline; owner accepts design. |
| D15.1 Diagnostics foundation | D01 | Developer-only structured perception/transition/route traces and seed capture. | Reproduce a known encounter from recorded inputs; normal export hides tools; missing fixture fails explicitly. |
| D02 Threat intelligence | D15.1 | Separate last-seen/last-heard evidence, expiry, search strategy, bounded target choice and stuck recovery; retain finite states and attack windup. | Hidden stationary/moving player cannot update evidence without a valid stimulus; search expires; missed attack cancels; no unrecoverable stall in fixture matrix. |
| D03 Sensory simulation | D02 | Typed noise events (source, world position, material, strength, time, gameplay eligibility); obstruction and visual exposure with bounded query budgets. | Paired equal-distance clear/blocked tests, sound versus silence, crouch/sprint, invalid source and cosmetic playback tests; no double event. |
| D04 Creature identity | D02, D03 | Original reference sheet, production rig and textures, walk/search/turn/run/attack/recovery, footfall sync and silhouette review. | Inspect player-eye-height clips across lighting and slopes; readable telegraph, no major skating/clipping, approved source/license records. |
| D05 Acoustic horror | D03 | Calibrated local contact/voice/material cues; indoor/outdoor and creek masking; reuse AF01 production mixer and field acoustics. | Clean no-pack Windows export; directional and masking listening session; critical cues remain understandable with alternative accessibility feedback. |
| D06 Psychological horror | D01, D03 | Small authored library of local, plausible ambient events with cooldowns and explicit cosmetic/gameplay classification. | Threat-disabled quiet route still has believable tension; cosmetic events never enter threat hearing; repeated visits do not play identical event sequence by default. |
| D07 Environmental storytelling | D06 | Location story cards and a small authored set of grounded clues using current site footprints/props. | Players infer plausible events without narration; required objective remains clear; no restoration of cleared buildings. |
| D08 Darkness and visibility | D03, D05 | Lighting calibration and bounded exposure proxy using authored zones, occlusion and supported lights; assess player-controlled light only if an implemented tool exists. | Comparable clear/dark/occluded tests at approved brightness range; gamma/accessibility does not silently change gameplay detection; no renderer migration. |
| D09 Indoor horror | D02–D05, D08 | One separately testable representative interior with door, windows, alternate retreat and physical acoustic transitions. | Full doorway traversal in both directions, contact loss and escape, closed-wall exclusion, no permanent trap; deliver authoring contract to AF05. |
| D10 Player vulnerability | AF02 acceptance, D03 | Read-only survival/equipment adapters; tune noise/endurance interaction using existing mass and condition systems. | Compare light/heavy and prepared/unprepared trips at equal seed; preserve usable retreat for basic loadout, item accounting and loss rules. |
| D11 Encounter director | D02–D10 | Bounded scheduler selects allowed ambient/encounter opportunities using phase, cooldown, authored eligible zones and reproducible seeds. | Never teleports active creature or changes brain knowledge; excludes station safe boundary, spawn and unavoidable mandatory approaches; no invalid required route across seed matrix. |
| D12 Persistent uncertainty | D11, AF02 | Deterministic run-based variation in authored patrol choices, ambient events and optional discoveries. Store only indispensable new state via existing profile authority. | Same seed reproduces director choices; different seeds give variation; restart, failure and migration preserve settlement and required case access. |
| D13 Safehouse contrast | AF02, D10, D11 | Calm interior, acoustic transition, preparation feedback, explicit safety boundary consistent with existing run lifecycle. | Quiet return and preparation; both extraction routes settle once; no director event breaches agreed safety boundary. |
| D14 Interface and accessibility | D04, D05, D08, D10 | Essential cue alternatives, subtitles, audio range, brightness, motion settings and readable interaction/loss feedback without omniscient enemy indicators. | Test settings on normal/no-pack export; no gameplay change from mix volume or brightness preference; first-time players can recover from a confusing interaction. |
| D15.2 Tooling finalization | D02–D14 | Complete scenario recorder, bounded traces, route/vision overlays, event logs, performance harness and export exclusion checks. | Replay recorded scenario conditions with tolerance, capture counters and timings, ensure debug controls unavailable in normal player build. |
| D16 Integration and acceptance | D01–D15 | Freeze candidate scope, run automated suite and human observation, polish defects, re-run affected tests, obtain separate technical and art acceptance. | All applicable exit gates supported by evidence from one named Windows candidate; no open S0/S1, no silent waiver, owner approval. |

##### Technical implementation contracts

- **Brain owns decisions.** World queries supply evidence, not privileged player position. Sight, hearing and knowledge are distinct. A director cannot order a pursuit or bypass collision/attack rules.
- **Perception and playback share event meaning, not volume settings.** Gameplay noise emission is explicit and independent of listener mix. Reuse AF01 presentation pipeline. Cosmetic ambience never automatically becomes AI evidence. Noise masking is only introduced if tuned and verified.
- **No parallel economy.** The existing ledger and profile own inventory, settlement, crafting outputs and persisted state. DREAD reads accepted AF02 values and proposes changes through those owners.
- **Bounded variation.** Use run identity and a dedicated deterministic random stream, never shared with loot rolls. Record actual encounter seed and event decisions; physics replay is tolerance-based, not guaranteed bit-identical. No mandatory route or reward is changed by pacing.
- **Current geometry first.** Use an authored route/zone registry checked against live geometry. Avoid replacing local steering with a navmesh until repeatable failures demonstrate the need. Do not reintroduce removed architecture. Interior fixture is excluded from normal play.
- **Performance first measured, then budgeted.** Preserve GL Compatibility and Godot 4.7.2 until an approved platform change. Bound perception sampling, log size and event concurrency; compare matched cold/warm route captures on agreed target hardware. No unmeasured FPS claims.

#### First playable vertical increment

D01, D15.1, D02 and D03 form a single meaningful gameplay improvement: leave reception, travel along the road, create noise or take a quiet alternative, observe investigation, break contact at actual available terrain, hear the hostile search and continue to either extraction. Use outdoor records case rather than former utility building. Three baseline scenarios: cautious walk, audible distraction, pursuit followed by obscured retreat. No added monster, new loot catalog, new house or save schema in this increment. Demonstrate failed cue/invalid stimulus tests before adding pacing.

#### Scenario and gate matrix

| Gate | Evidence required |
|---|---|
| G01 Knowledge | Hidden player movement without sight/noise does not update last known evidence; deterministic tests and live trace. |
| G02 Perception | Clear versus blocked, crouch versus sprint, different surfaces, cosmetic-only events and nondefault audio/brightness settings. |
| G03 Navigation | Recorded routes across station boundary, road, woodland edge, slopes and bridge approaches; bounded stall recovery and no geometry penetration. |
| G04 Art | Original silhouette and rig, credible animation and warning timing; approval at actual player viewpoint. |
| G05 Packaged sound | No-pack Windows speaker/headphone listening; essential signals survive obstruction/masking or have alternative cues. |
| G06 Quiet dread | Threat-disabled comparison route and threat-enabled route; player reports plausible uncertainty without forced encounters. |
| G07 Interiors | Isolated interior fixture; doorway, visibility, acoustic transition and retreat evidence. |
| G08 Fair escape | Player can avoid or break contact under declared conditions; no guaranteed survival required; no unavoidable spawn death or damage through solid obstruction. |
| G09 Variation | Proposed 32 or more fixed test seeds plus targeted worst cases; no pacing-generated objective/exit blockage; log choices and actual failures. |
| G10 Recovery | Safehouse preparation and return intact; agreed safe boundary holds; both extraction targets remain viable. |
| G11 Persistence | AF02 save/craft/accounting fixtures; old-profile migration only if fields change; failed write/duplicate settlement rejected. |
| G12 Live mission | All six recovery cases, outdoor objective and both extraction routes verified on current map; no resurrected civic collision. |
| G13 Performance | Same camera/routes, hardware, quality and timing protocol; p95/p99 and repeatable worst stall, memory and CPU/GPU cost versus baseline. Agree budgets in D01; no threshold invented from CI. |
| G14 Human quality | Proposed 10–15 independent participants if recruitment allows; retain existing master minimum of five and four who can explain encounter and response. Include returning players and record first attempt, assistance, fair failure and dissent. Small sample is a design signal, not statistical proof. |
| G15 Defects | No unresolved S0/S1; all S2/S3 issues tracked; no skipped tests called passed. |
| G16 Approval | Named Windows revision/export hash, complete gate receipt, technical and creative reviews, owner decision. |

Human scenarios: cautious first visit; voluntary detour with useful salvage; waiting and distraction; breaking line of sight; threat heard but not seen; quiet route; second visit across restart; both exits; access settings; failure and recovery. Ask what changed the player's plan and why, whether danger felt avoidable, which sound they believed and what they would do differently. Preserve mystery: observer provides no route or threat instructions.

#### Anti-shortcut and phase boundary policy

No silent deletions or weakened assertions to get green checks. No fixture with zero real test subjects. No production placeholders counted as approved art. No mandatory event whose only proof is an editor screenshot. No transferring required DREAD work into ROUTES or HOMES to close the phase. Any scope change must state player impact, replacement evidence, owner decision and the reopen trigger. A failed major gate holds promotion; later-phase planning may continue without claiming prior acceptance. If content quantity needs reduction, cut duplicate event variants first, not fair perception, recovery integrity, accessible essential cues or packaged testing.

AF04 receives route/threat boundary rules, authored encounter-zone registry and route validation tests. AF05 receives doorway, occlusion, audio and storytelling authoring contract and interior fixture; it owns production homes. AF06 receives approved character/audio assets, playable scenario, performance receipts, known defects and reproducible comparison build.

#### Next DREAD action

Keep the current field card and AF02 tickets unchanged. Re-read the live baseline and accepted upstream evidence before AF03 entry. Begin D01 with a measured baseline and D15.1 diagnostic specification once AF01/AF02 are ready. Record each ticket's evidence and final gate against a named candidate. Later-phase planning may continue, but required DREAD work cannot be silently deferred to close the milestone.

### AF04 ROUTES

[↑ Index](#phase-index) · [Route tests](#route-tests) · [HOMES →](#af05-homes)

**Purpose** · Turn Crossroads into a place players learn. The approved MP work can proceed in bounded batches earlier. Close this phase on an accepted expedition, threat and terrain combination.

1. Reconcile MP-00–04 with the reset. Regenerate a scaled map from the current geometry. Overlay collision samples, actual controller traces, stops, sightlines, service entrances and grade changes.
2. Walk the [four route families](#route-tests) in both directions where connected. Check both crossings separately. Time travel, optional stops, returns under pressure and recovery from a wrong turn.
3. Give each decision point one legible landmark. Test without new UI. If two routes differ only in walking time, change the information, destination or visibility available along one.
4. Place the 30 reservations on a clearance map. Review road setbacks, drainage, vegetation, utility poles and safe approaches. Identify a mixed pilot group. Walk it with the same player controller used in the mission.
5. Compare optional woodland changes on the same cameras and walks. Record any change to visibility, route width, streaming or encounter behavior before integration.

**Exit**

- [ ] All four families have a distinct use. A tester can name a main-road choice and an alternate way back. Neither bridge strands the player.
- [ ] No changed junction or parcel blocks the station, public cases or either extraction. Actual grade, clearance, timings and unresolved boundaries are recorded.
- [ ] The terrain, wayfinding, surface audio, threat, grass exclusions and mission tests agree on the current map.

**Hold** · Leave a route marked provisional if it remains a spur. A diagram cannot turn it into a loop. Defer a parcel that cannot support a credible approach.

### AF05 HOMES

[↑ Index](#phase-index) · [Lot card](#lot-card) · [SLICE →](#af06-slice)

**Purpose** · Produce a reusable residential kit with the quality of a hand-built place. Start once candidate lots have physical access and a measured footprint.

1. Choose **four to six** contrasting pilots. Author one complete benchmark before parallel production. Compare it to the remaining plots and revise the kit once.
2. Build in dependency order. Survey the pad and thresholds, block out furniture and circulation, test door arcs, establish windows and sightlines, then finish roof, utilities and surfaces.
3. Give each home a household, an ordinary routine and a specific interruption. Place evidence along natural sightlines. Add one reason to enter, return or deliberately pass by. Use the [lot card](#lot-card).
4. Use the complete house in a night expedition. Validate collision, audio boundaries, camera clearance, lighting, interaction rays, patrol behavior and the way back out. Introduce stock only with a deliberate economy change.
5. Record hours for layout, art, integration, review and repair separately. Track first-of-kind costs apart from repeat construction. Recheck the oldest accepted house when modifying shared assets.

**Exit**

- [ ] Four to six complete, walkable properties have functional interiors, plausible service access and distinct silhouettes. The benchmark and every pilot pass the same checks.
- [ ] A second home can reuse the kit without copying the first floor plan or inheriting its household story. Repeated elements have consistent scale and material response.
- [ ] Cost per accepted home, performance impact and remaining site decisions are recorded. Approve, reduce or defer the next batch.

**Hold** · Thirty reservations set a planning envelope. Keep unfinished shells and stake markers out of the release experience. Never count them as complete content.

### AF06 SLICE

[↑ Index](#phase-index) · [Performance targets](#performance-budgets)

**Purpose** · Establish one end-to-end section at the intended shipping standard. A *vertical slice* is a playable example of the final experience across all disciplines.

1. Select a continuous station → village → utility → optional detour → return route. Include a finished residence, a tense choice, a recovery screen and one visible consequence after restarting.
2. Finish the entire path at player height. Include the title, brief, HUD, menus, animation, Foley, mix, environment, failure, retry, saved settings and hardware defaults. Remove review-only helpers from the experience.
3. Package the same content a new reviewer will receive. Test on machines representing the proposed floor and target. Use the [performance protocol](#performance-budgets) and capture the worst transition.
4. Host a small outside playtest with consent. Review footage and comments together. Distinguish confusion, intentional fear, mechanical failure and personal taste. Fix one high-impact problem at a time.
5. Preserve a reference build, scene list, comparison cameras, input traces, mix notes, asset provenance and labor breakdown. A future contributor should be able to inspect the quality bar.

**Exit**

- [ ] Proposed minimum panel of five new players. At least four complete the trip without route hints, and at least three can name a concrete reason to return. These are design signals from a small sample.
- [ ] The same release-mode candidate meets the agreed visual, audio, control, persistence and timing checks. Technical acceptance and art direction are signed separately.
- [ ] A costed small campaign fits the available capacity with a contingency. If it does not, reduce scope and repeat the estimate before commissioning more work.

**Hold** · A trailer cut, editor flythrough or isolated asset showcase cannot substitute for a playable build. Keep public demo distribution as a separate decision.

[↑ Phase index](#phase-index) · [Field tests](#test-bench) · [Village plan](#village-plan)

---

### AF07 CHAIN

[↑ Index](#phase-index) · [Operation card](#operation-card) · [PRODUCE →](#af08-produce)

**Purpose** · Prove Ashfall can tell another story without building another game. Start after `SLICE` quality and cost are understood.

1. Write a one-page [operation card](#operation-card) with a distinct decision, required evidence, return rule, failure, retry, optional discovery and visible consequence. Prototype it with existing locations.
2. List every Operation 01 assumption in the HUD, inventory, profile, equipment summaries, mission props, tests and recovery report. Introduce one operation definition only where a real difference demands it.
3. Route Operation 01 through that definition first. Keep old saves readable. Then add a second operation to a test profile. Verify that an old report is still interpreted under the correct objective and reward.
4. Test A→B, A→failed B→retry, replay A after B, interruption and restart. Check checkpoint ownership, one-time story state and repeatable rewards separately.
5. Observe whether players change their preparation or route. If both trips feel identical, revise the task before commissioning dialogue, new architecture or cinematics.

**Exit**

- [ ] Two operations are individually completable and causally linked. Players can describe how the first changed the second.
- [ ] Existing Operation 01 fixtures pass under the shared path. A previous profile survives migration. Replay cannot duplicate a unique unlock.
- [ ] A second operation uses the same staging, loss, accessibility and reporting rules. All intentional differences have a test.

**Hold** · Avoid a general quest editor until repeated authoring work pays for it. Keep the first campaign within the established region.

### AF08 PRODUCE

[↑ Index](#phase-index) · [Forecast](#capacity-and-years) · [ALPHA →](#af09-alpha)

**Purpose** · Finish the chosen campaign, environment and supporting features at the measured rate. Start with a proven second operation and costed scope.

1. Freeze a release inventory of sites, interiors, operations, unique animations, interactions, recordings, text, options, languages and supported inputs. Assign one accountable person or role to each row.
2. Produce in **playable batches**. A property group ships internally with routes, interaction coverage, performance, accessibility and story. A mission batch ships with failure, replay and recovery. Test on the main route after integration.
3. Build a rough ending early. Play it from a new profile before expensive polish. Protect time for the last playable choice, final return, credits and post-ending save behavior.
4. Maintain one recurring art and performance route from `SLICE`. Compare new work with that reference. A reused asset change triggers a sample from the oldest and newest integrated batches.
5. Count accepted output and rework together. If the final estimate outruns capacity, use the [cut order](#capacity-and-years) while there is still time to finish what remains.

**Exit**

- [ ] Every committed operation has a playable path through success, failure and retry. The finale and return exist in an integrated build.
- [ ] Every content row says integrated, deferred or removed, with dependencies updated. Missing transitions and placeholder content have owners and estimates.
- [ ] The projected remaining work fits the available time including stabilization. District completion is judged by useful play and coherence.

**Hold** · No new category of content in the last batch. A request to add a location must explain what can safely be removed.

### AF09 ALPHA

[↑ Index](#phase-index) · [Test bench](#test-bench) · [BETA →](#af10-beta)

**Purpose** · A fresh player can experience the entire game and its consequences. The README’s internal alpha label is historical context. This future gate means **feature complete** for the selected 1.0 scope.

1. Install a packaged build on a clean PC. Play from first launch to credits with no debug commands, then load the same profile. Repeat from a supported older profile.
2. Walk the failure paths. Lose a loaded expedition, quit mid-run, return after an interrupted write, spend the last credits and retry with minimal stock. No required objective may depend on lucky stock.
3. Test each difficulty policy, settings reset, input conflicts, inventory filters, safe display rollback, optional recording absence and representative performance extremes.
4. Lock gameplay features, operation structure and save format except reviewed fixes. Make missing art, text, cues, optimization and accessibility work visible in a finite completion list.

**Exit**

- [ ] At least two independent full playthroughs on named machines, including one failure and recovery, reach the intended ending with valid profiles.
- [ ] No known mandatory progression blocker or unrecoverable save-loss defect. All enabled features can be exercised. Unfinished material has bounded replacement work.
- [ ] Supported hardware candidates, input methods, language scope, outstanding rights review and the beta matrix have named owners.

**Hold** · If the ending needs developer intervention, reopen `PRODUCE`. Do not relabel an unfinished route as a beta defect.

### AF10 BETA

[↑ Index](#phase-index) · [Risk register](#risk-register) · [GOLD →](#af11-gold)

**Purpose** · Secure quality across machines and players. Start when the whole game is traversable and systems are locked.

1. Replace or remove remaining placeholders. Lock authored content and player-facing text. Test every supported language in real menus and narrow prompts, including long values, missing glyphs and fallback behavior.
2. Schedule fresh players across the supported PC range. Include players who use the accessibility options. Observe first run, return, longest expedition, final operation and recovery after interruption.
3. Triage by harm and reproducibility. Maintain one candidate ID per round. Recheck affected systems and a short full-loop route on every candidate promoted to testers.
4. Test extended sessions, repeated area loads, alt-tab, display changes, device changes, constrained storage and slow disks on disposable test setups. Inspect crash and shutdown logs.
5. Freeze the package manifest and verify the shipping rights record. Review user-facing support information, known issues and the accuracy of trailer and store claims against that build.

**Exit**

- [ ] Proposed bar of zero open S0 or S1 defects. Lower-severity exceptions record impact, workaround, owner and next review.
- [ ] Fresh installation, upgrade, ending, replay, accessibility, input and PC performance matrices pass on the declared configurations. Every promise on the release page can be demonstrated.
- [ ] Two consecutive release candidates complete the agreed critical suite without a new blocker. The second may be a repeat build with identical content for reproducibility.

**Hold** · A feature request goes to the next planning review. If a fundamental feature must change, reopen its gate and state which beta evidence is invalidated.

### AF11 GOLD

[↑ Index](#phase-index) · [Release checklist](#release-checks) · [CARE →](#af12-care)

**Purpose** · Ship exactly what was tested. Start with content lock, sufficient rights evidence and a release candidate that passes beta.

1. Build from a named clean revision and pinned templates. Record manifest, hashes, executable, data package, credits, changelog, default settings and supported save versions. Keep symbols privately where applicable.
2. Install the deliverable through the intended distribution path on a computer without the project checkout. Test uninstall, reinstall, offline startup, profile retention, save upgrade and a representative operation.
3. Rehearse withdrawal of a bad build. Verify the older executable’s compatibility with newer saves. If unsafe, prepare a forward repair and preserve player files. Never promise a rollback that would destroy progress.
4. Name the release decision maker and support contact. Set the first review window. Verify the exact package matches the reviewed artifact after any packaging or signing change.

**Exit**

- [ ] [Release checklist](#release-checks) is attached to the candidate and the distribution decision is recorded. No hash, contents or version mismatch remains.
- [ ] A recovery rehearsal worked on copies of real-format profiles. A new player can find help using only what ships.
- [ ] Launch ownership, issue intake, patch criteria and escalation contact are named. Publication is a separate, explicit act.

**Hold** · Running `Build-Ashfall.ps1 -Release` selects an export mode. Its manifest still sets `releaseApproved` to false. A last-minute change creates a new candidate.

### AF12 CARE

[↑ Index](#phase-index) · [Maintenance rules](#keeping-this-guide-alive)

**Purpose** · Keep the released game dependable. Begin when players can obtain the release.

| Window | Review | Decision |
| :--- | :--- | :--- |
| First hours | Install failures, startup, corrupt profiles, blocked progression, missing files and severe accessibility failures | Halt rollout if available, reproduce on a clean machine, give safe guidance |
| First week | Cluster reports by build and hardware, examine the top recurring issue, retest the fix with affected configurations | Smallest patch with a recovery path and focused regression coverage |
| First month | Compare confusion, unwinnable paths, performance complaints, requested options and complete-session feedback | Publish accurate known issues, prioritize maintenance and decide whether balance needs adjustment |
| Each later quarter | Review save migrations, dependency support, build reproducibility, archival access, backlog and support capacity | Continue, reduce cadence, retire a configuration with notice or authorize a new prototype |

**Exit to sustained maintenance**

- [ ] A repeatable patch process protects profiles, maintains compatibility and identifies exactly what changed. Critical reports have an owner.
- [ ] A stable build can be reconstructed from archived inputs. A new maintainer can reproduce at least one closed issue with its test.
- [ ] A written decision allocates time to support before new content. If expansion never happens, the existing ending still stands.

**Hold** · Report sample size and collection method. Players who filed reports represent a subset of players. Avoid inferring population-wide behavior from a handful of messages.

### AX01 BRIAR

[↑ Index](#phase-index) · [Region context](#village-plan)

**Optional region experiment** · Revisit after the solo loop and Crossroads costs are proven, preferably after the core release is secure. [Briar Creek terrain](scripts/terrain/briar_creek_terrain.gd) and [forest resources](scripts/environment/briar_creek_forest.gd) provide a starting point. **Western Creek is in Crossroads. Briar Creek is Area 02.**

- **Hypothesis** · A logging district rewards reading terrain changes and long, interrupted sightlines in a way the village cannot.
- **Smallest test** · One clearing, worker cabin, mill silhouette, two approaches and a working homeward journey. Reuse the same expedition and profile rules. Measure time to integrate a second region ID.
- **Evidence** · Ask players to describe a new decision, compare route times and profile load behavior, then cost the remaining content and support.
- **Stop** · If it feels like Crossroads with different trees, retain the best encounter as a local improvement. Release the resource budget.

### AX02 LINK

[↑ Index](#phase-index) · [Settlement tests](#save-and-economy-matrix)

**Optional co-op experiment** · Revisit only after stable solo persistence, demonstrated demand and allocated engineering, QA and support time. Keep it isolated from production profiles.

- **Hypothesis** · Two players create a meaningful “leave together or risk another search” decision while preserving dread.
- **Smallest test** · Two clients, one route, one contested pickup, one shared event, one withdrawal and a reconnect. Define who owns world state, item transfers, failure, extraction and durable rewards.
- **Evidence** · Record both views and final ledgers under latency, duplicate requests, a disconnect during a transfer, host departure and a split outcome. Recheck untouched solo fixtures.
- **Stop** · Pause if the mode undermines the atmosphere, duplicates rewards, strands either player or cannot be supported without delaying solo fixes. A prototype creates no release promise.

[↑ Phase index](#phase-index) · [Scope filter](#scope-filter) · [Plan the years](#capacity-and-years)

---

![Chapter — CROSSROADS](docs/roadmap-assets/world.svg)

## Village plan

**Crossroads · Area 01** · Use the [approved visual reference](concept-art/01-crossroads/VILLAGE_MASTERPLAN_V3.md) for relationships, the [physical profile](scripts/terrain/crossroads_profile.gd) for surface calculations and a controller walk for acceptance. The larger landscape is an envelope. The proposed settlement footprint, travel times and final residence count remain design decisions.

### Working map

`−Z` is north along the village road. The five former civic footprints are outdoor cache sites in the [cleared baseline](docs/CROSSROADS_BUILDING_CLEARANCE.md); the community hall is absent. Police reception still starts the expedition. The 30 residential stakes reserve plots, not houses. The diagram shows orientation, not validated traversal.

```text
 WEST / WATER                  VILLAGE SPINE                  EAST / RISE
                                      N ↑
                               North hamlet
                                      │
                             Utility cache  ◆ outdoor records
                                      │
 Footbridge ··· West Lane ···· Workshop cache  ◇ return incentive
       ║                              │
 Bank trail                    Village green ····· Centre East Lane
       ║                              │                   └─ hillside spur
 Farm depot cache                      │
 Farm crossing                        │
 Equipment cache                 Store site  ◇ two outdoor cases
                                      │
                              South Road board ◎
                                Police reception ◎ start / home
                                      S ↓
```

| Orientation reference | Approximate site anchor `(x, z)` or station | Review the actual player view |
| :--- | :--- | :--- |
| Police station centre | `(12, 181)` | Recognition from the road, sightline to the desk, approach after dark |
| South Road field board | `z = 169` | Distinguish it from the community map board and service signage |
| Former store site | `(18, 95)` | Can the player distinguish and reach both outdoor cases under load? |
| Former equipment shed / depot sites | `(−66, 92)` / `(−66, 65)` | Can the player recognize and reach both outdoor chests from the farm lanes? |
| Community map | `(11.5, 35)` | Directions agree with the post-reset streets and the player’s facing |
| Former workshop site | `(20, −20)` | Can the player find the outdoor tool case and recognize the reserve on a later trip? |
| Former utility site | `(18, −83)` | Can the player find the outdoor sealed records case from either approach? |
| Footbridge / farm crossing | `z = −20` / `z = 79` | Walk each ramp, edge and exit in both directions under production lighting |

Source anchors come from [destination definitions](scripts/levels/crossroads_destinations.gd), [wayfinding](scripts/levels/crossroads_wayfinding.gd), [field sites](scripts/levels/crossroads_expedition_sites.gd) and the [terrain profile](scripts/terrain/crossroads_profile.gd). Regenerate this table if an anchor moves.

### Route tests

| Route family | Player proposition to test | Trace and failure signal |
| :--- | :--- | :--- |
| **R1 · Spine** | “I know where I am, but I feel exposed.” | Police reception → outdoor store cases → workshop tool case → outdoor utility records → reception. Stop if signage contradicts the next fork or an interaction needs camera clipping. |
| **R2 · Residential lanes** | “I can break sight and rejoin the road farther up.” | Try West Residential Lane and the northern links. Test before and after occupied pilots. A rear gate pointing into a fenced dead end breaks the promise. |
| **R3 · Western Creek** | “A longer, quieter detour might pay for itself at the farm.” | Test `WestLaneCreekLink`, east-bank trail, timber footbridge, farm crossing and service lanes as separate segments before joining them. Water sound must leave essential cues intelligible. |
| **R4 · Orchard and hillside** | “I can get my bearings from height, then choose the descent.” | Walk `CentreEastLane`, `EastHillsideSpur` and the orchard approaches. Record an honest turnaround if the spur ends. Test descent, recovery and distance to a real return path. |

For each trace record **revision · route · direction · tier · load · duration · stalls · wrong turns · optional stops · frame spikes · reason to choose it again**. Compare one light trip with one near capacity. Keep physical walk time separate from search and menu time.

### District production sheet (future pilots, not current placements)

| District · stakes | Anchor and visual language | One proposed playable question |
| :--- | :--- | :--- |
| **South · S01–S05** | Reception canopy, municipal frontage, older roofs and verge cuts | Can I identify home from the last bend without reading a number? |
| **Centre · C01–C08** | Green, community hall, storefronts, restrained notices and delivery yards | Can I choose between two searches without losing my orientation? |
| **North · N01–N08** | Utility silhouette, terraced gardens, narrow lanes and interrupted views | Can I recognize where to turn back after finding the outdoor records case? |
| **West · W01–W04** | Working yards, machinery, long fields, hedges and farm service roads | Is the service route worth the additional time for supplies? |
| **East · E01–E05** | Orchard rhythm, hillside thresholds, mixed woodland and distant roofs | Can I name a landmark below and find the descent? |
| **Western Creek · overlay** | Wet soil, quieter pools, gravel bars and two different crossings | Can I hear and recognize where the bank trail reconnects? |

**Suggested pilot survey** · Start with S04 near the southern approach, C05 for a smaller central footprint, N06 for a deeper frontage, W02 for a farm relationship and E02 for the hillside. These are five **candidates to survey**. Check terrain normals, setbacks, utility access, room fit, view obstructions and existing gameplay before selecting any site.

### Lot card

```text
Plot / district / revision / owner
First view from road / alternate approach / reason to enter
Household / ordinary routine / interruption / clue visible on return
Terrain samples / maximum grade / threshold height / foundation treatment
Kitchen / bath / sleeping / living / storage / service access
Front and rear walk / door sweep / window view / retreat path
Light sources / interior transition / surface Foley / narrative sound
Interactive IDs / optional stock policy / effect on existing profile
Worst camera / incremental frame time / collision and vegetation checks
Hours by discipline / rework / evidence links / accepted or deferred
```

A finished lot begins at the opposite side of the street. Walk across the verge, use the gate, open the door, enter every room, turn around with a full pack, look through the windows, leave by a believable route and find the road again. Repeat after the next shared-kit change.

---

## Campaign pitch

> [!NOTE]
> **Creative proposal for review.** Only Operation 01 is established in the reviewed mission. The following story, names, authored evidence and ending illustrate how a compact solo campaign could grow from the actual code and village.

**Working premise · The last collection**<br>
The service records include a list of homes marked “collected” after the last county bus stopped running. Someone at the station kept setting out dry clothes for people who never arrived. Follow the ordinary paperwork until the player understands what the station was being used for.

| Operation | Change in player behavior | Required proof and homecoming | Failure and replay |
| :--- | :--- | :--- | :--- |
| **01 · Service Records** — existing spine | Follow the road north. Decide whether to risk an extra case on the way back. | Existing sealed records, either authorized exit, saved payout and workshop reserve. A proposed post-return dispatch note introduces the mystery. | Existing rules. Losing the first trip preserves the ability to try again. |
| **02 · The Second Copy** — proposed | Compare dispatch’s entry with a duplicate held at the depot. Choose whether to inspect the workshop for a clue that makes the journey easier to interpret. | Recover a uniquely identified manifest from an authored fixture. A date at reception changes after settlement. The workshop’s existing reserve remains independent. | The required document is available on each outstanding attempt. Discovering the optional clue early remains valid. No repeated story reward. |
| **03 · Last Bus** — proposed | Follow a house number from the manifest to a completed pilot home, then use a landmark learned earlier to locate a handover at the transit shelter. | Bring the signed transfer sheet home. At dispatch, reconcile it with the records. Reveal that the station sheltered evacuees after service stopped. The player can finally identify whose belongings they have been passing. | Death resets the unbanked trip. Prior completed operations persist. Returning after credits opens replay with a clear description of what remains changed. |

**End on an action.** Earlier, reception meant converting a pack into supplies. Now the player places the final sheet next to the dispatch log. A previously anonymous bundle has a name. The desk lamp catches the same crease in both sheets. Give the player a moment in the room before the credits. Prototype it with paper, sound and a single interaction before considering a cinematic.

### Pacing reference

| Beat | What the player should be thinking | What to record |
| :--- | :--- | :--- |
| Station | “What can I afford to leave with?” | Time to understand the assignment and choose a loadout |
| Threshold | “I can still see home.” | Last recognizable safehouse sightline |
| First invitation | “Do I stop at the store?” | Which visual or audio cue prompted the detour |
| Pressure | “Wait, move or turn back?” | First decision changed by perceived danger |
| Recovery | “What has to stay behind?” | Pack decisions, failed transfers and signs of misunderstanding |
| Return | “The familiar route looks different from this side.” | Route chosen, confidence, exhaustion, relief or frustration |
| Debrief | “That was worth it. Next time I will…” | Player’s own words, stored result and next intention |

### Operation card

```text
ID / revision / prerequisite / replay rule
One sentence the player could repeat after the briefing
One choice distinct from the previous operation
Required item or event / stable source ID / guaranteed availability
Starting state / valid exits / success / loss / abandonment / retry
Optional evidence / early discovery / skipped clue / accessible alternative
Durable reward / one-time consequence / repeatable settlement
Before and after save fixtures / older profile mapping
Route, encounter, audio, UI and performance dependencies
Cheapest playable prototype / cut fallback / sign-off evidence
```

**Editorial test** · Remove a note, a sound and a UI line in turn. The player should retain a route to the required objective. Keep ambiguity in the story. Keep the cost of a decision clear.

[↑ Phase index](#phase-index) · [Operation 01 rules](#operation-01-contract) · [Jump to production](#capacity-and-years)

---

![Chapter — SYSTEMS & CRAFT](docs/roadmap-assets/craft.svg)

## Code map

**Start at the owner of the behavior.** Follow the links to current files. Compare against the [reviewed snapshot](https://github.com/keepithandy/Ashfall/tree/b9eef71e598edfcb52efaf1e6306e3700bff4e78) if something has moved.

| Change | First place to read | Neighbors to verify |
| :--- | :--- | :--- |
| Boot, settings, police arrival | [Project](project.godot) · [Startup](scripts/levels/ashfall_startup.gd) · [World](scenes/levels/crossroads.tscn) | [Options](scripts/levels/crossroads_options.gd), arrival metadata, [player](scripts/levels/exploration_player.gd), readiness and input capture |
| Terrain, roads and plots | [Profile](scripts/terrain/crossroads_profile.gd) · [Scene assembly](scripts/levels/crossroads_scene.gd) | [Terrain](scripts/terrain/crossroads_terrain.gd), [countryside](scripts/terrain/crossroads_countryside.gd), [creek](scripts/levels/crossroads_creek.gd), [agriculture](scripts/levels/crossroads_agriculture.gd), wayfinding, masks and surface audio |
| Grass and distant detail | [Coverage](scripts/environment/grass/grass_coverage.gd) · [Surface](scripts/environment/grass/grass_surface.gd) | [Geometry](scripts/environment/grass/grass_geometry.gd), [disturbance](scripts/environment/grass/grass_disturbance.gd), [shader](assets/shaders/ashfall_grass_coverage.gdshader), world exclusions and draw cost |
| Interact or cancel | [Expedition](scripts/levels/crossroads_expedition.gd) · [Sites](scripts/levels/crossroads_expedition_sites.gd) | [Props](scripts/levels/crossroads_expedition_props.gd), [motion](scripts/levels/crossroads_interaction_motion.gd), focus ray, modal state, audio cue and denial text |
| Search, transfer, discard | [Run state](scripts/levels/crossroads_expedition_state.gd) · [Loot](scripts/levels/crossroads_loot.gd) | Grams, deterministic seed, [icons](scripts/levels/crossroads_inventory_icons.gd), source IDs, filters and [economy](scripts/levels/crossroads_economy.gd) |
| Save or reward | [Progress](scripts/levels/crossroads_progress.gd) · [Economy](scripts/levels/crossroads_economy.gd) | Run state, [safehouse](scripts/levels/crossroads_safehouse.gd), [station facility](scripts/architecture/police_station_facility.gd), reports and versioned fixtures |
| Movement, survival, pressure | [Player](scripts/levels/exploration_player.gd) · [Run rules](scripts/levels/crossroads_run_rules.gd) · [Condition](scripts/levels/crossroads_field_condition.gd) | Pause, load scaling, current tier, upgrade effects, HUD feedback and failure |
| Threat and animation | [Brain](scripts/levels/crossroads_threat_brain.gd) · [Body](scripts/levels/crossroads_threat.gd) | [Portal guidance](scripts/levels/crossroads_threat_portal.gd), [model](scripts/levels/crossroads_threat_model.gd), thresholds and grounded locomotion |
| Sensory feedback | [Environmental audio](scripts/levels/crossroads_audio.gd) · [Field cues](scripts/levels/crossroads_field_cues.gd) | [Creek audio](scripts/levels/crossroads_creek_audio.gd), [night](scripts/levels/crossroads_night_audio.gd), [recording sources](assets/audio/sources.json), no-pack export |
| UI and accessibility | [Theme](assets/ui/field_theme.tres) · [Settings](scripts/ui/ashfall_settings_panel.gd) | [Showcase](scripts/ui/field_showcase.gd), live panels, input focus, persistent preferences, reduced motion and flash |
| Export or release | [Build script](tools/Build-Ashfall.ps1) · [Preset](export_presets.cfg) | [Launcher](tools/Play-Ashfall.ps1), manifest, excluded content, profile path and clean-machine install |

### Safe sequence for the next operation

The most expensive coupling is that `service_records` affects much more than the objective prompt. Work through the chain below before adding mission-specific conditionals to another screen.

1. **Capture behavior** · Freeze examples of a new profile, a migrated profile, a completed Operation 01, an active run interrupted on exit, a failed write and an already-authorized workshop reserve. Use invented test data.
2. **Separate display from transactions** · Move a read-only report or pack view behind a function receiving a snapshot. Compare displayed totals, filters, focus and disabled actions. The interface requests a change. Only the appropriate ledger applies it.
3. **Isolate Operation 01 data** · Prototype fields such as `id`, `revision`, `required_item`, `source_id`, `valid_exits`, `base_reward` and `prerequisites`. Validate unique IDs, known actions, reachable fixtures and achievable mass. Keep defaults equivalent.
4. **Audit hidden assumptions** · Search for `service_records`, `utility_records`, `OBJECTIVE`, `RECORD_GRAMS`, `REWARD` and `completed` across scripts, scenes and tests. Review sorting, discard protection, reserved space, guidance, report validation, upgrade eligibility and replay.
5. **Define durable meaning** · Keep lifetime return count distinct from completion of a particular operation. Store the identity and version needed to interpret an old report. Design migration, backup, unsupported-version behavior and the return path before writing a new schema.
6. **Add the second case** · Validate two operations with different requirements, then introduce the next location. Retain the Operation 01 fixture as a permanent regression. Stop if old saves must be discarded.

**Suggested ownership boundary**

```mermaid
flowchart TD
    W["World and player input"] --> F["Focus and action validation"]
    F --> E["Expedition coordinator"]
    E --> L["Run ledger / temporary pack"]
    E --> P["Recovery profile / durable settlement"]
    D["Operation definition / proposed"] -.-> E
    L --> V["Read-only view of the result"]
    P --> V
    V --> U["HUD, pack, exchange and report"]
    U -->|"request action"| F
    classDef durable fill:#344238,stroke:#90a984,color:#fff
    classDef proposal fill:#695132,stroke:#d6b67f,color:#fff
    class P durable
    class D proposal
```

**Plain-language rule** · The run owns what you carry. The profile owns what you kept. The world owns where something can be used. The interface can display and request an action. Closing a panel, replaying an animation or refreshing a card must never create stock or issue a reward.

## Discipline standards

These are reusable reviews for every batch. A solo developer can wear each hat in turn. Give each pass one question and one piece of evidence.

### Design and player feel

- **Movement** · Sample acceleration, stopping, stair contact, crouch clearance, headroom and camera movement on a curb, threshold, bridge and slope. Test empty, loaded and exhausted. Record control loss separately from intentional fatigue.
- **Interaction** · Use the [physical interaction notes](docs/ASHFALL_INTERACTION_PHASE_01.md) as history. The nearest valid target should agree with the prompt. Test a drawer beside a door, a case near a shelf, a blocked hinge and closing a menu during motion.
- **Survival** · Compare Explorer, Standard, Survivor and Hardcore on the same trace. Note when energy, hydration and stamina change a decision. Preserve tuning for the accepted run when changing future preferences.
- **Balance** · Change one variable per experiment. For each tier, keep a first trip, a well-equipped trip and a poor return. Document the reason a harder setting feels different.
- **Identity** · Evaluate fear through uncertainty, movement, observation, escape and what can be lost. Preserve the existing unarmed loop.

### Economy and return value

**A concrete accounting example** · Start with zero credits and an empty pack. Recover the records and one sealed food tin. They weigh 900 + 450 = **1,350 g**. A successful return gives **60 credits**, deposits **one tin**, and includes the records in the report. Selling the tin adds **7 credits**, giving **67** and zero tins. Buying another costs **15**, leaving **52** and one tin. An estimated sale value belongs in a separate column throughout.

| Design check | What to measure | How to respond |
| :--- | :--- | :--- |
| Harness costs 120, ration kit 180 | Two or three base payouts respectively before spending or sales. Compare actual trips to purchase and effect on route choices. | If one dominates, examine usefulness before changing price. |
| Supply prices 15 / 22 / 25 | A food tin, water and dressing together cost 62, two more than a base payout. Compare actual returns with supply consumption. | Ensure an empty stash stays playable. Explain the tradeoff in the exchange. |
| Distribution, water, task lamp | Verify the required parts are in eligible sources, dependencies are legible and protected or staged items are safe. | Surface one location clue before raising drop rates. Avoid mandatory progress tied to rare luck. |
| Optional 3 kg target | Compare carried-in mass, newly found mass and final carried mass. Check the report and how a player describes it. | Decide what the objective rewards before attaching a payout. |
| Repeatable workshop stock | Count trips made solely for the reserve and trips where it changes the chosen route. | Watch for a single optimal loop that erases exploration. |

### Environment, props and technical art

| Pass | Make | Inspect in play |
| :--- | :--- | :--- |
| **Blockout** | Human scale, clearances, approach, door swing, camera heights and floor transitions | Walk with collision visible, then normally. Inspect every obstruction that differs from its silhouette. |
| **Construction** | Foundations, corners, drainage, roof edges, windows, interior room relationships | Side light, flashlight, far silhouette, contact shadows, seams and repeated patterns |
| **Materials** | Consistent texture scale, roughness, wear at actual contact points and licensed source records | Compare a wet bank, dry gravel, worn timber and painted metal under the same night exposure. |
| **Living landscape** | Orchard rows, damp vegetation, neglected borders, restrained debris and worn desire paths | Compare world masks and actual rooted instances. Check slopes, roads, farm rows, bridge deck and plot approaches. |
| **Final composition** | One focal clue, readable exits, clear negative space and a reason to look back | Disable overlays. Ask someone to identify the route, the functional prop and the detail they remember. |
| **Optimization** | Reuse materials, instance repeated shapes and simplify far detail where measured | Inspect silhouettes across detail changes. Preserve moving parts, collision, light response and interactive identity. |

Use the [art standard](docs/CROSSROADS_PHASE1_ART_STANDARD.md), [material manifest](assets/materials/sources.json) and [production evidence](docs/PRODUCTION_ASSET_OVERHAUL.md). Preserve original sources and import metadata. Keep generated previews outside shipping paths. A material substitution needs a close view, a walking view and a cost comparison.

### Sound, animation and horror direction

- **Bed** · Let indoor tone, wind, creek and distant woodland overlap gently. Listen at the exact boundary while moving slowly. Keep an intentional noise floor and leave room for silence.
- **Meaning** · Give real events recognizable sounds. A proposed loose-gate knock should correspond to that gate moving. Keep decorative ambience distinct from game-state cues.
- **Mix** · Test footsteps under exertion, near water, indoors and during an interface cue. Compare quiet speakers and headphones. Capture the default export before adding optional recordings.
- **Motion** · Establish anticipation, contact and recovery in hands, doors, lids and the threat’s movement. Check grounded feet, intersections, camera clipping, transition pops and player interruption.
- **Continuity** · A light, a sound and a clue should tell compatible stories. Keep the police desk legible without brightening every district. Avoid turning every ordinary room into a scare.

### Interface, accessibility and localization

| Area | Begin with the current foundation | Proposed shipping review |
| :--- | :--- | :--- |
| HUD and inventory | [V7 field UI](docs/ASHFALL_UI_QUALITY_ROADMAP.md), item icons, weight, warnings, paired stock and staging | Keyboard-only path, persistent focus, visible selection under filters, legible denial reasons and equivalent drag-free actions |
| Display and comfort | [Settings](docs/ASHFALL_SETTINGS_PRODUCTION.md), timed display revert, FOV, reduced flash and motion | Windows scaling, custom sizes, full-screen transitions, restore after invalid preference and relaunch with the kept choice |
| Controls | Mouse sensitivity, inversion, field reference and current shortcuts | Remapping, conflict detection, reset, hold/toggle alternatives and prompts that follow actual bindings. Test any additional input device end to end before advertising it. |
| Hearing and vision | Existing visual warnings and sound cues | Text alternatives for essential audible information, scalable text, non-color cues, contrast options and separate volume controls where supported |
| Language | Inventory and briefing text spread across runtime and interface code | Stable string IDs, named variables, plural rules, number formatting, long strings, fonts, pseudolocalization and in-context review by a fluent reader |

**Reference wall** · [Field HUD](docs/screenshots/field-ui/field-hud.png) · [Container](docs/screenshots/field-ui/expedition-container.png) · [Staging](docs/screenshots/field-ui/staging.png) · [Exchange](docs/screenshots/field-ui/exchange.png) · [Extraction](docs/screenshots/field-ui/expedition-extracted.png). These earlier images provide comparison points. Recapture the live candidate for acceptance.

[↑ Phase index](#phase-index) · [Test bench](#test-bench) · [Gate receipt](#gate-receipt)

---

![Chapter — PROVE IT IN THE FIELD](docs/roadmap-assets/tests.svg)

## Test bench

**Evidence ladder** · Source inspection → isolated rule test → integrated scene → continuous controller walk → rendered Windows package → unfamiliar player. Each level answers a different question. Keep the lower levels fast enough to use during normal development.

| When | Minimum proposed check | Useful starting points |
| :--- | :--- | :--- |
| Data, item or save change | Current ledger, recovery, failure paths and old fixtures | [Ledger](tests/smoke_expedition_state.gd) · [Progress](tests/smoke_crossroads_progress.gd) · [Storage](tests/smoke_safehouse_storage.gd) |
| Interaction, controls or threat | Movement, contact, obstruction, cancel/retry and targeted encounter | [Player](tests/smoke_player_movement.gd) · [Motion](tests/smoke_interaction_motion.gd) · [Threat](tests/smoke_crossroads_threat.gd) |
| Environment change | Updated registration and surface tests, both directions, visual sample and route timings | [Plots](tests/smoke_crossroads_mp04_plots.gd) · [Creek](tests/smoke_crossroads_creek.gd) · [Farms](tests/smoke_crossroads_agriculture.gd) · [Road survey](tools/survey_crossroads_roads.gd) |
| HUD, market or settings | Theme, focus, layout extremes, confirmed and canceled actions, live profile isolation | [Theme](tests/smoke_field_theme.gd) · [Settings](tests/smoke_settings.gd) · [Exchange](tests/smoke_exchange_ui.gd) · [Integration](tests/smoke_field_integration.gd) |
| Grass or renderer | CPU geometry, live configuration, real renderer readback, capture and walk | [QA procedure](docs/ASHFALL_GRASS_QA.md) · [Coverage](tests/smoke_grass_coverage.gd) · [Benchmark](tests/benchmark_grass_coverage.gd) |
| Candidate promotion | Clean import, full applicable suite, startup, route, clean export, restart and player report | [Full workflow](.github/workflows/environment-foundation.yml) · [Startup](tests/smoke_startup.gd) · [World](tests/smoke_crossroads.gd) · [Build](tools/Build-Ashfall.ps1) |

The current-layout conflicts in [the review](#findings-in-priority-order) remain open. A listed script is a place to start. Record a failure even when it exposes a stale test. Keep full CI manual under the current internal policy. A focused run and a merge have different meanings from release acceptance.

### Windows quick commands

<details>
<summary><strong>Expand · PowerShell from the repository root</strong></summary>

Use a clean, identifiable copy for evidence. Use an isolated test account or disposable profiles for failure injection. Set `GODOT_EXE` to the Godot 4.7.2 stable Windows executable. Use the matching console sibling for command output when present. Record each exit code immediately and inspect the full log for engine errors, missing completion markers and shutdown diagnostics.

```powershell
git status --short --branch
git rev-parse HEAD
python tests/audit_environment.py
$LASTEXITCODE
```

```powershell
$editor = $env:GODOT_EXE
if (-not $editor -or -not (Test-Path -LiteralPath $editor -PathType Leaf)) {
    throw 'Set GODOT_EXE to the full editor executable path first.'
}
$consolePath = Join-Path (Split-Path -Parent $editor) ([IO.Path]::GetFileNameWithoutExtension($editor) + '_console.exe')
if (-not (Test-Path -LiteralPath $consolePath)) { $consolePath = $editor }
& $consolePath --version
& $consolePath --headless --rendering-method gl_compatibility --editor --import --path .
$LASTEXITCODE
```

Select the relevant lines after import. Keep going on independent checks if a historical expectation fails. These examples are focused checks, with separate graphical validation below.

```powershell
& $consolePath --headless --rendering-method gl_compatibility --path . --script res://tests/smoke_crossroads_mp04_plots.gd
$LASTEXITCODE
& $consolePath --headless --rendering-method gl_compatibility --path . --script res://tests/smoke_expedition_state.gd
$LASTEXITCODE
& $consolePath --headless --rendering-method gl_compatibility --path . --script res://tests/smoke_crossroads_progress.gd
$LASTEXITCODE
& $consolePath --headless --rendering-method gl_compatibility --path . --script res://tests/smoke_crossroads_threat.gd
$LASTEXITCODE
& $consolePath --headless --rendering-method gl_compatibility --path . --script res://tests/smoke_grass_coverage.gd -- --live-config
$LASTEXITCODE
& $consolePath --rendering-method gl_compatibility --path . --script res://tests/smoke_grass_coverage.gd
$LASTEXITCODE
```

Run these as separate activities. The launcher’s playtest profile persists between sessions. It may already contain a previous playtest. The showcase uses separate simulated UI data. The timing tool samples three short segments. Close running Godot instances before packaging and install matching export templates first.

```powershell
& .\tools\Play-Ashfall.ps1 -GodotExe $editor -PlaytestProfile
& .\tools\Review-FieldUI.ps1 -GodotExe $editor
& .\tools\Measure-CrossroadsWalk.ps1 -GodotExe $editor -ReceiptName 'anchor-walk' -Runs 3
& .\tools\Build-Ashfall.ps1 -GodotExe $editor
& .\tools\Build-Ashfall.ps1 -GodotExe $editor -Release
```

The current build script checks tracked changes, the pinned engine, existing output directory, import/export errors and nonempty EXE/PCK files. Check untracked resources separately. Its default destination is `%LOCALAPPDATA%\Ashfall\Builds\<revision-prefix>-<mode>`. Use a fresh `-OutputRoot` for a repeat build. Keep the manifest. The script alone cannot verify startup, actual package contents, license clearance or the player experience.

</details>

### Save and economy matrix

**AF02 RETURN / R03 · Recovery** — A03 runs the [progression](tests/smoke_crossroads_progress.gd), [report and menu](tests/smoke_return_balance.gd), [storage](tests/smoke_safehouse_storage.gd) and [field inventory](tests/smoke_expedition_state.gd) checks. The Windows headless run passed 242 progression and 2,988 expedition checks. See the A03 artifact for logs.

| Cases | Observed on disposable profiles |
| --- | --- |
| SV01–SV02 | Started empty. Three tool kits, two water bottles and five dressings fit exactly at 7,100 g. A sixth dressing was rejected with both file hashes unchanged. Manual pickup uses the separate field capacity check. |
| SV03–SV05 | Back canceled abandonment. Resolving the run later charged one loadout. Two normal reopens counted one interruption. Replay after reload left one deposit and 60 CR. |
| SV06–SV07 | Blocking the temporary file preserved both snapshots and the active run. Retry paid once. With one corrupt copy, the valid snapshot stays usable, the bad bytes are quarantined verbatim, and writes resume. An interrupted run is forfeited once. Two corrupt copies preserve both files and block progression. |
| SV08–SV09 | Migration granted no back pay. Stale writers and conflicting revisions were rejected. Simultaneous process locking remains a separate release decision. |
| SV10–SV11 | Market controls rejected staged and protected parts. Repair persisted once. Reserve access survived failure and reopening did not refill stock. |

Reopens here use the profile loader. The menu check presses Back and resolves abandonment through the ledger. The packaged Windows observation still covers actual process exit, movement after cancellation and the outdoor workshop cache route.

The existing v2 profile uses two checked snapshots and an inactive-slot write. Keep a library of synthetic old and current saves outside the player’s personal data. For each case capture initial state, attempted action, immediate state, both files and state after restart.

| ID | Test | Expected result to verify |
| :--- | :--- | :--- |
| SV01 | Fresh profile, empty selection | Run can start. No invented equipment, money or obligation to buy. |
| SV02 | Stage exactly 7,100 g and try one more item | Exact boundary accepted, overflow rejected without modifying stored quantities. Record manual field pickup separately. |
| SV03 | Accept with a loadout, then cancel an abandonment prompt | Supplies reserved once. Play resumes. Confirming later resolves the active run once. |
| SV04 | Quit during a loaded run, open normally twice | One abandonment. No restored carried items or lost secured stock. |
| SV05 | Extract with records, repeat the completion request and relaunch | One report, one 60-credit award and one deposit. No records for sale. |
| SV06 | Make the save destination unavailable in a fixture | No success acknowledgement or duplicate payout. Recovery or retry path is clear. |
| SV07 | Damage one copy, then both, in independent tests | Keep the valid snapshot usable and quarantine the damaged bytes; resume writes. With neither usable, preserve both files and block unsafe progression. |
| SV08 | Load a synthetic v1 save and transact | No retroactive reward. Additive v2 values persist after a successful write. |
| SV09 | Another writer commits first or two conflicting snapshots share a revision | Stale writer or conflicting profile is rejected. Decide explicit multiple-instance behavior before public release. |
| SV10 | Stage or protect a repair ingredient, then sell or install | UI prevents consuming reserved quantities. Successful repair consumes exactly the recipe once and survives restart. |
| SV11 | Search reserve before and after success, abandon and return | Authorization follows a completed trip. Reopening the same stock never replenishes it. |
| SV12 | Attempt a future operation, retry and replay its predecessor | Correct objective and reward per operation. One-time changes remain unique. Add this case in `CHAIN`. |

**Accounting checks** · In v2, `started = completed + abandoned + active`, with active counted as zero or one. `revision = started + completed + abandoned + market_transactions`. Facility repairs also increment `market_transactions`. A future schema may change these equations. Version the assertions alongside it.

### First-time player protocol

1. Use a clean test profile. Record build, Windows version, settings, optional pack status, tier and input method. Ask permission before collecting footage or notes. Keep identifying details out of shared evidence.
2. Say only **“Play until you feel this trip has ended. You can stop at any time.”** Let the title, briefing, signs and feedback do their jobs. A hint from the observer makes that attempt assisted.
3. Timestamp five events. Starting the mission, first independent navigation choice, first detour or refusal, records pickup and settlement or failure. Mark every prompt reread, accidental input and recovery.
4. Ask afterwards **“Where were you going?” “What made you change your mind?” “What did you keep or lose?” “Where would you go next?”** Save the player’s own words.
5. Report numerators and denominators. Separate a fair death, a navigation error, a broken route, a wrong prompt, a technical failure and a voluntary stop. Repeat after the smallest plausible correction.

| Measure | Definition | Decision it informs |
| :--- | :--- | :--- |
| Unassisted completion | First-time players who finish without outside help / all eligible first attempts | Clarity and real difficulty |
| First purposeful action | Time from control at reception to a deliberate preparation or briefing action | Staging and affordances |
| Route recovery | Players who regain the intended route after a wrong turn / players who lost it | Landmarks and directional cues |
| Useful detour | Players who can explain accepting or declining a detour / those who noticed it | Risk and reward |
| Understandable loss | Players who correctly name what was lost / those who failed | Fairness and trust |
| Return intent | Players who volunteer a concrete next action / players debriefed | Progression quality |
| Second trip | Players who actually redeploy when offered time / players given the opportunity | Motivation beyond stated intent |

### Performance budgets

Use the [grass QA targets](docs/ASHFALL_GRASS_QA.md) as a **starting proposal** for the full expedition. The target PC is still to be selected. The following figures are planning thresholds. No FPS measurement is claimed here.

| Signal | Proposed starting threshold or rule | Capture |
| :--- | :--- | :--- |
| Reference play | 1920×1080 GL Compatibility, agreed quality preset, 60 FPS goal | CPU, GPU, RAM, VRAM, Windows, driver, storage, FOV, MSAA, grass range, cap, VSync and power mode |
| Frame pacing | Median ≤16.7 ms, p95 ≤25 ms, record p99 and every repeatable >50 ms hitch after warm-up | Per-segment traces plus the worst event. p95 means 95 of 100 frames took that time or less. |
| Grass interaction | Extra p95 time ≤ the larger of 2 ms or 10% of the disabled baseline | Same route and settings, interaction off then on. Compare visual benefit as well as cost. |
| Streaming | Check 256 resident chunk ceiling, 32 disturbance-history ceiling and 25 / 60 / 120 m transitions against current configuration | Turn quickly, sprint, stop, cross a chunk seam and revisit an old route. Check root contact and visible gaps. |
| Startup | Record cold launch, warm launch, Enter enabled, first visible field frame and first controllable frame | Set a target after three baseline runs on the slowest proposed machine. Separate editor import and standalone startup. |
| Memory | Establish working set and video-memory high-water marks. Investigate sustained growth across ten return cycles. | Compare the same resting scene after each return and inspect shutdown diagnostics. |
| Content cost | Establish per-view draw, primitive, texture and shadow budgets at `SLICE`. Investigate a repeatable regression over 10% on the same view. | Match camera, time, quality and build mode. Require art and engineering review for a budget change. |

**Reference circuit** · Police reception → open road → outdoor store cases → village centre → outdoor workshop case → outdoor utility records → bank trail → both crossings → farm → wooded turn → station and report. Use validated connections between segments. Add a completed home only after one is in the current build. Compare short controlled samples with one continuous trip.

**Measurement discipline** · Take one cold and three comparable warm runs. Keep raw frame samples. Report per-run median, p95, p99 and worst repeatable event. Separate CPU work, GPU timing, first-use shader stalls, streaming and delays caused by capture. The [existing walk sampler](tests/profile_crossroads_walk.gd) measures short South Road, store and western woodland segments at the wrapper’s 1280×720. Fixed simulation speed, software rendering, the FPS overlay and short segment timings cannot certify target-PC performance.

**When over budget** · Reproduce the worst segment → isolate one expensive pass → compare with matched inputs → inspect the visual and gameplay cost → keep or revert. Test vegetation range, batch count, shadow coverage, overdraw, allocations and synchronous construction before considering a renderer migration. Preserve a readable route on every quality tier.

[↑ Phase index](#phase-index) · [Risk register](#risk-register) · [Release checks](#release-checks)

---

![Chapter — THE LONG ROAD](docs/roadmap-assets/capacity.svg)

## Capacity and years

**Plan the next gate in detail, the next two in outline and everything later as options.** No team size, budget, target hardware or launch date was supplied. The horizons below are a planning example for a small team. Move the work across years when the evidence requires it.

| Illustrative horizon | Main outcome | Investment decision at the boundary |
| :--- | :--- | :--- |
| **First six weeks** | `ANCHOR` and the first `EXTRACT` observations | Can we reliably reproduce a reported defect and issue a test build? |
| **Year 1 · prove the loop** | `ANCHOR → EXTRACT → RETURN → DREAD`, with early route and package tests | Is the second trip compelling enough to invest in village production? |
| **Year 2 · prove the place** | `ROUTES → HOMES → SLICE` | How many complete locations can the actual team afford? Is the quality target sustainable? |
| **Year 3 · finish the story** | `CHAIN → PRODUCE → ALPHA` | Can a newcomer reach the ending and retain their progress? Freeze the feature set when true. |
| **Year 4 or later · ship responsibly** | `BETA → GOLD → CARE` | Which machines and player needs can the team genuinely support? Release only after evidence and approval. |
| **After stability** | Maintenance, smaller additions or one optional experiment | Is `BRIAR` or `LINK` a better use of resources than improving the base game? “Neither” is a valid outcome. |

### First six weeks

Use these as six work blocks if you develop part time. If a gate fails, use the next block to correct it. Keep the evidence even when a proposed schedule changes.

| Block | Main work | End-of-block demonstration |
| :--- | :--- | :--- |
| 1 | A01–A02 · package and fixture inventory | Show why the current audit fails and which tests still describe the old village. |
| 2 | A03–A04 · current map and startup | Show a missing case ID caught by a test, then a real station arrival with the correct registrations. |
| 3 | A05 · import, shutdown and early package | Start a clean Windows copy without the editor. If blocked, identify the first missing dependency precisely. |
| 4 | E01–E02 · reception, utility, both exits | Demonstrate a canceled extraction, then one successful uninterrupted return. |
| 5 | E03–E04 · sound parity and first unaided attempt | Show what a new player heard, misunderstood, recovered and remembered. |
| 6 | E05 · focused correction and retest | Compare two attempts, close or reopen the gate and prepare R01 only when ready. |

### Forecast from actual output

1. Count **available focused hours** after other obligations. Reserve a share for defects, administration, playtests, updates and unexpected work. Begin with a proposed 25–35% reserve and replace it with recent records.
2. Cost the work by role. Include design, implementation, content, integration, test, revision and documentation. Separate one-time tooling from repeat costs. Measure work that passes the gate.
3. Use small, typical and difficult examples from completed batches to build an optimistic, central and conservative range. Forecast the bottleneck discipline separately. Spare art hours cannot automatically clear a save-system backlog.
4. Count one-time expenses, contractor quotes, review hardware, recording, localization, external QA, distribution preparation and post-release maintenance separately from development time.
5. Reforecast at each batch. If the estimate exceeds available capacity twice, change the scope or resourcing decision explicitly.

**Worked example · fictional inputs**<br>
12 focused hours/week × 46 working weeks × 70% production allocation = **386.4 planned production hours/year**. If one approved home takes 24–40 hours including integration and rework, five require **120–200 hours**, roughly **31–52%** of that annual allocation. Thirty at the same rate would use **720–1,200 hours** before any separate kit, campaign or support work. Replace all four assumptions with local records after the pilots.

| Team shape | Practical division of labor | Protect |
| :--- | :--- | :--- |
| Solo | Sequence design, implementation, craft and QA on the same small feature. Recruit independent playtesters for first impressions. | A stable build and a short written handoff to your future self |
| Two to four | Assign one systems/save owner, one world/art owner and explicit ownership for UI, audio, testing and release. Combine roles as needed. | Shared interaction and scale conventions, one integration build and one acceptance decision |
| Larger or contracted | Give each partner a benchmark scene, constraints, source format, target costs, review stages, provenance requirements and rejection criteria. | One integration owner, editable sources and time to fix delivered work |

**Cut order if capacity shrinks**

1. Retire unproven expansions, optional extra platforms and alternate rendering experiments.
2. Remove duplicate variants, cosmetic extras and repetitive errands.
3. Reduce the number of property batches while preserving coherent streets and fully functioning selected homes.
4. Combine optional objectives or chapters while retaining a beginning, escalation, ending and reason to replay.
5. Rebaseline cost, schedule or support commitments if the remaining game still cannot fit. Protect save correctness, readability, required feedback, the ending and tested launch.

### Review rhythm

| Interval | Review | Output |
| :--- | :--- | :--- |
| Each session | Last handoff, revision, one ticket and its failure case | What changed, proof, next exact action |
| Weekly | Play one uninterrupted trip. Inspect one ugly or confusing moment. | One short clip or trace and a decision |
| Every two to four weeks | Demonstrate the current build on a clean profile and try an old profile. Measure work accepted versus reopened. | Gate status, top three risks, revised estimates |
| Quarterly | Compare current scope to actual throughput, support needs, playtest evidence and hardware. Review parked ideas once. | Updated field card, decision log and cuts |
| Annually | Reproduce a known build, load old fixtures, verify rights records, check archived artifacts and reassess engine/tool support. | A fresh reconstruction note and the next year’s investment decision |

## Risk register

Assign these roles to the people available. Promote a risk to an issue as soon as its trigger is observed.

| Risk | Trigger | First response | Responsible role |
| :--- | :--- | :--- | :--- |
| Historical fixtures mask regressions | New world fails a retired count or an empty loop reports success | Split datasets and prove a missing current fixture fails | QA |
| Mission erosion during world work | A case, sign, route or either exit moves without corresponding evidence | Compare registry and controller trace to the last known good route | World design |
| Collection without consequence | Players liquidate everything or never revisit a destination | Observe two trips, identify the dead choice and retest one variable | Systems design |
| Impossible new objective | A planned item has no eligible live source or depends on rare stock | Author a guaranteed source, validate the full route and loss recovery | Mission design |
| Data loss or double grant | One inconsistent snapshot, repeated reward or silent rollback | Stop promotion, preserve test files, isolate the transition and add a regression | Save owner |
| Silent packaged encounter | Review installation supplies a directional cue the package excludes | Retest on a clean export and add an original fallback | Audio |
| Performance collapses by district | Same corner hitches on repeat traces or memory grows across visits | Compare before and after, reduce the measured cost, verify the view | Technical art |
| Housing scope dominates | Last two batches exceed accepted hours or quality degrades | Pause next batch, simplify the kit or reduce occupied sites | Producer |
| One script changes for every feature | Routine UI work repeatedly risks settlement or profile data | Extract one tested presentation seam and recheck old fixtures | Engineering |
| Unclear asset provenance | A shipping file has no author, rights record or editable source | Hold it from the package, verify or replace it | Art / build |
| Abandoned support burden | Nobody can rebuild the last package or handle reported save problems | Rehearse reconstruction before beginning optional expansion | Release owner |

![Chapter — READY TO GO HOME](docs/roadmap-assets/release.svg)

## Release checks

**Severity is about player impact.** Decide severity first and scheduling priority second.

| Class | Example | Proposed decision |
| :--- | :--- | :--- |
| **S0 · Critical** | Data corruption, repeatable profile loss, widespread launch failure | Block promotion. For a shipped build, assess immediate containment and safe recovery. |
| **S1 · Major** | Main path blocked, unusable input on supported configurations, severe repeatable hitch or missing essential feedback | Fix and verify before release. Reopen the relevant phase when necessary. |
| **S2 · Significant** | Optional path or side activity broken with a credible workaround | Fix or explicitly accept with a named owner and follow-up. |
| **S3 · Minor** | Limited cosmetic issue, harmless alignment defect | Batch with related work. Escalate if it affects readability or interaction. |

### Candidate checklist

- [ ] **Identity** · Tag or revision, engine, templates, build mode, package hashes, included files, date, change list, reviewer and intended audience recorded.
- [ ] **Install** · Fresh machine, no editor, no source tree, no review-only recordings. Try offline launch and a non-default installation path.
- [ ] **Play** · New profile, previous profile, settings rollback, both extraction targets, loss, recovery, repeat, finale and post-credits reload.
- [ ] **Quality** · Confirm supported configuration matrix, accessibility, device prompts, mix, localization and worst-case timing on this package.
- [ ] **Content** · Inspect export for test fixtures, editor previews, stake markers, stale files, source bundles, missing fonts or accidental private data. Recheck dependencies after exclusions.
- [ ] **Provenance** · Review [recordings](assets/audio/CREDITS.md), [sky](assets/textures/sky/SOURCES.md), [materials](assets/materials/sources.json), [font](assets/ui/fonts/OFL.txt), other third-party components and commissioned work. Keep redistribution evidence, required notices and final credits together.
- [ ] **Communication** · Confirm supported languages and inputs, hardware guidance, content notices, truthful screenshots, changelog, known issues and a support route.
- [ ] **Recovery** · Exercise update and restoration on disposable installations. Preserve save backups and the previous build. Document an alternative if backwards loading is unsafe.
- [ ] **Decision** · Record unresolved defects, release authority, approval, package identifier and next review. Hash-check the deliverable actually distributed.

**Distribution ladder** · Internal project → private Windows build → observed outside playtest → optional public demo → approved 1.0 → maintenance patches. At every wider step decide audience, rights, support contact, feedback method and withdrawal plan. No storefront, early-access program or recurring service is assumed.

[↑ Phase index](#phase-index) · [Back to field card](#field-card)

---

![Chapter — KEEP THE SIGNAL ALIVE](docs/roadmap-assets/continuity.svg)

## Keeping this guide alive

### Restart in five minutes

1. Open the [field card](#field-card) and the last gate receipt. Check the branch, revision, local changes and any still-open PR that touches the intended files.
2. Pick the active **keyword** in the [phase index](#phase-index). Read that phase’s exit checks and scope boundary. Open the relevant [code-map row](#code-map).
3. Find the latest build that actually demonstrated the desired behavior. If it predates a layout, save or renderer change, rerun the relevant baseline.
4. Pick the smallest incomplete action that changes the outcome. Write the expected failure before the fix. Set aside anything newly discovered that belongs to a later phase.
5. End with one sentence your future self can act on, such as “On a disposable profile, walk from reception to the utility case, cancel at the desk just before three seconds, then compare both snapshots.”

### Copyable task brief

Use this in a GitHub issue, a development chat or a personal task list.

```text
[AF__ KEYWORD][DISCIPLINE][ID] Verb + player outcome

Read ROADMAP.md, the active phase and its linked sources.
Baseline revision / branch / local changes to preserve
Player problem and how to reproduce it
One outcome for this task
Allowed files or subsystems / related MP or UI package
Behavior, IDs and data that must survive
Out of scope / idea to park / condition for revisiting
Implementation steps in dependency order
Smallest negative test / success test / real player check
Budget affected / prior baseline / acceptable change
Evidence to return / tests not run / unresolved risks
How to undo this change safely
Stop when the stated outcome is verified.
```

**Filled example**

```text
[AF01 EXTRACT][UX][E02] Explain why extraction stopped

Reproduce with records at reception and at the field board.
Start extraction, lose focus at about 2.9 seconds and look back.
The player should know the attempt ended and how to restart it.
Preserve both IDs, three seconds, the focus rule and one durable settlement.
First inspect the existing interruption message and its visibility.
If it is already clear, keep the behavior and add the missing regression.
Exclude map markers, rewards, new exits and changes to saved data.
Show zero deposit on interruption and one deposit on successful retry.
Return a short recording, profile deltas, revision and unresolved issues.
```

### Gate receipt

```text
Phase / keyword / status  OPEN, BLOCKED, PARTIAL, ACCEPTED or REOPENED
Candidate revision / branch / build hash / date / reviewer
Player outcome demonstrated
Hardware / OS / engine / renderer / resolution / quality / input
Profile fixture / save version / seed / difficulty / optional pack
Commands / exit codes / completion markers / unexpected diagnostics
Continuous route / human participants / assistance given / outcomes
Frame-time summary / memory / launch / worst segment
Evidence links / comparison build / screenshots or clips
Known issues and severities / owner / rollback or forward repair
Not tested / reason / next proof needed
Decision / effect on next phase / when this evidence expires
```

### Handoff and decision log

| Record | Minimum useful contents |
| :--- | :--- |
| **Session handoff** | `Phase · revision · what changed · what passed · what failed or was skipped · next exact action` |
| **Decision** | `Date · owner · problem · options considered · choice · cost · affected gates · revisit trigger` |
| **Parked idea** | `Idea · intended player benefit · earliest keyword · evidence needed · maintenance cost · remove if…` |
| **Defect** | `Build · severity · setup · steps · expected · observed · frequency · impact · evidence · owner · retest` |
| **Content row** | `Stable ID · district · purpose · source · collision · interactions · audio · cost · evidence · status` |

**Example parking lot**

| Idea | Revisit at | Promote only if… |
| :--- | :--- | :--- |
| Physical workshop key | `RETURN` review | The current reserve establishes a reason to go back and a physical key adds a distinct choice with a safe loss path. |
| Installable kitchen radio | `HOMES` or `CHAIN` | A real source exists, the clue has an accessible alternative and selling it cannot block completion. |
| Larger residence count | `PRODUCE` | Pilot cost, district identity, performance and route evidence justify another batch. |
| Renderer experiment | `SLICE` performance review | A specific measured problem or visual requirement justifies a reversible same-scene comparison. |
| New region or co-op | `BRIAR` or `LINK` | The solo game, support budget, owner decision and a measurable prototype question all support investment. |

### Maintenance rules

- **One editable summary** · Update NOW, NEXT, owner, latest evidence and next review in the field card. Keep the dated source review intact. Append a new baseline when the game changes materially.
- **Stable names** · Keep IDs and heading anchors stable. Use sub-tickets instead of renumbering phases. Mark a retired decision as superseded and point to its replacement.
- **One location for evidence** · Keep raw logs in the existing ignored `receipts/` area during work. For a durable milestone, retain an approved, sanitized summary and stable evidence links in versioned documentation or an archive the team controls. Temporary CI artifacts can expire.
- **Resolve conflicts explicitly** · Read the latest project decision for intent, the named revision for implementation, and build plus player evidence for acceptance. When they disagree, record the discrepancy and assign a reconciliation task.
- **Reopen narrowly** · A terrain change reopens affected walk, vegetation, audio and encounter evidence. A save change reopens migration and settlement. A renderer change reopens the visual and hardware matrix. Keep unrelated results attached to their original builds.
- **Close the loop** · Update any README summary, relevant discipline guide and current ticket in the same documentation pass. Keep the master guide for direction, tradeoffs and gates. Put day-to-day debugging history in the ticket.

### Standing references

[Project front page](README.md) · [Developer guide](docs/CROSSROADS_DEVELOPER_GUIDE.md) · [Production backlog](docs/CROSSROADS_PRODUCTION_BACKLOG.md) · [Police start](docs/ASHFALL_POLICE_MISSION_START.md) · [First expedition history](docs/CROSSROADS_FIRST_EXPEDITION.md) · [Return proposals](docs/CROSSROADS_RETURN_EXPEDITIONS.md) · [Masterplan V3](docs/CROSSROADS_VILLAGE_MASTERPLAN_V3.md) · [Residential reset](docs/masterplan/MP04_RESIDENTIAL_RESET.md) · [Plot registry](docs/masterplan/mp04_plot_candidate.json) · [Grass QA](docs/ASHFALL_GRASS_QA.md) · [Interface](docs/ASHFALL_UI_QUALITY_ROADMAP.md) · [Settings](docs/ASHFALL_SETTINGS_PRODUCTION.md) · [GitHub Actions](https://github.com/keepithandy/Ashfall/actions) · [Pull requests](https://github.com/keepithandy/Ashfall/pulls) · [Issues](https://github.com/keepithandy/Ashfall/issues)

---

<div align="center">

![What changed on the walk home? Northline / Ashfall.](docs/roadmap-assets/footer.svg)

[Field card](#field-card) · [Phase index](#phase-index) · [First tickets](#first-ten-tickets) · [Copy a task](#copyable-task-brief) · [Record a gate](#gate-receipt)

</div>
