extends RefCounted
## Joint flexion in radians: proximal, intermediate, distal.
const DIGITS = ["thumb","index","middle","ring","little"]
const POSES = {
    "relaxed": [[0.15,0.15,0.10],[0.18,0.25,0.12],[0.22,0.30,0.15],[0.28,0.35,0.18],[0.32,0.40,0.20]],
    "open": [[0.08,0.05,0.05],[0.0,0.0,0.0],[0.0,0.0,0.0],[0.0,0.0,0.0],[0.0,0.0,0.0]],
    "flashlight": [[0.45,0.45,0.25],[0.70,1.05,0.65],[0.78,1.12,0.70],[0.85,1.15,0.72],[0.90,1.20,0.75]],
    "watch": [[0.18,0.12,0.08],[0.12,0.18,0.10],[0.15,0.20,0.12],[0.20,0.25,0.15],[0.25,0.30,0.18]],
    "pinch": [[0.65,0.55,0.35],[0.55,0.65,0.40],[0.20,0.30,0.15],[0.25,0.35,0.20],[0.30,0.40,0.25]],
    "carry": [[0.55,0.55,0.35],[0.85,1.15,0.70],[0.90,1.20,0.75],[0.95,1.25,0.80],[1.0,1.30,0.85]]
}

static func rotation(pose: String, digit: int, joint: int, left: bool) -> Quaternion:
    var values: Array = POSES.get(pose,POSES["relaxed"])
    var flex := clampf(float(values[digit][joint]),0.0,1.4)
    var opposition := (0.30 if pose in ["flashlight","pinch","carry"] else 0.12) if digit == 0 and joint == 0 else 0.0
    return Quaternion(Vector3.FORWARD,opposition*(-1.0 if left else 1.0))*Quaternion(Vector3.RIGHT,-flex)
