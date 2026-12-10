extends RefCounted
## Presentation preferences only. Never modifies expedition save data.
const SAVE_PATH := "user://crossroads_options_v1.cfg"
var sensitivity := 1.0
var volume := 0.8
var fov := 78.0
var grass_range := 1.0
var reduced_motion := false
var reduced_flash := false
var telemetry := false
var memory_only := false

func load_options(isolated: bool) -> void:
    memory_only = isolated
    if isolated:
        return
    var config := ConfigFile.new()
    if config.load(SAVE_PATH)!=OK:
        return
    sensitivity = _bounded(config.get_value("options","sensitivity",1.0),0.5,2.0,1.0)
    volume = _bounded(config.get_value("options","volume",0.8),0.0,1.0,0.8)
    fov = _bounded(config.get_value("options","fov",78.0),65.0,95.0,78.0)
    grass_range = _bounded(config.get_value("options","grass_range",1.0),0.5,1.0,1.0)
    var motion: Variant = config.get_value("options","reduced_motion",false)
    reduced_motion = motion if motion is bool else false
    var flash: Variant = config.get_value("options","reduced_flash",false)
    reduced_flash = flash if flash is bool else false

func _bounded(value: Variant,low: float,high: float,fallback: float) -> float:
    if not (value is float or value is int) or not is_finite(float(value)):
        return fallback
    return clampf(float(value),low,high)

func save_options() -> bool:
    if memory_only:
        return true
    var config := ConfigFile.new()
    config.set_value("options","sensitivity",sensitivity)
    config.set_value("options","volume",volume)
    config.set_value("options","fov",fov)
    config.set_value("options","grass_range",grass_range)
    config.set_value("options","reduced_motion",reduced_motion)
    config.set_value("options","reduced_flash",reduced_flash)
    return config.save(SAVE_PATH)==OK
