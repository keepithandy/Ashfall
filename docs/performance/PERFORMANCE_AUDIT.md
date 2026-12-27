# Initial source audit and risk register

**Historical audit:** The findings below describe the pinned source, not current main. As of `fade63d`, low vegetation and parked vehicles are disabled, grass processing is stopped by the parent, and the countryside and distant-landscape instances disable trees. The retained node, other nature setup, and any residual cost require runtime verification. Prioritize the [current performance roadmap](PERFORMANCE_MASTER_PLAN.md); reassess vegetation findings when restored.

Pinned source: 4b829df156a9d4e07d51ac1024928a79047433c3. Source inspection only; no runtime attribution.

| Finding | Evidence | Priority / next measurement |
|---|---|---|
| Grass sampling yields, but reset, planning and final MultiMesh creation remain synchronous | scripts/environment/grass/grass_coverage.gd | Critical: time each stage, especially settings changes and movement |
| Grass planning allocates/sorts candidate dictionaries every qualifying replan; existing tier hysteresis is 3 m | same | Profile before restructuring; preserve deterministic roots |
| Woodland render cells now 64 m and scrub 160 m; smaller bounds may increase submitted batches | scripts/environment/crossroads_background_dressing.gd | Compare camera rotation and walking, keep placement unchanged |
| Live station batches opaque repeated detail, but retains hidden source nodes; batching also has startup cost | scripts/architecture/police_station_static_batches.gd | Count actual draws and memory; test transforms, material appearance, interactions |
| Positional shadow atlas is forced to at least 4096 with 32-bit depth and a large flashlight slot | scripts/levels/crossroads_scene.gd | Critical: isolated flashlight shadow and atlas A/B; no darkness changes yet |
| Nature builds large tree population and 2100 scatter attempts; startup cost is not timed per phase | same | Log construction milestones and first controllable frame |
| Field physics tick includes ray target, encumbrance, threat, equipment, cooking and HUD | scripts/levels/crossroads_expedition.gd | CPU profiler per function; preserve interaction responsiveness |
| Player uses physics step probes, move_and_slide, per-frame view/light | scripts/levels/exploration_player.gd | Profile on stairs and uneven ground; do not reduce tick rate |
| Police utility process only needed while flush timer active | scripts/architecture/police_station_infrastructure.gd | First fix: enable process only when flushing; verify controls, timer, audio |
| Station authored scene has 1300 MeshInstance3D, 147 CollisionShape3D, 116 StaticBody3D, 14 AnimatableBody3D, 8 OmniLight3D | scenes/buildings/crossroads_police_station.tscn | Static counts, not visible draws or runtime totals; preserve physical targets |
| 103 authored scenes, 129 production GDScript files, 330003360 tracked asset bytes | pinned tree | Source bytes are not RAM/VRAM; largest GLBs ~15 MB each; inspect embedded textures/import sharing |
| Benchmark has 5-second sweep and 10 m walks, dummy audio, no sustained route or measured GPU time | tests/profile_crossroads_walk.gd; tools/Measure-CrossroadsWalk.ps1 | Diagnostic only; add representative route and receipt metadata |
| AF00 A01 audit failed on a partial police plaque resource string | Actions run 49964366673, job 154007055244 | Replace prefix assertion with exact existing SVG paths; retain strict missing-resource gate |

No proof of a dominant FPS bottleneck. Do not reduce density, change renderer, remove collision or lower lighting until matched tests justify it. Inventory scans all tracked scene declarations and production frame callback definitions; it does not recursively expand packed scenes or infer execution frequency. Runtime profiler and Windows package verification remain mandatory.

## Frame callback source review

CI inventory at f355cccb5c7e60559d44d4a2c18934a5fbb1f1a7 reports 20 scripts with top-level frame callbacks (130 GDScript files total). The index includes non-live review and lab code; do not mistake these for concurrent Crossroads callbacks.

- Live: grass planning/build, controller movement/view/light, expedition tick and threat steering are first profiler targets. Threat steering can issue three clearance rays per candidate angle; preserve sensing and blocked movement before reducing cadence. Environmental audio recomputes room/acoustic blend and advances night, creek, woodland and physical presence each physics tick. Field cues already bound obstruction sampling and skip silent voices.
- Live station: utility flush now disables idle process; ambience checks a small light list and fades hum; drawer and inherited door motion already disable physics after finishing. Expedition props advance lid dictionaries every physics tick; consider active-only lid processing if profiles show meaningful cost.
- Settings: per-frame countdown only performs work while a display revert is pending; profile rather than rewrite the safety mechanism.
- Isolated review/lab: grass camera, mature woodland, safehouse audio/infrastructure and controller, police review and shell, and cooking playtest are not all live Crossroads costs. Preserve review behavior and test separately.
- Confirmed CI receipt at 289d43a: station batching replaced 353 individual source visuals with 68 batches (estimated 285 submissions removed); A04 physics passed 688 checks, movement 57/57, station and other independent fixtures passed. Library count mismatch was wrapper-only; subsequent A01/audit and synthetic controls passed. No measured hardware FPS attribution.
