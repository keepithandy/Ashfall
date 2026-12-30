> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads — Scene 01

**Production intent:** First PC-first, realistic exploration environment after the environment reset. This is a scene, not yet an extraction mission.

## Layout
- 360 x 420 m central authored terrain, surrounded by the existing 1.4 x 1.5 km countryside envelope.
- Twelve residences using five existing house designs and the retained graded pads.
- One village road, two quieter back tracks, twelve house approaches; terrain is the collision authority.
- Existing outer fields and distant shelterbelts; seeded local trees, grass, shrub, bramble, fern and stone batches.
- Muted overcast sky, directional light, distance fog, restrained screen-space location and control labels.

## Walkthrough
F5 starts at the southern road arrival facing north. WASD moves, Shift sprints, mouse looks, Escape releases mouse, click recaptures, R returns to arrival. Terrain and building physics support traversal. There is no mission, combat, loot, inventory, enemy or extraction.

## Acceptance
Run the independent startup smoke test on an actual rendering backend and inspect its arrival screenshot. Prior foundation smoke testing emitted material errors during instance teardown; these are not waived. Review every house threshold and path, camera and terrain seams, texture/vegetation appearance, and performance on PC before content lock. No new binary assets or old assembled levels are restored.
