extends Node3D
## A fixed subject makes changes in shadow direction and exposure comparable.
const LabHud = preload("res://dev/shared/lab_hud.gd")
@onready var stage := $StudioStage
@onready var hud := LabHud.new()

func _ready() -> void:
    stage.configure(5.0)
    stage.toggle_grid()
    add_child(hud)
    hud.setup("Lighting", "Drag   Orbit     Wheel   Zoom     L   Light preset     Left / Right   Turn light     S   Shadows     G   Grid")
    $Orbit.frame(Vector3(0, 1.3, 0), 7.3, 24.0, 11.0)
    _readout()

func _unhandled_key_input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed:
        return
    match event.keycode:
        KEY_LEFT: stage.key.rotation_degrees.y -= 5.0
        KEY_RIGHT: stage.key.rotation_degrees.y += 5.0
        KEY_L when not event.echo: stage.cycle_lighting()
        KEY_G when not event.echo: stage.toggle_grid()
        KEY_S when not event.echo: stage.key.shadow_enabled = not stage.key.shadow_enabled
        _: return
    _readout()

func _readout() -> void:
    hud.set_readout("%s   /   Key light   %.0f°\nShadows   %s" % [
        stage.light_name, stage.key.rotation_degrees.y, "On" if stage.key.shadow_enabled else "Off"])
