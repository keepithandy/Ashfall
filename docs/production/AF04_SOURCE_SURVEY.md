> [Crossroads archive](../archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# AF04 source survey — initial inventory

Surveyed against AF03 base `c3e81a4db8e62b5291c6dc9762582054625234f3`. This is an initial source inventory, not a current-world map or traversal result.

| Input | Finding | Disposition |
| --- | --- | --- |
| MP04_RESIDENTIAL_RESET.md | Records retirement of twelve residences and two northern returns, six retained mission cases and 30 plot candidates. | Use as reset context; reconcile against live scene. |
| mp04_plot_candidate.json | Records 30 candidate lots in groups 8/8/5/4/5, with coordinates and frontage routes; base `dc143bda3746f65c9489fb16a0c63e400c66d411`. | Reuse as candidate input only; confirm current geometry and access. |
| MP03_ROAD_NETWORK.md and road_network_candidate.json | Historical pre-reset graph and frontage study. | Do not treat as present connectivity. |
| tools/survey_crossroads_masterplan.gd | Samples profile heights over a 5 m grid and writes CSV plus terrain review. | Assess against actual terrain and current route state; it does not establish controller traversal. |
| tools/survey_crossroads_roads.gd | Samples road center and edge elevations and grade summaries from terrain profile routes. | Check route inventory after reset and compare with actual scene collision. |
| tests/smoke_crossroads_masterplan.gd | Exercises terrain/profile assertions. | Audit its current assumptions and execute on the candidate before relying on it. |

Next: reconcile these inputs with the live level and route definitions, generate a revision-pinned map and clearance ledger, and measure both crossings and the four route families. None of those outputs or checks has been completed in this inventory.
