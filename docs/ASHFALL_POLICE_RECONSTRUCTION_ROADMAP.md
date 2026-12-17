# Police station reconstruction — isolated art track

Scope: `scenes/levels/ashfall_safehouse.tscn` (F6), using the review shell. The production Crossroads station and master roadmap are not changed by this track.

| Pass | Status |
| --- | --- |
| V1 — empty architectural shell | Implemented on main |
| V2 — larger rooms and floor plan | Implemented on main |
| V3 — architectural doors | Implemented on main |
| V4 — finishes, seam fixes, exterior roof and masonry, institutional doors and enamel | Implemented on main; user accepted door redesign; latest CI/texture review outstanding |
| V5.1 — reception counter | Draft implementation; CI and visual acceptance pending |
| V5.2 — office desk | Draft implementation; CI and visual acceptance pending |
| V5.3 — office chair | Planned |
| V5.4 — filing cabinet | Planned |
| V5.5 — storage locker | Planned |
| V5.6 — waiting-room bench | Planned |
| V5.7 — staff table | Planned |
| V5.8 — storage shelving | Planned |
| V6 — electrical, plumbing and lighting fixtures | Planned |
| V7 — environmental detail and final polish | Planned |

V5 gates: each furniture asset has believable scale, dedicated geometry, restrained materials and physically accurate collision; preserve room/door clearance. Introduce functional storage only with explicit gameplay integration and tests. No automatic transfer into the live Crossroads building. Review individual assets before proceeding.
