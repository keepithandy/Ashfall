# Police station — exterior bulkhead reconstruction

## Reference study (2026-12-16)
- [Soviet CC-835B marine bulkhead, 1989 example](https://www.bananaindustries.co.uk/products/bulkhead-light-model-2-ame): cast body, ribbed glass, mounting feet and fasteners. A construction reference, not a claim that this exact marine fixture was used on police buildings.
- [Eurolux B95B square bulkhead](https://www.eurolux.co.za/products/B95B): square face, corner fasteners, frosted diffuser.
- [Faro shielded bulkhead](https://malanelighting.com/collections/outdoor-wall-lighting/products/retro-industrial-wall-lamp-ha076373): projecting rain/glare hood and reeded glass.

Original fictional fixture, not a copied commercial model. The silhouette retains the compact rectangular appearance of the existing station lights. All geometry is original; no reference textures or images are included.

## Implementation
- Four reusable triangulated OBJ parts: cast housing with beveled profiles, recessed aperture, rain brow and guard rails; convex reeded glass; rubber gasket and screw slots; four stepped metal screw heads.
- Procedural cast paint wear and frosted glass shading, with a soft warm emissive center on the two powered front fixtures. Rear fixture is physically rotated outward and remains dark.
- Installed in both the placeable gameplay building and standalone architecture review shell. Existing node paths, porch light count, placement, energy, range and shadow policy retained. No added collision, runtime generation or light sources.
- Geometry sizes are in meters, positive local Z faces away from the wall; the rear uses a rotated, slightly wider and shorter variant.

## Verification
Static geometry generation checks: finite coordinates, valid indices and nondegenerate triangles. Scene resource references checked. Added assertions to the existing police-station smoke test for both scene variants, including mesh type, hardware, emission state, rear orientation and porch range. Godot import and visual playtest are still required; this change was authored remotely without an engine runtime.

Visual acceptance: inspect both front fixtures at arm's length in day and night review, including a grazing side view; confirm the rear lens is dark, no face intersects the facade, and nighttime entrance illumination remains restrained.

## V2 — visible silhouette correction
After the first playtest report still showed a rectangular block, the fixture was redesigned into a vertical oval cast body with a stepped circular-section perimeter cage, three curved guard bars, a domed ribbed lens and two mounting bolts. The model no longer follows the original box silhouette. Both lenses now share the housing transform, including the rear fixture. References: [1970s caged bulkhead](https://www.pamono.com/vintage-industrial-caged-bulkhead-ceiling-light-with-ribbed-glass-1970s) and [Soviet cast aluminium prismatic lamp](https://www.bananaindustries.co.uk/collections/wall-light/products/bulkhead-light-model-2-ame). Previous CI failure was caused by the changed smoke test's stale disposition blob; the reviewed scope and blob are reconciled without relaxing the gate. Pull latest main and restart the Godot playtest to inspect the oval silhouette. No rendered acceptance claimed.
