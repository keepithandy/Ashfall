# MP-01.4 — Agricultural landscape, initial candidate

Following MP-01.3.4 owner approval. Preserve all existing buildings, missions, police safehouse, routes, terrain elevations, creek and save rules.

| Parcel | Authored bounds (X/Z metres) | Purpose |
| --- | --- | --- |
| Western cultivated field | -82 to -62 / -164 to -118 | Narrow worked ground, irregular row edges and grass headlands |
| Southern western pasture | -82 to -61 / 118 to 167 | Open grass parcel, no random woodland |
| Eastern orchard | 65 to 85 / -94 to -50 | Three staggered rows of low mature trees, with missing slots and grass lanes |

The soil and pasture finish is integrated into the existing terrain shader; physical collision and elevations are unchanged. Crop ground uses existing texture assets and soil footsteps. Random woodland and general decoration are reserved away from these parcels; dense grass is excluded only from the cultivated surface. Orchard uses existing collidable trees, shared crown meshes and grounded roots, rejecting candidates on excessive slope or near existing infrastructure. The candidate coordinates were selected from the repository route and property schedule, not owner-approved surveyed parcels.

Run `godot --headless --path . --script tests/smoke_crossroads_agriculture.gd` to check clearance, ground alignment, orchard placement and surface classification. Actual slope/parcel occupancy, engine import, screenshots, traversal, GPU timing and sound remain unverified. No full CI dispatch or main merge. Next implementation: measure contour gradients and adjust field geometry only where justified, review access to depot and shed, add grounded hedge/field boundary details and purposeful agricultural gates/paths; preserve actual mission access. No new harvest, loot or gameplay rules.
