extends Node3D
## F6 review only. The placeable building has no input or camera controller.
@onready var player: CharacterBody3D = $Player
@onready var camera: Camera3D = $Player/Head/Camera3D
var focus: Node3D
var requested: Node3D
var pending := false
var feedback := ""
var feedback_time := 0.0
var prompt: Label
var night_review := false
const REVIEW_VERSION := "PS V2 — Architectural and Interior Production"

func _ready() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    prompt = Label.new()
    layer.add_child(prompt)
    prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    prompt.offset_left = -260
    prompt.offset_right = 260
    prompt.offset_top = -64
    prompt.offset_bottom = -18
    prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt.add_theme_color_override("font_shadow_color",Color.BLACK)
    prompt.add_theme_constant_override("shadow_offset_x",1)
    prompt.add_theme_constant_override("shadow_offset_y",2)
    prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_N:
        set_night_review(not night_review)
        get_viewport().set_input_as_handled()
        return
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        requested = focus
        pending = true
        get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
    focus = _door_at_ray()
    if pending:
        pending = false
        if is_instance_valid(requested) and requested==focus and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
            feedback = str(focus.call("request_toggle"))
            feedback_time = 1.8
        requested = null
    feedback_time = maxf(0.0,feedback_time-delta)
    if feedback_time>0.0:
        prompt.text = feedback
    elif is_instance_valid(focus):
        prompt.text = "Door moving" if bool(focus.get("moving")) else ("[E] Close door" if bool(focus.get("opened")) else "[E] Open door")
    else:
        prompt.text = "PS V2  |  WASD Move  /  E Doors  /  F Flashlight  /  N Day-Night"

func _door_at_ray() -> Node3D:
    var start := camera.global_position
    var query := PhysicsRayQueryParameters3D.create(start,start-camera.global_basis.z*2.8,1,[player.get_rid()])
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    var body := hit.get("collider") as Node3D
    if body!=null and bool(body.get_meta("police_station_door",false)):
        return body.get_parent() as Node3D
    return null

func set_night_review(enabled: bool) -> void:
    night_review = enabled
    var sky := $WorldEnvironment as WorldEnvironment
    var sun := $Daylight as DirectionalLight3D
    sky.environment.background_color = Color(0.022,0.029,0.043) if enabled else Color(0.26,0.30,0.33)
    sky.environment.ambient_light_color = Color(0.47,0.55,0.69) if enabled else Color(0.75,0.80,0.83)
    sky.environment.ambient_light_energy = 0.13 if enabled else 0.60
    sun.light_color = Color(0.55,0.65,0.83) if enabled else Color(1,0.95,0.86)
    sun.light_energy = 0.10 if enabled else 0.85
