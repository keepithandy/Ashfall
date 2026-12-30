extends Node3D
## PS V5: presentation and session-local maintenance, never a profile owner.
## Permanent installations are derived from durable recoveries and existing
## equipment purchases. No new save keys, payout, or secondary inventory.
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const STEEL = preload("res://assets/materials/fixtures/slate.tres")
const COOKING_PROPS = preload("res://scripts/architecture/police_station_cooking_props.gd")
const TARGETS := {
    "facility_prepare":"Interiors/DispatchOffice/DispatchDesk",
    "facility_maintenance":"Interiors/StaffBreakRoom/BreakCounter",
    "facility_cooking":"FacilityServices/CookingHotplate"
}
# First aid is a page of the preparation desk, with no world target of its own.
const TITLES := {
    "facility_prepare":"Equipment preparation",
    "facility_medical":"Medical recovery",
    "facility_maintenance":"Facility maintenance",
    "facility_cooking":"Staff kitchen / Hotplate"
}
var tier := 0
var repaired := false
var permanently_repaired := false
var supplied := true
var targets: Dictionary = {}
var task_lamp: OmniLight3D
var lamp_lens: MeshInstance3D
var lens_dark: StandardMaterial3D
var lens_on: StandardMaterial3D
var cooking_active := false
var hotplate_indicator: MeshInstance3D
var hotplate_idle: StandardMaterial3D
var hotplate_hot: StandardMaterial3D
var hotplate_off: StandardMaterial3D
var cooking_props: Node3D

static func recovery_tier(data: Dictionary) -> int:
    var completed := maxi(0,int(data.get("completed",0)))
    return 2 if completed>=3 else (1 if completed>=1 else 0)

static func tier_name(level: int) -> String:
    return ["Emergency shelter","Recovery post","Equipped recovery post"][clampi(level,0,2)]

# Top up, never replace a player's existing selection. Use the same exact
# validator as the stash UI; never mutate either input or withdraw supplies.
static func top_up(stash: Dictionary,selected: Dictionary,desired: Dictionary) -> Dictionary:
    var next := selected.duplicate(true)
    for id in ["bandage","water","food_tin"]:
        var missing := maxi(0,int(desired.get(id,0))-int(next.get(id,0)))
        for i in range(mini(missing,3)):
            var candidate: Variant = STATE.edit_loadout(stash,next,id,1)
            if not candidate is Dictionary:
                break
            next = candidate
    return next

func _ready() -> void:
    var station := get_parent()
    _build_hotplate()
    for id in TARGETS:
        var body := station.get_node_or_null(TARGETS[id]) as StaticBody3D
        if body==null or body.has_meta(METADATA.TARGET):
            push_error("PS V5 missing or occupied service fixture: "+id)
            continue
        METADATA.set_target(body,id)
        body.set_meta(METADATA.POLICE_SERVICE,true)
        targets[id] = body
    _box(self,"TaskLampHousing",Vector3(-5.6,1.85,-4.28),Vector3(0.44,0.09,0.16),STEEL)
    _box(self,"TaskLampBracket",Vector3(-5.6,1.78,-4.35),Vector3(0.10,0.14,0.08),STEEL)
    lens_dark = StandardMaterial3D.new()
    lens_dark.albedo_color = Color(0.38,0.37,0.31)
    lens_dark.roughness = 0.8
    lens_on = lens_dark.duplicate() as StandardMaterial3D
    lens_on.emission_enabled = true
    lens_on.emission = Color(0.92,0.78,0.52)
    lens_on.emission_energy_multiplier = 0.45
    lamp_lens = _box(self,"TaskLampLens",Vector3(-5.6,1.795,-4.26),Vector3(0.35,0.018,0.12),lens_dark)
    task_lamp = OmniLight3D.new()
    task_lamp.name = "ServiceTaskLamp"
    task_lamp.position = Vector3(-5.6,1.82,-4.06)
    task_lamp.light_color = Color(0.93,0.79,0.56)
    task_lamp.light_energy = 0.32
    task_lamp.omni_range = 1.65
    task_lamp.shadow_enabled = false
    add_child(task_lamp)
    refresh({})

