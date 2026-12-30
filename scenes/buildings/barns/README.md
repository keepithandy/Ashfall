# Ashfall · Four farm buildings

The four .scn files in this folder are the placeable buildings. In Ashfall, open `res://scenes/buildings/barns/`. In a separate Godot project, copy the complete `ashfall_barns` folder from the ZIP into the project root, allow texture import to finish and open `res://ashfall_barns/`. Tested in Godot 4.7.2 with the Compatibility renderer.

| Scene | Floor in metres, X × Z | Door bay¹ | Footsteps | Identifying features |
| --- | ---: | ---: | --- | --- |
| `threshing_barn.scn` | 15.80 × 9.40 | 3.76 m | Soil | Patched boards, gable vents, split zinc roof and sacks of grain |
| `cattle_byre.scn` | 18.30 × 8.40 | 3.24 m | Concrete | Twin vents, limewash over brick, broken glazing, stalls and dead lamps |
| `thatched_barn.scn` | 13.20 × 8.20 | 3.32 m | Soil | Bound hip seams, raised eaves, drying corn and a woven sieve |
| `hay_barn.scn` | 16.40 × 10.00 | 4.05 m | Wood | Sliding rail, open loading hatch, loft pulley and tied bales |

¹ Nominal width between bay centres. Jambs, leaves and hardware narrow the opening. Dimensions cover the floor. Eaves, doors and the hay hoist project beyond it.

## Place a building

1. Drag a scene into the 3D view. Keep scale at 1 and turn the root around Y. Local **+Z faces the yard**. The pivot sits at the centre of the finished floor.
2. Grade a level pad, typically 3–5 cm below that pivot. The plinth extends 25.8 cm below the floor. Build up any deeper slope and join a steep approach with a separate ramp. Allow clearance beyond the floor for open doors, roof overhangs and the hay hoist.
3. Use the local `Approach`, `Doorway` and `Inside` markers for route or spawn alignment. If the level uses navigation, bake its navigation mesh after placement. The markers do not create paths by themselves.
4. Duplicate the scene instance. Edit the root properties to change its finish without duplicating meshes or materials.

## Vary the finish

| Inspector control | Effect |
| --- | --- |
| Wear Pattern | 0–99. Moves the weathering pattern in local space. Turning the building keeps the pattern in place. |
| Weathering | 0–1. Adjusts paint loss, moss, staining and oxidation. The broken geometry stays the same. |
| Wetness | Set any negative value to follow the material's rain level. Use 0 for dry and 1 for soaked. Verbove supplies rain through the Post Lab. |
| Wall Ivy | Hides or restores the wall runners and their shadows. |
| Loose Debris | Hides or restores loose ground scatter and its shadows. Fixed fittings remain. |

Try pattern 57, weathering 0.92 and wetness 0.83 with both dressing switches off for a heavily weathered, exposed site.

## Runtime

The buildings share resources between copies. Short-range details and shadows cull in stages. Around 185 metres one simplified shell replaces the detailed exterior. The same physical shell stays in place at all distances. Collision is static on layer 1, with gaps in the actual boards, windows and roofs. Doors are fixed open. Lofts and equipment are scenic.

The map owns terrain, fence runs, exterior clutter, route markers, gameplay and loot. Start from these four files when placing on another map. A copy taken directly out of a Verbove farmyard can include its site-specific ground and fence pieces.

In the Ashfall source checkout, `godot --headless --path . --script res://tests/smoke_barns.gd` runs the blank-map tests. The optional authoring command `godot --headless --path . --script res://tools/verbove/bake_farmsteads.gd -- --barns-only` regenerates these four base scenes. It overwrites edits to the originals. Save instance overrides in the destination map. The standalone ZIP needs neither the generator nor the game.
