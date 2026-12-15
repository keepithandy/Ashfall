# Master roadmap recovery — 15 December 2026

ROADMAP.md is the production authority. Current phase: AF01 EXTRACT, current integrated candidate verification followed by E04. AF01/AF02 human acceptance remains OPEN. This record retains technical details so the owner can use the master field card without managing individual tickets.

## Repository and PR reconciliation

Starting main: `44fbfd8d1198ed22440a3cc08c3be9f42904be10`. A fresh clone fetched all published branch refs; no existing local checkout or player save was modified. Open and recent PRs were inspected through #84. Historical PR descriptions sometimes say “do not merge” even after an owner-authorized merge; actual merged status and ancestry take precedence over that stale prose.

| PR | Verified starting status | Recovery action |
| --- | --- | --- |
| #81 Movement V2.1 | Open draft, `4f3f734` | Retain separately; physics/stairs/slopes/Windows tuning gates remain. Do not replace the accepted controller inside this recovery batch. |
| #82 Warnings/startup/registry | Open ready PR, `d6d8a77`; A01/A03/grass passed, A04 failed | Diagnosed exact A04 logs: merged food scenes were absent from the reviewed 89-scene inventory. Reviewed both scene resources, registered them, retained exact scene equality and changed the expected marker to 91. Windows rendered library passed all 91. Corrected UTF-8 descriptions. Head `b19a21d` passed A01/A03/A04/A05, grass and woodland; merged as `f6b81d565c2c737c0c434cc9125cbbb5d11cd1c5`. |
| #83 Medical | Open draft, `ecb4dd5`; old A03 failed, downstream skipped | Reconciled newer roadmap and test inventory, preserving current RETURN/source code. Expanded as one R09–R12 integration batch plus AF01 startup hardening. Exact-head CI and merge decision remain pending. |
| #84 Food | Merged | Preserve beans/meat models and cooking-lab-only integration. No FAP-03 or animation work resumed. |

R01–R08 are already merged through #80. E01–E03.5 and the woodland/creek work are existing functionality, not recreated work. The old backlog’s December 8 CI suspension is explicitly superseded by the current owner instruction. The developer guide’s E03-next direction and README’s silent-no-pack statement are corrected.

## Implemented in the integration batch

- R09: existing gauze/tape prepare the existing dressing with retained scissors; sterile dressing has bounded field use. Existing transaction and station validation retained.
- R10: owner-selected flashlight charge/battery replacement and harness repair. See [equipment contract](AF02_R10_EQUIPMENT.md). Legacy profiles start serviceable; exact receipt counts preserve strict revision, credit and stock reconciliation.
- R11: existing kitchen, washroom/medical and maintenance fixtures preserved; actual transformed campaign registration/ray/distance probes added. These do not claim a human walked the stations.
- R12: [115-ID source reconciliation](AF02_R12_CURRENT_SOURCES.md). Every current recipe and supported repair has defined deterministic inputs/tools or a production chain. Existing cases gain missing minima. All 25 unplaced catalog definitions remain preserved and nonmandatory. Negative controls remove cookware and medical tape.
- AF01: physics and route fixtures wait for full construction. This catches the fast-headless teardown race that leaked two deferred objects. The rendered startup fixture now waits for the first playable frame, rather than accepting an earlier road image. A production loading screen and input guard hide incomplete construction and the camera handoff until reception is ready.
- AF03: [DREAD entry package](AF03_DREAD_ENTRY_PACKAGE.md) maps dependencies, existing brain/controller/audio foundations, D01/D15.1 diagnostics and the D02/D03 first batch. DREAD implementation/entry acceptance is not declared.

## Local verification receipts

Windows; Godot `4.7.2.stable.official.ed1daf0bf`; Compatibility renderer. Regression profiles use unique disposable test paths or memory-only state. Automated E01 routes deliberately disable threat/grass for isolation and are not unassisted observations. Rendered/audio acceptance remains a separate human gate.

