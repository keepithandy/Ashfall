extends RefCounted
## Existing southern threat limit, not a new world boundary or settlement rule.
const SOUTH_LIMIT := 118.0

static func protected_south(at: Vector3) -> bool:
    return at.is_finite() and at.z>SOUTH_LIMIT

# Only the ordinary ambience beds change inside the southern safehouse.
# Critical cues, foley, master settings and gameplay hearing stay independent.
static func calm_room(at: Vector3,inside: bool) -> bool:
    return inside and protected_south(at)
