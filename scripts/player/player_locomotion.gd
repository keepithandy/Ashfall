extends RefCounted
## Presentation-only gait state. All distances in meters.
var phase := 0.0
var direction := Vector2.ZERO
var strength := 0.0
var stance := 0.0
var airborne := 0.0
var landing := 0.0
var was_grounded := true
var state := "idle"
var breath := 0.0
var run_blend := 0.0
var vertical_speed := 0.0
var foot_locks: Dictionary = {}

func update(delta: float, velocity: Vector3, grounded: bool, crouched: bool, sprinting: bool) -> void:
    var planar := Vector2(velocity.x,velocity.z)
    var speed := planar.length()
    var moving := speed > 0.12
    var blend := 1.0-exp(-delta*10.0)
    breath = fposmod(breath+delta*TAU*0.28,TAU)
    run_blend = lerpf(run_blend,1.0 if sprinting and grounded else 0.0,blend)
    direction = direction.lerp(planar.normalized() if moving else Vector2.ZERO,blend)
    strength = lerpf(strength,clampf(speed/3.0,0.0,1.0) if grounded else 0.0,blend)
    stance = lerpf(stance,1.0 if crouched else 0.0,blend)
    airborne = lerpf(airborne,0.0 if grounded else 1.0,blend)
    if grounded and not was_grounded:
        landing = clampf(absf(vertical_speed)/6.0,0.15,1.0)
    landing = move_toward(landing,0.0,delta*4.0)
    vertical_speed = velocity.y
    was_grounded = grounded
    var step_length := lerpf(lerpf(0.62,0.38,stance),0.90,run_blend)
    if grounded and moving:
        phase = fposmod(phase+delta*speed*PI/step_length,TAU)
    if not grounded:
        state = "jump" if velocity.y > 0.1 else "fall"
    elif landing > 0.1:
        state = "land"
    elif crouched:
        state = "crouch_walk" if moving else "crouch_idle"
    elif moving:
        state = "sprint" if sprinting else "walk"
    else:
        state = "idle"

func apply(rig: Skeleton3D, sprinting: bool) -> void:
    var pelvis := rig.find_bone("pelvis")
    var bob := (1.0-cos(phase*2.0))*0.012*strength
    var drop := stance*0.16+landing*0.07
    rig.set_bone_pose_position(pelvis,rig.get_bone_rest(pelvis).origin+Vector3(0,bob-drop,0))
    for i in 2:
        var suffix := "_l" if i == 0 else "_r"
        var cycle := phase+float(i)*PI
        var travel := sin(cycle)*strength*lerpf(0.30,0.48,run_blend)
        var hip := -stance*0.62-travel*direction.y-airborne*(0.35 if vertical_speed > 0.0 else 0.15)
        var knee := stance*1.10+maxf(0.0,sin(cycle))*strength*0.55+airborne*(0.75 if vertical_speed > 0.0 else 0.35)+landing*0.22
        var lateral := travel*direction.x*0.55
        hip = clampf(hip,-1.5,0.8)
        knee = clampf(knee,0.0,2.2)
        rig.set_bone_pose_rotation(rig.find_bone("thigh"+suffix),Quaternion(Vector3.FORWARD,lateral)*Quaternion(Vector3.RIGHT,hip))
        rig.set_bone_pose_rotation(rig.find_bone("shin"+suffix),Quaternion(Vector3.RIGHT,knee))
        rig.set_bone_pose_rotation(rig.find_bone("foot"+suffix),Quaternion(Vector3.RIGHT,clampf(-hip-knee,-0.9,0.9)))

func reset() -> void:
    breath = 0.0
    run_blend = 0.0
    vertical_speed = 0.0
    foot_locks.clear()
    phase = 0.0
    direction = Vector2.ZERO
    strength = 0.0
    stance = 0.0
    airborne = 0.0
    landing = 0.0
    was_grounded = true
    state = "idle"

func apply_upper(rig: Skeleton3D, inspecting: bool) -> void:
    var spine := rig.find_bone("spine")
    var chest := rig.find_bone("chest")
    var lean := -stance*0.12-run_blend*0.16
    var sway := sin(phase)*strength*0.035
    rig.set_bone_pose_rotation(spine,Quaternion(Vector3.FORWARD,sway)*Quaternion(Vector3.RIGHT,lean))
    rig.set_bone_pose_rotation(chest,Quaternion(Vector3.RIGHT,sin(breath)*0.012*(1.0-strength)-landing*0.08))
    if not inspecting:
        var neck := rig.find_bone("neck")
        rig.set_bone_pose_rotation(neck,Quaternion(Vector3.RIGHT,-lean*0.5))

## Stance-phase ground sampling and short-lived world-space foot locks.
func place_feet(rig, grounded: bool) -> void:
    if not grounded:
        foot_locks.clear()
        return
    var space: PhysicsDirectSpaceState3D = rig.get_world_3d().direct_space_state
    for i in 2:
        var suffix := "_l" if i == 0 else "_r"
        var foot: Vector3 = rig.to_global(rig.get_bone_global_pose(rig.find_bone("foot"+suffix)).origin)
        var planted := strength < 0.08 or sin(phase+float(i)*PI) <= 0.0
        if not planted:
            foot_locks.erase(suffix)
            continue
        var query := PhysicsRayQueryParameters3D.create(foot+Vector3.UP*0.30,foot-Vector3.UP*0.40,1)
        var hit := space.intersect_ray(query)
        if hit.is_empty():
            foot_locks.erase(suffix)
            continue
        var target: Vector3 = hit.position+Vector3.UP*0.12
        if not foot_locks.has(suffix) or foot.distance_to(foot_locks[suffix]) > 0.24:
            foot_locks[suffix] = target
        var locked: Vector3 = foot_locks[suffix]
        var hip: Vector3 = rig.to_global(rig.get_bone_global_pose(rig.find_bone("thigh"+suffix)).origin)
        var forward: Vector3 = -rig.global_transform.basis.z
        rig.solve_foot(i == 0,locked,hip+forward*0.5)
