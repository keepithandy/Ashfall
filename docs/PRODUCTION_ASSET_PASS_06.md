# Crossroads kitchen and washroom fittings

The six kitchen homes now have fitted sinks beside their ranges. Each sink has a recessed pressed-steel bowl, a strainer, a ribbed draining board, a tap and a tiled splashback. The cabinets fit the three existing kitchen plans. Blue Sill and Blue Porch use the aisle side of the range to clear the closer exterior wall. White houses and longhouses use the wall-side bay.

The ranges now have recessed ovens with glazing and visible racks, formed enamel panels, burner assemblies and separate feet. South White Yard's existing bathroom has a refitted porcelain toilet and washbasin, a waste trap, two splashbacks and a tiled floor with a slim threshold. Formed bowls, clay pots and draped towels add detail to the existing furnishings. All twelve homes have unpowered ceiling fittings. The new fixtures use the existing Crossroads scene and home placement.

## Godot checks

- All **712 existing residential collision shapes** matched the baseline, including the range and bathroom colliders. Searchable drawer IDs, the benchmark door IDs and the residential lights matched. Six new cabinet colliders fit without intersecting the original shapes. [Baseline](production-assets/pass-06/validation/p06-interior-baseline.json) · [Refit](production-assets/pass-06/validation/p06-interior-refit.json)
- The player controller reached and left every fitted kitchen, and a ray hit each cabinet's collider from the aisle. The bathroom round trip, all twelve homes, twenty entrances and sixteen original side rooms also passed. [Crossroads physics](production-assets/pass-06/validation/physics.log)
- Mesh tests covered outward winding and open recesses in the kitchen bowl, toilet and washbasin. The sampled kitchen bowl was about 169 mm below its draining board. [Geometry check](production-assets/pass-06/validation/geometry.log)
- The Windows run passed 65 script parses, headless import, 39 reusable scenes, the **v0.3.0-playtest.1** intro and startup, sky, ledger, persistence, monster behavior and the continuous **504 m** extraction check. [Validation summary](production-assets/pass-06/validation.json) · [Tested source hashes](production-assets/pass-06/tested-files.json)

Screenshot comparisons remain paused. Final visual acceptance, other bathroom layouts, and the broader room-by-room furnishing pass remain open.
