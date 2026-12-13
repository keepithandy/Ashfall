# ANCHOR — Windows playtest handoff

The [A05 technical baseline](AF00_A05_CLEAN_BUILD.md) passed on [PR #72](https://github.com/keepithandy/Ashfall/pull/72) at `ae00c50` on 12 December 2026. The Windows debug build reached police reception, accepted flashlight and movement input, and closed normally twice with disposable profiles. The owner playtest below is still open. Record the exact revision again if using a merged or rebuilt package. Woodland PR #71 is separate.

## Package for the first player run

Extract the [Windows x86_64 candidate](https://github.com/keepithandy/Ashfall/actions/runs/49032080939/artifacts/16641703679) to a fresh folder. Compare both files with the [recorded sizes and SHA-256 hashes](anchor-a05/build-manifest.json). Keep the EXE and PCK together. The package excludes optional recordings. For persistence checks, use a separate Windows test account or a separate playtest profile, with the threat enabled. Keep the same profile across the restart.

Watch the transition after Enter. An early capture showed the road under the police prompt before the lobby appeared. Record whether this recurs, how long it lasts and whether it interferes with control.

## Launch from source on Windows

To reproduce the tested source, use a clean checkout of `ae00c506a35393e6bea0a147ddf0e1b94bc8c50e` and run:

    .\tools\Play-Ashfall.ps1 -PlaytestProfile

This checks the revision, imports the project and runs the normal startup scene with a separate persistent playtest profile. Use Godot 4.7.2. Do not reset local edits or delete owner saves. Source launcher and exported executable are separate test targets.

## Manual test record (complete on the actual PC)

| Area | Check | Result / observation |
| --- | --- | --- |
| Identity | Revision, version, source/export, GPU, resolution | |
| Startup | Intro paints, waits for Enter; note load duration and any frozen window | |
| Arrival | Police reception, visible environment, usable HUD | |
| Controls | Walk, sprint, crouch, flashlight, interaction, pack | |
| Terrain | Roads, paths, creek crossings, plot access; note collision and stuck points | |
| Audio | Surface transitions, indoor/outdoor sound and interactions | |
| Mission | Accept briefing, find utility records, return or extract using the actual objective prompts | |
| Threat | Normal threat enabled; no test-only disable flags | |
| Economy | Reconcile carried loot, storage, rewards and credits | |
| Persistence | Close/reopen, verify recovery and repeat run | |
| Failure | Test abandonment/failure in the separate playtest profile | |
| Performance | Record typical FPS and obvious stutters, exact settings and location | |
| Shutdown | Exit normally twice; preserve import and game logs | |

Launcher logs default to LocalAppData/Ashfall/Logs. Save each run's logs separately before launching again (the launcher overwrites its previous logs). Record exact reproduction steps and screenshots for problems. Do not infer success from a green source test alone. The actual uninterrupted human mission, full audio/visual acceptance and Windows performance are owner playtest work; they are not claimed by CI.
