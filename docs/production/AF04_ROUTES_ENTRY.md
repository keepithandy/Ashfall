> [Crossroads archive](../archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# AF04 ROUTES — entry and first survey pass

**Status:** Owner approved AF04 as the next keyword. The draft now includes the [current-world survey](AF04_ROUTE_RECONCILIATION.md), controller route checks and a northern creek-bank alignment correction. Full phase acceptance remains open. Stacked on AF03 DREAD PR #86 at `c3e81a4db8e62b5291c6dc9762582054625234f3`.

## Purpose

Make Crossroads a place players can learn and navigate through four useful route families: the main road, residential lanes, Western Creek and the hillside. Each should offer a distinct decision, destination, information or visibility, rather than only a different walk time. Reconcile the approved village masterplan against the actual post-reset world before adding routes or moving sites.

## Source reconciliation

- The [MP-04 residential reset](../masterplan/MP04_RESIDENTIAL_RESET.md) retired twelve residential placements, their private approaches and two redundant northern back-road returns; it retained the police station, six mission cases, civic/commercial destinations and creek crossings. Thirty plots are reserved, not thirty built homes.
- The [masterplan](../CROSSROADS_VILLAGE_MASTERPLAN_V3.md) identifies older MP-03 road and frontage candidate files as historical, not current placement truth. The earlier [road-network candidate](../masterplan/MP03_ROAD_NETWORK.md) is a source graph, not proof that the present routes connect or can be walked.
- The older spatial baseline and its map also predate the reset. Do not restore retired houses or tracks merely to make them match an old diagram. Reconcile those records against the current level, terrain, route registry, plot registry and mission sources.
- Preserve police reception, spawn, field board, mission cases, extraction paths, existing IDs, current saves, civic/commercial sites and crossings. Keep Western Creek distinct from the separate Briar Creek / Area 02.

## First pass: current-world survey

1. Inventory current scene and script sources, active road and path centerlines, crossing approaches, terrain, collision, mission anchors, surface audio, vegetation exclusions, wayfinding and the thirty plot reservations. Classify each old map or graph as reusable, stale or needing verification; note missing inputs and conflicts.
2. Audit the existing `tools/survey_crossroads_masterplan.gd`, `tools/survey_crossroads_roads.gd` and `tests/smoke_crossroads_masterplan.gd` against the reset. Adapt or replace stale assumptions only after identifying their current owners.
3. Generate a reproducible, scaled map from current geometry with revision, coordinate system, datum, source paths and scale. Distinguish authored paths, proposed connections, reservations and unknowns. Add collision samples, controller traces, stops, sightlines, entrances and grade changes when measured; keep absent observations explicitly unknown.
4. Record each route family's endpoints, connections, intended use, landmarks, surfaces and open issues. Check both directions and both creek crossings when an executable survey is available. Record travel times and wrong-turn recovery rather than inferring them from a source graph. A disconnected spur remains a spur.
5. Produce a clearance ledger for each reservation: street and service approach, road setback, grade, drainage, vegetation, utilities and conflicts. Defer parcels without credible access; a plotted point is not an accepted lot.

## Subsequent bounded work

Use the survey to choose the smallest meaningful route or junction corrections. Recheck the station, all mission cases and both exits after any change. Give decision points legible environmental landmarks, and preserve compatible terrain, collision, footstep audio, threat navigation, sightlines and grass exclusions. Compare changes on matched routes and record the revision and results. Residential construction belongs to AF05, not this entry pass.

## Completion criteria for AF04

- Four route families have distinguishable uses and a legible main-road and alternate return choice; both crossings connect without stranding the player.
- Current geometry, survey map, route and plot ledgers agree; provisional spurs and unresolved boundaries are clearly marked.
- Changes preserve mission access and are checked in both directions with the actual player controller, collision, grades, surface audio and threat movement. Relevant automated mission and terrain checks run against the candidate.
- Performance and visibility effects are recorded when measured; missing evidence stays open and is not presented as a pass.

## Review boundaries

This entry approves the next keyword and a survey-led first pass. It does not assert AF03 or earlier work is accepted, merge any existing PR, authorize a new home-building phase, or manufacture missing results. AF04 development is stacked on the current AF03 draft; reconcile the stack when its base changes.
