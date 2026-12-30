> [Crossroads archive](../archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# AF04 route reconciliation — source survey

Survey base: `6c038f7be7b1d4aafea27359000e00d4aaa7df70`; profile blob `3c8640028b2e8a206606d0324adb2cd0a35d27da`, candidate plot blob `b9ea29b6f72a21f1077cfc4750c0d9e93f818d1b`.

The [survey map](af04_source_plan.svg) plots 19 profile paths, creek centerline, police center, candidate plots, six assembled-world case locations, 14 poles and sampled collision hits. The [plot ledger](af04_plot_ledger.csv) records 30 reservations, sampled grades, collision, runoff and pole proximity and approach walk results. The [route ledger](af04_route_ledger.csv) records 19 sampled routes and both directions of controller travel. The raw [profile](af04_profile_survey.json), [world](af04_world_survey.json), and [walk](af04_walk_survey.json) outputs come from `tools/survey_af04*.gd`; `python tools/render_af04_survey.py` regenerates the diagram and ledgers. The individual routes are tested from separately placed endpoints rather than as a single mission. Extraction locations remain outside this survey.

| Family | Source observation | Open reconciliation |
| --- | --- | --- |
| Main road | Village spine between z=-206 and z=206 and both tracks reached their endpoints in both directions. | Mission access and exits are separate checks. |
| Residential lanes | Nine district lanes, two walks and all 30 recorded approaches reached their endpoints in both directions. | Sparse clearance checks do not certify future construction or continuous linked journeys. |
| Creek | Both crossings and the realigned bank trail reached their endpoints in both directions. | Review the adjusted northern bank visually and in a complete expedition. |
| Hillside | East lane and hillside spur reached their endpoints in both directions. | The spur has a terminal point; do not label it a loop. |

The reset record retires the two northern track returns, so old graph connectivity must not be carried forward without checking the live level. Footprint and access measurements below are sampled candidates; they do not establish final parcel or utility clearance.

## Northern wayfinding correction

The former north-junction fingerpost at (7, -192) directed travelers toward both back tracks even though the reset removed their northern returns. The sign is retired; the community board continues to draw the current road and lane arrays, the south junction remains signed, and the existing north-hamlet lane sign remains. No road, mission, collision or route connection was added. Godot 4.7.2 assembled physics passed 738 checks, including the absent north post and retained south post; both E01 desk and field-board fixtures passed after the change. This removes a false decision cue; it does not establish unassisted navigation or visual legibility.

## Measurements and checks

The [linked-route receipt](af04_linked_walk.json) adds a continuous west residential lane → creek link → bank → footbridge → overlook walk, with no repositioning at internal joins. On the post-wayfinding candidate, Godot 4.7.2 reached all 80 checkpoints in each direction (3,716 and 3,714 physics ticks). The player is placed once at each directional start. This checks the physical route joins; threat and unassisted wayfinding remain outside the fixture. Reproduce with `tools/survey_af04_linked.gd` using the same headless fixed-60 simulation as the individual survey.

The collector also checks west lane → creek bank → farm crossing spur and back → west track → south junction continuously. Both directional runs reached all 203 checkpoints (9,815 ticks each). The far bank is treated as a spur and crossed back on the same bridge; the receipt does not invent a western road connection. This verifies the second crossing's joins with the bank and track, while the original footbridge route continues to pass. All four linked directional runs completed without internal repositioning.

The linked collector also follows the north hamlet lane → east farm lane → centre-east lane between the main-road junctions. Both directions reached 130 checkpoints (6,348 and 6,347 physics ticks), providing a connected eastern alternative. A failed route makes the collector exit nonzero after writing its receipt.

The linked fixture probes the highest layer-1 surface from above on every movement tick and at each checkpoint, rejects missing support or a player more than 0.35 m below or 0.8 m above it, and requires at least 95% of movement ticks grounded. All six runs passed, with every movement tick grounded and maximum absolute support-height difference 0.075 m. The reproducible `--negative-support` mode offsets the sampled player position one metre below the surface: all six attempts reported `surface_mismatch` and the collector exited nonzero; its separate [receipt](af04_linked_negative.json) preserves those expected failures. The check remains threat-disabled and does not establish visual acceptance or support between physics ticks.

The world exporter reads the assembled `RecoveryCase_` nodes for case positions and fails if a case is absent. Earlier receipts used source-specification heights, which may differ from terrain-adjusted case heights.

Godot 4.7.2 sampled straight lines from each recorded access start to plot center at intervals no longer than 0.5 m. Six plots have a maximum individual interval over 12%: S03 (17.18%), S04 (28.76%), S05 (15.86%), E02 (14.00%), E03 (16.56%) and E04 (12.44%). This is a screening flag, not a sustained-road-grade measurement or a declaration of impassability.

The profile exporter also measures the actual recorded road → access start → plot-front path at intervals no longer than 0.5 m. Four approaches exceed 12% on at least one interval: S03 (19.8%), S04 (28.8%), E02 (14.7%) and E03 (16.6%). S05 and E04 do not exceed that screening threshold on the recorded access path, although their original centre-line flags remain in the ledger. These figures are terrain-profile measurements, not driveway design approval or sustained grade limits. All four flagged paths were previously walked in both directions; plot access and grading still need visual and design review.

For the same four paths, the maximum grade over sampled windows of at least 3 m is S03 18.2%, S04 25.6%, E02 13.8%, and E03 16.4%. Windows follow the recorded approach polyline and end at the first sample at least 3 m away along that path, so their exact lengths can exceed 3 m by up to one sampling interval. These are screening measurements, not a claim that any plot has an approved vehicular entrance. Defer final access design until these grades and the surrounding terrain, drainage and setbacks are reviewed together.

After full level construction, 0.35 m radius spheres were sampled 0.9 m above profile terrain at 25 positions per footprint, at intervals no greater than 1 m on each recorded approach, and at intervals no greater than 5 m along 19 paths. All 750 footprint and 504 approach samples were clear on collision layer 1. Crossing probes intersected the crossings' own collision because they were placed relative to terrain rather than bridge deck; the controller crossed in both directions. Sparse spheres do not prove continuous volume clearance.

The survey checks footprint and approach proximity to all 14 placed power poles and to 12,024 vertices in the assembled roadside runoff meshes. The closest pole is 8.98 m from a sampled footprint/approach (C07); the closest runoff vertex is 1.26 m (C06). These are planar distances to modeled features, not proof of hydraulic capacity, buried utilities, legal setbacks or absence of other infrastructure. Plot entrances and grades remain candidates for design review. All 60 approach-direction controller runs reached their endpoints.

The previous bank failure was not resolved by the downstream dry-trail fix. At z=-297.5 the terrain profile rises from -0.853 m at x=-118 to +0.700 m at x=-117, approximately 155% cross-grade over that metre. The automated player settled around (-118.2,-297.5) against `NorthernFields` and could not reach the next trail checkpoint. The northern trail was shifted up to 2.5 m west onto the lower bank, tapering back to its previous alignment by z=-275. The actual controller subsequently reached both endpoints in both directions.

The previous headless controller survey recorded 98 directional attempts: 96 reached their endpoints and both creek-bank directions failed. The revised bank reached its endpoint in both directions on the subsequent run. It resets the player at each route endpoint; it does not prove a single continuous expedition, human navigation or threat traversal. Main-road walking is bounded to the village spine at z=-206 to 206. The collector records individual results even when a route fails; successful collector execution is not route acceptance.

The route ledger reports controller travel time as physics ticks divided by 60, excluding endpoint placement and settling. These are automated route-following durations, not player travel times or a performance measurement. Wrong-turn recovery and route choice still need a continuous unassisted run.

On candidate `82e20a04df0b205011e4e3d35e8f3e2c4b438ccd`, the existing Godot 4.7.2 E01 mission fixtures passed both exits after the northern-bank change. The reception-desk run followed 62 checkpoints and 598.35 m; the field-board run followed 53 checkpoints and 563.37 m. Each collected the records, exercised focus interruption and retry, and recorded one settlement. These controlled fixtures disable the threat and do not establish an unassisted player's route choice or check every case.

The masterplan smoke's empty-home assertion now handles the MP-04 reset while preserving the nonempty legacy branch. The creek smoke exposed six submerged downstream trail samples; a bounded southern trail lift corrects those samples. Both smokes and the plot source check pass. Assembled ANCHOR physics passed 736 checks, including 351 district clearance samples. The creek test now evaluates all assertions even after an earlier failure. The terrain adjustment remains a candidate pending broader visual review.
