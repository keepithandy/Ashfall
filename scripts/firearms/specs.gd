extends RefCounted
## Shared by the range, Movement Lab and Crossroads.
enum { PISTOL, DOUBLE, RIFLE }

# Angles in degrees. Spread is the radius of the cone, kick is a camera impulse.
const LOADOUT := [
    {capacity = 7, interval = 0.17, pellets = 1, hip = 1.24, aimed = 0.15, kick = 2.3, reload = 1.42, zoom = 49.0},
    {capacity = 2, interval = 0.28, pellets = 9, hip = 3.35, aimed = 2.35, kick = 5.2, reload = 2.16, zoom = 52.0},
    {capacity = 5, interval = 0.54, pellets = 1, hip = 1.52, aimed = 0.075, kick = 3.8, reload = 2.6, zoom = 40.0},
]
# One damage entry per projectile that reached the patrol.
const HIT_POINTS := [34, 17, 100]
const REPORT_RADII := [66.0, 82.0, 90.0]
const NAMES := ["1911", "Double barrel", "Hunting rifle"]
