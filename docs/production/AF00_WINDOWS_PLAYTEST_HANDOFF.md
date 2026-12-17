# ANCHOR — Windows playtest handoff

The [A05 technical baseline](AF00_A05_CLEAN_BUILD.md) passed on [PR #72](https://github.com/keepithandy/Ashfall/pull/72) at `ae00c50` on 12 December 2026. The Windows debug build reached police reception, accepted flashlight and movement input, and closed normally twice with disposable profiles. The owner playtest below is still open. Record the exact revision again if using a merged or rebuilt package. Woodland PR #71 is separate.

## Package for the first player run

Choose the Windows artifact from a passed A05 run on the revision selected in [the master field card](../../ROADMAP.md#field-card). For E04 use verified integrated main; use an open PR candidate only for the explicitly named review. Record the run URL and full Git SHA from GitHub Actions before downloading `af00-a05-windows-debug-candidate`.

From the repo root, with Python 3 installed, check the ZIP before extracting or check a clean extracted folder:

```powershell
python .\tools\verify_windows_candidate.py "C:\path\to\candidate.zip" --revision "<full SHA from GitHub Actions>"
```

This checks the package identity, expected revision, file sizes and SHA-256 hashes against its manifest. It does not authenticate an unknown download, launch Windows, or record player acceptance. Use the artifact from the selected GitHub run. If the check fails, stop rather than mixing executables or manifests from different builds.

Extract the verified ZIP into a fresh folder and keep the EXE and PCK together. From that folder, launch with the existing isolated persistent playtest profile in a fresh PowerShell window:

```powershell
$env:ASHFALL_PLAYTEST_PROFILE = '1'; .\Ashfall.exe
```

Use normal threat, no optional recordings, and the same isolated profile for restart evidence. Save the verifier's output alongside the observer receipt, not in the package folder.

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
