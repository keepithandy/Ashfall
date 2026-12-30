# PERF-04 — Runtime hot-path optimization

Status: historical initial proposal. [#97](https://github.com/keepithandy/Ashfall/pull/97) and [#98](https://github.com/keepithandy/Ashfall/pull/98) subsequently merged; #98 includes runtime changes including HUD guards, inventory mass caching and idle callback reductions. Matched current-build performance benefit and integrated acceptance remain unverified. The scope and approval text below is preserved as originally drafted; use the [current plan](PERFORMANCE_MASTER_PLAN.md) for the work order.

## Scope
Complement open PR #97 (startup and grass streaming), not duplicate it. Target steady-state CPU work in Crossroads, preserving visual quality and gameplay.

- P04.1: Profile `scripts/levels/crossroads_expedition.gd` `_physics_process`, `_apply_encumbrance`, `_refresh_hud` and environmental audio on a matched route. Separate CPU and GPU bottlenecks.
- P04.2: Investigate caching derived encumbrance on inventory/equipment changes, with explicit invalidation for all mutation and reset paths; retain immediate movement effects.
- P04.3: Avoid redundant HUD text/style updates when displayed values are unchanged; preserve extraction progress, injury feedback and interaction focus latency.
- P04.4: Inspect expedition prop lid processing and environmental audio for idle work; only optimize measured hotspots. Preserve sound transitions and physical interactions.
- P04.5: Compare baseline and candidate on identical Windows build settings, route, seed and hardware; report median, p95/p99 frame time, spikes and memory. Run repeated trials and existing relevant regression tests.

## Acceptance
No changes to grass streaming, renderer, density, lighting, physics tick rate, threat behavior, save format or roadmap phase ordering. No throttling interaction rays or extraction interruption checks. Demonstrate a repeatable improvement beyond run-to-run noise without regression; otherwise revert ineffective changes. Record exact revisions and test conditions. Existing PERF acceptance remains open until rendered evidence is recorded.

## Review decision
Approve scope before runtime implementation. The source audit identifies candidates, not proven bottlenecks. ROADMAP.md remains unchanged.
