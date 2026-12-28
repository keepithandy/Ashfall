extends RefCounted
## Keep South Road, its two recovery points and the approach from the
## countryside protected. The two side lanes are part of the village.
const SOUTH_LIMIT := 118.0
const WEST_EDGE := -18.0
const EAST_EDGE := 23.0
const VILLAGE_END := 204.0

static func protected_south(at: Vector3) -> bool:
    return at.is_finite() and at.z>SOUTH_LIMIT and (at.z>VILLAGE_END or (at.x>=WEST_EDGE and at.x<=EAST_EDGE))

# Only the ordinary ambience beds change inside the southern safehouse.
# Critical cues, foley, master settings and gameplay hearing stay independent.
static func calm_room(at: Vector3,inside: bool) -> bool:
    return inside and protected_south(at)
