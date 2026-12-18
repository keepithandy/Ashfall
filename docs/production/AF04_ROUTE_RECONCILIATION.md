# AF04 route reconciliation — source survey

Source baseline: `c3e81a4db8e62b5291c6dc9762582054625234f3`, profile blob `d284da1fb7a72a8d8b474b8cb7ce7161f71061fe`, candidate plot blob `b9ea29b6f72a21f1077cfc4750c0d9e93f818d1b`.

The [source plan](af04_source_plan.svg) plots the current profile's main road, west cart track and east farm lane and the candidate plot footprints. It deliberately omits district routes, creek, terrain, collision and mission anchors: it is not a complete current-world map. The [plot ledger](af04_plot_ledger.csv) transcribes all 30 reservations and their recorded frontage points. Unknown clearance fields are not passes.

| Family | Source observation | Open reconciliation |
| --- | --- | --- |
| Main road | Profile defines a continuous north–south centerline and southern track join. | Confirm level usage, physical surface, mission access and bidirectional traversal. |
| Residential lanes | Profile defines nine district lanes and two walks; historical graph predates the reset. | Plot actual paths, verify junctions and approach clearance against the live scene. |
| Creek | Profile defines bridge and farm-crossing stations and bank-trail-related paths. | Map actual water and crossing geometry; verify connections and both directions. |
| Hillside | East farm lane and hillside spur are present in profile; spur has a terminal point. | Establish actual connection, grade and function; do not label the spur a loop. |

The reset record retires the two northern track returns, so old graph connectivity must not be carried forward without checking the live level. The footprint registry's frontage distances are source candidates; no collision, grade, utility, drainage or access inspection has been performed. Existing Godot survey scripts should be run and reconciled with current scene geometry before accepting any clearance or route.
