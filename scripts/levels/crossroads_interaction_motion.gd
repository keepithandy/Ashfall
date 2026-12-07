extends RefCounted
## Shared normalized travel for mechanical interactions. No inventory state.
static func advance(progress: float, opened: bool, duration: float, delta: float) -> float:
    return move_toward(progress,1.0 if opened else 0.0,maxf(delta,0.0)/maxf(duration,0.001))

static func eased(progress: float) -> float:
    var t := clampf(progress,0.0,1.0)
    return t*t*(3.0-2.0*t)

static func clear_shape(world: World3D, shape: Shape3D, at: Transform3D, owner: CollisionObject3D, characters_only: bool=false) -> bool:
    if world==null or shape==null or owner==null:
        return false
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.transform = at
    query.collision_mask = 3
    query.exclude = [owner.get_rid()]
    for result in world.direct_space_state.intersect_shape(query,32):
        if not characters_only or result.get("collider") is CharacterBody3D:
            return false
    return true
