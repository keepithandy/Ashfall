# AF00 ANCHOR / A03 — Live world registry

**Passed on 12 December 2026 at `ae00c50`.** See the [verified ANCHOR baseline](AF00_A05_CLEAN_BUILD.md) for current results. Earlier checkpoints below retain their original status.

Staged on PR #72, independent of woodland #71. A01 passed exact revision 22b50f2 / run 48889706916. A02 passed exact revision 18d3668 / run 48896101518. The A02 inventory is retained as historical evidence; current machine-readable dispositions now include this new test and the reconciled ledger test.

## Current contract

- 30 unique reserved plots, 8 north / 8 central / 5 south / 4 west / 5 east, not completed residences. Check actual stakes/signs, footprints, generated 30 pad and 30 access meshes, endpoints, widths and terrain seating. Each access joins the existing road network and is sampled at five points for actual terrain/sidewalk collision and surface routing. Asphalt at the road mouth is intentionally valid. This is a sampled geometry and support check, not a continuous walking or capsule clearance test.
- Five named civic destinations, their actual positions and foundations; one physical police station with reception/storage and approach; one South Road extraction board.
- Six actual recovery cases: store_counter, store_stock, depot_stock, workshop_tools, equipment_stock, utility_records. Compare independent expected IDs with authored registry, controller names, physical tags and ledger stock. Require correct parent, pose, box size, lid and registered physics overlap. Scan physical targets for retired cabinet/shed IDs. A deliberate duplicate tag on the records case must be rejected, then restore and revalidate.
- Current ledger must have exactly the six sources on a normal first or repeat expedition, fixed required records, and no retired household/shed stock or unauthorized workshop reserve. Preserve real civic transfer/reopen/no-refill/discard/seed checks; old cabinet/shed generator definitions get explicit nonempty independent fixture checks across 20 seeds. Existing reserve authorization tests retained. Historical residential physical interaction fixtures remain A04/AF05 work.

## Evidence scope

The A01–A02 workflow runs first and keeps all existing gates. New A03 job imports the pinned Godot 4.7.2 candidate, runs the original MP04 source checks and reconciled ledger, then assembles the real Crossroads scene with ephemeral profile, threat disabled, grass streaming disabled during this CPU/physics check. No normal owner save is touched and no gameplay source code changes. The test does not assert normal F5 reception spawn, complete walking routes, visual readability, actual camera-ray reachability of cases, extraction, or FPS. A04/E01/A05 own those gates. The broader environment workflow remains unchanged, manual-only, and contains mixed legacy tests pending A04.

Exact candidate CI receipt required before closing A03. Registry JSON, source checks, ledger and import logs are archived. Missing sites or failed probes must be fixed or documented as blockers; do not downgrade a failure to a pass.

## First execution and teardown correction
Exact head 8074961, run 48898441468: A01/A02 passed; import, MP04 source, ledger (2,976/2,976), actual registry (872 checks, zero assertion failures, 6,670 strip vertices, 150 support probes and all six registered case colliders) passed. The duplicate case tag was rejected and restored. Nevertheless A03 workflow failed on two ObjectDB instances leaked at exit. The original log did not identify their types. The follow-up candidate releases synchronous physics query references, stops processing and all test-scene audio, allows audio-server teardown time before and after freeing the scene, checks scene release and enables verbose leak diagnostics. Leak rejection is unchanged; no production code or acceptance threshold is relaxed. Exact-head retest must confirm whether this fixes the leak.
