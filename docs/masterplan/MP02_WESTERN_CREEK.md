# MP-02.1 — Western Creek continuation

Staged on PR #67. Builds on MP-01.6 source reconciliation; physical and visual acceptance is still outstanding.

## Construction candidate
- Extend the creek from the former ±208 m fade to a nominal 700 m corridor (full profile through ±320 m; feather to ±350 m). Shared terrain profile is used in central and promoted outer fields. Outer field shaping blends from the exact existing central seam over 12 m. No new terrain collider overlaps, no changes to road knots, residences, station or mission state.
- Extend the terrain-sampled water mesh and track missing shoreline rows separately for the extended 640 m full reach and the original core. Shader wetness follows the new reach. Bank clumps and rocky deposits use deterministic spatial batches across the longer corridor; ordinary outer forest placement excludes channel and trail.
- Add a continuous candidate east-bank gravel route from Z -300 to +300, tied into the existing bridge approach at (-117,-23). Use shared route masks for planting and surface audio through the existing creek_walk contract. Trail follows physical ground; no new walk collider, earthworks or accessibility claim.
- Preserve the existing pedestrian bridge and its protected basin grade. Second farm crossing is MP-02.2 and has not been placed; select after checking grades and approaches.

## Verification and open items
Extend the creek smoke to check center depths, dry shoreline rows, seam agreement, path continuity, above-water trail centers, outer collider ray samples and existing bridge behavior. Run the masterplan survey to inspect creek_longitudinal.csv and creek_bank_trail.csv for actual physical depth and path slopes. No runtime execution or actual camera evidence available in this session. The provisional bank path may require rerouting or grading after survey; the 12 m seam transition may require correction if a water row fails. No claim that the water source/outlet is physically realistic yet, or that the player can traverse the entire corridor. Creek audio, second crossing, erosion details and visual review remain outstanding.
