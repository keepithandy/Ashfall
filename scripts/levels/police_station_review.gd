extends Node3D
## F6 review only. The placeable building has no input or camera controller.
@onready var player: CharacterBody3D = get_node_or_null("Player") as CharacterBody3D
@onready var camera: Camera3D = get_node_or_null("Player/Head/Camera3D") as Camera3D
var focus: Node3D
var requested: Node3D
var pending := false
var feedback := ""
var feedback_time := 0.0
var prompt: Label
var night_review := false
var preview_tier := 0
const REVIEW_VERSION := "PS V11.1 — Loading Hotfix"
const INFRASTRUCTURE = preload("res://scripts/architecture/police_station_infrastructure.gd")
const FACILITY = preload("res://scripts/architecture/police_station_facility.gd")
const CUES = preload("res://scripts/levels/crossroads_field_cues.gd")
var cues: Node3D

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
    if not is_instance_valid(player) or not is_instance_valid(camera) or get_node_or_null("PoliceStation/BuildingShell") == null or not FACILITY.can_instantiate() or not CUES.can_instantiate() or not INFRASTRUCTURE.can_instantiate():
        prompt.text = "Police station failed to initialize. Check the first error in the Godot log."
        push_error("Police station review initialization failed: scene, camera or script dependency unavailable.")
        set_physics_process(false)
        set_process_input(false)
        return
    cues = CUES.new()
    add_child(cues)

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_P:
        set_preview_tier((preview_tier+1)%3)
        get_viewport().set_input_as_handled()
        return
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
            if focus.has_meta("police_utility"):
                feedback = str($PoliceStation/Infrastructure.call("request",str(focus.get_meta("expedition_target"))))
                cues.call("play_at","switch",focus.global_position,-25.0)
                feedback_time = 1.8
                requested = null
                return
            if focus.has_meta("police_service"):
                feedback = str(FACILITY.TITLES.get(str(focus.get_meta("expedition_target")),"Facility"))+" — live Crossroads only."
                feedback_time = 1.8
                requested = null
                return
            feedback = str(focus.call("request_toggle"))
            var body := focus.get_node_or_null("Leaf") as Node3D
            if body==null:
                body = focus.get_node_or_null("Body") as Node3D
            if body!=null and not feedback.contains("moving"):
                var kind := str(body.get_meta("police_fixture","door"))
                cues.call("play_at","blocked" if feedback.contains("blocked") else ("switch" if kind=="switch" else ("door" if kind=="door" else "drawer")),body.global_position,-22.0)
            feedback_time = 1.8
        requested = null
    feedback_time = maxf(0.0,feedback_time-delta)
    if feedback_time>0.0:
        prompt.text = feedback
    elif is_instance_valid(focus):
        if focus.has_meta("police_utility"):
            prompt.text = str($PoliceStation/Infrastructure.call("prompt_for",str(focus.get_meta("expedition_target"))))
        else:
            prompt.text = "[E] Inspect "+str(FACILITY.TITLES.get(str(focus.get_meta("expedition_target")),"Facility")) if focus.has_meta("police_service") else str(focus.call("fixture_prompt"))
    else:
        prompt.text = "PS V11.1  |  "+FACILITY.tier_name(preview_tier)+" (DEMO)  |  E Interact / N Day-Night / P Progression"

func _door_at_ray() -> Node3D:
    if not is_instance_valid(camera) or not is_instance_valid(player):
        return null
    var start := camera.global_position
    var query := PhysicsRayQueryParameters3D.create(start,start-camera.global_basis.z*2.8,1,[player.get_rid()])
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    var body := hit.get("collider") as Node3D
    if body!=null and (body.has_meta("police_service") or body.has_meta("police_utility")):
        return body
    if body!=null and body.has_meta("police_fixture") and body.get_parent().has_method("fixture_prompt"):
        return body.get_parent() as Node3D
    return null

func set_preview_tier(level: int) -> void:
    preview_tier = clampi(level,0,2)
    var sample := {"completed":[0,1,3][preview_tier],"stash":{}}
    if preview_tier>0:
        sample["stash"] = {"food_tin":preview_tier,"water":preview_tier,"bandage":preview_tier}
    # Synthetic display data exists only in the F6 review scene.
    sample["upgrades"] = {"station_distribution":true} if preview_tier==1 else ({"station_distribution":true,"station_water":true,"station_task_lamp":true} if preview_tier==2 else {})
    $PoliceStation/FacilityServices.call("refresh",sample)
    $PoliceStation/Infrastructure.call("refresh",sample)
    $PoliceStation/Interiors/RecordsEvidence/RecoveryStockDisplay.call("refresh",sample["stash"])

func set_night_review(enabled: bool) -> void:
    night_review = enabled
    var sky := $WorldEnvironment as WorldEnvironment
    var sun := $Daylight as DirectionalLight3D
    sky.environment.background_color = Color(0.012,0.018,0.029) if enabled else Color(0.23,0.27,0.29)
    sky.environment.ambient_light_color = Color(0.40,0.49,0.65) if enabled else Color(0.70,0.75,0.77)
    sky.environment.ambient_light_energy = 0.080 if enabled else 0.50
    sun.light_color = Color(0.48,0.61,0.83) if enabled else Color(0.91,0.93,0.86)
    sun.light_energy = 0.12 if enabled else 0.65
