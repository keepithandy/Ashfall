extends Node3D
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
## Building-local utilities. The profile owns permanent installations; this
## node owns reversible controls and short-lived water flow, never inventory.
const STEEL = preload("res://assets/materials/safehouse/painted_industrial_steel.tres")
const IDS := ["police_utility_breaker","police_utility_pump","police_utility_tap","police_utility_flush"]
const NAMES := {"police_utility_breaker":"Distribution breaker","police_utility_pump":"Water pump","police_utility_tap":"Washroom tap","police_utility_flush":"Toilet flush"}
var distribution_repaired := false
var water_repaired := false
var breaker_on := true
var pump_on := false
var tap_on := false
var flush_left := 0.0
var controls: Dictionary = {}
var indicators: Dictionary = {}
var labels: Dictionary = {}
var switches: Array[Node] = []
var emergency: OmniLight3D
var flow: MeshInstance3D
var flush_flow: MeshInstance3D
var pump_voice: AudioStreamPlayer3D
var water_voice: AudioStreamPlayer3D
var green: StandardMaterial3D
var amber: StandardMaterial3D
var dark: StandardMaterial3D
var water_mat: StandardMaterial3D
var cabinet: Node3D
var repaired_details: Node3D
var pump_details: Node3D
var damage_details: Node3D
var emergency_lens: MeshInstance3D

func _ready() -> void:
    var station := get_parent()
    green = _material(Color(0.25,0.52,0.33),true)
    amber = _material(Color(0.67,0.34,0.10),true)
    dark = _material(Color(0.12,0.13,0.13))
    water_mat = _material(Color(0.55,0.70,0.74))
    water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    water_mat.albedo_color = Color(0.55,0.70,0.74,0.48)
    var switch_root := station.get_node("Interiors/PS4Operations/Switches")
    for control in switch_root.get_children():
        if control.has_method("set_supply"):
            switches.append(control)
    cabinet = Node3D.new()
    cabinet.name = "DistributionCabinet"
    add_child(cabinet)
    _box(cabinet,"SteelEnclosure",Vector3(-5.60,1.53,-4.60),Vector3(0.53,0.44,0.12),STEEL)
    _box(cabinet,"InsetCover",Vector3(-5.60,1.53,-4.525),Vector3(0.46,0.37,0.035),dark)
    for i in range(4):
        _box(cabinet,"Terminal"+str(i),Vector3(-5.78+i*0.12,1.66,-4.49),Vector3(0.045,0.06,0.025),STEEL)
    _box(cabinet,"Conduit",Vector3(-5.86,2.10,-4.65),Vector3(0.045,0.75,0.045),STEEL)
    _make_control("police_utility_breaker",Vector3(-5.60,1.51,-4.46),Vector3(0.22,0.18,0.09))
    _make_control("police_utility_pump",Vector3(3.45,1.86,-4.35),Vector3(0.30,0.22,0.12))
    _make_control("police_utility_tap",Vector3(5.73,1.24,-4.29),Vector3(0.16,0.13,0.12))
    # Reuse the physical cistern instead of inserting a new obstruction.
    var cistern := station.get_node("Interiors/WashroomUtility/ToiletCistern") as StaticBody3D
    METADATA.set_target(cistern,"police_utility_flush")
    cistern.set_meta(METADATA.POLICE_UTILITY,true)
    controls["police_utility_flush"] = cistern
    _box(self,"PumpCase",Vector3(3.45,1.80,-4.47),Vector3(0.50,0.26,0.14),STEEL)
    _box(self,"SupplyPipe",Vector3(4.42,1.20,-4.66),Vector3(1.54,0.045,0.045),STEEL)
    _box(self,"SupplyRiser",Vector3(3.65,1.57,-4.66),Vector3(0.045,0.70,0.045),STEEL)
    _box(self,"ReturnPipe",Vector3(5.42,1.07,-4.65),Vector3(0.045,0.27,0.045),STEEL)
    repaired_details = Node3D.new()
    repaired_details.name = "RestoredDistribution"
    add_child(repaired_details)
    for i in range(3):
        _box(repaired_details,"NewFuse"+str(i),Vector3(-5.74+i*0.14,1.68,-4.46),Vector3(0.065,0.08,0.035),green)
    _box(repaired_details,"ReplacementCover",Vector3(-5.60,1.31,-4.52),Vector3(0.44,0.06,0.035),STEEL)
    damage_details = Node3D.new()
    damage_details.name = "UnrestoredCabinetWear"
    add_child(damage_details)
    var rust := _material(Color(0.32,0.19,0.11))
    for i in range(7):
        _box(damage_details,"Corrosion"+str(i),Vector3(-5.82+i*0.034,1.35+(i%3)*0.017,-4.50),Vector3(0.028,0.012+0.008*(i%3),0.003),rust)
    pump_details = Node3D.new()
    pump_details.name = "RestoredPump"
    add_child(pump_details)
    _box(pump_details,"NewCoupling",Vector3(3.70,1.77,-4.56),Vector3(0.12,0.11,0.12),STEEL)
    _box(pump_details,"PressureGauge",Vector3(3.67,1.97,-4.43),Vector3(0.12,0.12,0.055),dark)
    _box(pump_details,"GaugeMarker",Vector3(3.67,1.97,-4.395),Vector3(0.012,0.064,0.01),green)
    emergency = OmniLight3D.new()
    emergency.name = "EmergencyCorridorLamp"
    emergency.position = Vector3(0,2.55,0.0)
    emergency.light_color = Color(0.73,0.31,0.18)
    emergency.light_energy = 0.24
    emergency.omni_range = 4.0
    emergency.shadow_enabled = false
    add_child(emergency)
    emergency_lens = _box(self,"EmergencyLens",Vector3(0,2.69,0),Vector3(0.24,0.055,0.13),amber)
    flow = _stream("TapFlow",Vector3(5.73,1.07,-4.19),0.14,0.012)
    flush_flow = _stream("FlushFlow",Vector3(5.92,0.54,-2.20),0.12,0.035)
    pump_voice = _voice("PumpMotor",Vector3(3.45,1.35,-4.46),false)
    water_voice = _voice("RunningWater",Vector3(5.73,1.05,-4.19),true)
    _sync()

