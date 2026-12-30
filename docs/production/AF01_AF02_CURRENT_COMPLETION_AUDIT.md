# AF01 / AF02 completion audit — current Crossroads

**Reviewed:** December 26, 2026 (Eastern)  
**Source baseline:** main [fade63d16517058c583e8a59ad5d911db6671219](https://github.com/keepithandy/Ashfall/commit/fade63d16517058c583e8a59ad5d911db6671219). This is a source and existing-evidence audit; no new Godot test, Windows package, independent playtest, audio audition, or save migration test was run for this audit.

## Decision

| Phase | Implementation evidence | Completion against existing exit criteria |
| --- | --- | --- |
| AF01 EXTRACT | Operation 01, both exit interactions, retry and settlement are present in the documented current loop. The December 26 survival notes report two automated walks with the hostile disabled, each interrupting and retrying extraction and receiving one payout. | **Not accepted.** The E04 independent first-time, normal-threat Windows attempt and independent listening are not recorded in the reviewed evidence; E05 correction and independent retest follow observed issues. Current negative cases and durable behavior also need candidate evidence. |
| AF02 RETURN | Source defines the inventory, extraction state, recipe ingredients and outputs; current instructions describe cooking, water and battery use. The repository contains recovery, crafting and live-station regression fixtures. | **Not accepted.** R13 needs two actual expeditions across restart, preparation and intentional loss with reconciled inventory, credits and history. Source definitions and standalone tests do not establish live reachability or persistence on this candidate. |

“Not recorded” describes the evidence reviewed here, not a claim that the owner has never played or tested the game. Historical green runs and tests present in source are not a fresh pass at this SHA.

## What changed since the earlier roadmap

- [README](../../README.md) and [December 26 survival notes](../ASHFALL_SURVIVAL_UPDATE.md) describe a South Road start, survival and flashlight drain before assignment acceptance, the refitted station, and rest at the hotplate. Validate condition, charge and loadout continuity through acceptance and the updated kitchen during the next candidate test.
- The [old E01 route record](AF01_E01_ROUTE.md) begins at reception and describes entry into a utility building. The current README describes an **outdoor** records case north of the former repair site. Do not use the old route narrative or its distance as the current route.
- [Current terrain profile](../../scripts/terrain/crossroads_profile.gd) has empty active HOMES and RESIDENTIAL_TERRACES; older homes are retained as legacy metadata. [Current live-registry fixture](../../tests/smoke_anchor_live_registry.gd) checks no retired homes, outdoor civic anchors and six cases. The [Blue Sill hillside report](../CROSSROADS_HILLSIDE_PLAYTEST.md) is a useful historical design reference, not proof that its house or route is present now.
- The older [R12 source ledger](AF02_R12_CURRENT_SOURCES.md) is a December 15 snapshot. Defined minimum stock and recipes in [expedition state](../../scripts/levels/crossroads_expedition_state.gd) are source evidence, not a current in-world collection or balance pass. Recheck the live cases and station services on the selected build.

## AF01 evidence matrix

| Area | Evidence found | Outstanding on the selected candidate |
| --- | --- | --- |
| E01 route, E02 interruption | Current README describes the records, reception and field-board exits. December 26 notes report automated 884 m reception and 563 m board walks, interruption/retry and one 60-credit payment, with hostile disabled. | Reproduce both routes on the chosen build; confirm records pickup, 3-second focus, cancellation/retry, missing records, full pack, failed write and exactly-once settlement. Preserve isolated saves. |
| E03 audio, interaction and mix | Existing [audio contract](AF01_E03_AUDIO.md), E01/E02 fixtures and December 26 notes describe updated forest audio and station chimes. | Independently listen on the current Windows build, including direction, footsteps, transitions, masking, no-pack behavior and extraction cues. Old sound/room receipts are revision-specific. |
| E04 first-time play | [Observer packet](AF01_E04_PLAYTEST.md) exists and records the test as unexecuted at its writing. | Pin package and settings; observe an uncoached first-time attempt with normal threat and record outcome and feedback. No current human acceptance receipt was found in the documents reviewed. |
| E05 correction and retest | Process is defined in the observer packet. | Correct actual observed blockers or severe misunderstandings, rerun affected checks and independently retest; record if no correction is warranted. |

The E01 Windows evidence page describes a headless, automated, in-memory run: do not equate its operating system with a hands-on packaged Windows playtest.

## AF02 evidence matrix

| Area | Evidence found | Outstanding on the selected candidate |
| --- | --- | --- |
| R01–R05 settlement, recovery and economy | [Recovery fixture](../../tests/smoke_crossroads_progress.gd) contains accounting, second-trip, restart and failed-write cases. | Execute applicable checks for the current SHA and reconcile earned stock, credits, report, restart, intentional loss and one-time payout in actual play. |
| R06–R08 crafting, cooking and water | [Crafting fixture](../../tests/smoke_crafting_registry.gd) exists; current README describes beans, reusable pan, tap and treated water. December 26 notes report field-kitchen and crafting tests passed. | Verify live collection, accessible services, recipe inputs, cancellation, unattended cooking, retained cookware, portions and persistence. The previous “looking away cancels” wording needs checking against the current unattended-cooking behavior; distinguish closing/canceling preparation from walking away after cooking starts. |
| R09–R12 medical, equipment, station and sources | [Live-registry fixture](../../tests/smoke_anchor_live_registry.gd) checks service registrations and rays; the item catalog defines relevant materials and treatments. | Verify real-case availability, actual service access and effects, medical preparation, battery replacement and harness maintenance on the current build. Reconcile the old source ledger against current cases, not retired buildings. |
| R13 integrated return | [Observer packet](AF01_E04_PLAYTEST.md) provides an assisted follow-up protocol. | On a named Windows candidate and isolated persistent profile, perform two actual expeditions across restart, preparation and an intentional loss. Record stash, pack, credits, equipment, history and failures/cancellations. |

## Practical next pass

1. Pin the current integrated revision and clean package, use an isolated persistent profile and record settings and hardware.
2. Run targeted current-revision extraction, recovery, crafting and live-station checks; investigate failures rather than replacing evidence with earlier passes.
3. Have a first-time player complete E04 under normal threat and independently review the audio. Record any actual issue before deciding E05.
4. Complete R13 across restart and intentional loss, including food, water, medical and equipment preparation. Record exact balances and compare to the saved report.
5. Update phase status only when the evidence is reviewed. Keep creative changes, terrain implementation and player acceptance as separate work.
