extends RefCounted
## Lab-only equipment definitions. Targets are camera-local wrist poses.
const ITEMS := ["flashlight", "empty", "radio", "canteen", "crate"]
const DEFINITIONS := {
    "empty": {"hands": 0, "grip": "relaxed", "size": Vector3.ZERO},
    "flashlight": {"hands": 1, "grip": "flashlight", "size": Vector3(0.056,0.056,0.19)},
    "radio": {"hands": 1, "grip": "carry", "size": Vector3(0.075,0.14,0.045)},
    "canteen": {"hands": 1, "grip": "carry", "size": Vector3(0.11,0.16,0.075)},
    "crate": {"hands": 2, "grip": "carry", "size": Vector3(0.34,0.20,0.22)}
}
var index := 0
var left_primary := false
var blend := 0.0

func item() -> String:
    return ITEMS[index]

func definition() -> Dictionary:
    return DEFINITIONS[item()]

func cycle() -> void:
    index = (index+1)%ITEMS.size()
    blend = 0.0

func detach() -> void:
    index = 1
    blend = 0.0

func swap_hand() -> void:
    left_primary = not left_primary
    blend = 0.0

func update(delta: float) -> void:
    blend = move_toward(blend,1.0,delta*5.0)

func uses_left() -> bool:
    return definition()["hands"] == 2 or (definition()["hands"] == 1 and left_primary)

func uses_right() -> bool:
    return definition()["hands"] == 2 or (definition()["hands"] == 1 and not left_primary)

func target(left: bool) -> Transform3D:
    var side := -1.0 if left else 1.0
    var two: bool = definition()["hands"] == 2
    var at := Vector3(side*(0.17 if two else 0.24),-0.24,-0.43)
    at.y -= (1.0-smoothstep(0.0,1.0,blend))*0.22
    return Transform3D(Basis.from_euler(Vector3(-0.25,side*0.15,side*0.25)),at)
