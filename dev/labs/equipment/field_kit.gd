extends "res://scripts/player/player_equipment.gd"
## An independent rack for the equipment lab. The two original glove meshes
## fit a horizontal 53 mm barrel and an upright 83 mm cylinder respectively.
const Tools = preload("res://dev/labs/equipment/field_tools.gd")
const RACK := ["flashlight", "compass", "radio", "uv_light",
    "lantern", "flare", "decoy", "water", "canned_beans"]
const LABELS := ["Flashlight", "Compass", "Radio", "UV lamp",
    "Lantern", "Flare", "Decoy", "Water", "Beans"]

var selected := 0
var action_time := 0.0

func item() -> String:
    return RACK[index] if attached else "empty"

func choose(slot: int) -> void:
    selected = posmod(slot, RACK.size())
    pending_cycle = selected != index

func cycle() -> void:
    if not attached:
        super.cycle()
    else:
        choose(next_slot() + 1)

func next_slot() -> int:
    return selected if pending_cycle else index

func next_index() -> int:
    return selected

func grip_index() -> int:
    return 0 if item() in ["flashlight", "uv_light"] else 1

func create_prop() -> Node3D:
    match item():
        "flashlight": return PROPS[0].instantiate()
        "water":
            var bottle := Tools.build("water")
            # Match the 83 mm glove without resizing the kitchen prop.
            bottle.scale = Vector3.ONE * 1.54
            return bottle
        "canned_beans":
            var tin := PROPS[1].instantiate() as Node3D
            Tools.add_contents(tin)
            return tin
        _: return Tools.build(item())

func update(delta: float) -> bool:
    action_time = maxf(0.0, action_time - delta)
    var previous := index
    var changed := super.update(delta)
    if index != previous:
        action_time = 0.0
    return changed

func target(beam_basis: Basis, motion, inspect: float) -> Transform3D:
    var pose := super.target(beam_basis, motion, inspect)
    var side := -1.0 if left_primary else 1.0
    var use := sin(PI * action_time / 0.65)
    match item():
        "compass":
            # Hold the case across the palm with its index facing forward.
            pose.origin.y += 0.025
            pose.basis = Basis(Vector3.RIGHT, lerpf(1.02,1.26,inspect)) * Basis(Vector3.UP,side * 0.75)
        "radio", "lantern", "flare", "decoy":
            pose.origin.y -= 0.038 * inspect
            pose.origin.z -= 0.035 * inspect
            if item() in ["flare", "decoy"]:
                pose.origin += Vector3(0, 0.055, -0.105) * use
                pose.basis *= Basis(Vector3.RIGHT, -use * 0.8)
        "water", "canned_beans":
            if item() == "water":
                pose.origin.y += 0.024 * (1.0-inspect)
                pose.origin.z -= 0.008
            pose.origin = pose.origin.lerp(Vector3(side * 0.035, -0.095, -0.19), use)
            pose.basis = Basis(Vector3.RIGHT, use * 0.95) * pose.basis
    return pose
