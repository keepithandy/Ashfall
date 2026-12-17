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
