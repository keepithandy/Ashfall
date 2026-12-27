# Ashfall performance roadmap

**Purpose:** eliminate the reported Crossroads stutter, establish a repeatable performance baseline, and keep new game content within measured limits.

**Status:** PERF-03.0's instrumentation and production standards were merged in [PR #94](https://github.com/keepithandy/Ashfall/pull/94). AF03 has been merged to main; AF04 route-audit work is tracked separately. A rendered hardware baseline, root cause, measured improvement and performance acceptance are still open. The merged work is a diagnostic foundation, not an accepted performance result.

**Current pass: P01 — establish the baseline.** Select and record the exact main revision and build; capture the same representative routes on the owner's Windows machine. Use the evidence to choose the first fix. Do not infer a performance gain or minimum specification from source counts or headless checks.

The [Crossroads performance standard](../CROSSROADS_PERFORMANCE_STANDARD.md) contains technical findings and diagnostic settings. The [source audit](PERFORMANCE_AUDIT.md) and [asset standard](ASSET_PRODUCTION_STANDARD.md) record the supporting inventory and production rules. This page is the active order of work; the master [game roadmap](../../ROADMAP.md) remains authoritative for game-phase acceptance.

## Current Crossroads reconciliation — 2026-12-26

Source baseline: [`fade63d`](https://github.com/keepithandy/Ashfall/commit/fade63d16517058c583e8a59ad5d911db6671219). This is a source audit, not a runtime capture or performance acceptance.

- The [development cleanup](https://github.com/keepithandy/Ashfall/commit/8bde1b33ac9767cba3ce7eb1db1a3ec811d429a1) separates labs and removes unused assets. The Windows export excludes `dev/*`, tests, docs and tools; file removal alone is not an FPS measurement.
- [Profile switches](../../scripts/terrain/crossroads_profile.gd) set `PARKED_VEHICLES` and `LOW_VEGETATION` false. [Crossroads](../../scripts/levels/crossroads_scene.gd) retains the grass coverage node but disables its processing when low vegetation is off; [the scene](../../scenes/levels/crossroads.tscn) disables countryside and distant-landscape trees. This does not establish zero vegetation, no residual startup or memory cost, or runtime behavior.
- The station, terrain, lighting, nature/forest-floor setup, player, UI, inventory, cooking, audio and threat remain relevant candidates. Profile actual activity before choosing a fix.
- Grass-streaming, dense woodland and vehicle-specific optimization and visual checks are deferred while their applicable content is disabled. If restored, capture a new baseline and rerun relevant visual, interaction and performance checks. Review current settings and telemetry: a grass node or reported grass range does not prove streamed grass is active.
- The older `450bafd` South Road sample below predates cleanup and subsequent gameplay changes. It is historical context, not a current baseline or a before/after result. The movement work in [PR #120](https://github.com/keepithandy/Ashfall/pull/120) is separate; reassess the candidate and baseline after integration.

**Immediate work:** pin the candidate, verify the actual active configuration and benchmark protocol, then capture South Road, station, flashlight, inventory/cooking and representative gameplay. Profile only observed spikes. Record unresolved findings; do not assign a percentage complete or presume a speedup from removed content.

### Historical P01 checkpoint — 2026-12-25

At `450bafd`, New Game opens on the southern countryside road at z=450. The previous "Police reception sweep" was a wilderness-arrival diagnostic, not interior evidence. The capture now records the actual starting coordinates and labels the sweep as reception only when the player is at that spawn point.

An isolated Windows 1080p uncapped run used the normal controller from the real New Game spawn along South Road to z=141: 98.85 s, 13.34 ms p95, 13.97 ms p99, 35.04 ms worst, and zero frames over 50 ms. The attempted woodland approach stopped at approximately x=-60.6, z=141; that partial segment is not a woodland result. No gameplay or ground-cover behavior was changed.

**Historical next step:** verify a walkable west approach and repeat the continuous route in normal foreground play; confirm applicability to the current candidate first. Police interior, creek, inventory/cooking, threat, and extraction/return still need their own samples. Keep P01 open and do not assign a P02 cause from a single timing run.

### P01 follow-up — pasture detour and first use

The blocked direct route was hitting the working pasture's intentional fence, not a collision regression. The benchmark now has an opt-in scripted route around the southern boundary. The route starts from a placed South Road checkpoint (not New Game), records its endpoint, and is neither a guided run nor a comparable controlled sweep. Farm collision was unchanged.

For the historical checkpoint diagnostic, use the existing Windows runner with `-WoodlandApproach -Runs 1 -Resolution 1920x1080 -NormalAudio` only after validating it against the selected revision. Do not combine `-WoodlandApproach` with `-Guided`.

The offscreen, uncapped South Road repeat at 1080p on `450bafd` was 13.33 ms p95 and 14.01 ms p99 with one >33.333 ms frame and zero >50 ms. The captured >33.333 ms frame was near z=245.5; the first run lacked coordinates for its two >33.333 ms frames. This does not establish a repeated location or a CPU/GPU cause.

Same-view first-use probe at the end of the route (one pair each): inventory dispatch 7.02 ms first / 4.19 ms second, to next draw 29.76 / 13.16 ms; flashlight dispatch 0.009 / 0.008 ms, to next draw 13.82 / 3.46 ms. Next draw is wall-clock, not GPU-only time or an isolated shader measurement. Repeat in fresh processes before changing either path. No retail runtime tuning was made from these samples.

The measured detour reached West woodland at approximately x=-101.0, z=131.1, with 5.24 ms p95 over 21131 frames; this is checkpoint-to-woodland benchmark evidence, not full foreground acceptance.

## Work in order

| Order | Pass | Deliverable | Done when |
|---|---|---|---|
| 1 | **P01 — baseline** | A named build, machine/settings record, raw frames and observations for each representative route. | One cold run and three warm runs per controlled configuration are recorded; normal capped presentation is recorded separately. Baseline is reproducible and worst views and hitches are identified. |
| 2 | **P02 — isolate** | CPU and GPU captures plus one-variable A/B comparisons for the worst cases. | Each material spike or regression has a measured cause or an explicit unresolved investigation; prioritize work by observed cost. |
| 3 | **P03 — repair and compare** | Small, reversible fixes with matched before/after receipts and gameplay/visual checks. | Each fix improves its targeted metric on the same route and settings, preserves the relevant game behavior and has no unexplained regression. Revert or revise changes that do not help. |
| 4 | **P04 — stability** | Cold/warm startup and streaming traces; memory and resource samples over ten genuine extraction/return cycles. | Loading and first-use hitches are explained, and memory/high-water behavior is reviewed at the same resting view after each return. |
| 5 | **P05 — budgets and production** | Reference hardware and quality settings, evidence-based site budgets, and a repeatable asset/scene review. | Owner agrees the target and any exceptions; new content can be compared with the accepted reference without weakening gameplay checks. |
| 6 | **P06 — integrated acceptance** | Exact-revision CI, relevant grass/woodland checks, a clean Windows package and a final matched-route review. | The candidate meets the agreed goals or has explicitly accepted exceptions, and its receipts and remaining defects are recorded. |

P01–P06 organize the remaining work; the earlier PERF-01–03 and PERF-03.0 labels retain their historical meanings. Performance work supports AF04 and later production without claiming those phases are accepted.

## Baseline: what to capture

Record the commit, build type, machine CPU/GPU, driver, power plan, resolution, renderer, VSync, frame cap, MSAA, meadow range, flashlight and audio settings. Keep raw frame intervals and record the sample size. Use the same machine, route, settings and build type for comparisons; distinguish cold launch from warm runs and capped play from uncapped bottleneck diagnosis.

Capture at least 60 seconds per representative site or segment:

- Police reception and interior traversal, doors and interactions.
- Southern road, western woodland walking and sprinting, creek crossing and rapid camera rotations.
- Active expedition with threat and flashlight off/on, inventory and cooking, extraction and return.

Report median, p95, p99 and maximum frame time; counts over 33.3 ms and 50 ms; and 1% low FPS as 1000 divided by the mean of the slowest 1% of frame intervals. Record CPU process/physics time, draw calls and submitted primitives; capture grass planning/build times and chunk activity if that system is active. Measure GPU time with appropriate GPU tooling rather than treating rendering counters as GPU timings. Capture OS working set and available GPU memory/high-water data separately from Godot's resource counters.

The existing guided gameplay recorder collects operator-labelled segments; those labels do not prove that the actions occurred, and its output is not accepted by the controlled-run comparator. A stationary reception sweep and the synthetic ten-cycle teardown fixture are diagnostics, not substitutes for a real expedition or ten real returns.

## Choose fixes from measured bottlenecks

1. **Startup and first use:** investigate observed main-thread work, cache behavior and cold material or shader use; investigate chunk sampling and uploads when active. Keep scene-tree and rendering mutations on the main thread; bound queues and uploads.
2. **Rendering and restored vegetation:** measure observed rendering costs; investigate spatial batching, culling, distant geometry, interaction shader cost, shadows and material changes when applicable. Preserve near-field vegetation, deterministic placement and player interaction.
3. **Buildings and lighting:** compare shared resources, room/cell-sized batches, visibility and occlusion, collision and shadow casters. Preserve interactive objects, darkness, silhouettes and flashlight readability.
4. **Scripts and physics:** profile actual callbacks, allocations, UI and collision work before changing cadence or behavior. Preserve movement, threat, hearing, footsteps, extraction, inventory and saves.

Make one material change at a time, retain a baseline, and compare all recorded runs. Measure visual and gameplay effects as well as time; source node counts and estimated saved submissions are not measured FPS.

## Proposed targets and regression rule

For the owner's initial reference Windows machine, 1080p is the proposed acceptance resolution; 720p is diagnostic. The provisional 60 FPS goals are median and p95 frame time at or below 16.67 ms, p99 at or below 25 ms, and no unexplained warm gameplay frame above 50 ms. The older p95 ≤25 ms figure is a historical proposal, not a second passing standard. These are targets to review against the real baseline, not an established minimum spec or a measured pass.

Investigate a greater than 10% regression in median-run p95 or p99, or an increase in hitch count. Agree per-site draw/triangle and memory budgets only after real reference measurements. Record exceptions and the decision behind them; do not select only the best run.

## Tools and repeatability

From the repository root, with Godot 4.7.2 configured:

```powershell
python tools/performance/inventory.py --output receipts/performance/source.json
& tools/Measure-CrossroadsWalk.ps1 -GodotExe $env:GODOT_EXE -ReceiptName perf-1080 -Resolution 1920x1080 -SweepSeconds 60 -NormalAudio
& tools/Measure-CrossroadsWalk.ps1 -GodotExe $env:GODOT_EXE -ReceiptName perf-guided -Resolution 1920x1080 -Runs 1 -NormalAudio -Guided
python tools/performance/compare.py receipts/overhaul/baseline receipts/overhaul/candidate
```

The runner defaults to 720p, a five-second sweep and dummy audio. Controlled mode records a stationary sweep at the actual spawn and two short teleported road/woodland segments; these are diagnostics, not the historical continuous South Road walk or real gameplay. The comparator requires three to five compatible controlled runs and rejects guided and woodland-approach captures. Guided labels are qualitative records, not proof of actions. Grass telemetry does not establish active grass streaming.

Runner defaults include 720p and dummy audio; pass explicit settings for the chosen reference. Before using these commands on a new revision, verify their scene, spawn, route, input and receipt assumptions against that revision. Reject incomplete or incompatible receipts. Use distinct receipt names and clean revisions. Protocol 2 adds a one-shot scene census outside the sampled frames and separates intro from Enter-to-ready timing; it is not directly comparable with protocol 1. The census can warm caches, so keep the protocol identical in both runs. In guided mode, navigate to each segment's start, press F9 to begin and again after at least 60 seconds; F10 aborts. Record the actual actions, route and interruptions. Use controlled runs, rather than guided labels, for comparator statistics.

## PERF-03.0 evidence still to close

| Package | Remaining evidence |
|---|---|
| 03.0.1 — source review | Matched rendered before/after runs for changed active content, including station visual and interaction review; grass and woodland review when restored. |
| 03.0.2 — rendering risks | CPU/GPU captures at worst views, with flashlight, atlas and visibility isolation. |
| 03.0.3 — scene inventory | Tracked source inventory, loaded-world census and per-view submitted draws/primitives. |
| 03.0.4 — frame callbacks | Profiler-reviewed hot paths and regression tests for any changed timing. |
| 03.0.5 — collision | Runtime shapes, broadphase/contact cost and physical fixture checks. |
| 03.0.6 — memory | Runtime resources, OS working set and available GPU high-water marks across ten genuine returns. |
| 03.0.7 — streaming | Cold/warm startup and first-use isolation; planning and upload spikes for any active streaming. |
| 03.0.8 — asset standard | Adopt review rules and set numerical site limits from the actual baseline. |
| 03.0.9 — comparison tools | Tool controls, benchmark parsing, rendered census and controlled and guided receipts. |
| 03.0.10 — integration | Exact-revision A01–A05 and relevant grass/woodland gates, clean Windows package and owner acceptance. |

Do not mark a gate accepted solely from source code, a synthetic fixture or headless CI. Preserve raw receipts and any known limitations beside the candidate revision.
