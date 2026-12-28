extends RefCounted
## Local-space portal planner for a front entrance, including off-centre doors.
## Physics still decides whether the returned segment is traversable.
const MARGIN := 0.85
const ALIGN := 0.25
const FRONT_CLEAR := 1.50

static func inside(at: Vector3,half: Vector2) -> bool:
    return absf(at.x)<half.x-0.12 and at.z>-half.y+0.12 and at.z<half.y-0.12 and at.y>-0.5 and at.y<3.1

static func next_point(origin: Vector3,to: Vector3,half: Vector2,opening: float,entry_x: float=0.0) -> Vector3:
    var from_inside := inside(origin,half)
    var to_inside := inside(to,half)
    if from_inside==to_inside:
        return to
    var front := half.y
    var align_limit := maxf(ALIGN,opening*0.5-0.43)
    if from_inside:
        # Align with the opening inside before crossing it.
        if absf(origin.x-entry_x)>align_limit and origin.z<front-0.30:
            return Vector3(entry_x,0,front-0.95)
        return Vector3(entry_x,0,front+FRONT_CLEAR)
    # Enter from the front. A flank approach must first go around the
    # outside corner; never aim through the solid side or rear wall.
    if origin.z<front+0.45:
        var side := -1.0 if origin.x<0.0 else 1.0
        if origin.z< -half.y-MARGIN*0.5 and absf(origin.x)<half.x+MARGIN-0.20:
            return Vector3(side*(half.x+MARGIN),0,origin.z)
        if absf(origin.x)>half.x-0.10:
            return Vector3(side*(half.x+MARGIN),0,front+FRONT_CLEAR)
        if absf(origin.x-entry_x)<=align_limit and origin.z>=front-0.12:
            return Vector3(entry_x,0,front-0.95)
        return Vector3(entry_x,0,front+FRONT_CLEAR)
    if absf(origin.x-entry_x)>align_limit:
        return Vector3(entry_x,0,front+FRONT_CLEAR)
    return Vector3(entry_x,0,front-0.95)
