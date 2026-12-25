# AF03 DREAD — Production entry package

Prepared 15 December 2026 against the recovered master-roadmap candidate. This supports ROADMAP.md D01–D16 and G01–G16; it does not replace them. Status: PREPARED / UPSTREAM ACCEPTANCE OPEN / DREAD IMPLEMENTATION NOT ACCEPTED.

## Dependencies and foundations

| Dependency | Existing foundation | Entry evidence still needed |
| --- | --- | --- |
| AF01 route and packaged cues | Both extraction targets, cancellation/retry, original fallback foley, indoor acoustics and production mixer | Current no-pack Windows package, independent listening, E04 observation and evidence-driven E05 |
| AF02 consequences | Durable recovery, loss accounting, survival condition, meals/water, medical and equipment candidates | Integrated R09–R12 regression and R13 two-expedition Windows acceptance |
| Threat logic | `crossroads_threat_brain.gd`: PATROL/INVESTIGATE/PURSUE/SEARCH/RETURN, hearing radii, occlusion scale, sight candidate, contact-loss timer, bounded search, attack windup and missed attack | Equal-input baseline traces and measured query/timing budgets; existing constants are not new design acceptance |
| World/controller | `crossroads_threat.gd`: world visibility queries, route movement and hearing adapter; `crossroads_expedition.gd`: noise and damage integration | Current terrain obstacle/retreat matrix, station exclusion and no knowledge from invalid stimuli |
| Audio | `field_acoustics.gd`, `production_audio_mix.gd`, original field/player/hostile sounds | Player-ear directional/masking review in the exported no-pack mix |

## First production batch: D01 + D15.1, then D02 + D03

1. Pin the accepted upstream revision, package hash, profile, seed, difficulty, settings and hardware. Run three scenarios on existing outdoor terrain: cautious walk; audible distraction; pursuit followed by obscured retreat. Retain a quiet control route and both exits. No new creature, house, loot catalog or save schema.
2. Define encounter cards with allowed stimuli, expected evidence expiry, escape options, protected station boundary and failure conditions. Owner reviews fair danger, ambiguity, quiet intervals and proposed CPU/query/trace budgets under D01.
3. Add bounded developer-only traces at existing brain transitions and controller stimulus adapters. Proposed record: scenario/seed, tick, source ID, stimulus kind, position, eligibility, obstruction result, accepted/rejected reason, old/new mode, last-seen/last-heard age, route status and query count. No player identifiers. Keep normal exports free of overlays and debug input.
4. Prove that a recorded valid stimulus reproduces its transition and that invalid/cosmetic/duplicate stimuli cannot update knowledge. Missing scenario fixtures must fail, not produce an empty pass. Bound trace size and include dropped-record counts.
5. Implement separate expiring seen/heard evidence and typed gameplay noise through the current brain/controller seam. Retain attack windup and loss rules. Test clear/blocked equal-distance pairs, stationary/moving hidden player, silence/noise, crouch/sprint, missed attack, search timeout and stuck recovery before adding a director.

## Remaining production order

Follow master D02/D03 with D04 identity and D05 acoustic horror. D06/D07 authored ambient/story work follows explicit cosmetic/gameplay classification. D08 visibility precedes representative D09 interior escape. D10 uses read-only accepted RETURN equipment/survival adapters. D11 director depends on these foundations; it must not teleport active threats or grant brain knowledge. D12 persistent uncertainty, D13 safehouse contrast and D14 interface/accessibility, D15.2 tooling and D16 integration remain required exactly as listed in the master plan.

Do not restore the five cleared civic buildings or retired residences to supply D09. A representative interior requires a separately scoped authoring decision. Do not infer performance thresholds from CI or introduce a new renderer. Art, lighting, mix and first-time comprehension need actual review. Keep technical and art acceptance distinct on one named Windows candidate.

## Owner decisions at entry

- Accept D01 encounter cards, fairness boundaries and measured budgets after AF01/AF02 proof.
- Approve original creature identity/art references and the representative interior scope when their packages are ready.
- Decide any proposed departure from the unarmed premise, station safety, solo-first order or current world footprint explicitly.

Preparation may continue while upstream evidence is collected. No AF03 acceptance or downstream phase entry is implied by this document.

## First implementation PR — DREAD FOUNDATION

**Draft only, December 15, 2026. Keyword: `AF03 DREAD — Threat Foundation & Encounter Diagnostics`.**

Owner direction: freeze further discretionary improvements to movement, cooking, inventory, crafting, safehouse, economy, extraction and other existing systems. Fix proven blockers only. The next production investment is horror. This draft prepares D01 + D15.1 and D02 + D03 as one bounded first batch; it is not authorization to implement before entry gates.

### Closeout handoff

