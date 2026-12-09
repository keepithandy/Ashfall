# Gravel surfaces and route margins

The West and East Back Tracks, the twelve home approaches, Blue Sill's two walks, both road shoulders and five public aprons now use photographed gravel. The tracks have two compacted traffic bands with a lighter scatter between them. The yard walks have broader foot wear, and the shoulders carry more gravel beside the asphalt. Irregular margins reveal the existing soil and vegetation where the strips end.

| Material | Photographed scale | Use |
| --- | ---: | --- |
| Gravel Ground 01, Rob Tuytel | 3 m tile | Farm tracks, yard approaches and road shoulders |
| Gravel Floor 02, Dimitrios Savva and Jenelle van Heerden | 2 m tile | Five public approaches |

The eight original 2K maps supply color, relief, roughness and occlusion with 3D compression and mipmaps. [Material checksums and attribution](../assets/materials/routes/receipt.json) · [Gravel Ground 01](https://polyhaven.com/a/gravel_ground_01) · [Gravel Floor 02](https://polyhaven.com/a/gravel_floor_02)

## Verification

- The before and after records matched **60,890 triangles across 28 route meshes** and all **12 road, ramp and terrain collision sources**. The comparison included both Blue Sill walks, both farm tracks, the asphalt, sidewalks and public aprons. [Baseline](production-assets/pass-07/validation/p07-routes-baseline.json) · [Refit](production-assets/pass-07/validation/p07-routes-refit.json)
- Godot checked all **23 gravel assignments**, including map identity, physical scale and the strip coordinates used for fading. A rendered probe used solid sample colors to verify the ground shows through at the sides and ends, and both traffic bands remain visible. [Render probe](production-assets/pass-07/validation/gravel-shader.log)
- On Windows, the **v0.3.0-playtest.1** intro and startup passed along with 66 script parses, the 39-scene library, geometry, sky, ledger, persistence, monster, kitchen and house checks. The controller completed the **258.4 m Blue Sill loop** and **504 m continuous extraction route**. [Crossroads physics](production-assets/pass-07/validation/physics.log) · [Validation summary](production-assets/pass-07/validation.json) · [Tested source hashes](production-assets/pass-07/tested-files.json)

Final side-by-side scene comparisons remain paused. The render probe verifies the blend behavior with controlled colors. Full-field visual acceptance and route performance on other hardware remain open.
