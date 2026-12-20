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

func update(delta: float, velocity: Vector3, grounded: bool, crouched: bool, sprinting: bool) -> void:
    var planar := Vector2(velocity.x,velocity.z)
    var speed := planar.length()
    var moving := speed > 0.12
    var blend := 1.0-exp(-delta*10.0)
    direction = direction.lerp(planar.normalized() if moving else Vector2.ZERO,blend)
    strength = lerpf(strength,clampf(speed/3.0,0.0,1.0) if grounded else 0.0,blend)
    stance = lerpf(stance,1.0 if crouched else 0.0,blend)
    airborne = lerpf(airborne,0.0 if grounded else 1.0,blend)
    if grounded and not was_grounded:
        landing = 1.0
    landing = move_toward(landing,0.0,delta*4.0)
    was_grounded = grounded
    var step_length := 0.90 if sprinting else (0.38 if crouched else 0.62)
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
        var travel := sin(cycle)*strength*(0.48 if sprinting else 0.30)
        var hip := -stance*0.62-travel*direction.y-airborne*0.25
        var knee := stance*1.10+maxf(0.0,sin(cycle))*strength*0.55+airborne*0.55+landing*0.22
        var lateral := travel*direction.x*0.55
        hip = clampf(hip,-1.5,0.8)
        knee = clampf(knee,0.0,2.2)
        rig.set_bone_pose_rotation(rig.find_bone("thigh"+suffix),Quaternion(Vector3.FORWARD,lateral)*Quaternion(Vector3.RIGHT,hip))
        rig.set_bone_pose_rotation(rig.find_bone("shin"+suffix),Quaternion(Vector3.RIGHT,knee))
        rig.set_bone_pose_rotation(rig.find_bone("foot"+suffix),Quaternion(Vector3.RIGHT,clampf(-hip-knee,-0.9,0.9)))

func reset() -> void:
    phase = 0.0
    direction = Vector2.ZERO
    strength = 0.0
    stance = 0.0
    airborne = 0.0
    landing = 0.0
    was_grounded = true
    state = "idle"
