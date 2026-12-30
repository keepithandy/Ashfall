extends "res://scripts/levels/natural_player.gd"
## The course has a dedicated training glove and floor. Crossroads owns its
## surface contacts, player inventory and flashlight.
const Feedback = preload("res://dev/labs/movement/walk_feedback.gd")
var _feedback := Feedback.new()

func _ready() -> void:
    super._ready()
    var gear := Node3D.new()
    gear.name = "WalkingGear"
    head.add_child(gear)
    add_child(_feedback)
    _feedback.setup(self, gear)
    _feedback.set_enabled(natural)

func _reset_motion() -> void:
    super._reset_motion()
    if _feedback.is_inside_tree():
        _feedback.set_enabled(natural)

func _process(delta: float) -> void:
    super._process(delta)
    # The torch grip follows the beam after its spring has advanced.
    if natural:
        _feedback.sample(_bob_phase, _effort, _surface_speed, delta)
