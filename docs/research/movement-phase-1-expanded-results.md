# Phase 1 — expanded headless baseline

Tested checkout `df07e19351ea507ca21706314ac18126f0e0df4d`, Godot 4.7.2 stable, Linux headless compatibility renderer, fixed 60 FPS, `ASHFALL_HEADLESS_ACCEPTANCE=1` and `ASHFALL_EPHEMERAL_PROFILE=1`, following the completed import. PR documentation commits made after this checkout do not alter the tested game files. Existing imported `.import` metadata was modified locally and not committed.

| Fixture | Exit | Result |
| --- | --- | --- |
| smoke_crossroads_progress | 0 | ASHFALL_PROGRESS_CONDITION 264/264 passed |
| smoke_expedition_state | 0 | ASHFALL_EXPEDITION_LEDGER 3233/3233 passed |
| smoke_crossroads_threat | 0 | ASHFALL_THREAT_ACCEPTANCE 549/549 passed |
| smoke_crossroads | 1 | Failed: many world and interface expectations, plus continuous walkthrough unable to reach Police reception |

The Crossroads failure included missing expected village destinations, interiors, route signs, HUD and equipment UI, and a walkthrough that stopped at `(7.887222, 1.039639, 181.4893)` en route to Police reception `(8.0, 184.75)`, reporting contact with `Foundation`. Startup logged `ASHFALL_CONSTRUCTION_STAGE: routes`. The fixture explicitly selects legacy residential mode and waits 30 physics frames before its early assertions; the scene builds in deferred stages. The log reached the routes construction stage before errors were reported, but does not by itself prove precisely when each assertion ran. The cause is not established: stale fixture expectations, current construction stage, environment or a game defect are possibilities that require investigation. Do not attribute it to the movement controller or declare it a confirmed player-facing bug without reproduction.

Threat fixture reports synthetic controller timing with `budget_accepted=false`; those samples are not end-to-end FPS or representative Windows performance. Passing fixture counts do not validate visible watch placement, first-person feet, flashlight behavior in a real play session, or comfort. Windows visual capture and target-hardware route/performance testing remain outstanding.
