> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads — Western creek district

## Design
Extend the existing twelve-house settlement, civic buildings, village road and farm tracks into a believable rural village edge. The western lowland outside the cart track now contains a winding shallow drainage creek; the east and west margins have six compact wooded hills. No new residential shells or missions in this slice.

- Shared 2 m terrain profile shapes the creek bed and slopes; elevation descends north at 0.45% grade. Shoreline geometry samples actual triangle heights. Seasonal ends feather into the surrounding terrain; the water is not a hydrology simulation.
- Three-dimensional timber footbridge with collidable walking surface and rails; curved trail from the west track and western overlook trail. Original main road and mission locations unchanged. West cart track retains every original waypoint and adds intermediate bends.
- Terrain shader adds wet mud/leaf-litter along the channel. Opaque animated water has restrained specular ripples for the Compatibility renderer; no refraction, buoyancy, swimming or water audio in this slice.
- Up to 60 extra grounded ridge trees, 2,800 targeted grass attempts, 1,500 creek-bank clump attempts. Real counts are emitted at runtime, not promised. Existing spatial LODs retained and no grass is planted in the channel or on paths. The new bank batches have a finite visibility range.
- Bridge and trail surfaces route through the existing wood/gravel footstep classifier; existing sound recordings/fallbacks remain.

## Acceptance
Run the Godot 4.7.2 headless smoke script `res://tests/smoke_crossroads_creek.gd` and the existing Crossroads startup, surface routing, background relief and expedition walkthrough tests. Inspect the creek both day and night, walk across both directions, inspect bank intersections and verify all mission/house approaches. Compare CPU/GPU frame time and memory on target Windows hardware. No Godot run or visual acceptance has been performed for this candidate. No save schema, monster, economy or objective changes.
