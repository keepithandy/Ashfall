# Performance review for new assets

> Current Crossroads note (source `fade63d`): low vegetation and parked vehicles are disabled, and countryside/distant trees are disabled. Apply grass, woodland and vehicle performance/visual reviews when those systems are restored. Establish numerical budgets from current measured reference runs; the cleanup alone does not establish FPS or acceptance. See the [performance roadmap](PERFORMANCE_MASTER_PLAN.md).

All new assets and scene passes must record target scene, reuse strategy, mesh/surface/triangle counts at each LOD, material and texture sizes/formats, transparency, shadow policy, collider shape count/type, script activity and streaming cell. Imported textures and meshes need an estimated and measured memory footprint where feasible. Do not use source file size as VRAM.

| Category | Required design review |
|---|---|
| Buildings | Shared meshes/materials; spatial or room-local batches for immutable detail; occlusion A/B; simple physical surfaces; independent doors and loot |
| Furniture | Reuse materials and mesh resources; preserve ray targets and animated parts; detail LODs |
| Loot/food | Reusable textures and materials where visually appropriate; no unnecessary physics or idle polling; preserve pickup and inventory state |
| Woodland | Spatial batches; distant geometry; shadow and culling policy; deterministic placement |
| Grass | Bounded resident chunks; stable LOD transitions; measured sampling and upload peaks |
| Terrain | Tile/cell visibility; geometry and collision resolution; avoid unnecessary layers |
| Lighting | Measure overlap and shadow resolution; retain flashlight and horror readability |
| Audio | Limit simultaneous voices by design; profile memory and active mixing; preserve threat and interaction cues |

Before merge: matched before/after receipts or an explicitly recorded exception with reason and follow-up; strict import and gameplay smoke; visual comparison under normal light and flashlight; no unexplained regression. Numerical per-site resource limits will be established after the Windows baseline. Never silently alter default graphics, physics, saves or gameplay to meet a budget.
