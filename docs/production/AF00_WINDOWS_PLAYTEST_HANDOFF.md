# ANCHOR — Windows playtest handoff

This is a preparation checklist, not a release or a passed Windows test. Use the exact merged ANCHOR revision only after its required checks pass. The current candidate includes A01–A05 work; A05 is not accepted yet. The woodland expansion PR #71 is independent and is not included in this package.

## What actually changed since the master roadmap

Baseline: be91f403af5842bac8b6cdb5e0a66e5ab470b629.
A01–A04 originally changed audits, test inventory, acceptance scripts and docs, not world geometry or gameplay. A03 verified 30 plots, six recovery cases, five civic destinations, 150 access support samples, 2,976 ledger checks and 872 registry checks. A04 confirmed 687 road/terrain assertions and 630 road support samples, including an actual short controller walk. Real-render intro and police reception passed but the process leaked objects on shutdown. The new candidate changes actual intro resource loading, not the map: a main-thread load after the intro paints, no fake progress, and explicit release of the prepared scene. A05 adds the export and package receipt workflow; a successful Windows launch remains unverified. No new terrain, homes, loot, monster, HUD or economy features in ANCHOR. Keep separate records for technical progress, visible content and owner acceptance.

## Launch from source on Windows

In a clean local clone on main, run:

    .\tools\Play-Ashfall.ps1 -Update -PlaytestProfile

This checks the revision, imports the project and runs the normal startup scene with a separate persistent playtest profile. Use Godot 4.7.2. Do not reset local edits or delete owner saves. If an A05 Windows debug artifact is available, extract the complete package to a separate folder and verify its manifest; keep the executable and PCK together. Source launcher and exported executable are separate test targets.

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
