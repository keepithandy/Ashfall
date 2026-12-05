# Crossroads: Interior, Terrain, Audio and Walkthrough Acceptance

## Interior
Existing twelve houses retain their architecture. Measured floor sizes and entrance heights replace guessed dimensions. New skirting, four modular ceilings with timber joists, and twenty terrain-matched entrance sills are composed at runtime. The old furniture/decor library remains excluded. A visual review of materials and room geometry is required; this is not an approved furnishing pass.

## Terrain
Central and outer terrain now share exact 2 m border vertices, with coarse axes retained away from the central band. Outer field height queries use the same triangulation as visible meshes and collision. Roads and distant vegetation sample that common profile. CI probes both sides of each seam and corners with physics rays.

## Audio
Install the optional review pack using python tools/install_crossroads_audio.py. Eleven pinned recordings: forest, wind, room tone and eight footsteps. See assets/audio/CREDITS.md and sources.json for license, source and byte-integrity records. The level crossfades outdoor/woodland/interior beds and plays footsteps from distance traveled and movement stance. Interior stone mapping is not a wood-specific recording. Door creaks, gravel and wood variations, obstruction/reverb quality and listening acceptance remain pending.

## Walkthrough
Automated route: southern arrival, main road, first homestead approach, enter residence, return to arrival. The test uses the player's actual movement controller and fails if the route cannot be traversed; captures a fourth interior view. It is a representative route, not proof of all twelve interiors.

Manual acceptance on a clean PC: inspect road edges and seams, each front and rear access, room clearances, crouch and flashlight, footstep/ambience transitions, then review performance and all four images. Do not start extraction mission development until this acceptance is recorded.

## First extraction mission (planning only)
After acceptance: field briefing, a single recoverable objective, one recognizable exit, success/failure state, and a short return loop. No mission code in this change. First-person exploration stays single-player.
