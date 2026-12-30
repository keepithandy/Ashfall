# Verbove nature and ground clutter

**[Open the Blender library](Ashfall_Ground_Clutter.blend)** to edit all 18 assets. On GitHub choose **Download raw file**. Textures are packed. Each asset has its own named collection. Use Material Preview to see the scan textures and vertex colours together.

For a single asset at the origin, choose **File → Import → glTF 2.0** in Blender and select a file from [groups](groups) or [plants](plants). Each GLB is self-contained.

![Nine clutter groups on the left and nine ground cover models on the right, labeled with their file names](index.jpg)

The preview enlarges small plants for identification. Both file formats use metres. The Blender library spaces out the parent empties for browsing. To export one edited collection, move its parent empty to the origin with **Alt G**, select the parent and its children, then export selected objects only. Save your edits under a new name.

## Find the originals

- [Ground clutter](../../../scenes/props/ground_clutter/) contains the Godot woodland, river and scatter groups. The main mesh ends in `_Salvage`, loose litter in `_Windblown` and low growth in `_Regrowth`. Hide those layers individually. Scanned twigs, pots and tins are separate objects. See [scan credits](../../../scenes/props/ground_clutter/SOURCES.md).
- [Reclaimed nature](../../../scenes/nature/reclaimed/) contains the nine plant and leaf scenes. Each GLB matches the original `.scn` filename.
- [Verbove clutter](../../../scenes/levels/verbove_clutter.scn) places groups on the map. The Blender files contain no map, collisions or ground contact decals.

The exports preserve the mesh layers, UVs and local pivots. Blender materials approximate the Godot shaders. Wind, ground blending and procedural weathering stay in Godot. The clutter shader uses vertex alpha to select a finish, so these copies use opaque vertex colours. Editing this library does not change the game.

## Rebuild from Godot

These commands overwrite the GLBs and Blender library. Run from the project root after Godot imports the project. Tested with Godot 4.7.2 and Blender 4.5.3.

```sh
godot --headless --path . --script res://dev/blender/ground_clutter/export.gd
blender -b --factory-startup --python-exit-code 1 -P dev/blender/ground_clutter/build.py
```
