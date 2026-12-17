# PERF-03.0 — Production performance foundation

Approved scope: ten work packages. This branch is the first implementation slice, not acceptance. Baseline: 4b829df156a9d4e07d51ac1024928a79047433c3. Keep AF00–AF02 closeout active and AF03 locked. See [existing standard](../CROSSROADS_PERFORMANCE_STANDARD.md).

| Ticket | First implementation | Remaining evidence |
|---|---|---|
| 03.0.1 | Prior grass, woodland and station source review | Rendered A/B for each pass |
| 03.0.2 | Rendering risk register | GPU profiling, shadow/occlusion tests |
| 03.0.3 | Tracked scene inventory CLI | Live district and triangle survey |
| 03.0.4 | Frame callback index, idle utility polling removed | Full call graph and profiler samples |
| 03.0.5 | Collision declaration counts | Runtime shapes, broadphase and contact cost |
| 03.0.6 | Asset size inventory | Working set, VRAM, 10 return cycles |
| 03.0.7 | Streaming findings | Startup and upload traces, cold/warm runs |
| 03.0.8 | Asset acceptance standard | Set numerical budgets from evidence |
| 03.0.9 | Raw-frame comparison CLI | Sustained routes, packaged and capped tests |
| 03.0.10 | Fix exact plaque resource check | Fresh strict CI and Windows build acceptance |

## First diagnostic commands (repo root)

    python tools/performance/inventory.py --output receipts/performance/source.json
    python tools/performance/compare.py receipts/overhaul/baseline receipts/overhaul/candidate

Use separate receipt names and clean revisions. Same hardware, driver, power plan, resolution, renderer, MSAA, grass, input route and audio mode. Diagnostic short routes are not release acceptance. Do not compare editor and release builds or use headless timings as rendered FPS.

## Acceptance design

Reference hardware is not selected for minimum spec; use the owner's current Windows machine for initial tuning. 720p is diagnostic; propose 1080p as the reference acceptance resolution. Provisional goal: median and p95 <=16.67 ms, p99 <=25 ms, no unexplained warm >50 ms frame. The historical p95 <=25 ms target is a separate legacy proposal, not a second passing standard. Investigate >10% median-run p95/p99 regression or increased hitch count. Record all runs, not just the best. Do not enforce device-independent draw/triangle limits before obtaining a baseline.

Next build out 60-second interior/road/woodland/creek routes, sprint and rapid rotation, flashlight off/on, active threat and extraction, inventory/cooking, normal audio and ten repeat expeditions. Capture cold launch separately from three warm runs and normal capped presentation. Track GPU time separately from CPU process counters, actual frame intervals, renderer memory, OS working set, and high-water marks. No graphics defaults changed. No performance gains measured.

## Protocol 2 and strict CI reconciliation

The rendered diagnostic now records a one-shot live scene census outside the sampled frames: group-wise visible mesh/instance counts, estimated triangle totals (not submitted primitives), enabled collision shapes, active callbacks, light/shadow counts and engine memory counters. Intro and Enter-to-ready timings are separate. The runner supports 720p/1080p, 5–60 second reception sweep and normal audio; road and woodland remain short controlled walks. Example:

    & tools/Measure-CrossroadsWalk.ps1 -GodotExe $env:GODOT_EXE -ReceiptName perf-1080 -Resolution 1920x1080 -SweepSeconds 60 -NormalAudio

Protocol 2 cannot be compared with protocol 1. Engine-reported memory is not Windows working set or reliable GPU memory on every renderer. The survey itself can perturb warm caches; use the same protocol on both revisions. Do not accept a 60-second stationary camera sweep as an expedition traversal.

CI run 49967581369 passed A01 and A03; A04 physics (688 checks), rendered startup, police/safehouse, movement, interactions, geometry and acoustics passed. Reusable library passed 95 scenes but the wrapper expected 91. Use the exact reviewed JSON inventory count (the smoke still checks the exact scene set) and execute performance tools in A01. A05 was skipped; rerun the full chain. The logged 353 station source meshes, 68 batches and estimated 285 saved submissions establish runtime batching activity, not FPS improvement.

## Guided actual gameplay recording

From a clean Windows candidate with Godot 4.7.2:

    & tools/Measure-CrossroadsWalk.ps1 -GodotExe $env:GODOT_EXE -ReceiptName perf-guided -Resolution 1920x1080 -Runs 1 -NormalAudio -Guided

The guide uses an ephemeral profile and the normal game controls. The window title and log show the next segment. Navigate to its starting point, press F9 to record, play for at least 60 seconds, then press F9 again to finish. The next segment waits for F9 before recording. F10 aborts with a failed receipt. Complete police interior/doors, road traversal, woodland sprint/turns, creek crossing, inventory/cooking at the station, active threat, and extraction/return. Record visual and gameplay observations, actual route, settings and any interrupted segments. Do not intentionally alter settings during capture. Guided labels are operator annotations, not automatic proof of actions; the comparator rejects them. A separate controlled run must be used for regression statistics. The 10-cycle rendered fixture checks census geometry/collision counts and node teardown; it does not establish full-game memory stability. For that, record ten genuine extraction/return cycles and compare the same resting view, working set and VRAM at each return.

## Evidence gates (all ten must be accepted)

| Gate | Required proof |
|---|---|
| 03.0.1 | Matched before/after rendered runs for grass, woodland and station; accepted visual/interaction differences |
| 03.0.2 | CPU/GPU capture at the worst views; flashlight/atlas/visibility isolation and measured disposition |
| 03.0.3 | Tracked source JSON plus real loaded-world census; per-view submitted draw/primitive samples |
| 03.0.4 | Frame callback index and profiler-reviewed hot paths; no changed interaction timing without regression tests |
| 03.0.5 | Runtime collider counts and physical fixture gates; collision CPU sample |
| 03.0.6 | Source sizes, runtime resource counters, OS working set and GPU high-water marks after ten real returns |
| 03.0.7 | Cold and warm startup, streaming sampling, planning and upload spikes, shader first-use isolation |
| 03.0.8 | Asset review rules adopted, provisional limits reconciled, numerical site limits based on real reference baseline |
| 03.0.9 | Python tool controls, benchmark parse and rendered census fixture, controlled and guided receipts |
| 03.0.10 | Exact-revision A01–A05 green, relevant woodland/grass gates green, clean Windows package and owner acceptance |

No gate is green solely because its code exists or a headless test passes. Keep the PR in draft until actual evidence is available.
