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
