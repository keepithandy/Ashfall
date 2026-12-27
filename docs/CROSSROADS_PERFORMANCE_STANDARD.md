# Crossroads — frame pacing recovery and scene production standard

Date: 2026-12-16. Historical technical standard for performance recovery. For the current work order and status, use the [performance roadmap](performance/PERFORMANCE_MASTER_PLAN.md). Severe stutter and FPS drops were reported in Windows playtest; root cause and improvement remain unmeasured.

**Current-build reconciliation (source revision `fade63d`):** Low vegetation and parked vehicles are disabled; the parent stops the retained grass node's process, and countryside/distant-landscape tree instances are disabled. Other nature setup remains. The findings, counts, settings, and grass/woodland procedures below are historical and must be checked against the candidate before use. Reassess disabled-content tests when restored. No current FPS or acceptance is inferred; see the [active plan](performance/PERFORMANCE_MASTER_PLAN.md).

## Historical source findings

- `project.godot` uses Godot 4.7.2 Compatibility (OpenGL); the options model defaults to 4x MSAA, VSync on and no explicit FPS cap. Saved settings may differ. Keep renderer and player preferences intact until an A/B test.
- `scenes/levels/crossroads.tscn` uses a 1400 x 1500 m coverage rectangle, 32 clumps/m², 16 m chunks (script default), 25/60/120 m LOD distances and grass interaction. The older fixed meadow is retired by `crossroads_living_landscape.gd`; its graphics control had only adjusted the retired nodes.
- The control now scales all three authored streamed distances from a cached baseline. 50% gives 12.5/30/60 m; 75% gives 18.75/45/90 m; 100% restores 25/60/120 m. A 60 m circle has one quarter the area of a 120 m circle, not necessarily one quarter the actual batches, triangles, GPU time or resident chunks. Terrain material remains beyond geometric coverage. Settings changes trigger a rebuild of coverage; measure the subsequent transition separately.
- The original `grass_coverage.gd` performed synchronous whole-chunk generation in _process. V2 now yields between complete cells, retains the old visible tier until replacement, cancels obsolete requests, and runs at most one runtime build at a time. The 3 ms budget is soft: individual cells and final MultiMesh upload can still exceed it. Editor previews and direct diagnostic builds remain synchronous. Its shader has wind, two-sided lighting and bounded near-player trail evaluation; isolate those costs rather than assuming they dominate.
- Historical [production asset pass 05](PRODUCTION_ASSET_PASS_05.md) reported 8.06–12.35 million median submitted primitives across three older Windows walking segments after refit, and South Road p95 of 16.042 ms at 720p with VSync off. That is an old reference, not the current baseline; the scene has since changed.
- [Woodland and grass QA](ASHFALL_GRASS_QA.md) already includes CPU diagnostics; headless acceptance cannot establish GPU performance.

## Immediate playtest settings (reversible)

Use Esc > Settings (or title settings), 1280x720 windowed, VSync on, 60 FPS cap and MSAA Off or 2x; set Meadow render distance to 50%, Apply/Keep. Test 75% if stable. Keep the performance overlay on while diagnosing; turn it off for final timing. These are suggested diagnostic settings, not a hardware requirement or forced preference migration. A cap reduces excess work when rendering above 60 FPS; it cannot fix frames that already take longer than 16.67 ms. Do not delete saves or change physics rate to mask drops.

## PERF-01 — capture repeatable evidence before the next environment batch

