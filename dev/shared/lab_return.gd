extends Node
## Only the standalone scene owns navigation, even when it embeds another review.
const LabHud = preload("res://dev/shared/lab_hud.gd")

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS

func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:
        return
    var key: Key = event.physical_keycode if event.physical_keycode else event.keycode
    if key != KEY_F9 or get_parent() != get_tree().current_scene:
        return
    get_viewport().set_input_as_handled()
    set_process_input(false)
    LabHud.return_to_labs.call_deferred(get_tree())