# Compact single-burner electric plate on the existing steel counter.
# The body is the local interaction target, not a new navigation obstacle.
func _build_hotplate() -> void:
    var body := StaticBody3D.new()
    body.name = "CookingHotplate"
    body.position = Vector3(-5.57,0.99,-4.12)
    body.collision_layer = 1
    body.collision_mask = 0
    add_child(body)
    var shell := StandardMaterial3D.new()
    shell.albedo_color = Color(0.32,0.33,0.30)
    shell.roughness = 0.7
    shell.metallic = 0.25
    var iron := StandardMaterial3D.new()
    iron.albedo_color = Color(0.09,0.085,0.075)
    iron.roughness = 0.92
    iron.metallic = 0.45
    _box(body,"EnamelHousing",Vector3.ZERO,Vector3(0.28,0.075,0.29),shell)
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.28,0.12,0.29)
    var hit := CollisionShape3D.new()
    hit.name = "InteractionShape"
    hit.shape = shape
    hit.position.y = 0.015
    body.add_child(hit)
    _cooking_disc(body,"CastIronBurner",Vector3(0.0,0.048,-0.018),0.105,0.020,iron)
    _cooking_disc(body,"BurnerInnerRing",Vector3(0.0,0.061,-0.018),0.079,0.006,shell)
    _cooking_disc(body,"BurnerCenter",Vector3(0.0,0.065,-0.018),0.066,0.006,iron)
    var knob := _cooking_disc(body,"ControlKnob",Vector3(0.070,0.002,0.154),0.026,0.025,iron)
    knob.rotation.x = PI/2.0
    _box(body,"KnobIndex",Vector3(0.070,0.016,0.168),Vector3(0.004,0.015,0.004),shell)
    hotplate_off = StandardMaterial3D.new()
    hotplate_off.albedo_color = Color(0.19,0.075,0.035)
    hotplate_idle = hotplate_off.duplicate() as StandardMaterial3D
    hotplate_idle.albedo_color = Color(0.46,0.31,0.10)
    hotplate_hot = hotplate_off.duplicate() as StandardMaterial3D
    hotplate_hot.albedo_color = Color(0.75,0.20,0.055)
    hotplate_hot.emission_enabled = true
    hotplate_hot.emission = Color(0.83,0.24,0.055)
    hotplate_hot.emission_energy_multiplier = 0.6
    hotplate_indicator = _box(body,"HeatingIndicator",Vector3(-0.074,0.002,0.146),Vector3(0.018,0.011,0.006),hotplate_off)
    cooking_props = COOKING_PROPS.new()
    cooking_props.name = "CookingPresentation"
    body.add_child(cooking_props)
    _sync_cooking()

func _cooking_disc(parent: Node3D,node_name: String,at: Vector3,radius: float,height: float,material: Material) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 32
    var visual := MeshInstance3D.new()
    visual.name = node_name
    visual.mesh = mesh
    visual.position = at
    visual.material_override = material
    parent.add_child(visual)
    return visual

func cooking_available() -> bool:
    return supplied and is_instance_valid(targets.get("facility_cooking"))

func set_cooking_reduced_motion(value: bool) -> void:
    if is_instance_valid(cooking_props):
        cooking_props.call("set_reduced_motion",value)

func set_cooking_active(value: bool,recipe_id: String="") -> void:
    cooking_active = value and cooking_available()
    if is_instance_valid(cooking_props):
        cooking_props.call("set_recipe",recipe_id if cooking_active else "")
    _sync_cooking()

func update_cooking_progress(recipe_id: String,remaining_ms: float) -> void:
    if cooking_active and supplied and is_instance_valid(cooking_props):
        cooking_props.call("set_job_progress",recipe_id,remaining_ms)

func finish_cooking(completed: bool) -> void:
    var was_active := cooking_active and supplied
    set_cooking_active(false)
    if completed and was_active and is_instance_valid(cooking_props):
        cooking_props.call("play_completion_cue")

func _sync_cooking() -> void:
    if is_instance_valid(hotplate_indicator):
        hotplate_indicator.material_override = hotplate_hot if cooking_active and supplied else (hotplate_idle if supplied else hotplate_off)
    if is_instance_valid(cooking_props) and not (cooking_active and supplied) and (not supplied or cooking_props.visible):
        cooking_props.call("set_recipe","")

func _box(parent: Node3D,node_name: String,at: Vector3,dimensions: Vector3,material: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    var visual := MeshInstance3D.new()
    visual.name = node_name
    visual.mesh = mesh
    visual.position = at
    visual.material_override = material
    visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(visual)
    return visual

func refresh(data: Dictionary) -> void:
    tier = recovery_tier(data)
    permanently_repaired = bool(data.get("upgrades",{}).get("station_task_lamp",false))
    _sync_maintenance()

func _sync_maintenance() -> void:
    task_lamp.visible = supplied and (repaired or permanently_repaired)
    lamp_lens.material_override = lens_on if task_lamp.visible else lens_dark

func set_supply(value: bool) -> void:
    supplied = value
    if not supplied:
        cooking_active = false
    _sync_cooking()
    _sync_maintenance()

func service_lamp() -> bool:
    if tier<1 or repaired or permanently_repaired:
        return false
    repaired = true
    _sync_maintenance()
    return true