| Verification | Result recorded during recovery |
| --- | --- |
| Clean pinned editor import | PASS; an initial sandbox settings-write denial was resolved by running Godot with its required settings access |
| Static environment audit / negative controls | PASS; 693 text resources, 10 negative-control tests |
| A02 inventory | PASS; 67 test dispositions; revised fixtures receive reviewed source hashes |
| Reusable rendered library | PASS; exact 91-scene inventory, including both merged food models |
| Expedition ledger | PASS; 3,170/3,170 |
| Persistent recovery | PASS; 264/264, including corruption, stale/conflicting snapshots and failed writes |
| R06–R12 crafting/equipment/source | PASS; 686 checks, including legacy equipment loading, exact service receipts, exhaustion and failed charge writes |
| Storage / balance / movement | PASS; storage and R05 comparison scenarios; movement 57/57 |
| Audio acoustics | PASS; E03.4 regression |
| Audio decoding/audition audit | PASS; 56 source assets, 24 source peak reviews, 24 player audition masters and 9 nonplayer comparison copies. No shipped sounds promoted or overwritten; source peaks are not output clipping or listening approval. |
| Full-construction physics | PASS; 688 checks, clean verbose shutdown after readiness fix |
| Reception route with final equipment/guard | PASS; 597.7 m, 62 checkpoints, one settlement, 60 CR |
| Field board route with equipment and loading guard | PASS; 563.0 m, 53 checkpoints, one settlement, 60 CR |
| Rendered guarded startup | PASS; first playable frame is reception, 33/96 lit samples; orphan nodes 0 and clean shutdown. Previous early-road capture retained only as diagnostic evidence. |
| Expanded actual live-station registry | PASS; 890 checks, including actual medical/maintenance/kitchen fixture registration, clear ray and interaction distance |
| Exact final CI / Windows debug package | Prior integration `d0e970e` passed A01/A03, grass and woodland; A04 exposed hidden-world software-rendering cost and A05 was skipped. Corrected by suspending 3D rendering during construction; original deadlines and strict gates retained. Final rerun/package required |

Raw logs and comparison assets stay in ignored `receipts/recovery/`. The delivered Windows package and consolidated report must identify the final revision, hashes and remaining limitations. Earlier passes do not automatically certify later code.

## Remaining acceptance and production order

1. Complete #82 exact-head CI, merge the ready fix, then finish the reconciled #83 candidate with strict current-head CI and package checks. Do not merge failed/skipped verification as a pass.
2. Pin one no-pack Windows debug package. Use [the consolidated observer packet](AF01_E04_PLAYTEST.md): unassisted normal-threat E04 first, actual player interview and independent listening, then the separately labelled RETURN systems session. Never expose observer route details before the first attempt.
3. Select E05 from recorded findings, fix reproducible defects and retest with another first-time player. No player observations exist from this recovery session.
4. R13 must demonstrate two expeditions, restart, cooking/water, dressing preparation, equipment maintenance and intentional loss against exact stock/reward receipts. R07.2 animation and FAP-03 remain deferred.
5. Close AF01/AF02 only when their technical and human evidence supports it. Begin DREAD’s agreed first production batch from the accepted upstream revision.

Owner involvement is consolidated human observation/listening and later significant DREAD design/art decisions. Equipment tuning is provisional and must be assessed from play. No release readiness, hardware performance budget or human acceptance is claimed.

### Software-renderer correction

The first integrated A04 run (`49649359764`) timed out at full Crossroads construction on Linux software rendering. Windows passed; that did not waive Linux. An opaque 2D loading layer was still allowing every partially built 3D stage to draw. The level now suspends viewport 3D rendering during construction, restores the previous setting before the first playable frame and also restores it when leaving during loading. The 180-second construction deadline and all rendered/brightness/leak checks are unchanged. A new assertion requires rendering and player/controller inputs to be restored. Windows retest passed with zero orphans and clean shutdown; exact-head CI is required before merging #83.

### Final owner-directed merge and handoff

PR #82 merged as `f6b81d5` with all six exact-head checks green. On the owner’s repeated immediate wrap-up/merge instruction, PR #83 merged as `01a8bbf51328ed44bcc89e7c4ec6ad9d8df4ab2a`, containing corrected head `53a1a3527009e2cf676a2b7aab7c2913968b6fc8`. A01 passed on that head; A03/woodland were running and downstream A04/A05 had not completed. CI remains strict and active; this is not a full-CI-pass claim. Prior integrated head `d0e970e` passed A01/A03/grass/woodland but failed the rendered construction deadline; the fix and unchanged deadlines are described above.

Windows debug package pins `53a1a35`: final export and independent headless packaged-resource launch passed with exit 0 and no engine/leak errors. Final rendered source startup passed, including restored renderer/controls and zero orphans. The prior `d0e970e` standalone menu/loading/reception was observed using Computer Use; that activity is finished and the test game is closed. Final human input, listening, E04/E05 and R13 remain open. Package SHA-256: `fe2a352e35d824f47cd99e48529bedf58b2748eb4a2507f3e8f5981ed0356cf8` (570,428,268 bytes). The separate consolidated observer packet is prepared. PR #81 remains draft, and cooking animation/FAP-03 remain deferred.
