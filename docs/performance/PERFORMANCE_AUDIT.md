# Initial source audit and risk register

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
