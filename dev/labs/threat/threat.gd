extends Node3D
## Preview the Crossroads creature on its own, without spawning an encounter.
const LabHud = preload("res://dev/shared/lab_hud.gd")
const Controller = preload("res://scripts/levels/crossroads_threat.gd")
const Threat = preload("res://scripts/levels/crossroads_threat_model.gd")
@onready var actor: Threat = $Subject
@onready var hud := LabHud.new()
var _walking := false
var _playing := true
var _distance := 0.0

func _ready() -> void:
    actor.build()
    actor.reset_pose()
    add_child(hud)
    hud.setup("Threat model", "Drag   Orbit     Wheel   Zoom     P   Idle / Walk     Space   Pause     L   Light     G   Grid")
    $Orbit.frame(Vector3(0, 0.97, 0), 4.4, 155.0, 6.0)
    _readout()

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    match event.keycode:
        KEY_P: _walking = not _walking
        KEY_SPACE: _playing = not _playing
        KEY_L: $StudioStage.cycle_lighting()
        KEY_G: $StudioStage.toggle_grid()
        _: return
    _readout()

func _readout() -> void:
    hud.set_readout("%s   /   %s" % ["Walk" if _walking else "Idle", "Playing" if _playing else "Paused"])

func _physics_process(delta: float) -> void:
    if _playing:
        var speed := Controller.WALK_SPEED if _walking else 0.0
        _distance += delta * speed
        actor.animate(delta, speed, false, false, floori(_distance / Threat.CONTACT_SPACING), fmod(_distance, Threat.CONTACT_SPACING))
