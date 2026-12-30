> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Police station reconstruction — isolated art track

> **Archived art study.** The standalone shell and the light variants below have been retired. Open the [furnished Crossroads station](../dev/reviews/station/police_station_full_review.tscn) and press **F6** for the current review.

Scope: `scenes/levels/ashfall_safehouse.tscn` (F6), using the review shell. The production Crossroads station and master roadmap are not changed by this track.

| Pass | Status |
| --- | --- |
| V1 — empty architectural shell | Implemented on main |
| V2 — larger rooms and floor plan | Implemented on main |
| V3 — architectural doors | Implemented on main |
| V4 — finishes, seam fixes, exterior roof and masonry, institutional doors and enamel | Implemented on main; user accepted door redesign; latest CI/texture review outstanding |
| V5.1 — reception counter | Draft implementation; CI and visual acceptance pending |
| V5.2 — office desk | Draft implementation; CI and visual acceptance pending |
| V5.2a — door/frame wear and physical room signage | Implemented in F6 review; Godot visual/CI acceptance pending |
| V5.3 — office chair | Planned |
| V5.4 — filing cabinet | Planned |
| V5.5 — storage locker | Planned |
| V5.6 — waiting-room bench | Planned |
| V5.7 — staff table | Planned |
| V5.8 — storage shelving | Planned |
| V6 — electrical, plumbing and lighting fixtures | Planned |
| V7 — environmental detail and final polish | Planned |

V5 gates: each furniture asset has believable scale, dedicated geometry, restrained materials and physically accurate collision; preserve room/door clearance. Introduce functional storage only with explicit gameplay integration and tests. No automatic transfer into the live Crossroads building. Review individual assets before proceeding.

### V5.2a — environmental door pass
Preserve all hinge, leaf and frame collision dimensions. Local-space enamel wear, lower-edge corrosion, hand-contact polishing, damp streaks and physically mounted textured Ukrainian plaques replace flat surfaces and floating room text in F6. The dispatch glass receives a visible gasket. Five interior frames receive small surface fasteners. Do not transfer to the distinct production station without review. The two reusable future building light scenes, `scenes/architecture/wall_light_round.tscn` and `scenes/architecture/wall_light_shielded.tscn`, are unpowered by default and have no collision. For a powered placement enable Light and set the local Glass shader's glow_strength; +Z faces away from the wall. No building placement is changed by these variants.
