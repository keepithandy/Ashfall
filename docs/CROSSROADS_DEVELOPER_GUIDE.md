> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Ashfall

Northline's PC-first single-player extraction survival-horror project. Crossroads is the first production candidate; cooperative multiplayer and additional regions are deferred.

## Development candidate

[ROADMAP.md](../ROADMAP.md#field-card) is authoritative. The active phase is AF01 EXTRACT: current candidate verification, one consolidated E04 observation/listening packet, then E05 from actual findings. R01–R08 already merged. R09–R12 integration is tracked in the [recovery ledger](production/MASTER_RECOVERY_2026-12-15.md), with R13 human proof still open. [DREAD preparation](production/AF03_DREAD_ENTRY_PACKAGE.md) does not close upstream gates. Crossroads now presents first-person hands under the existing camera head. The full-body rig remains in the player lab.

## Field equipment and cooking

Follow the [playable field walkthrough](../README.md#try-the-field-kit). The exploration controller owns movement and the single gameplay light. The hands display that light or an owned food item, and the wristwatch follows the sky clock. The equipment lab has its own controls. Consumption changes the expedition ledger directly without an eating animation.

The pack and stash each have a session layout. A filter hides nonmatching cells from interaction while preserving their footprints. Transfers, trade, cooking and serving sizes use the campaign ledger and profile. Kitchen preparation continues when you close the panel. Water collection and medical preparation require you to stay at their stations.

Run each of `smoke_pack_grid`, `smoke_field_kit`, `smoke_field_kitchen` and `smoke_exchange_ui` with `godot --headless --fixed-fps 60 --path . --script res://tests/<name>.gd`. For field equipment captures, use a graphical run of `smoke_field_kit` with `ASHFALL_SCREENSHOT_DIR` set to a local folder.

### Historical candidate

The feature branch associated with [PR #27](https://github.com/keepithandy/Ashfall/pull/27) includes a rural village, five commercial destinations, Operation 01, finite search stock, an 8 kg field pack, saved recovery stash, consumables and one hostile road patroller. The latest work adds four difficulty profiles, encumbrance, finite stone distractions, settings, operable residential drawers and a local packaging candidate. Implementation is not the same as verified release readiness. Main remains the prior playtest baseline.

Read [Operation 01](CROSSROADS_FIRST_EXPEDITION.md), [village destinations](CROSSROADS_VILLAGE_DESTINATIONS.md) and the [production backlog and gates](CROSSROADS_PRODUCTION_BACKLOG.md) for details.

## Windows development playtest

Godot 4.7.2 stable, Compatibility renderer. In a clean checkout of the intended revision, close other Godot instances and run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\Play-Ashfall.ps1 -PlaytestProfile
```

Supply the Godot executable path or set GODOT_EXE. Use a detached worktree for candidate testing so the main checkout is not disturbed. The launcher captures import and runtime logs, waits for the game to exit, and rejects logged errors. The playtest profile is separate from normal recovery data. Optional recorded ambience and footsteps may be installed using tools/Install-CrossroadsAudio.ps1 or tools/install_crossroads_audio.py. No runtime downloads.

| Input | Action |
| --- | --- |
| WASD / mouse | Move and look |
| Shift / C / F | Sprint, crouch, flashlight |
| E | Interact with field station, supply cases or cabinet drawers |
| Tab | Field pack |
| G | Limited stone distraction (active expedition) |
| Escape | Field menu / close panel |
| R | Arrival reset, with confirmation during active expedition |

Accept Operation 01 at the South Road field board. Recover service records from the utility station, collect optional supplies, and return to the board. Extraction commits the optional supplies to persistent recovery storage before showing success. Failed or interrupted expeditions forfeit carried items but preserve previously secured stash. Review actual gameplay and Windows logs before declaring acceptance.

## Local Windows export candidate

After installing matching Godot export templates, a clean, versioned checkout can invoke tools/Build-Ashfall.ps1. This creates a revision-specific local development package with SHA-256 manifest and logs. The optional recorded audio is deliberately excluded pending a redistribution-rights review. No signed installer, public release, or export success is claimed. Test the packaged build separately.

## Scene library and authoring

Open [the lab directory](../dev/labs.tscn) in Godot and press **F6**. Choose a lab or an existing review, then press **F9** to return. **F5** starts the game. The [scene inventory](../tests/reusable_scene_inventory.json) lists the reusable scenes covered by environment checks. The [Blender source](../assets/crossroads_props/source/build_nature.py) for roots and fungi remains available.

## Technical acceptance

The workflow runs the static package audit, recorded audio verification, real compatibility import, matching headless import, GDScript checks, expedition invariants, persistence and condition, threat tests, a real visible startup frame, deterministic headless gameplay walkthrough and reusable scene library checks. Full art-review captures are opt-in with ASHFALL_FULL_ART_REVIEW=1. Passing a previous revision does not validate a new revision. An uninterrupted Windows mission, performance evidence, save/restart tests, visual and audio review and clean export are required before release. See the production backlog for current blockers.

Original foundation documentation: [world/player polish](CROSSROADS_WORLD_PLAYER_POLISH.md), [walkthrough and audio](CROSSROADS_WALKTHROUGH.md).
