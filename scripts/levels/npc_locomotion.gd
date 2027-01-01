extends RefCounted
## Flat-ground motor. Callers supply a collision-free heading and apply
## gravity, collision response and world bounds on the owning body.
const RELAXED := 1.42
const WALK := 2.1
const HURRY := 2.9
const RUN := 4.2
const CONTACT_SPACING := 0.88
const BRAKE := 14.0

static func facing(yaw: float, heading: Vector3, dt: float) -> float:
    if heading.length_squared() < 0.0001:
        return yaw
    var goal := atan2(-heading.x,-heading.z)
    var error := angle_difference(yaw,goal)
    return yaw + clampf(error*(1.0-exp(-12.0*dt)),-5.3*dt,5.3*dt)

static func drive(current: Vector3, heading: Vector3, yaw: float, speed: float, dt: float) -> Vector3:
    var forward := Vector3.FORWARD.rotated(Vector3.UP,yaw)
    var alignment := smoothstep(-0.15,0.91,forward.dot(heading))
    if current.x*current.x+current.z*current.z<0.01 and forward.dot(heading)<0.64:
        alignment = 0.0
    var target := heading*speed*alignment
    var flat := Vector3(current.x,0,current.z)
    var braking := flat.dot(target-flat) < 0.0
    return flat.move_toward(target,(BRAKE if braking else 9.0)*dt)

# Phase is stored in walk metres so changing speed never remaps a
# half-finished stride. Short search steps and longer running strides
# advance audio and animation together from measured ground travel.
static func spacing(speed: float) -> float:
    return lerpf(0.56,CONTACT_SPACING,smoothstep(0.35,WALK,speed)) + 0.36*smoothstep(WALK,RUN,speed)

# Tight bends need more frequent contacts, so the support foot is
# replaced before the pelvis can twist far beyond it.
static func stride_length(speed: float, turn_rate: float) -> float:
    return spacing(speed)*lerpf(1.0,0.70,smoothstep(0.45,3.8,absf(turn_rate)))

static func advance_phase(phase: float, travel: float, speed: float, turn_rate: float, starting: bool) -> float:
    if starting:
        phase = CONTACT_SPACING*0.5
    return phase+travel*CONTACT_SPACING/stride_length(speed,turn_rate)
