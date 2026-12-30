# Ashfall development scenes

For the police station alone, double-click [Open Ashfall Station.cmd](../Open%20Ashfall%20Station.cmd) or run the [station walkthrough](reviews/station/police_station_full_review.tscn) with **F6**. Use **E** for fixtures, **N** for night and **P** to cycle repair stages.

On Windows, double-click [Open Ashfall Labs.cmd](../Open%20Ashfall%20Labs.cmd) with Godot 4.7.2 on your PATH or set `GODOT_EXE` to its full path. In Godot, open [labs.tscn](labs.tscn) and press **F6**. **F5** still starts the game.

Click a scene to open it. With the keyboard, use **Left / Right** to change tabs, **Up / Down** to choose a scene and **Enter** to open it. **F9** returns to the same selection. In the labs, **F1** hides the interface and **F4** reloads the scene.

| Lab | Starting point |
| --- | --- |
| [Player model](labs/character/character.tscn) | Inspect the existing rig, pause a pose and focus on individual joints. |
| [First-person equipment](labs/equipment/equipment.tscn) | Check hand placement, flashlight, watch and tin beside a single wall. |
| [Testing our guns](labs/guns/guns.tscn) | Compare the 1911, side-by-side shotgun and bolt-action hunting rifle on paper and steel. |
| [Prop studio](labs/props/props.tscn) | Turn one existing object at a time and compare dimensions and materials. |
| [Movement](labs/movement/movement.tscn) | Compare Natural and Classic movement on stairs, slopes, curbs, low ceilings and the braking lane. Adjust the pack from 0 to 8 kg while moving. |
| [Threat model](labs/threat/threat.tscn) | Switch the existing threat between idle and walk without starting an encounter. |
| [Lighting](labs/lighting/lighting.tscn) | Adjust light direction and shadows on the transit shelter. |
| [Footstep audio](labs/foley/foley.tscn) | Compare the same footstep take across surfaces and distances. |

The [existing reviews](reviews/README.md) cover the station, kitchen, field interface, doorway, grass and two woodland views. **F4** resets the kitchen. See [player checks](../docs/player_labs.md) for the rig, grip and movement details.

## Working in the editor

Open any linked scene directly and run it with **F6**. The shared camera, controls and measurement floor live in [shared](shared/). Keep gameplay content in `scenes/`, `scripts/` and `assets/`. Reuse those resources from `dev/` so changes appear here and in Crossroads. The small [checks](checks/) folder supports the storage test. The Windows export excludes this directory.

Crossroads shares the [Natural controller](../scripts/levels/natural_player.gd), [gun handling](../scripts/firearms/) and gloved first-person rig with the labs. It also supports a flashlight, a wristwatch and six fitted food grips. Follow the [field walkthrough](../README.md#try-the-field-kit) to test the live inventory and cooking loop. The separate full-body rig stays in the lab. [The Windows preset](../export_presets.cfg) and [package check](../tools/check_release_pack.gd) enforce that boundary.

[The directory](catalog.gd) lists each entry and its controls. After changing a scene, run `./tools/Check-Labs.ps1` from the repository root with `GODOT_EXE` set. Add `-Import` on a fresh checkout. The checks open every scene, exercise controls and verify return, reset and cleanup.
