# Movement Phase 1 — baseline capture

Status — Headless movement and reception results are recorded in the [Godot 4.7.2 receipt](movement-phase-1-godot-472-results.md). The narrow-stair correction and its regression are in the [stair diagnostic](movement-phase-1-stair-diagnostic.md#december-28-stair-correction). The live Windows movement capture, video, comfort review and hardware baseline remain open.

## Static inventory

From the repository root run `python scripts/movement_phase1_baseline.py > movement-baseline.json`. This captures the commit, dirty state, source hash, and candidate movement declarations. Scene overrides and computed values are not resolved; inspect the live scene and runtime before treating a value as effective. Keep any capture with the corresponding revision and test environment.

## Runtime capture protocol

Record build revision, Windows version, hardware, display resolution, frame limit, settings and save/spawn conditions. Record a short continuous video with the camera and input visible if possible. Repeat the same route for future comparisons.

- Walk and sprint on flat ground: measure distance and elapsed time, acceleration and stopping distance. Confirm world scale.
- Look straight forward while walking, then look down and use freelook; record feet position and clipping.
- Test crouch transitions, under low clearance, and attempts to stand under a ceiling.
- Test stairs including 20 cm and 28 cm repeated steps, slopes and door thresholds. Record successes and failures and exact geometry; do not assume earlier reports reproduce.
- Verify flashlight, watch, inventory pickup and consume/cancel in the live player. Record actual results rather than lab presentation.
- Capture FPS and frame-time statistics during a repeatable route, with hardware and settings. Compare like-for-like.
- Test reduced motion and record which movement effects remain.

## Evidence template

| Test | Revision / settings | Procedure | Observed result | Evidence link | Status |
|---|---|---|---|---|---|
| Flat movement | | | | | Not run |
| Feet and freelook | | | | | Not run |
| Stairs and slopes | | | | | Not run |
| Crouch clearance | | | | | Not run |
| Flashlight / watch / inventory | | | | | Not run |
| Performance | | | | | Not run |
| Reduced motion | | | | | Not run |

Existing research: `docs/research/1980/player.md` and `docs/research/1980/measurements.md`. Earlier results are historical findings, not fresh measurements. Phase 1 is complete only once captures are reviewed and missing or failed tests are recorded.
