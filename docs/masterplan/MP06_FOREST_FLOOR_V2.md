# MP-06 Woodland V2 — Forest floor integration

Owner approved staged-only V2. V1 source survey CI passed at 06dfb44; that receipt does not validate V2.

## Asset library
Two seeded variants each of weathered logs, broken branches, exposed roots, low moss mats and existing articulated ferns. Logs use the existing bark material, original ringed end-grain triangles and low moss patches; no new external assets. Explicit vertex normals, indexed meshes, bounded footprint and shared mesh cache. No emissive color, additional collision or physics bodies.

## Placement
The layer consumes accepted tree anchors from the existing background shelterbelts, local LivingCrown trees and countryside tree line/woodland/infill. It sorts, deduplicates and deterministically shuffles anchors before applying a separate per-anchor seeded stream. Continuous noise and sparse eligibility leave clearings. Existing dampness/canopy and exposed-ground habitat fields influence the type mix; ferns require damp or wooded habitat. Existing grass geometry, masks, shading and placement are unchanged; the floor layer complements rather than replaces grass or leaf litter.

The shared exclusion sampler rejects roads, plots, creek, facilities and farm reservations with a conservative footprint margin. Five terrain samples reject rough or steep supports, seat meshes on the exact terrain face and check grade deviation <= 0.10 m. Decorative objects avoid each other using bounded local spatial bins. Cross-layer trunk/understory intersection, exact visual contact and real player traversal remain visual/playtest acceptance work.

## Budgets and acceptance
Max 12 objects per 48 m cell, 960 total; shared MultiMeshes, 96 m visibility end, no cast shadows. These are authored caps, not measured FPS or streamed residency. CI retains V1 and adds V2 tests: placement accounting, clearance, seating, normal alignment, spacing, density caps, reversed-order repeatability, mesh footprint/triangle bounds, cache reuse and empty input. Headless survey uses real V1 background anchors; actual scene entry, renderer appearance and Windows performance remain unverified. Do not merge without new owner approval.