- [x] Standalone movement [#81](https://github.com/keepithandy/Ashfall/pull/81) passed all automated ANCHOR gates.
- [x] Combined movement/cooking head `0003a6f1c1f7af1c9fd66b50e3dfa8405e34687a` in [#85](https://github.com/keepithandy/Ashfall/pull/85) passed A01–A05 on [CI attempt 2](https://github.com/keepithandy/Ashfall/actions/runs/49671769212). Verified 70/70 movement, 688/688 physics, 3,170 ledger checks, 686 crafting/source checks, both extraction routes, campaign cooking and rendered cooking evidence marker.
- [x] [Integrated Windows debug candidate](https://github.com/keepithandy/Ashfall/actions/runs/49671769212/artifacts/16944360974) exported; ZIP SHA256 `451812ba3aa005f4009c0d0ab57e8aa082dcfda2b0e7610edc42dc9fe90863f4`. [Rendered evidence artifact](https://github.com/keepithandy/Ashfall/actions/runs/49671769212/artifacts/16943920296) exists. No claim of independent screenshot inspection or Windows launch.
- [ ] Complete remaining human movement/cooking/listening, E04/E05 and R13 acceptance using the existing observer packet. Merge #81 and #85; confirm no other outstanding implementation PRs and verify final main. The DREAD draft is a planning-only exception, not a third implementation backlog.
- [ ] Reconcile this draft against accepted main, record revision/package/profile and measured baseline before modifying threat behavior.

### Internal delivery sequence

| Work | Deliverable | Evidence required |
| --- | --- | --- |
| D01 — Encounter contract | Three cards: cautious traversal, audible distraction, pursuit and obscured retreat. Quiet negative control; station boundary; escape options; readable but unexplained danger. | Review allowed stimulus/knowledge, fail conditions, actual baseline measurements and performance budget; no arbitrary constants declared accepted. |
| D15.1 — Diagnostics | Bounded developer-only transition and stimulus records, deterministic input replay and query counts; explicit disabled-by-default normal-export path. | Same input produces same trace; missing or truncated fixtures reported; no overlay or debug behavior in normal package. |
| D02 — Threat cognition | Separate last-seen and last-heard evidence with expiration; reject invalid or cosmetic events and preserve search/return and attack telegraph. | Clear/occluded sight, hiding, stale evidence, missed attacks, silence and equal-distance paired controls. |
| D03 — Physical pursuit | Refine existing patrol/investigate/chase navigation, obstruction and stuck recovery on current terrain; preserve fair escape and station exclusion. | Real terrain and obstacle probes; bounded recovery; no teleport, impossible contact or knowledge from rejected evidence. |

### Code boundaries

Use existing `scripts/levels/crossroads_threat_brain.gd` (brain and modes), `crossroads_threat.gd` (sight/hearing, route and physics), `crossroads_threat_portal.gd` (portal routing), and the stimulus adapter in `crossroads_expedition.gd`. Extend `tests/smoke_crossroads_threat.gd` and existing live physics coverage; ensure new reviewed tests enter the strict inventory. Keep stimulus knowledge independent from listener-side audio processing. Preserve the current threat model and sound baseline until D04/D05. No new monster, world expansion, combat system, tutorial overlay or changes to persistent stock, recipe or extraction settlement rules.

### Exit gate

A single named accepted candidate must demonstrate three distinct reproducible encounters and quiet control, correct brain knowledge boundaries, credible pursuit and escape, no regression to earlier gameplay contracts, bounded cost, and independent human tension/fairness review. Report observed failure cases; do not treat deterministic tests as proof of fear. D04 identity and D05 acoustic horror are the next production work only after this batch meets its gate. Engineering subtasks are internal; one owner-facing keyword is sufficient.

## D01 / D15.1 — Approved preparation and source audit

Owner approved the DREAD foundation keyword on December 15, 2026. The first production batch is authorized in scope, with actual behavior changes still gated on the accepted upstream revision. The following encounter contracts and diagnostic requirements are prepared against integrated closeout head `0003a6f1c1f7af1c9fd66b50e3dfa8405e34687a`; no measured threat trace or player outcome is claimed.

### Encounter contracts

| Scenario | Setup and permitted evidence | Pass boundary | Failure evidence |
| --- | --- | --- | --- |
| D01-A — Quiet crossing | Current outdoor route, existing patrol, normal lighting; paired standing walk/crouch, equal initial geometry and seed. Quiet control has neither eligible noise nor sight. | Threat stays in patrol/return without evidence; eligible contact builds existing exposure; a player can use terrain and restraint rather than a compulsory scripted chase. | Knowledge from hidden position, cosmetic sound or silent control; unavoidable detection without qualifying contact. |
| D01-B — Noise investigation | Same start and obstacle geometry; emit one eligible existing distraction; compare clear and occluded, in-range and out-of-range cases. Hold player behind actual cover. | Accepted sound changes investigation location, never manufactures sight; rejected event leaves evidence and target unchanged. Investigation/search eventually resolve unless fresh eligible evidence occurs. | Unbounded refresh from duplicate noise, blind pursuit, damage through cover, or a search target following the hidden player. |
| D01-C — Contact and escape | Existing clear route with real terrain occluder; acquire sight, break it, change direction behind cover, retreat toward an existing exit. Paired test supplies no new valid sound. | Chase follows visible player or bounded recorded evidence; loss leads to search then return; windup can be evaded; physical movement never crosses protected station boundary. | Knowledge of unobserved movement, instant hit, indefinite pursuit without evidence, clipping, teleport, protected-boundary entry or an escape route that becomes mechanically impossible. |

These are engineering scenarios, not instructions shown to players. The uncoached E04 encounter remains separate; collect actual player language about uncertainty, fairness and fear. Select exact route coordinates only after probing current terrain and recording the accepted map revision.

### Baseline findings to reproduce before editing

| Source seam | Observed source behavior | D02/D03 investigation |
| --- | --- | --- |
| `crossroads_threat_brain.gd::hear` | During pursuit after sight loss, sound writes `last_seen` as well as target. | Separate modality evidence and age; reproduce this coupling and test that auditory updates never rewrite visual evidence. |
| `tick` / `_enter` | Sight exposure gates acquisition; loss and search use timers. Nearby repeated sound refines investigation; other sound can enter investigation again. | Measure refresh/expiry and duplicate handling against quiet controls; do not assume the current timing is unfair without data. |
| `crossroads_threat.gd::hear` | Rejects inactive/out-of-bounds/range events and uses a single obstruction ray and attenuation; accepts a position and radius without typed identity. | Inventory callers; explicit finite input validation, source/event identity and rejection reason. Preserve equal-distance clear/blocked comparisons. |
| `can_see` / `_steer` | Sight uses distance/dot candidate and actual collision ray; steering tests up to seven candidate directions with three clearance rays each. | Count actual queries and time, including short-circuiting; compare obstacle, hill and retreat probes. The theoretical 21 steering rays is not a measured frame cost. |
| `crossroads_expedition.gd` | Player and environment signals, direct interaction calls and distraction impact feed hearing. | Classify each producer as gameplay or cosmetic, trace accepted/rejected events. Cooking audio and UI cues must remain cosmetic. |
| `smoke_crossroads_threat.gd` | Existing fixture checks hearing, sight, windup, loss, portal routing and physical movement using a test floor/wall. | Preserve these assertions; add assembled current-terrain coverage and deterministic trace checks. Existing ANCHOR does not invoke this particular fixture; environment-foundation dispatch does. Do not infer a current threat fixture pass from green ANCHOR alone. |

### Trace contract (proposal, not a runtime format yet)

Record a schema version, candidate revision, scenario ID, run seed and fixed-step tick. Each event has a monotonic sequence, source kind/ID, stimulus modality, source position, eligibility and rejection reason; state records include previous/new mode, selected target and its modality, seen/heard ages and route outcome. Quantize positions for replay comparison, report actual ray/shape query counts and elapsed measurement separately; timing noise is not a deterministic-state mismatch. No account names, profile contents or player identifiers. Start with a proposed cap of 4,096 records per scenario, explicit overflow count and fail on missing/truncated required replay evidence; review the cap after measuring. Diagnostics must be disabled in normal gameplay/export and may not modify the threat decision itself.

**Required first runtime evidence:** pinned Godot 4.7.2, accepted main and package identity, same input sequence replayed twice, real geometry plus quiet negative control, existing threat fixture pass, p50/p95/p99 and worst query counts and tick cost on named hardware. Propose budget from measurements before changing threat tuning. No invented measurements or new tuning constants. D02/D03 follow this baseline.

**Status:** D01 scenario contracts and D15.1 trace design prepared; runtime baseline and behavior implementation pending upstream human acceptance and merge. No existing gameplay systems reopened.

## D01 — Threat Baseline & Encounter Verification (approved)

Roadmap authority remains root ROADMAP.md and its linked historical D01/D15.1, D02/D03 and G01–G16 specifications. The root field card stays AF00–AF02 CLOSEOUT until actual acceptance. No new roadmap or parallel production sequence.

Test-only preparation extends the existing threat smoke with reproducible quiet, distraction and retreat brain controls, a characterization of the existing auditory write to visual memory, and 85 timing samples from the existing physical floor/wall controller fixture. The ANCHOR A04 mechanical gate now requires this fixture and all three control receipts. The threat brain, physical controller and portal source blobs were confirmed identical between this draft's parent and integrated closeout head `0003a6f`. The draft is still based on pre-closeout main, so CI on it is preliminary, not accepted integrated evidence. No gameplay, tuning, save, renderer or world changes. The timings are synthetic fixture observations, not actual map costs or target hardware budgets; no query instrumentation is introduced before D15.1.

D01 cannot close until #81/#85 merge, upstream E04/E05/R13 human acceptance and final main verification, actual current-terrain scenario and quiet-route observations, candidate/profile/settings/seed/hardware receipt and measured budget review. Re-run the fixture on that revision; do not advance D15.1 runtime instrumentation or D02/D03 changes beforehand.

### D01 combined preflight

The preparation branch incorporates the exact green #85 combined head `0003a6f1c1f7af1c9fd66b50e3dfa8405e34687a` as a parent, preserving the D01 tests, prior reviewed test sets and rendered cooking gate. This avoids baselining obsolete movement code. It is draft-only preflight, not accepted main or a human acceptance claim. No threat behavior, tuning, unrelated feature work or change to the root roadmap sequence. Both upstream PRs and human acceptance remain required; reconcile against accepted main and re-run before D01 closes.

## D15.1 — Diagnostics foundation (owner approved)

D01 preliminary standalone run [49682524968](https://github.com/keepithandy/Ashfall/actions/runs/49682524968) produced 62/62 fixture assertions, three repeatable synthetic brain controls, and confirmed the auditory overwrite of visual memory. The 85 synthetic controller ticks on Intel Xeon 6975P-C measured p50 110 us, p95 163 us, p99/worst 563 us. These are not accepted map/hardware budgets. A04 nevertheless failed: 17 leaked objects and six resources still in use, including threat audio streams/playback. The fixture now explicitly stops audio and drains the server before and after freeing its nodes; strict error/leak checks remain in force.

Preparation for D15.1 records actual fixture inputs and replays their serialized representation against a fresh existing brain. Test-only ordered state records include input, previous mode, resulting state and damage, with schema version, scenario and seed (fixed deterministic fixture; no RNG). Capacity is bounded at 4,096; missing, incomplete, overflow and unknown operations fail explicitly. The three controls must reproduce D01 final states; A04 requires three replay receipts and negative controls. No production script loads this test helper. Live source IDs, eligibility/obstruction, modality ages, route outcomes and measured query counts remain to implement after upstream/D01 acceptance; no fictitious fields or budget approval. This is preparatory tooling, not completed D15.1, and no D02/D03 behavior changes are included. ROADMAP.md remains authoritative.

## D02 — Threat intelligence (owner approved; implementation gated)

Owner approved D02. The existing roadmap dependencies are unchanged: D01 actual baseline and D15.1 live diagnostics must be verified on the accepted upstream build before changing threat behavior. At approval #81/#85 are still open; D15.1 exact-head A01/A03 passed and A04 is in progress. The following source-reviewed contract prepares the next changes without adding a new production sequence.

### Knowledge and transition contract

Keep PATROL, INVESTIGATE, PURSUE, SEARCH and RETURN and existing attack windup, reach, damage and cooldown. Distinguish **perception**, **stored evidence**, **chosen target**, and **physical route waypoint**. A target or waypoint is not an observation.

- Sight owns a valid/position/age/sequence record, updated only by eligible unobstructed visual acquisition or sustained contact. Hearing owns a separate record updated only by eligible gameplay stimuli. Reset clears both records; no valid evidence is implied by spawn coordinates.
- Use simulation time, not wall clock, for evidence ages; reject nonfinite positions/time/radius and events from inactive or invalid sources before mutating knowledge. Keep deterministic tie-breaking. Record accepted/rejected reason and source identity. Duplicate event identities must not increment counters or refresh ages; genuinely separate footsteps may be eligible.
- Current source reproduces the defect: `hear` writes `last_seen` after contact loss. D02 must prevent this, allow newer valid hearing to select a bounded investigation/search target without manufacturing sight, and give current eligible sight precedence. Hidden stationary or moving positions without evidence never enter memory or target choice.
- Use the existing 2.2-second sight-loss and 8-second search boundaries and 14-second investigation ceiling as provisional comparison points, not newly accepted tuning. Define explicit expiry with D01 measurements; ensure a quiet sequence returns to patrol, including when a destination cannot be reached. Distinguish fresh eligible evidence from repeated processing of one record. Never reset loss/search time merely because the same record is selected again.
- Attack remains dependent on current physical sight, range and vertical eligibility, not remembered coordinates or audible evidence. A missed windup must not damage the player. D03 owns physical pursuit/route improvements; D02 owns bounded evidence-driven target choice and a clear handoff when a target is exhausted or unreachable.

### Current gameplay stimulus inventory

| Source seam | Existing behavior | Required D02 treatment |
| --- | --- | --- |
| `player.noise_made` and `EnvironmentalAudio.field_noise` → `_on_field_noise` | Both signals share a position/radius handler, gated on ready, active expedition and no open view. | Trace actual emitters, classify eligible footsteps and authored gameplay noise by stable source ID; distinguish an audio playback event from a gameplay event. Do not assume all environmental sound is eligible. |
| Police non-switch fixture and opening/closing door | Direct hearing call, 4 m; blocked/moving outcomes excluded by existing branch conditions. | Keep physical success eligibility; identify actual fixture/door and location. No artificial repeat on UI notification. |
| Drawer/cabinet operations | Direct 6 m call on accepted interaction; source menu may replay audible drawer cue. | Only successful physical action may create stimulus; repeated presentation cue does not create another event. |
| Searchable source interaction | Case radius from brain constant; source position, ledger-inspection branch. | Verify active run and actual source action; separate repeated inspection from distinct physical opening. Preserve ledger ownership. |
| Distraction impact | Direct 20 m call at impact. | Stable event identity for actual impact; finite in-bounds location, attenuation and deduplication. |
| Switches, blocked feedback, interface, cooking, threat foley | No corresponding direct hearing call in the reviewed branches. | Keep cosmetic/presentation sounds out of knowledge; verify no indirect adapter route with negative controls. |

### D02 regression obligations

Extend the existing threat fixture and live diagnostic seam, not a second AI controller. Keep all existing assertions and the D15.1 bounded replay gate. Change the D01 audio-overwrite characterization to an asserted absence of the defect **when the production fix lands**, retaining the historical baseline receipt.

| Case | Required observation |
| --- | --- |
| Quiet hidden movement vs stationary control | Identical eligible knowledge and target decisions at equal inputs; no visual-memory update, pursuit acquisition or attack. |
| Clear sight then valid sound behind cover | Last-seen value/age unchanged by sound; last-heard position and independent age update; no fabricated sight or damage. |
| Reacquire after sound | Fresh sight owns target, sound record remains separate until expiry. |
| No new evidence through loss/search/return | Bounded transition timeline and explicit invalidation; search does not read hidden coordinates. |
| Clear/blocked equal distance and outside radius | Only qualifying sound alters knowledge; reject reasons and query counts observable. |
| Duplicate, invalid, out-of-bounds, inactive and cosmetic stimulus | State, evidence age, target, timers and accepted counters unchanged; invalid payload rejected before ray query where applicable. |
| Windup + break cover or leave range | No damage; missed-attack cooldown and later valid strike retained. |
| Unreachable remembered target | Evidence expires or route failure is handed back for bounded search/return; no teleport. Physical obstacle matrix remains D03. |
| Stop/restart expedition | Fresh empty evidence and no stale source identities or active attack state. |

Do not expand stealth equipment, threat roster, combat, movement, loot, recipes, world or save schema. The implementation must use the current brain/controller/expedition adapter and diagnostics. Exact expiry budgets and source-event schema are provisional until measured on accepted main. No D02 source behavior was changed by this approval record; no runtime pass or phase exit is claimed.

## D02 — Threat intelligence implementation candidate

Owner explicitly approved implementation after the D01/D15.1 automated preflight was green (all A01–A05, 74/74 threat checks on `2a14660`, [run 49685471448](https://github.com/keepithandy/Ashfall/actions/runs/49685471448)). The approved code is staged in **draft PR #86**, based on the integrated #85 candidate, not merged or accepted. This is an explicit draft-only implementation step while the root ROADMAP.md upstream human/merge gates remain open; it does not advance the active main field card or waive any D01/D15.1/D02 acceptance.

- Existing threat brain now tracks separate valid visual/auditory records, simulation-time ages and target modality. Sight refreshes only on eligible acquisition/contact. Sound can guide a lost pursuit without rewriting last sight or resetting its loss timer. Latest eligible evidence wins (visual on ties), and current sight takes precedence. No target read from hidden player motion. Return clears evidence; reset clears attack state.
- Provisional memory lifetimes are derived from the existing loss/search and investigation/search windows (2.2+8 and 14+8 seconds). Existing sensing distances, exposure thresholds, damage, attack timing, movement speeds, navigation and map unchanged. Distinct noises can refine an investigation without restarting its 14-second ceiling.
- Campaign gameplay producers now use explicitly classified landing, footstep, door, fixture, drawer, case and distraction events with monotonic per-controller identity and a source label. Repeated inspection of an already searched case does not synthesize another opening sound. Controller rejects invalid source, stale identity, invalid payload, bounds and range/occlusion before accepting evidence. Existing standalone fixture API remains compatible. UI, cooking and cosmetic playback remain separate from these producers.
- D15.1 companion code adds explicit editor/debug-only controller diagnostic opt-in; bounded 4,096 records, overflow count, hearing decisions and actual controller ray counts, mode, evidence age, target, selected route and measured tick duration. It does not count shape queries, listener-side acoustic queries or provide complete actual-terrain replay yet. No gameplay overlay or normal-export enable path. The earlier test-only serialized replay remains mandatory.
- Extend existing strict threat smoke to assert the former visual-memory overwrite is absent, evidence expires, hidden movement cannot redirect target, sight reacquisition supersedes sound, new runs clear memory, duplicates/cosmetic/invalid/bounds/inactive stimuli are rejected, and live controller trace receipts are present. All prior assertions retained; test fingerprint updated.

**Not accepted:** fresh exact-head CI, actual assembled-terrain encounter and full query/budget baselines, manual Windows acceptance, merges #81/#85, accepted-main reconciliation and human fairness review. D03 physical pursuit is not started. No unrelated system changes or new roadmap.

## D03 — Physical pursuit & navigation / sensory simulation (approved candidate)

Owner approved the D03 implementation pass on December 15. The root ROADMAP.md remains authoritative; its linked historical D03 names **sensory simulation**, with physical pursuit/navigation under the D02/D03 first batch and G03 gate. This increment covers both seams rather than substituting a new roadmap or dropping the sensory work. D02 run [49689492913](https://github.com/keepithandy/Ashfall/actions/runs/49689492913) had A01/A03 green and A04 in progress at staging. D03 is a draft implementation, not proof that D02 or the upstream gates have closed.

- Keep the current patrol footprint, speeds, attack rules, single enemy and physical capsule. Bound intended horizontal movement at the existing territory edges, accounting for capsule radius; never teleport or invent inward velocity. The station center at z=181 is outside the existing z<=118 footprint. The western creek bridge also lies outside the current x bounds; do not expand territory merely to exercise a gate.
- Replace duplicate travel-only stall timers with a directed-progress watchdog. A 0.15 m improvement resets its 1.25-second provisional window; two unsuccessful windows alternate steering side and relinquish exhausted, non-visible evidence routes through the existing brain's RETURN state. Current sight cannot be discarded by a route-failure callback. Patrol/return recovery and lateral detours remain to be reviewed on the full route matrix; this is not a complete navmesh or proof that no stall remains.
- Carry the existing stride surface classification into the typed gameplay event trace, with radius as the existing strength proxy and simulation-time stamp; use unspecified for producers without a reliable material observation. No fabricated material-dependent attenuation/tuning. Count actual explicit controller step shape queries as well as perception/steering rays; theoretical ceilings 4 and 23 respectively exclude internal movement and listener-acoustic queries. Preserve editor-only opt-in and existing bounded records.
- Extend strict threat smoke with edge arithmetic, evidence-route retry, active-sight and material/query controls. Extend existing assembled Crossroads physics fixture with a real road-patrol probe (120 ticks, travel, grounding, maximum step, query counts, no remote harm, station-noise rejection); require receipts in A04. The added real patrol is not all three D01 encounters, and the arithmetic watchdog control is not an obstacle walkthrough. Keep every prior assertion and reviewed test fingerprint. Use real-time audio drain when disposing the now-active world threat.

**Remaining acceptance:** fresh exact-head CI, actual quiet/distraction/retreat pairs including crouch/sprint and surface/settings controls, terrain obstacle/slope/woodland/bridge approach matrix within declared footprint, complete query measurements and accepted hardware budgets, Windows listening and fair escape review, upstream merges and accepted-main reconciliation. D04/D05 remain future production work; no unrelated movement, economy, world, art or save changes. No runtime result is claimed by this commit.

## D04 — Creature identity, appearance & animation (approved draft)

Owner approved D04. The adopted roadmap's D04/G04 requires an original identity, production rig/textures, movement set, footfall synchronization and actual player-view review. This increment stages a procedural art and articulation candidate; it is not a claim of finished production character art or accepted D02/D03. The root ROADMAP.md remains unchanged. D02 A01–A04 passed on [49689492913](https://github.com/keepithandy/Ashfall/actions/runs/49689492913); D03 [49691092186](https://github.com/keepithandy/Ashfall/actions/runs/49691092186) was still in progress at staging.

### Original identity reference brief

| View / element | Direction |
| --- | --- |
| Front | Tall human-scale, heavy olive-grey work coat, recessed cloth-covered face under a repaired hood; no glowing eyes or conspicuous monster ornament. |
| Side | Slightly pitched torso, raised collar, heavy boots, articulated arms; posture changes with movement and windup, not a new collision body. |
| Rear / silhouette | Asymmetric shoulder repair, back seam and uneven coat hem; recognizable outline under subdued light. |
| Materials | Muted olive cloth, charcoal trousers and worn dark leather; shared original deterministic woven-fabric texture generated in the model. |
| Rights / origin | Existing project-authored procedural geometry and new repository-authored mesh, texture and pose code only; no downloaded assets, external character references or licensed animation clips introduced. |

### Implementation and receipts

- Extend the existing rigid-part hierarchy with ankle joints and two-link sagittal leg poses. Visual support phase derives from actual controller displacement and the same 0.88 m contact cadence already used by footsteps. The supporting foot counter-travels in the modeled plane, while the other swings; soles remain level in that plane. Eased locomotion weight handles starts/stops. This is not full terrain-adaptive IK, a skinned production rig or proof of no skating while turning.
- Separate visual idle, walk, pursuit, search, windup and recovery; use existing brain attack progress and actual heading change. Missed attack has a short visual recovery only. No changes to attack damage, reach, cooldown, collision, speed, target selection, noise radii or economy. Restart resets visual pose.
- Add strict articulation, texture, symmetry/identity, contact phase, support displacement/sole angle, pursuit/search and attack/recovery controls to existing threat smoke. A04 additionally runs the real Compatibility renderer for four isolated player-height stills: front identity, side walk, flashlight windup and recovery. Retain all earlier checks, manifests and cooking receipts.
- Pose stills are an engineering reference sheet candidate; independent review and motion clips on actual Crossroads slopes, turns, visibility and player viewpoint still required. Production skinning/deformation, higher-fidelity material/art refinement and motion acceptance remain open. No audio redesign in D04; D05 remains next after the first batch's verification.

**Acceptance:** exact-head CI and actual images must be checked; no visual or runtime success is claimed before evidence. Prior AF00–AF02 human closeout, D01–D03 complete encounter/navigation/budget review, accepted-main reconciliation and G04 owner art approval remain required. One existing threat only, no new art/feature work elsewhere.

## D05 — Acoustic horror (owner-directed draft)

Owner deferred D04.1 and all Blender work. Retain the procedural D04 character and its existing tests; do not start a production mesh/rig pass. D04 visual and motion acceptance remains outstanding rather than falsely passed. Proceed directly to D05, within the adopted DREAD roadmap.

Verified prior D02 run [49689492913](https://github.com/keepithandy/Ashfall/actions/runs/49689492913) all A01–A05 green. D03 A04 passed: 198/198 threat checks, actual assembled road patrol 4.034 m in 120 ticks, 116 grounded ticks, max horizontal step 0.0350 m, 360 controller rays and 115 step shape queries, zero dropped traces and no damage to remote player. This is a quiet patrol receipt, not the complete terrain/escape matrix. D04 CI was still in progress at D05 staging.

- Reuse existing tracked and credited AF01 surface contacts for the creature: grass, gravel, concrete, wood, metal and shallow water. Soil/grass and asphalt/concrete are explicit proxies. Classification uses the existing outdoor route estimate at the creature's actual position; unknown surfaces retain the existing fallback. No imported assets, new asset licenses, or Blender changes. See assets/audio/field_foley/CREDITS.txt for sources and release review caveats.
- Keep positional audio attached to the creature, travel-based step timing, sparse breath/grunts, and existing three-ray listener obstruction. Rebalance contact layers conservatively, restrict initiation by distance, stop vocal playback when stationary, outside range or winding up, and blend a subtle listener-room reverb on the existing threat obstruction bus. Preserve production mix/Master settings and existing creek/wind ambience; do not dynamically duck ambience or reveal hidden knowledge via a global alert. Actual masking and intelligibility require audition, not just parameter checks.
- Add a text alternative to the existing imminent attack warning only while actual attack windup is pending during an active expedition. Injury feedback retains priority; no distant threat indicator or flashing effect. Sound playback remains independent of perception, movement and damage authority.
- Extend the existing acoustics fixture with tracked surface bank selection, soft/hard and pursuit gains, sparse vocal eligibility, existing creek baseline, actual bus wet/dry transitions, nearby/distant contact and cleanup controls. Strict A04 requires D05 receipt; original tests and D04 capture requirements remain intact.

**Not accepted:** exact-head CI, audible calibration and no-pack Windows headphone/speaker listening, creek masking and actual indoor/outdoor comparisons, warning readability with muted/reduced-flash settings, D04 art review and remaining upstream human/merge gates. Current enemy territory does not include the western bridge, so no claim of a creature crossing it. No D06 psychological-horror system, new enemies, map changes, or Blender work. Keep ROADMAP.md unchanged.

## D06 — Psychological horror & environmental tension (approved candidate)

The approved D06 work implements the existing roadmap's local ambient library, cooldowns and explicit cosmetic classification. Source audit found that the previous night system searched six retired residential names; on the cleared current scene it could silently install zero emitters. D06 removes those legacy references. The current NorthBusStop shelter roof and timber structure and VillageMeetingGreen bench provide three bounded source anchors after construction; missing props produce no phantom cues. No retired buildings restored.

- Original procedural metal rattle and timber flex prototypes, localized in 3D on the existing WorldAmbience bus. No external assets, voices, jumpscares or forced encounter. Range 6–24 m, volume -32 to -27 dB, small pitch variation, one active voice, initial wait 18–34 seconds, 28–72 second quiet intervals and 100-second site cooldown (provisional design parameters pending listening). A 25% skip opportunity and independently randomized seed preserve silence and variation; repeatable explicit seeds are test-only. Missing/out-of-range sources are retried quietly. Different site/material preferred when eligible.
- Explicit cosmetic classification; no gameplay noise signal, AI calls, fake warning, camera effect, condition change or threat-based ducking. Suppress during indoor/recovery/modal control loss, stop active voice and preserve quiet time before resuming. No coupling to threat-enabled state or difficulty. Existing movement, D02/D03 evidence, D05 audio and warning rules unchanged.
- Strict A04 retains all previous gates, adds seeded schedule/repeat/different-seed, range/quiet/cooldown, idempotence/missing source and cleanup checks; actual assembled Crossroads probe checks all three live anchors with threat disabled and unchanged enemy knowledge. This is a controlled anchor probe, not a full human route or proof of perceived fear.

D02–D04 CI previously passed. D05 run [49693388454](https://github.com/keepithandy/Ashfall/actions/runs/49693388454) A01/A03/A04 passed, A05 in progress at staging. D06 fresh exact-head CI, actual normal-volume listening and threat-disabled versus enabled quiet-route review, earlier manual gates and upstream merges remain required. D04.1/Blender remains deferred, D07 not started. No ROADMAP.md change.


## D07 — Environmental storytelling (owner-approved draft, December 17)

| Existing location | Physical clue | Intended inference (author notes, not shown to player) |
| --- | --- | --- |
| North bus shelter / last waiting passenger | Driver's departure sheet mounted beside the existing waiting bag and discarded ticket | An ordinary missed departure became an unexplained abandonment. |
| Village meeting green / existing west bench | Folded roll-call slip mounted on the backrest | Residents tried to account for each other; the count became unreliable. |

Two small authored documents, attached to surviving props, use the existing ray and closeable lore reading surface. They are optional, cosmetic, read-only and revisitable. No inventory item, new objective, restored structure, progression flag, ambient event, creature change, threat stimulus or new persistent data. Printed headings are physically attached, not floating markers; the full text is available only on deliberate examination. The registry fixture checks real short-range rays, exact displayed text, rejection beyond interaction distance and unchanged stock, sources, objective, phase and gameplay hearing. Strict A03 requires its receipt. Human discovery, readability in current night lighting and inference without coaching remain outstanding; no D07 acceptance inferred. D06.1 corrective CI and upstream AF00–AF02 human/performance gates still apply. D08 not started.


## D08 — Darkness and visibility (owner-approved draft, December 17)

Retain the current restrained moonlight (0.18 directional, 0.035 ambient), existing sky and 15 m physical flashlight. Startup already checks this lighting profile and captures actual reception with flashlight. No unreviewed global brightness change, new lights, graphics-option migration, renderer migration, GPU readback or per-light scan.

- Gameplay exposure is an explicitly authored approximation: 0.90 at the existing main-road center and within 5 m, smoothly falling to 0.65 at 24 m from the centerline. This is a road-to-verge proxy, not a claim of physically measured vegetation cover or interior luminance. At the default standing/crouched ranges of 24/13 m, open-night reach is 21.6/11.7 m and dark-verge reach is 15.6/8.45 m. Constants are provisional; human comparison and target hardware acceptance remain open.
- Existing flashlight can reveal the player only when on and aimed at the threat within the actual spotlight cone and distance. It restores the existing maximum exposure of 1.0; it never increases the original stance range. Existing close sight, forward cone, physical line of sight, attack authority and memory expiry remain intact. No extra perception ray; the existing obstruction test still decides sight. This models visible beam exposure conservatively, not reflected illumination.
- Screen brightness, grass LOD, reduced-flash and other presentation options are not inputs. No new gamma setting or changes to save schema. Diagnostics record exposure beside the existing tick receipt.
- Strict A04 adds paired fixture controls (equal distance, dark/clear, flashlight away/on/out of range, wall, near sight, invalid input and bounded range), plus current scene road/verge values and actual flashlight range. Keep all prior gates. Need actual uncoached outdoor comparison, independent night/torch screenshot and calibrated monitor review, actual terrain/cover evidence and target hardware timing before acceptance. D09 not started.


## D09 — Indoor horror (owner-approved draft, December 17)

Prior D08 exact-head ANCHOR and woodland acceptance passed on `7d4ce41`. This increment creates `dev/reviews/threat/dread_interior_fixture.tscn`, a deliberately isolated rural watch-room authoring fixture. It is not instantiated by Crossroads and does not restore any cleared building or expand threat territory.

- A 6 x 6 m enclosed room, 1.6 m hinged front opening, offset 1.6 m rear escape opening, boarded window, offset internal cover and restrained moonlight. Physical walls, roof, door and board share actual collision. Existing Movement V2.1 player and 15 m flashlight are reused. Run the scene independently with F6; E toggles the front door near it, F toggles the existing light. The manual scene is a geometry/lighting walkthrough; the automated fixture adds the actual threat.
- Existing single-entry threat portal remains authoritative for the front approach; alternate rear exit is a player retreat, not a new AI routing promise. Closing the front cannot permanently trap the player. Do not infer multiple-door pursuit navigation or production architectural approval.
- A04 headless threat fixture requires actual player traversal of both doors in both directions, interior/outdoor classification, paired open/closed physical sight and three-ray acoustic obstruction, pursuit acquisition, attack cancellation/contact loss through the closed leaf, bounded existing portal guidance and listener-room reset. The test uses controlled encounter placement after traversal, not an unscripted chase or Windows auditory evidence. No persistence, economy, world restoration, AI roster or renderer change.
- AF05 authoring contract: preserve both 1.6 m clear doorways, collision/visual agreement, no unmarked blocked retreat, grounded floor, boarded window exclusion, existing threat front portal semantics and listener room classification. Future live integration requires an approved footprint, real room/door/retreat and human fairness/lighting/listening tests. D09 fresh exact-head CI and Windows acceptance pending; D10 not started.


## D10 — Player vulnerability (owner-approved draft, December 17)

Read existing RETURN condition, carried mass, exhaustion and equipment state. Prepared healthy characters retain original stamina regeneration. Low energy/hydration reduce recovery by at most 15%; injury by at most 20%; combined recovery has a 70% floor. No additional walk/sprint speed penalty, jump restriction, damage multiplier, permanent injury or new stamina state. Keep original mass mobility/cost and functioning harness benefit; treatment and food/water remain authoritative in the existing ledger.

Only existing footsteps and hard landings gain up to 15% radius from carried mass, plus 5 percentage points when exhausted, bounded at 20% total. Quiet stationary players produce no new stimuli. Crouching retains its much smaller baseline radius. Doors, stones, cosmetic audio and other sources unchanged. No new queries, sound emitters, random events, persistent data, stock changes or extraction rule changes. Parameters are provisional, not accepted play balance.

Strict A03 requires the actual campaign read-only adapter under equal-seed light/heavy and prepared/depleted comparisons, paired distance hearing, isolated treatment/harness and non-active resets. Strict A04 requires real movement controller regeneration ratio and depleted walk retreat. D09 previous candidate CI remains pending at staging; all prior gates remain. Real Windows comparisons, player-ear and hardware performance review, AF02/R13 human acceptance and integrated D09/D10 fairness remain required. D11 not started.


## D11 — Dynamic horror director (owner-approved draft, December 17)

First bounded director schedules **cosmetic ambient opportunities only** using the accepted run number as deterministic seed. Existing D06 still selects actual anchors, controls voice lifetime and per-site cooldown, and can decline an opportunity. Count only a real emitted cue. Initial wait 18–34 seconds; seeded additional quiet 35–70 seconds after playback; at least 45 seconds of quiet after investigate/pursue/search. Suppressed time never accrues events. Ongoing short cues may finish only while the player remains eligible and contact-free.

Eligible authored zones are the existing northern shelter and meeting-green neighborhoods (26 m radius). Exclude all south territory at or beyond z=118, the utility-records approach band (z=-83 ±26), interiors, modals, locked control and non-active phases. These are conservative director-only bounds, not changes to gameplay threat territory or an accepted safety envelope. No geometry, spawn/teleport, AI command, fabricated stimulus, objective, loot, save schema, attack logic, visibility query or renderer change. The real threat retains independent physical perception and pursuit. No forced encounter: quiet is a valid outcome.

A04 requires 32 fixed seeds with same-seed repeat, distinct schedules, no protected opportunities, encounter and resume quiet, duplicate receipt rejection, plus actual production audio adapter / station suppression. This tests timing and invariants, not human tension or an observed full-route matrix. D09/D10 exact-head verification and Windows performance/fairness remain open. D12 may later extend run-based patrol/optional variation only after the current gates; not implemented here.


## D12 — Persistent uncertainty (owner-approved draft, December 17)

Derive independent director and environmental-audio seeds from the existing durable accepted-run counter. Reset only run-local ambient cue time, source cooldown and voice state when accepting a new expedition, retaining existing anchor and protected-zone rules. No new save field or migration. Existing interrupted-run loss remains authoritative; the next accepted run increments the counter rather than restoring an old position.

Patrol uses the same six authored waypoint indices, original first run, three existing starts and two possible traversal directions (six combinations). Direction is chosen only on new-run initialization, never in response to hidden player position. Existing physical steering, bounds, memory and attack rules unchanged. Optional D07 documents keep the same physical bodies and base text, with small run-stable marginal observations on later expeditions. No extra clue collision, inventory, required objective, loot generation or route modification.

Strict A03 adds isolated on-disk interrupted-run restart and abandonment controls, stable optional text and 32 required-case seeds. A04 adds actual audio reset/replay/different-run comparisons and 32 authored patrol initialization/cycle controls. These do not certify physical traversal of every seed or Windows fear/fairness; full seed route matrix, existing migration suite, CI and human evidence remain required. D09 A04 passed on its original candidate; D10 A03 passed; later heads still require fresh checks. D13 next; roadmap updated without unlocking AF04 or waiving AF00–AF02 closeout.


## D13 — Safehouse contrast (draft, December 17)

D12 exact-head ANCHOR and woodland passed on `09bbc6a` ([ANCHOR](https://github.com/keepithandy/Ashfall/actions/runs/50128045432), [woodland](https://github.com/keepithandy/Ashfall/actions/runs/50128045265)). Shared southern boundary retains the existing threat limit at z=118 (inclusive threat territory; protection strictly south of it). Director retains its conservative exclusion at z>=118. Reception and field board remain outside threat bounds; no new safe zone geometry, teleport, health refill or automatic settlement. A protected active run is still active, with existing supply drain and extraction rules. Preparation is available only through the existing facility authority.

Inside the protected southern area, ordinary wind and room beds fade to -60/-40 dB (provisional contrast); player foley, critical cues, acoustic blend, outside sound beds, gameplay hearing and user audio controls remain intact. HUD distinguishes southern relief from a completed recovery. Existing safehouse panel shows stored battery seconds and harness condition, without writing profile data. No new UI surface, currency or equipment mechanic.

Strict A03 verifies live reception/board positions, boundary classification, read-only preparation summary and active-run isolation. Strict A04 verifies actual threat sight/hearing rejection south of the boundary; existing E01 both-exit and settlement checks remain unchanged. These are automated controls, not a human quiet-return or no-pack listening receipt. Fresh CI, Windows auditory/visual review and upstream gates remain open. D14 next.


## D14 — Interface and accessibility (owner-approved draft, December 17)

Existing shared settings gain bounded Crossroads image brightness (100–130%, default 100%), static quiet background ambience (-6 dB on WorldAmbience, default off), and longer confirmed local messages (4.5 s instead of 2.5 s, default off). Old settings use defaults; the existing Apply/Keep and isolated settings paths remain authoritative. Brightness changes Environment display adjustment only; existing light energy, visibility exposure, collision and AI hearing are unchanged. Quiet mix does not change Master mute/volume, threat, interaction or UI trims and is not dynamic compression.

Existing non-directional contact text has a high-contrast backing and appears only on attack windup or actual injury; injury caption now remains for 2.5 seconds independent of the visual flash. Non-active phases suppress stale contact/flash. Reduced flash, reduced interface motion and muted audio retain essential feedback. No positional subtitles for ambient or hidden enemy sounds; no detection indicator. Extraction shows a text countdown from the existing timer, not an alternate settlement rule. Existing loss panel and inventory transaction messages remain authoritative.

Strict A03 requires actual field UI, mute/reduced flash, caption lifetime, brightness/exposure and static bus separation, preference restoration and no ledger/brain mutations. A04 runs the reviewed settings fixture and real renderer capture; A05 requires the new rendered receipt on each startup attempt. Existing no-pack and all DREAD gates retained. D13 exact-head verification was still running at D14 staging. No measured display calibration, low-resolution usability, actual listening or independent accessibility acceptance is claimed. D15.2 next.


## D15.2 — Tooling finalization (owner-approved draft, December 17)

Explicit editor-only opt-in: launch Godot with `ASHFALL_DREAD_DIAGNOSTICS=1` and optionally `ASHFALL_DREAD_REVISION=<git SHA>`, then accept a new expedition. Existing 4,096-record cap and dropped counter remain authoritative. F9 in field saves the completed-so-far trace to user:// (incomplete/capped receipts fail closed); start the next expedition to reset. Capture run number, observed player positions/crouch, actual controller/route/selected target positions quantized to 1 mm, state and stimulus decisions, actual query totals and measured p50/p95/p99/worst controller tick cost. A dev overlay shows last route and observed sight, never creates AI knowledge or adds physics queries. No profile content, identity or automatic network upload.

Tool script lives under excluded tools/; dynamic load is guarded by editor/debug/explicit opt-in, never enabled by normal telemetry. A05 mounts the actual exported PCK in a separate temporary Godot project and requires the production controller to be present and tool/test resources absent. This is package resource evidence, not a Windows execution of debug hotkeys.

Strict A04 records 60 actual controller ticks plus a typed sound on a synthetic physical floor, replays captured player-position/stance conditions against a fresh controller, requires matching modes, perception, damage and route decisions with 0.15 m position tolerance, reports bounded controller query counts and timing separately, rejects incomplete/overflow/drift, and archives both serialized receipts and input tape. D15.1 brain replay remains mandatory. No claim of full map input replay, total engine/occlusion query counts, target hardware budget or human acceptance. D13/D14 exact-head verification and upstream human/PERF gates remain open. D16 next.


## D16.1 — Integration and acceptance: candidate freeze / automated evidence (December 17)

Owner authorized the final integration package. No feature expansion, no acceptance waiver, no merge. D13 A04 passed on its original candidate (536/536 headless, 517/517 rendered threat checks); D14/D15.2 full candidate runs are still outstanding at this review. D16 adds short actual assembled-road probes for the six configured start/direction combinations (not six necessarily distinct spatial paths; the authored waypoint list repeats positions). Retain the earlier 120-tick quiet patrol; five more 60-tick probes check grounding, progress, bounded travel, no fabricated knowledge or damage. This is not a full terrain pursuit or 32-seed route matrix.

Harden recorder validation against incomplete/nonfinite position arrays and cross-revision comparisons; test those negatives. Add a strict downstream D16 CI job: download the five same-run receipts, require exact revision agreement, explicit mechanical/render/route/replay/export markers and verified package identity, archive SHA-256-linked automated evidence, reject a stale revision negative control. Its PASS means automated receipt reconciliation only, never Windows execution or release approval. No existing gates weakened.

**Next: D16.2** inspect exact-head A01–A05/D16 and woodland results, correct genuine defects without scope expansion, inspect packaged artifact and prepare the actual Windows handoff. **D16.3** independent playtest/performance/art evidence, G01–G16 disposition and owner decision. AF00–AF02, #81/#85, PERF and D04.1 review remain open. Final report and master roadmap update are reserved for evidence-based closeout.

### D16.2 — First defect correction

D14 A04 failed two settings assertions (run 50136080932, job 154599478972): control inventory and Reset/Apply default equality. The panel has 18 controls (including both custom resolution dimensions), not the fixture's hard-coded 17. Compare exact DEFAULTS key inventory instead. Normalize slider values to two decimal places at collection and preserve integer dimensions to avoid step-rounding drift; require exact default and edited accessibility Apply round trips. The second failure's individual differing values were not printed by the old test; this correction includes diagnostic values on failure and requires fresh CI. No gameplay changes or gate removal.

### D16.2 — Render evidence and Windows handoff

Inspected the actual D15.2 A04 artifact [17157405248](https://github.com/keepithandy/Ashfall/actions/runs/50137007083/artifacts/17157405248) (SHA-256 a45cf53e289cfe0e1176a802acdf0deb483e9f2f25cda30fd8dff5879d144e45). Its 547/547 headless and 517/517 rendered threat checks, 72/72 movement checks, 721 physics checks without failure, and two 61-record physical replays (60 ticks each, zero drops) passed; settings failed, so A05 was skipped. D16.1 A03 artifact 17155569862 independently verified revision and D07/D10/D12/D13/D14 markers. The D14 screenshot pair was not a valid brightness comparison: flashlight on in the reference and off in the adjusted frame. Preserve identical flashlight state and camera, require a positive sampled world-pixel luminance gain and retain both images on A04/A05. This is a corrective test, not new gameplay tuning; fresh CI must establish the result. Rendered creature remains recognizable but the windup/recovery distinction is subtle and human art acceptance remains open. Prepared [Windows acceptance packet](AF03_DREAD_WINDOWS_ACCEPTANCE.md) with G01–G16 and the existing upstream requirements; no human results claimed.

### D16.2 — Resolution and matched-frame follow-up

Run 50140350332 reproduced the Reset/Apply failure and printed the actual mismatched values: width 3440 and height 1440 survived Reset, while all other defaults were correct. The SpinBox text had not synchronized before apply. Explicitly synchronize numeric and text state for programmatic resolution writes; retain user-typed text application. Add immediate reset/preset and typed-dimension regression checks. On 5021972, woodland, A01/A03 and all six real-road patrol probes passed (420 total ticks, zero damage; 416 grounded ticks). A04 stopped at the matched render gate with zero sampled pixels. Downloaded exact-head artifact 17156173075 and verified SHA-256 4685bb0c29e18562502718686544e4e7a50f98db6d587057f583dfd10cbde9c8. Its reception reference contains usable luminance (45 of 51 central sample positions within the previous accepted range), so the previous zero count is not evidence of absent visible pixels. Freeze the scene simulation for both captures, log the individual matching predicates and retain the adjusted screenshot even on failure. Preserve positive-luminance and matched-view requirements. Fresh exact-head verification is necessary; no release claim.
