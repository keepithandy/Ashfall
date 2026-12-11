# MP-06 — Woodland and shelterbelt realism V1

## Scope

Staged after the merged grass V1–V7 update (main b9eef71). Improve the existing background vegetation layer rather than create another overlapping scatter system.

- Four seeded crown variants per pine, broadleaf and shrub family. Additional narrow and spreading silhouettes reuse the existing articulated branch and leaf generator. One variant per existing spatial batch, no extra batches solely for variety.
- The previous road openings are retained. The shared grass exclusion sampler additionally checks current roads, parcels, creek, farm, services and facilities. Newly rejected candidates consume the same legacy RNG draws as before.
- A 4 m local spatial grid rejects close pairs of tree trunks within the background layer. Radius is 0.85–1.8 m based on horizontal scale; this is not a full crown-overlap or cross-layer collision guarantee.
- Accepted placements retain their previous transform/grounding, and use the original physical terrain sampler. No new colliders, lighting changes, grass changes, or gameplay changes.
- Placement statistics distinguish attempts, accepted trees/scrub, bounds/route/reservation/spacing rejections and retired grass. These are scatter calls, not the number of all prefiltered generator candidates.

## Verification

`tests/smoke_woodland_v1.gd` surveys the same generation function as runtime, checks accounting, shared exclusions, terrain seating, same-layer spacing, deterministic repeat builds, crown diversity and mesh cache reuse. The dedicated workflow requires clean import and the survey PASS marker. No actual renderer run, Windows inspection or performance benchmark has been performed for this revision. Local/countryside woodland collision and cross-layer overlap require separate assessment. Preview distant shelterbelts, village margins, bridge approaches and plots before approving main.
