# Ashfall — Environment Foundation

Northline's extraction-horror project. Crossroads is the first environment walkthrough built on the cleaned asset foundation. No loot, threats, combat, or extraction systems yet.

## Current development

Crossroads world/player polish candidate: see [development notes](docs/CROSSROADS_WORLD_PLAYER_POLISH.md). WASD, Shift, C (crouch), F (flashlight), Escape (release mouse), R (arrival reset).

## Scene library

| Folder | Contents |
| --- | --- |
| scenes/houses/ | Seven original houses and one architectural detail scene |
| scenes/architecture/ | Eight modular building pieces |
| scenes/terrain/ | Crossroads terrain and countryside, Briar Creek terrain, regional terrain, and original natural ground |
| scenes/nature/ | Ten core natural props, five additional props in extra/ and imported/, two procedural landscape generators in generators/ |

The 38 reusable assets are separate from the new Crossroads level. Open the project in Godot 4.7.2 and press F5 to walk through Crossroads through the lightweight startup scene. The current playtest renderer is Compatibility (OpenGL), matching CI. Forward+ is deferred until tested separately. On Windows run `powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\Play-Ashfall.ps1 -Update` from a clean main Git checkout. Set GODOT_EXE or enter the executable path when asked. Omit -Update for an extracted ZIP; ZIPs cannot pull Git changes. Close other Godot instances first. Add -Editor to open the editor instead of launching the game.

Terrain and environment generators can be instanced independently at matching origins. Crossroads uses the core terrain and countryside together; Briar Creek uses its terrain and the forest generator. Existing height profiles retain historical grading and clearings without old gameplay; the new level composes terrain-following roads and paths.

## Sources and resources

Scripts are grouped into architecture, terrain, environment, and authoring. Shared house materials live in assets/materials/shared/. Original imported model bundles remain at their existing source locations to preserve model UIDs and authoring path assumptions. The architecture kit uses its original GLBs and canonical scanned materials; Godot's extracted duplicate image files were removed and import settings retain original embedded textures uncompressed. Rendering performance and appearance require visual acceptance.

The natural authoring generator is independent of the old prop builder. The bake command writes preview scenes into user://natural_authoring_preview rather than overwriting shipped assets. Use Godot with --script res://scripts/authoring/bake_natural_props.gd to regenerate previews. Blender users may run assets/crossroads_props/source/build_nature.py in a fresh Blender process with --background --factory-startup --python; it reconstructs only roots and fungi into ignored authoring_output/nature/ (never run inside an unsaved working scene). The kit's original Blender source remains in assets/crossroads_kit/source/. Mixed legacy authoring code and removed assets remain recoverable from commit 3ce86e9128294303c7a7c2c468f3e4243e462deb.

## Acceptance

Run python3 tests/audit_environment.py for the static package audit, including GLB headers, embedded texture dependencies, and literal Godot resource paths. The GitHub Actions environment audit imports assets and instantiates all 38 scenes using a real software rendering backend; it also loads binary resources and checks authoring scripts. The independent Crossroads smoke test checks twelve grounded houses, three routes and twelve approaches, generated vegetation, first-person terrain collision, and captures the arrival view. A successful automated run is necessary but not a substitute for a Godot visual walkthrough and PC performance testing. No history is rewritten.

## Interior, terrain and audio acceptance candidate

See [walkthrough and audio review](docs/CROSSROADS_WALKTHROUGH.md). For optional recorded ambience and footsteps, run `python tools/install_crossroads_audio.py` before opening Godot. The binary recordings are fetched from pinned sources and verified; the game remains silent if the optional pack is missing. No runtime downloads.

## Black-screen/startup regression

The level builds terrain and vegetation at runtime. The startup scene draws a loading screen first, requests scene resources on a background thread and displays a construction message before entering Crossroads. Construction itself still runs on the main thread. Central terrain height samples are reused instead of recalculated for each normal. The PC default now matches CI's Compatibility renderer. The new startup smoke test follows the entry scene into Crossroads and rejects a black or nearly uniform rendered frame; this is distinct from the long traversal test. The Windows launcher captures import and runtime logs in `%LOCALAPPDATA%\\Ashfall\\Logs`. No local Windows reproduction or renderer comparison has been completed; verify the new startup screenshot and a Windows launch before calling the original symptom resolved.
