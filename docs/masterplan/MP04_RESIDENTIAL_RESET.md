# MP-04 — Residential reset

Source candidate: remove all twelve residential placements (including live WornWhite replacement), private yard paths, residential terraces, fences and residential loot registries. Assets and historical placement definitions remain. Three former residential sheds are retired; civic and commercial destinations, six mission cases, police station, agricultural buildings and creek crossings remain. The two redundant northern back-road returns are removed; the north–south spine, south access and district lane connections remain. No gameplay code or persistence schema is removed. Legacy house-specific acceptance tests require reconciliation; this is not runtime acceptance.

Next: reserve thirty plots with terrain-following markers and access; review grade, collision, sightlines, road termination, village sidewalk extents and all startup/mission regressions before merging.

## Plot staking candidate

Thirty footprint markers and short access strips, in five groups (8/8/5/4/5). All positions were screened against source route centerlines, nominal widths, protected facility approximations, working fields and previously selected footprints. Adjustments to the preview were made to avoid conflicts. Plot pads follow physical terrain; grading and final parcel boundaries remain unaccepted. Northern back-track returns removed, sidewalks shortened to village stations -185 to 195. Six commercial mission sources and police reception retained. Actual sightlines, grade, collision, startup and legacy-test reconciliation remain pending.

## Full-map grass integration

Crossroads now includes one 1400 × 1500 m streamed grass coverage instance. All 30 plot reservations and accesses remain excluded from grass, as do protected road, water, cultivated and facility masks. The twelve legacy residences remain absent from the live scene. Fixed overlapping grass passes are retired; other natural and agricultural features are retained. Runtime and visual acceptance remain open.
