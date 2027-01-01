# Two-storey house review

Run [walk.tscn](walk.tscn) with **F6** in Ashfall using Godot 4.7.2. This yard runs independently of the campaign. It has no expedition, save profile or loot rolls. Both properties use the AF06 house controller, materials, household fixtures and garden kit. Furniture comes from the shared [household collection](../../../scenes/props/household/). The [village detail pass](../../../tools/art/reclamation/village/details.gd) supplies the small objects.

**1** brings you to The Watchmaker. **2** brings you to Orchard House. Walk with **WASD** and aim with the mouse. Press **E** to try a door or drawer, **F** for the flashlight, **N** to switch between daylight and night and **F1** to hide the overlay. **Esc** releases the mouse. Click to resume.

| Scene | Inside dimensions | Fenced lot | Details |
| --- | --- | --- | --- |
| [T01](../../../scenes/buildings/houses/t01.scn) | 7.56 × 8.48 m | 12.36 × 16.28 m | Cream render, blue gable, front study, two bedrooms and an upstairs sitting room. |
| [T02](../../../scenes/buildings/houses/t02.scn) | 8.88 × 9.54 m | 13.68 × 17.34 m | Buff brick, green balcony, dining room, three bedrooms and a damaged hip roof. |

## Placement

Both packed scenes stand on level ground. The origin is at the inside rear-left corner of the ground floor. Street frontage faces +Z. Set the origin 0.32 m above the ground. The upper floor is 2.80 m above the origin. Leave space outside both fence gaps for the approaches. The yard ground itself belongs to the host scene.

The properties have unique T01 and T02 door and storage keys. Assign a new ID and bake again before using a second copy in the same expedition. Neither property has a campaign address.

## Editing and verification

[The floor plan file](../../../tools/art/two_storeys/plans.gd) defines the rooms, door and window cuts, furniture and paths. Room and furniture coordinates use centimetres. Garden coordinates use metres. The [baker](../../../tools/art/two_storeys/bake.gd) writes only the two packed houses. Run these commands from the project root. You can run the walkthrough and the check without rebaking.

```sh
godot --headless --path . --script res://tools/art/two_storeys/bake.gd
godot --headless --path . --fixed-fps 60 --script res://dev/reviews/two_storeys/check.gd
```

The check walks each property in both directions, climbs and descends the stairs, visits the balcony, cycles the doors and uses the player camera to open and close storage on both floors. For faster layout work, append `-- --quick` to the bake command to skip contact shading. Run the full bake before shipping.