- Record exact commit, GPU/driver/CPU, resolution, renderer, MSAA, VSync, cap, grass range, flashlight state and debug/export status. Capture one cold run and three warm runs per configuration on the same Windows machine, 60 seconds per site; retain raw frame intervals. Measure uncapped and VSync off for bottleneck comparisons; separately test normal capped presentation. Do not compare different settings or hardware without labeling them.
- Sites: police reception and interior traversal; southern road; west woodland walk and sprint; creek crossing; camera rotations and door interactions; an active expedition with threat and flashlight. Use a fixed route, not an idle screenshot.
- Log median, p95, p99 and maximum frame time; count frames above 33.3 and 50 ms; compute 1% low as 1000 divided by mean of slowest 1% of frame intervals (document sample size). Record draw calls, submitted primitives, process/physics time, grass plan/build p95 and peak, chunk counts, rebuilds and evictions. Use Godot profiler, rendering monitors and appropriate GPU tooling; rendering counters are not GPU timings.
- Existing `tools/Measure-CrossroadsWalk.ps1 -GodotExe $env:GODOT_EXE` and `tests/profile_crossroads_walk.gd` are starting points. V2 replaces the retired General Store with a five-second police reception camera sweep, waits for construction and field readiness, explicitly disables VSync/cap after startup, and records raw intervals, p99, maximum, slowest-1% FPS and hitch counts. The short walk and sweep are diagnostics, not the full 60-second acceptance route. `tests/benchmark_grass_coverage.gd` isolates CPU chunk work only.
- Compare baseline with (one change at a time): 50% grass; MSAA off; flashlight shadow off in diagnostic build; interaction shader disabled in diagnostic build; isolated woodland; reduced resolution. Stationary camera rotation versus straight walking helps separate draw cost/first-use compilation from streaming. Log results and revert diagnostic-only changes.

## PERF-02 — optimize in evidence order

1. Streaming CPU spikes: split single chunk into resumable sampling/packing/commit steps; cap wall-clock work per frame, prioritize imminent visible chunks, retain old LOD until replacement ready, and cache deterministic transforms. Avoid regenerating at every boundary; add hysteresis and prefetch only within measured budgets. If moving preparation to workers, keep scene tree and renderer resource mutations on the main thread; bound worker queue and main-thread uploads.
2. Vegetation GPU/draw calls: spatially partition MultiMeshes so entire forest batches do not remain submitted; share materials, limit morph batches, lower distant geometry, profile near-only trail shader work and shadows. Shader shrinking does not by itself eliminate vertex submissions. Preserve terrain color, near-field silhouette, exclusions, player interaction and deterministic placements.
3. Buildings/props: share meshes and material resources; merge static geometry per room or spatial cell, not an entire village. Keep interactive doors/drawers/loot independent. Use imported mesh LODs and manual visibility ranges for distant details. Test occlusion culling behind large opaque structures and inside rooms; measure overhead on open terrain. Use simplified collision only for physical gameplay surfaces, not small decorative objects.
4. Lighting: retain moonlight, flashlight readability and horror cues. Limit overlapping dynamic shadow-casting practicals, shadow distance and expensive casters after measurement. Use emissive materials for non-lighting decoration where appropriate. Test darkness, silhouettes and threat visibility before accepting.
5. First-use hitches: Compatibility does not get modern pipeline precompilation. Warm representative material/mesh/effect variants by rendering them in a controlled loading stage for at least a frame; avoid doing this visibly during exploration. Test cold and warm separately. A Forward+ comparison is a separate controlled experiment; do not migrate the renderer in this fix.
6. Script/physics: profile before removing behavior. Avoid unnecessary per-frame scans, allocations, UI rebuilds, timers and distant AI/interaction checks; use event-driven updates or bounded cadence. Preserve collision, footsteps, hearing, extraction, storage, saves and movement responsiveness.

## PERF-03 — enforce on future scenes

Provisional 60 FPS target on the reference Windows hardware at agreed quality: median <=16.67 ms, p95 <=16.67 ms, p99 <=25 ms, no unexplained >50 ms gameplay hitch on warm routes. Cold startup/loading hitches are tracked separately. These are proposed goals, not a measured pass or guaranteed minimum specification. Establish baseline first; every future asset/scene batch must report comparable before/after metrics, flag >10% p95/p99 regression or new >50 ms hitch, and fix or explicitly approve exceptions before further batch production. Set draw-call/triangle budgets per site from the first verified baseline rather than inventing universal limits. Preserve strict import and gameplay gates. A passing headless test never substitutes for Windows rendered acceptance.

