> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads: Interior, Terrain, Audio and Walkthrough Acceptance

## Interior
Existing twelve houses retain their architecture. Measured floor sizes and entrance heights replace guessed dimensions. New skirting, four modular ceilings with timber joists, and twenty terrain-matched entrance sills are composed at runtime. The old furniture/decor library remains excluded. All twelve houses now receive three newly dimensioned, material-aware furnishings: timber bed with mattress, pillow and cover; drawer cabinet with iron pulls; plank-top work table. Layouts respect the original central hall and side-room portals, or the modular floor plans. Each piece has a conservative static collision envelope. These 36 pieces are an initial furnishing pass, not final art; cloth shading, furniture collision detail, material scale and individual room identity require visual inspection.

## Terrain
Central and outer terrain now share exact 2 m border vertices, with coarse axes retained away from the central band. Outer field height queries use the same triangulation as visible meshes and collision. Roads and distant vegetation sample that common profile. CI probes both sides of each seam and corners with physics rays.

## Audio
Install the optional review pack using python tools/install_crossroads_audio.py. Eleven pinned recordings: forest, wind, room tone and eight footsteps. See assets/audio/CREDITS.md and sources.json for license, source and byte-integrity records. The level crossfades outdoor/woodland/interior beds and plays footsteps from distance traveled and movement stance. Footsteps alternate recorded left/right samples and avoid immediate repetition within each foot/surface group. Teleports clear accumulated stride distance. The indoor zone checks the actual floor datum and excludes space below it; asphalt classification uses distance to the road centreline. Interior stone mapping is not a wood-specific recording. Door creaks, gravel and wood variations, obstruction/reverb quality and listening acceptance remain pending.

## Walkthrough
Automated route: southern arrival, main road, first homestead approach, enter residence, return to arrival. The test uses the player's actual movement controller and fails if the route cannot be traversed; captures a fourth interior view. It is a representative uninterrupted route, not a continuous tour of the entire village. Additional localized tests reposition outside each house, walk through all twelve front and eight rear building entrances and back out, and visit both side rooms of the eight original houses. The two modular types are checked at their front entrances; their internal layouts need further inspection. The test requires 36 furnishing bodies, 20 successful entrance round trips, 12 successful residences, 16 original side-room visits, at least 40 indoor/outdoor transitions, and recorded footsteps when the audio pack is installed. It attempts one additional first-person capture per residence and prints explicit per-house and audio receipts. No successful execution is claimed until CI returns the receipts.

Manual acceptance on a clean PC: inspect road edges and seams, each front and rear access, room clearances, crouch and flashlight, footstep/ambience transitions, then review performance and the four route images plus twelve residence views. Do not start extraction mission development until this acceptance is recorded.

## First extraction mission (planning only)
After acceptance: field briefing, a single recoverable objective, one recognizable exit, success/failure state, and a short return loop. No mission code in this change. First-person exploration stays single-player.