func _material(color: Color,emits: bool=false) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = 0.83
    m.emission_enabled = emits
    m.emission = color
    m.emission_energy_multiplier = 0.35
    return m

func _box(parent: Node3D,node_name: String,at: Vector3,size: Vector3,material: Material) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.position = at
    node.material_override = material
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node)
    return node

func _make_control(id: String,at: Vector3,size: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = id
    body.position = at
    body.collision_layer = 1
    body.collision_mask = 0
    METADATA.set_target(body,id)
    body.set_meta(METADATA.POLICE_UTILITY,true)
    add_child(body)
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    body.add_child(hit)
    _box(body,"Control",Vector3.ZERO,size,STEEL)
    indicators[id] = _box(body,"StatusLens",Vector3(0,0,size.z*0.5+0.01),Vector3(size.x*0.55,0.035,0.018),dark)
    var label := Label3D.new()
    label.name = "Status"
    label.position = Vector3(0,size.y*0.5+0.07,size.z*0.5+0.02)
    label.font_size = 32
    label.pixel_size = 0.0012
    label.modulate = Color(0.88,0.85,0.73)
    label.outline_size = 3
    body.add_child(label)
    labels[id] = label
    controls[id] = body

func _stream(node_name: String,at: Vector3,height: float,radius: float) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = node_name
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius*0.85
    mesh.height = height
    mesh.radial_segments = 10
    node.mesh = mesh
    node.material_override = water_mat
    node.position = at
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(node)
    return node

func _voice(node_name: String,at: Vector3,is_water: bool) -> AudioStreamPlayer3D:
    var samples := PackedByteArray()
    const RATE := 16000
    samples.resize(RATE*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 13271 if is_water else 91921
    var smooth := 0.0
    for i in range(RATE):
        var t := float(i)/RATE
        smooth = lerpf(smooth,rng.randf_range(-1.0,1.0),0.22)
        var sample := (smooth*0.35 if is_water else sin(TAU*60*t)*0.12+sin(TAU*120*t)*0.045)
        samples.encode_s16(i*2,roundi(sample*32767.0))
    var clip := AudioStreamWAV.new()
    clip.format = AudioStreamWAV.FORMAT_16_BITS
    clip.mix_rate = RATE
    clip.data = samples
    clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
    clip.loop_end = RATE
    var voice := AudioStreamPlayer3D.new()
    voice.name = node_name
    voice.stream = clip
    voice.position = at
    voice.volume_db = -31.0 if is_water else -38.0
    voice.max_distance = 6.0
    add_child(voice)
    return voice

func refresh(data: Dictionary) -> void:
    var upgrades: Dictionary = data.get("upgrades",{})
    distribution_repaired = bool(upgrades.get("station_distribution",false))
    water_repaired = distribution_repaired and bool(upgrades.get("station_water",false))
    _sync()

func water_available() -> bool:
    return breaker_on and distribution_repaired and water_repaired and pump_on

func _sync() -> void:
    if not breaker_on or not distribution_repaired or not water_repaired:
        pump_on = false
    if not water_available():
        tap_on = false
        flush_left = 0.0
    for control in switches:
        control.call("set_supply",breaker_on)
    get_parent().get_node("FacilityServices").call("set_supply",breaker_on)
    emergency.visible = not breaker_on
    emergency_lens.material_override = amber if emergency.visible else dark
    repaired_details.visible = distribution_repaired
    damage_details.visible = not distribution_repaired
    pump_details.visible = water_repaired
    _status("police_utility_breaker","POWER OFF" if not breaker_on else ("MAIN ONLINE" if distribution_repaired else "LIMITED SUPPLY"),green if breaker_on and distribution_repaired else amber)
    _status("police_utility_pump","PUMP ON" if pump_on else ("PUMP OFF" if water_repaired else "PUMP FAULT"),green if pump_on else amber)
    _status("police_utility_tap","FLOW" if tap_on else "TAP",green if tap_on else dark)
    flow.visible = tap_on
    flush_flow.visible = flush_left>0.0
    _play(pump_voice,pump_on)
    _play(water_voice,tap_on or flush_left>0.0)
    # Only the timed flush needs a frame callback; all other controls are event-driven.
    set_process(flush_left>0.0)

func _status(id: String,words: String,material: Material) -> void:
    (labels[id] as Label3D).text = words
    (indicators[id] as MeshInstance3D).material_override = material

func _play(voice: AudioStreamPlayer3D,enabled: bool) -> void:
    if enabled and not voice.playing:
        voice.play()
    elif not enabled and voice.playing:
        voice.stop()

func prompt_for(id: String) -> String:
    return "[E] "+str(NAMES.get(id,"Utility"))

func request(id: String) -> String:
    match id:
        "police_utility_breaker":
            breaker_on = not breaker_on
            _sync()
            return "Supply restored." if breaker_on else "Supply isolated. Emergency light only."
        "police_utility_pump":
            if not breaker_on or not distribution_repaired or not water_repaired:
                return "Pump unavailable. Restore distribution and water equipment."
            pump_on = not pump_on
            _sync()
            return "Water pressure available." if pump_on else "Pump stopped."
        "police_utility_tap":
            if not water_available():
                return "No water pressure."
            tap_on = not tap_on
            _sync()
            return "Tap running." if tap_on else "Tap closed."
        "police_utility_flush":
            if not water_available():
                return "No water pressure."
            if flush_left>0.0:
                return "Flush already running."
            flush_left = 2.5
            _sync()
            return "Cistern flushing."
    return "Unknown utility."

func _process(delta: float) -> void:
    if flush_left>0.0:
        flush_left = maxf(0.0,flush_left-maxf(0.0,delta))
        if flush_left==0.0:
            _sync()

func _exit_tree() -> void:
    if is_instance_valid(pump_voice):
        pump_voice.stop()
    if is_instance_valid(water_voice):
        water_voice.stop()
