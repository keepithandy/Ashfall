extends RefCounted
## Presentation preferences only. Never modifies expedition save data.
const SAVE_PATH := "user://crossroads_options_v1.cfg"
const PLAYTEST_PATH := "user://crossroads_playtest_options_v1.cfg"
const DEFAULTS := {
    "width":1280,"height":720,"window_mode":0,"vsync":true,"fps_limit":0,"msaa":2,
    "sensitivity":1.0,"invert_y":false,"volume":0.8,"mute":false,"fov":78.0,
    "grass_range":1.0,"reduced_motion":false,"reduced_flash":false,"telemetry":false,
    "field_brightness":1.0,"quiet_ambience":false,"extended_feedback":false
}
const FPS_LIMITS := [0,30,60,90,120,144,165,240]
var width := 1280
var height := 720
var window_mode := 0
var vsync := true
var fps_limit := 0
var msaa := 2
var sensitivity := 1.0
var invert_y := false
var volume := 0.8
var mute := false
var fov := 78.0
var grass_range := 1.0
var reduced_motion := false
var reduced_flash := false
var field_brightness := 1.0
var quiet_ambience := false
var extended_feedback := false
var telemetry := false
var memory_only := false
var settings_path := SAVE_PATH

func load_options(isolated: bool) -> void:
    memory_only = isolated
    settings_path = PLAYTEST_PATH if OS.get_environment("ASHFALL_PLAYTEST_PROFILE")=="1" else SAVE_PATH
    assign_values(DEFAULTS)
    if isolated:
        return
    var config := ConfigFile.new()
    if config.load(settings_path)!=OK:
        return
    var values := {}
    for key in DEFAULTS:
        values[key] = config.get_value("options",key,DEFAULTS[key])
    assign_values(values)

func _bounded(value: Variant,low: float,high: float,fallback: float) -> float:
    if not (value is float or value is int) or not is_finite(float(value)):
        return fallback
    return clampf(float(value),low,high)

func _flag(value: Variant,fallback: bool) -> bool:
    return value if value is bool else fallback

func assign_values(values: Dictionary) -> void:
    width = roundi(_bounded(values.get("width"),960,7680,1280))
    height = roundi(_bounded(values.get("height"),540,4320,720))
    window_mode = roundi(_bounded(values.get("window_mode"),0,2,0))
    vsync = _flag(values.get("vsync"),true)
    fps_limit = roundi(_bounded(values.get("fps_limit"),0,240,0))
    if not fps_limit in FPS_LIMITS:
        fps_limit = 0
    msaa = roundi(_bounded(values.get("msaa"),0,3,2))
    sensitivity = _bounded(values.get("sensitivity"),0.5,2.0,1.0)
    invert_y = _flag(values.get("invert_y"),false)
    volume = _bounded(values.get("volume"),0.0,1.0,0.8)
    mute = _flag(values.get("mute"),false)
    fov = _bounded(values.get("fov"),65.0,95.0,78.0)
    grass_range = _bounded(values.get("grass_range"),0.5,1.0,1.0)
    reduced_motion = _flag(values.get("reduced_motion"),false)
    reduced_flash = _flag(values.get("reduced_flash"),false)
    field_brightness = _bounded(values.get("field_brightness"),1.0,1.30,1.0)
    quiet_ambience = _flag(values.get("quiet_ambience"),false)
    extended_feedback = _flag(values.get("extended_feedback"),false)
    telemetry = _flag(values.get("telemetry"),false)

func snapshot() -> Dictionary:
    var values := {}
    for key in DEFAULTS:
        values[key] = get(key)
    return values

func save_options() -> bool:
    if memory_only:
        return true
    var config := ConfigFile.new()
    for key in DEFAULTS:
        config.set_value("options",key,get(key))
    return config.save(settings_path)==OK

func display_differs(other: Dictionary) -> bool:
    return width!=int(other.get("width",1280)) or height!=int(other.get("height",720)) or window_mode!=int(other.get("window_mode",0))

func fit_window(requested: Vector2i,usable: Vector2i) -> Vector2i:
    return Vector2i(mini(requested.x,maxi(1,usable.x)),mini(requested.y,maxi(1,usable.y)))

func apply_display() -> void:
    if DisplayServer.get_name()=="headless":
        return
    # Fullscreen is the desktop mode; do not pretend to change monitor timings.
    if window_mode==1:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
    elif window_mode==2:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
    else:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
        DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS,false)
        var screen := DisplayServer.window_get_current_screen()
        var area := DisplayServer.screen_get_usable_rect(screen)
        var fitted := fit_window(Vector2i(width,height),area.size)
        DisplayServer.window_set_size(fitted)
        DisplayServer.window_set_position(area.position+(area.size-fitted)/2)

func apply_global(window: Window,include_display: bool=false) -> void:
    AudioServer.set_bus_mute(0,mute or volume<=0.0)
    AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.001,volume)))
    Engine.max_fps = fps_limit
    if DisplayServer.get_name()=="headless":
        return
    if include_display:
        apply_display()
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
    match msaa:
        0: window.msaa_3d = Viewport.MSAA_DISABLED
        1: window.msaa_3d = Viewport.MSAA_2X
        2: window.msaa_3d = Viewport.MSAA_4X
        3: window.msaa_3d = Viewport.MSAA_8X

# Display adjustment only. No light energy, gameplay exposure or geometry changes.
func apply_field_brightness(environment: Environment) -> void:
    if environment==null:
        return
    environment.adjustment_brightness = clampf(field_brightness,1.0,1.30)
    environment.adjustment_enabled = not is_equal_approx(field_brightness,1.0)
