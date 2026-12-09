# Crossroads public buildings

The general store, community hall, workshop, utility station, depot, equipment shed and South Road safehouse have new exterior finishes and fitted interior details. This checkpoint uses the existing Crossroads scene and the **v0.3.0-playtest.1** intro and launcher.

| Location | Construction and finish |
| --- | --- |
| General store | Brick plinth, warm render, framed display glazing, drip sills and a braced metal canopy |
| Community hall | Brick base, painted render, fitted window frames and an interior dado with ceiling fittings |
| Workshop | Concrete-brick lower walls, cooler render, hooded louvres, steel trusses and suspended fittings |
| Utility station | Concrete-brick outer walls, weatherproof vents and a painted interior behind the existing switchgear |
| Depot | Horizontal timber siding with fitted corner stops and braced roof framing |
| Equipment shed | Profiled red steel siding, timber posts and girts, and rear vents |
| South Road safehouse | Low stone plinth, painted lining and a shallow pitched roof draining away from the entrance |

The six gabled buildings have formed metal panels, closed gables, folded ridge caps and open eave gutters. Downpipes end near sampled ground level. The safehouse retains its battery entrance light and recovery desk task light. The other ceiling fittings are unpowered.

The brick, stone, concrete-brick, clapboard and profiled steel use twenty original 2K maps with mipmaps and 3D compression. The acquisition receipt records scale, author, source and checksums. [Material receipt](../assets/materials/public/receipt.json) · [Poly Haven CC0 license](https://polyhaven.com/license)

## Verification

- The collision records match across **203 shapes** in seven buildings and the hall ramp. The comparison includes world transforms, box sizes, the ramp mesh, layers, masks and registered expedition targets. [Baseline](production-assets/pass-04/validation/p04-collision-before.json) · [Refit](production-assets/pass-04/validation/p04-collision-after.json)
- Godot 4.7.2 on Windows passed all twelve residence approach checks, four public-interior round trips, both safehouse and expedition interactions, and the continuous **504 m** extraction route. The new checks found seven finished shells and thirteen primary roof planes. [Crossroads receipt](production-assets/pass-04/validation/physics.log)
- The remaining checks cover 63 script parses, headless and graphical import, 39 reusable scenes, normal intro and startup, sky occlusion, geometry, ledger, persistent condition and the monster. Startup reached the world after confirmation and measured 92 of 96 lit samples. [Validation summary](production-assets/pass-04/validation.json) · [Tested source hashes](production-assets/pass-04/tested-files.json)

The original buildings and first refit candidate were reviewed in daylight and at night. Final comparison images are on hold at the owner's request. Optional audio recordings, gameplay performance measurements and owner playtest acceptance remain open.

One graphical editor check ended with a Windows access violation after scene construction. The rerun with access to the Godot editor cache passed. [Passing editor log](production-assets/pass-04/validation/editor-import.log)
