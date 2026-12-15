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
