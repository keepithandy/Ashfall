extends RefCounted
## The range and the course use the same normalized 1911 animation and cues.
const RELEASE := 0.14
const FETCH := 0.365
const SEAT := 0.635
const CLOSE := 0.74
const FLOORPLATE := Vector3(0.0, -0.119, 0.018)
const GUIDE := Vector3(0.0, -1.0, 0.314)

static func weight(t: float) -> float:
    return smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.835, 1.0, t))

static func hold(t: float, empty: bool) -> Transform3D:
    # Roll the base toward the incoming hand. Keep drifting through the exchange.
    var turn := smoothstep(0.065, 0.52, t) - smoothstep(0.635, 0.96, t)
    var roll := Vector3(0.28, 0.76, -0.57) + Vector3(0.066, 0.21, -0.21) * turn
    var at := Vector3(0.109, -0.032, -0.357) + Vector3(-0.013, 0.059, -0.046) * turn
    var press := smoothstep(0.595, 0.65, t) - smoothstep(0.65, 0.755, t)
    at += Vector3(0.003, 0.009, -0.008) * press
    roll.z -= 0.034 * press
    if empty:
        var close := smoothstep(CLOSE, 0.765, t) - smoothstep(0.765, 0.86, t)
        roll.x -= 0.026 * close
        at.z -= 0.004 * close
    return Transform3D(Basis.from_euler(roll), at)

static func magazine(t: float, gun: Transform3D) -> Transform3D:
    if t <= RELEASE or t >= SEAT:
        return Transform3D.IDENTITY
    if t < FETCH:
        # Clear the grip before the old magazine falls below the frame.
        var drop := (t - RELEASE) / (FETCH - RELEASE)
        var free := smoothstep(0.38, 0.97, drop)
        var out := GUIDE * (0.18 * drop + 0.19 * drop * drop)
        out += gun.basis.inverse() * Vector3(-0.055, -0.30, -0.14) * free
        return Transform3D(Basis.from_euler(Vector3(-0.20, 0.24, -0.28) * free), out)
    # The replacement comes from below the left edge and straightens before contact.
    var loose := 1.0 - smoothstep(FETCH, 0.532, t)
    var distance := 0.104 * (1.0 - smoothstep(0.51, SEAT, t)) + 0.07 * loose
    var enter := Basis.from_euler(Vector3(0.10, -0.34, 0.26) * loose)
    var offset := gun.basis.inverse() * Vector3(-0.23, -0.32, -0.10) * loose
    return Transform3D(enter, offset + GUIDE * distance + FLOORPLATE - enter * FLOORPLATE)

static func palm(mag: Transform3D) -> Transform3D:
    # Both magazine poses in the Blender glove use this contact frame.
    var turn := Basis.from_euler(Vector3(0.57, -0.96, 1.45))
    var at := FLOORPLATE + Vector3(-0.013, 0.006, 0.001) + turn * Vector3(0, 0.083, 0)
    return mag * Transform3D(turn, at)

static func slide(t: float, age: float, empty: bool) -> float:
    var back := smoothstep(0.0, 0.032, age)
    if empty:
        return back * (1.0 - smoothstep(CLOSE - 0.024, CLOSE + 0.01, t))
    return back * (1.0 - smoothstep(0.038, 0.096, age))
