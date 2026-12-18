# AF04 route reconciliation — source survey

Survey base: `cfe88d16b9bcd08dd27c74789690f65c35b3bbdd` plus the downstream trail correction in this change; profile blob `652291fc7f6406eb89450ea86b3a88702cf7f05a`, candidate plot blob `b9ea29b6f72a21f1077cfc4750c0d9e93f818d1b`.

The [survey map](af04_source_plan.svg) plots 19 profile paths, creek centerline, police center, candidate plots, six assembled-world case locations and sampled collision hits. The [plot ledger](af04_plot_ledger.csv) records 30 reservations, profile approach grades and nine assembled-world collision probes per footprint. The [route ledger](af04_route_ledger.csv) records 17 sampled routes. These are screening samples, not complete clearance or controller traces. Drainage, utilities, extraction locations, approach clearance and continuous traversal remain open. The raw [profile](af04_profile_survey.json) and [world](af04_world_survey.json) outputs come from the corresponding `tools/survey_af04*.gd` scripts; `python tools/render_af04_survey.py` regenerates the diagram and ledgers.

| Family | Source observation | Open reconciliation |
| --- | --- | --- |
| Main road | Profile defines a north–south centerline and southern track join; body-height samples found no obstacles. A short road segment passed an out-and-back controller walk. | Verify the entire route, mission access and exits in both directions. |
| Residential lanes | Nine district lanes and two walks are mapped; the assembled physics suite found no blockers in 351 district samples. | Check actual approaches, junctions, use and full traversal. The historical graph predates the reset. |
| Creek | Bank trail, footbridge approach and farm-crossing centerline are mapped and sampled. Two farm samples intersect the deck collider when sampled from terrain height. | Check actual bridge deck, connections and both directions with the controller. |
| Hillside | East lane and hillside spur are mapped and sampled; spur has a terminal point. | Establish grade, function and actual traversal; do not label the spur a loop. |

The reset record retires the two northern track returns, so old graph connectivity must not be carried forward without checking the live level. The footprint registry's frontage distances are source candidates; no collision, utility, drainage or controller access inspection has been performed. Profile grades are screened below. Reconcile with current scene geometry before accepting any clearance or route.

## Measurements and checks

Godot 4.7.2 sampled straight lines from each recorded access start to plot center at intervals no longer than 0.5 m. Six plots have a maximum individual interval over 12%: S03 (17.18%), S04 (28.76%), S05 (15.86%), E02 (14.00%), E03 (16.56%) and E04 (12.44%). This is a screening flag, not a sustained-road-grade measurement or a declaration of impassability.

After full level construction, 0.35 m radius spheres were sampled 0.9 m above profile terrain at nine positions per plot and at intervals no greater than 5 m along 17 paths. All 270 plot probes were clear on collision layer 1. Two farm-crossing probes intersected the crossing's own collision: they were placed relative to terrain rather than bridge deck and cannot be classified as obstructions. Other route samples found no collision. Sparse sphere samples do not prove a whole footprint, road edge, bridge surface, clearance under all poses or access; the player and threat need actual traversal checks.

The masterplan smoke's empty-home assertion now handles the MP-04 reset while preserving the nonempty legacy branch. The creek smoke exposed six submerged downstream trail samples; a bounded southern trail lift corrects those samples. Both smokes and the plot source check pass. Assembled ANCHOR physics passed 736 checks, including 351 district clearance samples and a short bidirectional road walk. This is not an end-to-end walk of all four families or both crossings. The creek test now evaluates all assertions even after an earlier failure. The terrain adjustment remains a candidate pending broader visual and traversal review.
