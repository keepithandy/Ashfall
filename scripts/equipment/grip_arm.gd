extends RefCounted
## Two-link reach in the caller's space. The pole is a direction, not a
## position. The caller supplies the hand's authored swing pose as the base.
var elbow: Vector3
var wrist: Transform3D
var error := 0.0

func solve(shoulder: Vector3, free_elbow: Vector3, free_wrist: Transform3D,
        target: Transform3D, pole: Vector3, weight: float) -> void:
    var u := free_elbow-shoulder
    var l := free_wrist.origin-free_elbow
    var upper := u.length()
    var lower := l.length()
    if weight<=0.0 or minf(upper,lower)<.0001:
        elbow = free_elbow
        wrist = free_wrist
        error = 0.0
        return
    var ray := target.origin-shoulder
    var aim := ray.normalized() if ray.length_squared()>.000001 else u.normalized()
    var distance := clampf(ray.length(),absf(upper-lower)+.001,upper+lower-.0001)
    var along := (upper*upper-lower*lower+distance*distance)/(2.0*distance)
    var bend := pole.slide(aim)
    if bend.length_squared()<.00001:
        bend = u.slide(aim)
    if bend.length_squared()<.00001:
        bend = (Vector3.UP if absf(aim.y)<.96 else Vector3.RIGHT).slide(aim)
    var upper_goal := aim*along+bend.normalized()*sqrt(maxf(upper*upper-along*along,0.0))
    var lower_goal := aim*distance-upper_goal
    # Interpolate directions instead of joint positions to conserve both
    # lengths as the arm leaves or rejoins the locomotion cycle.
    var t := minf(weight,1.0)
    elbow = shoulder+u.slerp(upper_goal,t)
    wrist.origin = elbow+l.slerp(lower_goal,t)
    wrist.basis = free_wrist.basis.slerp(target.basis,t)
    error = absf(distance-ray.length())
