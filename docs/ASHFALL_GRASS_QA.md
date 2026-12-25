# Ashfall vegetation QA — V1–V6 staged release gate

Status: source review and candidate fixes only. Do not merge based on this document alone. No executed Godot test, screenshot, measured FPS or verified shader compile is attached.

## Exact-revision correctness
After checking out the PR head, import with the installed Godot 4.7-compatible executable. Run each command separately and capture exit status and stdout/stderr. Replace Godot with the installed console executable path on Windows.

```powershell
Godot --headless --path . --editor --import
Godot --headless --path . --script res://tests/smoke_grass_geometry.gd
Godot --headless --path . --script res://tests/smoke_grass_coverage.gd -- --live-config
Godot --rendering-method gl_compatibility --path . --script res://tests/smoke_grass_coverage.gd
Godot --headless --path . --script res://tests/smoke_grass_disturbance.gd
Godot --headless --path . --script res://tests/benchmark_grass_coverage.gd
Godot --path . res://dev/reviews/vegetation/grass_coverage_review.tscn
```

Require zero script/shader errors and PASS/exit 0 for all smoke scripts and CPU budget invariants. A headless import is not proof of graphical shader compilation. The project uses GL Compatibility; review under that renderer first. Forward+ is an optional separate check if available, not an assumed production target. Existing unrelated UI font-import failures must be recorded, not bypassed.

## Review scene
WASD, mouse, Shift sprint, C crouch gait, Q/E elevation. F5 toggles authored daylight/night approximations (same moonlight and ambient energies as Crossroads); F6 toggles interaction without rebuilding grass; F7 prints a 10-second frame-delta sample, resolution and grass counters. Use the same route/camera, renderer, resolution, frame cap, hardware and warm-up for each A/B comparison. F7 uses process delta, not GPU timing; use the Godot profiler or external frame capture for GPU/actual frame time. The flat scene cannot verify the world terrain masks or gameplay controller.

## Crossroads visual matrix
| Site | Acceptance |
| --- | --- |
| Police-station arrival and maintained road verges | no obvious root or leaf intrusion into road, walk or building; short margins |
| Reserved residential plots | plot footprint and access clear; naturally taller surrounds |
| Creek and gravel bars | no roots in water, no floating clumps, convincing damp margins |
| Farm tracks and cultivated soil | clear crop rows and access, natural thinning |
| Central and outer woodland | shaded finer grass, scattered litter; no abrupt canopy seam |
| Outer hills and terrain boundaries | roots contact sloped surface; no floating strips or visible tile gaps |
| Open field at 25/60/120 m | no distracting clump pops or visible grid pattern while walking/sprinting/turning |
| Player walk/crouch/sprint, stop, jump, teleport | distinct bending, no teleport chord, recovery and fixed roots |
| Flashlight and moonlight | no neon/glow, harsh synchronized flutter or disappearing vegetation |

Capture representative screenshots and route video at exact revision. Compare with interaction disabled, then enabled. No visual pass until owner reviews actual rendering.

## Proposed measurable gates (not results)
- Resident chunks <=256; grass roots <=configured density times chunk area; litter <=64 per near chunk; far litter zero; far grass <=1 populated batch per chunk.
- History <=32; uploaded count <=history count; no unbounded growth; no extra grass instances/colliders; no root relocation on interaction toggles.
- Near mesh <=25 triangles/clump, middle <=10, far <=2; litter 4 triangles. Deterministic terrain contact and LOD root subset tests pass.
- On the owner's target PC, 1920x1080 Compatibility renderer, same quality and route: proposed 60 FPS target (16.7 ms median frame delta), p95 <=25 ms, no repeatable >50 ms streaming hitch after warm-up. Compare interaction enabled versus disabled: proposed p95 increase <=10% or <=2 ms, whichever larger. These are initial acceptance targets, not measured values; owner can revise after a baseline. Record GPU, CPU, renderer, resolution, frame cap and exact head. CPU chunk builder p95/peak and planner timings reported separately; 3 ms is a soft scheduling budget, never a hard frame ceiling.
- Runtime evidence, owner visual acceptance and any unresolved blockers recorded before main merge. No gameplay, monster, collision, lighting intensity or persistence changes in QA.

## Clean-import font dependency repair
The global field theme now references a self-contained FontFile resource containing the exact original Barlow Semi Condensed Medium TTF bytes, without a generated import-cache dependency. The original TTF and OFL remain in place. `tests/smoke_field_theme.gd` checks the global theme, byte equality and usable glyph metrics. The grass workflow retains its strict error checks and additionally runs geometry and disturbance smokes. No successful run is claimed until exact-revision CI completes.

## CI repair follow-up
Run 48822310591 at e26ec649 passed clean import, exact-font equality/glyph metrics, 49 geometry meshes and disturbance smoke. Coverage halted at the dynamically assigned untyped exclusion array (line 133), then timed out. Use an explicit Array[Rect2] and clear it without assigning an untyped array. Coverage assertions now report individual failing invariants without weakening the existing checks. Compatibility rendering was skipped in that run; the next revision must pass the full workflow.

## Renderer readback repair
Run 48823588587 at 4092af39 completed the font, geometry (49 meshes) and disturbance tests. Coverage executed to completion but failed dry pigment and unique root count invariants (53, 58, 74, 80). This pattern is consistent with the headless dummy rendering server returning default MultiMesh transforms and custom data; the failed run does not prove that hypothesis. Coverage now runs under Xvfb with Mesa software OpenGL Compatibility, retaining every assertion. A new two-instance nonzero readback probe must pass before the coverage test proceeds. Import, CPU-only smokes and separate graphical preview remain required. No acceptance claimed until exact-head CI completes.

## Graphical test shutdown follow-up
Run 48824518849 at 7b2f9f6 passed the field theme, all 49 geometry meshes, disturbance, real Compatibility MultiMesh readback and every coverage assertion. Shutdown reported two 21,844-byte OpenGL texture allocations and two leaked ObjectDB instances; the final preview was skipped. Their ownership is not established. The candidate isolates off-tree Crossroads configuration validation in its own headless invocation (all existing live checks retained), releases local mesh references before exit, drains deferred frees and awaits a rendered frame. Verbose coverage logs and strict texture/ObjectDB leak checks are retained. This is a candidate lifecycle repair, not proof of the leak's cause; exact-head CI must verify it.

## Off-tree node ownership follow-up
Run 48825803141 at 6392c7c passed live configuration assertions but reported two leaked ObjectDB instances during the isolated headless scene inspection. The final graphical coverage and preview did not run. Source review identified one definite ownership defect: Crossroads expedition eagerly allocated its AudioStreamPlayer during instance construction but only parented it later during UI installation. Freeing an off-tree scene or aborting before installation therefore left an orphan. Allocate and parent the player at interface installation, with an early-use guard. The live-config test now checks the pre-install audio state, drains deferred cleanup, compares orphan counts to its starting baseline, and records verbose shutdown diagnostics. The identity of both leaked objects is not established, so full CI remains required. No acceptance checks were removed.
