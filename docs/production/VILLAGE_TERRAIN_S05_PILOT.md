# Village terrain — S05 pilot

Baseline: main `fade63d16517058c583e8a59ad5d911db6671219`, terrain profile blob `54c9bf6809de5f0e65042d84871efea3d89da022`. The original [Blue Sill hillside](../CROSSROADS_HILLSIDE_PLAYTEST.md) informed this work. Its former house is not present in the current active `HOMES` array. S05 is a reserved future plot, not a constructed house.

## Current source survey

The existing `tools/survey_af04.gd` sampled 19 authored routes and 30 reserved plots using the shared profile and triangle-interpolated surface in a separate Godot 4.8 headless project. At its sampled control points the main road ranges from -0.93 to 2.99 m and the east lane from -0.52 to 9.30 m; reserved-plot centers range from -1.44 to 13.94 m. These are sampled points, not whole-map extrema. Highest measured three-metre approach grades include S04 25.6%, S03 18.2%, E03 16.4%, and E02 13.8%; investigate them separately before building. The current S05 center is (32, 122) at 6.88 m and its sampled three-metre approach grade is 9.6%. No live route or collision acceptance is implied by these profile measurements.

The earlier Blue Sill hillside, road bend, east lane and swale remain in the terrain profile. This pilot adds a small, feathered grade adjustment at S05 without reintroducing a house, changing the road layout, or adding a collision mesh. The shared profile feeds terrain geometry; verify the integrated scene and physical traversal separately. S05 is not yet a level foundation.

## Measurements

Independent comparison with Godot 4.8 sampled the interpolated surface in the S05 vicinity: maximum absolute height change 0.25 m; maximum 1 m cardinal grade in the measured region 29.99% before and after; peak grade along the S05 access at 100 intervals 10.05% before and after. Average cross-plot grade from x=28 to x=36 at z=122 changed from about 15.4% to 9.13%. These are bounded samples, not proofs of continuous gradients or controller walkability.

## Validation and next review

`godot --headless --path . --script res://tests/smoke_village_terrain_pilot.gd` screens the plot approach, localized grade, surface interpolation and absence of restored homes. `tests/smoke_crossroads_natural_terrain.gd` screens the existing natural terrain. On the candidate, both checks passed in Godot 4.8, as did `tests/smoke_anchor_physics.gd` (738 checks, zero failures); that physics fixture covers general world/road/station checks, not a S05 controller walk. This is not the project's Godot 4.7.2. Review the integrated terrain in day and night, walk the plot approach in both directions with the real controller, check collision and nearby routes, and compare performance on a pinned Windows build before acceptance. The steep S04 approach warrants its own measured follow-up rather than a change bundled into this pilot.