Every new building/interior/woodland pass should record:
- Shared meshes/materials, texture sizes, LODs, culling bounds, shadow policy and collision complexity.
- Active scripts/physics bodies, interaction dependencies, room/cell residency and cold material warmup.
- Same-route before/after timing, worst observed hitch and visual/gameplay checks; no silent removal of gameplay or atmosphere.

## Primary technical references

- Godot: [Optimizing 3D performance](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html)
- Godot: [MultiMesh optimization and whole-batch culling](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html)
- Godot: [Visibility ranges / HLOD](https://docs.godotengine.org/en/stable/tutorials/3d/visibility_ranges.html)
- Godot: [Occlusion culling](https://docs.godotengine.org/en/stable/tutorials/3d/occlusion_culling.html)
- Godot: [Shader compilation and renderer-specific caveats](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html)
- Godot: [Jitter, stutter and input lag](https://docs.godotengine.org/en/latest/tutorials/rendering/jitter_stutter.html)
- Godot: [Performance monitors](https://docs.godotengine.org/en/latest/classes/class_performance.html)

## V2 implementation receipt — pending runtime acceptance

- Grass CPU sampling yields at cell boundaries, avoids duplicate queued replacements, preserves seeded placement and keeps per-cell botanical weights/seasonal values out of the per-root loop. Runtime concurrency is one chunk; the editor retains its synchronous chunks-per-frame setting. No worker threads, density reduction, shadow changes or save migration.
- Existing rendered grass smoke now compares root identity and exercises a forced cancellation checkpoint. Slice count and peak active slice time are exposed alongside cumulative build statistics. The final MultiMesh creation/upload is still synchronous and must be profiled separately if hitches persist.
- The existing Windows runner now supports explicit grass and MSAA settings, records revision and tracked working-tree changes, clears stale per-run receipts and restores benchmark environment variables. Example from repo root:

```powershell
& tools/Measure-CrossroadsWalk.ps1 -GodotExe $env:GODOT_EXE -ReceiptName perf-full -Grass 1.0 -Msaa 0
& tools/Measure-CrossroadsWalk.ps1 -GodotExe $env:GODOT_EXE -ReceiptName perf-half -Grass 0.5 -Msaa 0
```

Receipts are under `receipts/overhaul/`. Compare the same sites and quality settings across revisions. The historical pass-05 store route and VSync/MSAA settings are not directly comparable.

Status: code and regression assertions staged, Windows rendered baseline and engine test execution not performed by the connector. PERF-01 and PERF-02 remain open until measured; no FPS gain claimed.

## PERF-02.1/02.2 — woodland and architecture

- Woodland shelterbelt render cells now use 64 m partitions without changing original 170 m placement or botanical selection. Distant scrub is limited to 160 m; trees retain their existing 770 m limit. Smaller bounds trade additional potential draws for improved spatial culling. Verify the tradeoff along the woodland route.
- The production police station has 1,300 authored MeshInstance3D nodes. The live safehouse now batches repeated opaque, single-surface, shadow-free decorative meshes in approved static subtrees, separated by parent and 5 m local cell. No geometry simplification or collision changes. Source nodes remain available but are hidden when represented by a batch; standalone editor/review scene is untouched. Scripted subtrees, moving leaves, collision bodies, glass, shader materials, lighting, stock and utilities remain independent.
- Startup logs ASHFALL_STATION_STATIC_BATCHES with replaced mesh count, batch count and estimated saved submissions (not measured draw calls). The asset smoke checks idempotence, batch counts, collision counts and moving door preservation. Compare rendered police reception sweep before and after; confirm interior appearance and interactions. Room occlusion and collision simplification remain deferred pending measured evidence.
- Both passes require rendered Windows validation; no measured FPS gain or CI pass is claimed.
