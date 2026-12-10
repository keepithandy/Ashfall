extends Node3D
## Local environmental controls only; no consumables, progression or saves.
## Emergency corridor/arrival lighting and mechanical doors remain usable.
signal ventilation_changed(running: bool)
signal water_changed(wash_running: bool,kitchen_running: bool)
var power_on := true
var fan_requested := true
var pump_requested := true
var wash_tap := false
var kitchen_tap := false
var flow_phase := 0.0
var active_indicator: StandardMaterial3D
var inactive_indicator: StandardMaterial3D

func _ready() -> void:
    active_indicator = StandardMaterial3D.new()
    active_indicator.albedo_color = Color(0.30,0.49,0.30)
    active_indicator.emission_enabled = true
    active_indicator.emission = Color(0.32,0.63,0.32)
    active_indicator.emission_energy_multiplier = 0.55
    inactive_indicator = StandardMaterial3D.new()
    inactive_indicator.albedo_color = Color(0.38,0.17,0.11)
    _apply()

func fan_running() -> bool:
    return power_on and fan_requested

func pump_running() -> bool:
    return power_on and pump_requested

func action_label(kind: String) -> String:
    match kind:
        "power": return "Switch "+("off" if power_on else "on")+" room power"
        "fan": return "Switch "+("off" if fan_requested else "on")+" ventilation"
        "pump": return "Switch "+("off" if pump_requested else "on")+" water pump"
        "wash_tap": return ("Close" if wash_tap else "Open")+" washroom tap"
        "kitchen_tap": return ("Close" if kitchen_tap else "Open")+" kitchen tap"
    return ""

func toggle(kind: String) -> String:
    match kind:
        "power": power_on = not power_on
        "fan": fan_requested = not fan_requested
        "pump": pump_requested = not pump_requested
        "wash_tap":
            if not pump_running():
                return "Water unavailable — restore power and pump."
            wash_tap = not wash_tap
        "kitchen_tap":
            if not pump_running():
                return "Water unavailable — restore power and pump."
            kitchen_tap = not kitchen_tap
        _: return "Unknown utility control."
    # Do not automatically resume running water when supply is restored.
    if not pump_running():
        wash_tap = false
        kitchen_tap = false
    _apply()
    return "%s / %s" % [kind.replace("_"," ").capitalize(),status_for(kind)]

func status_for(kind: String) -> String:
    match kind:
        "power": return "ON" if power_on else "OFF"
        "fan": return "RUNNING" if fan_running() else ("STANDBY" if fan_requested else "OFF")
        "pump": return "RUNNING" if pump_running() else ("STANDBY" if pump_requested else "OFF")
        "wash_tap": return "FLOWING" if wash_tap and pump_running() else "CLOSED"
        "kitchen_tap": return "FLOWING" if kitchen_tap and pump_running() else "CLOSED"
    return "UNKNOWN"

func _apply() -> void:
    for controls in get_parent().get_node("RoomControls").get_children():
        if controls.name!="Arrival":
            controls.call("set_power",power_on)
    for light in [$Utility/TaskLight,$Washroom/TaskLight,$Kitchen/TaskLight]:
        light.visible = power_on
    $Washroom/WaterFlow.visible = pump_running() and wash_tap
    $Kitchen/WaterFlow.visible = pump_running() and kitchen_tap
    $Utility/PowerStatus.text = "ROOM POWER: "+status_for("power")
    $Utility/FanStatus.text = "VENTILATION: "+status_for("fan")
    $Utility/PumpStatus.text = "WATER PUMP: "+status_for("pump")
    $Utility/PowerIndicator.material_override = active_indicator if power_on else inactive_indicator
    $Utility/FanIndicator.material_override = active_indicator if fan_running() else inactive_indicator
    $Utility/PumpIndicator.material_override = active_indicator if pump_running() else inactive_indicator
    ventilation_changed.emit(fan_running())
    water_changed.emit(pump_running() and wash_tap,pump_running() and kitchen_tap)

func _physics_process(delta: float) -> void:
    if fan_running():
        $Utility/FanRotor.rotate_x(delta*5.0)
    if wash_tap or kitchen_tap:
        flow_phase = fmod(flow_phase+delta*11.0,TAU)
        var thickness := 1.0+sin(flow_phase)*0.14
        $Washroom/WaterFlow.scale = Vector3(thickness,1.0,thickness)
        $Kitchen/WaterFlow.scale = Vector3(2.0-thickness,1.0,2.0-thickness)
