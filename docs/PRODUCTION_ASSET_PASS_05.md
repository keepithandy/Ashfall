# Foliage geometry and walking timings

Grass placements now reuse four close meshes and four distant meshes. The close grass and tree crowns share vertices with identical positions and surface attributes. A headless comparison expanded the indexed triangles across 22 meshes and matched all positions, normals, UVs, colors and materials. Stored vertices in those meshes fell from 930,726 to 437,959. Distant grass uses 40% fewer triangles per clump by retaining the upper bend and blade tip. Placement, scale, materials, transitions and tree collision come from the existing sources. [Topology receipt](production-assets/pass-05/validation/foliage-topology.log)

## Walking timings

| Segment | Median before → after | 95th percentile before → after | Submitted primitives before → after |
| --- | ---: | ---: | ---: |
| South Road | 14.051 → 13.925 ms | 15.993 → 16.042 ms | 12,468,990 → 12,348,230 |
| General store | 4.828 → 4.284 ms | 5.534 → 5.117 ms | 8,153,081 → 8,057,779 |
| West woodland | 9.266 → 9.168 ms | 10.641 → 10.591 ms | 11,965,745 → 11,872,149 |

The reported values are medians of three per-run statistics. Three baseline runs preceded three refit runs. Each run enters through the normal intro and uses the player controller on the same short segments with local starts. The game stays in the preparation phase. The flashlight is on in the store and off outdoors. Measurements used Godot 4.7.2 in Compatibility mode at 1280 × 720 with VSync disabled on Windows, on an RTX 4080 SUPER with driver 610.60. The store median fell by 11%. Road and woodland changes were small. Performance over a full expedition and on other machines remains open. [All six runs](production-assets/pass-05/walk-timings.json)

## Verification

Godot passed the 64 script parses, 39-scene library, normal startup, sky, geometry, ledger, persistence, monster and Crossroads physics checks. The latter exercised all twelve homes and the continuous 504 m extraction route. The intro and launcher still report **v0.3.0-playtest.1**. Screenshot comparisons are paused. [Validation summary](production-assets/pass-05/validation.json) · [Tested files](production-assets/pass-05/tested-files.json)

The timing runner writes logs and JSON under `receipts/overhaul`.

```powershell
& tools/Measure-CrossroadsWalk.ps1 -GodotExe $env:GODOT_EXE
```
