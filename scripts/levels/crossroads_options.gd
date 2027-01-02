extends RefCounted
## Presentation and input preferences. Never modifies expedition save data.
const SAVE_PATH := "user://crossroads_options_v1.cfg"
const PLAYTEST_PATH := "user://crossroads_playtest_options_v1.cfg"
const BINDINGS = preload("res://scripts/levels/ashfall_bindings.gd")
const MIX = preload("res://scripts/levels/production_audio_mix.gd")
const FOLEY = preload("res://scripts/levels/player_foley_mix.gd")
const FPS_LIMITS := [0,30,40,45,50,60,72,75,90,100,120,144,165,180,200,240,360,480]
const BACKGROUND_CAPS := [0,15,30,60]
const SCENE_TARGET := &"ashfall_scene_target"
const DEFAULTS := {
    # Display
    "width":1280, "height":720, "match_window":true, "window_mode":0, "monitor":0, "vsync":true, "fps_limit":0, "idle_fps":0,
    "pause_unfocused":false, "ui_scale":0.90, "inventory_layout":0, "inventory_order":0,
    # Graphics
    "msaa":2, "render_scale":1.0, "mesh_detail":1, "sun_shadows":2, "torch_shadows":true,
    "grass_range":1.0, "god_rays":true, "telemetry":false, "fps_only":false,
    # Audio
    "volume":0.8, "mute":false, "mute_unfocused":false, "output_device":"Default", "mono":false,
    "night_audio":false, "quiet_ambience":false, "ambience_volume":1.0, "threat_volume":1.0,
    "interaction_volume":1.0, "interface_volume":1.0, "player_volume":1.0, "music_volume":1.0,
    # Controls
    "sensitivity":1.0, "vertical_scale":1.0, "invert_x":false, "invert_y":false, "screen_mouse":false,
    "fov":78.0, "toggle_sprint":false, "hold_crouch":false, "toggle_watch":false, "auto_walk":false,
    "key_look":false, "key_speed":90.0, "bindings":BINDINGS.DEFAULTS,
    "gamepad":false, "swap_sticks":false, "pad_invert_x":false, "pad_invert_y":false,
    "pad_speed":135.0, "pad_vertical":0.8, "pad_curve":1, "move_deadzone":0.2,
    "look_deadzone":0.15, "pad_bindings":BINDINGS.PAD_DEFAULTS,
    # Accessibility
    "reduced_motion":false, "reduced_flash":false, "field_brightness":1.0, "field_contrast":1.0,
    "field_saturation":1.0, "extended_feedback":false, "head_bob":1.0, "camera_roll":1.0,
    "breathing":1.0, "landing_dip":1.0, "sprint_fov":1.0, "light_sway":1.0, "hud_prompts":true,
    "hud_objective":false, "hud_indicators":true, "hud_condition":false, "hud_captions":false, "hud_notices":false,
    "hud_keys":false, "caption_backdrop":true, "caption_size":1, "weapon_spread":true, "reticle":0, "reticle_color":0,
    "reticle_size":1.0, "reticle_opacity":1.0,
}
const BOUNDS := {
    "width":Vector2(960,7680), "height":Vector2(540,4320), "window_mode":Vector2(0,2),
    "monitor":Vector2(0,32), "fps_limit":Vector2(0,480), "idle_fps":Vector2(0,3),
    "ui_scale":Vector2(0.70,1.30), "inventory_layout":Vector2(0,1), "inventory_order":Vector2(0,3),
    "msaa":Vector2(0,3), "render_scale":Vector2(0.5,1.25), "mesh_detail":Vector2(0,2),
    "sun_shadows":Vector2(0,3), "grass_range":Vector2(0.5,1),
    "volume":Vector2(0,1), "music_volume":Vector2(0,1), "ambience_volume":Vector2(0,1), "threat_volume":Vector2(0,1),
    "interaction_volume":Vector2(0,1), "interface_volume":Vector2(0,1), "player_volume":Vector2(0,1),
    "sensitivity":Vector2(0.1,3), "vertical_scale":Vector2(0.1,2), "fov":Vector2(65,95),
    "key_speed":Vector2(30,240),
    "pad_speed":Vector2(30,300), "pad_vertical":Vector2(0.1,2), "pad_curve":Vector2(0,2),
    "move_deadzone":Vector2(0,0.5), "look_deadzone":Vector2(0,0.5),
    "field_brightness":Vector2(1,1.3), "field_contrast":Vector2(0.7,1.3),
    "field_saturation":Vector2(0,1.5), "head_bob":Vector2(0,1), "camera_roll":Vector2(0,1),
    "breathing":Vector2(0,1), "landing_dip":Vector2(0,1), "sprint_fov":Vector2(0,1),
    "light_sway":Vector2(0,1), "caption_size":Vector2(0,3), "reticle":Vector2(0,3),
    "reticle_color":Vector2(0,5), "reticle_size":Vector2(0.75,2), "reticle_opacity":Vector2(0.25,1),
}
var width: int
var height: int
var match_window: bool
var window_mode: int
var monitor: int
var vsync: bool
var fps_limit: int
var idle_fps: int
var pause_unfocused: bool
var ui_scale: float
var inventory_layout: int
var inventory_order: int
var msaa: int
var render_scale: float
var mesh_detail: int
var sun_shadows: int
var torch_shadows: bool
var god_rays: bool
var grass_range: float
var telemetry: bool
var fps_only: bool
var volume: float
var mute: bool
var mute_unfocused: bool
var output_device: String
var mono: bool
var night_audio: bool
var quiet_ambience: bool
var ambience_volume: float
var threat_volume: float
var interaction_volume: float
var interface_volume: float
var music_volume: float
var player_volume: float
var sensitivity: float
var vertical_scale: float
var invert_x: bool
var invert_y: bool
var screen_mouse: bool
var fov: float
var toggle_sprint: bool
var hold_crouch: bool
var toggle_watch: bool
var auto_walk: bool
var key_look: bool
var key_speed: float
var bindings: Dictionary
var gamepad: bool
var swap_sticks: bool
var pad_invert_x: bool
var pad_invert_y: bool
var pad_speed: float
var pad_vertical: float
var pad_curve: int
var move_deadzone: float
var look_deadzone: float
var pad_bindings: Dictionary
var reduced_motion: bool
var reduced_flash: bool
var field_brightness: float
var field_contrast: float
var field_saturation: float
var extended_feedback: bool
var head_bob: float
var camera_roll: float
var breathing: float
var landing_dip: float
var sprint_fov: float
var light_sway: float
var hud_prompts: bool
var hud_objective: bool
var hud_indicators: bool
var hud_condition: bool
var hud_captions: bool
var hud_notices: bool
var hud_keys: bool
var caption_backdrop: bool
var caption_size: int
var weapon_spread: bool
var reticle: int
var reticle_color: int
var reticle_size: float
var reticle_opacity: float
var memory_only := false
var settings_path := SAVE_PATH

func _init() -> void:
    assign_values(DEFAULTS)

func load_options(isolated: bool) -> void:
    memory_only = isolated
    settings_path = PLAYTEST_PATH if preload("res://scripts/levels/crossroads_progress.gd").is_playtest() else SAVE_PATH
    assign_values(DEFAULTS)
    if isolated:
        return
    var config := ConfigFile.new()
    if config.load(settings_path)!=OK:
        return
    var values := {}
    for key in DEFAULTS:
        values[key] = config.get_value("options",key,DEFAULTS[key])
    # Older saves used Menu sounds for both. Preserve that level, including mute.
    if not config.has_section_key("options","music_volume"):
        values.music_volume = values.interface_volume
    assign_values(values)

func _bounded(value: Variant,low: float,high: float,fallback: float) -> float:
    if not (value is float or value is int) or not is_finite(float(value)):
        return fallback
    return clampf(float(value),low,high)

func assign_values(values: Dictionary) -> void:
    # Old profiles are partial. Validate every supplied value before assigning
    # typed fields, including profiles hand-edited outside the game.
    for key in DEFAULTS:
        var fallback: Variant = DEFAULTS[key]
        var value: Variant = values.get(key,fallback)
        if key=="bindings":
            bindings = BINDINGS.validated(value)
        elif key=="pad_bindings":
            pad_bindings = BINDINGS.validated(value,true)
        elif key=="output_device":
            output_device = value if value is String and not value.is_empty() else "Default"
        elif fallback is bool:
            set(key,value if value is bool else fallback)
        else:
            var bounds: Vector2 = BOUNDS[key]
            var number := _bounded(value,bounds.x,bounds.y,float(fallback))
            if fallback is int:
                set(key,roundi(number))
            else:
                set(key,number)
    if not fps_limit in FPS_LIMITS:
        fps_limit = 0
    if monitor>DisplayServer.get_screen_count():
        monitor = 0

func snapshot() -> Dictionary:
    var values := {}
    for key in DEFAULTS:
        var value: Variant = get(key)
        values[key] = value.duplicate() if value is Dictionary else value
    return values

func save_options() -> bool:
    if memory_only:
        return true
    var config := ConfigFile.new()
    for key in DEFAULTS:
        config.set_value("options",key,get(key))
    return config.save(settings_path)==OK

func display_differs(other: Dictionary) -> bool:
    for key in ["monitor","width","height","window_mode","match_window"]:
        if get(key)!=other.get(key,DEFAULTS[key]):
            return true
    return false

func fit_window(requested: Vector2i,usable: Vector2i) -> Vector2i:
    return Vector2i(mini(requested.x,maxi(1,usable.x)),mini(requested.y,maxi(1,usable.y)))

func apply_display() -> void:
    if DisplayServer.get_name()=="headless" or Engine.is_embedded_in_editor():
        return
    if monitor>0 and monitor<=DisplayServer.get_screen_count() and monitor-1!=DisplayServer.window_get_current_screen():
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
        DisplayServer.window_set_current_screen(monitor-1)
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

# Canvas Items keeps the HUD at output resolution. The visible rect alone
# is in UI units, and the OS window can include letterbox bars.
static func viewport_pixels(window: Window) -> Vector2i:
    return Vector2i((window.get_visible_rect().size*window.get_stretch_transform().get_scale()).round())

static func scene_pixels(window: Window) -> Vector2i:
    var pixels := viewport_pixels(window)
    var scale := window.scaling_3d_scale
    if absf(scale-1.0)<=0.0001:
        return pixels
    return Vector2i(Vector2(pixels)*scale).clampi(1,16384)

static func resolution_text(window: Window) -> String:
    var pixels := scene_pixels(window)
    return "Window  %d × %d     ·     3D scene  %d × %d" % [window.size.x,window.size.y,pixels.x,pixels.y]

static func active_render_scale(window: Window) -> float:
    if window.has_meta(SCENE_TARGET):
        var target: Vector3 = window.get_meta(SCENE_TARGET)
        return target.z
    return window.scaling_3d_scale

static func _resize_scene(window: Window) -> void:
    var output := window.size
    if output.x<=0 or output.y<=0:
        return
    var target: Vector3 = window.get_meta(SCENE_TARGET)
    var size := Vector2(target.x,target.y)
    # Fit to whole output pixels first. Rounding the UI design size first
    # can drop a scanline, particularly with ultrawide presets.
    var fitted := (size*minf(output.x/size.x,output.y/size.y)).round().max(Vector2.ONE)
    var base := Vector2(DEFAULTS.width,DEFAULTS.height)
    var design := Vector2(fitted.x*base.y/fitted.y,fitted.y*base.x/fitted.x).max(base)
    if fitted.x==output.x:
        design.y = ceilf(design.y)
    if window.content_scale_size!=Vector2i(design):
        window.content_scale_size = Vector2i(design)
    var pixels := viewport_pixels(window)
    if pixels.x<=0 or pixels.y<=0:
        return
    var ratio := size*target.z/Vector2(pixels)
    # Godot truncates fractional pixels. Avoid losing a row to float rounding.
    var scale := maxf(ratio.x,ratio.y)
    window.scaling_3d_scale = 1.0 if is_equal_approx(scale,1.0) else clampf(scale+0.0000001,0.1,2.0)

func apply_scene_resolution(window: Window,scale: float=render_scale) -> void:
    # One resize handler per root, even across preview, scene changes and F4.
    var resize := _resize_scene.bind(window)
    if match_window:
        if window.size_changed.is_connected(resize):
            window.size_changed.disconnect(resize)
            window.remove_meta(SCENE_TARGET)
            window.content_scale_size = Vector2i(DEFAULTS.width,DEFAULTS.height)
            window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
        window.scaling_3d_scale = scale
        return
    window.set_meta(SCENE_TARGET,Vector3(width,height,scale))
    window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
    if not window.size_changed.is_connected(resize):
        window.size_changed.connect(resize)
    _resize_scene(window)

func apply_focus(focused: bool) -> void:
    AudioServer.set_bus_mute(0,mute or volume<=0.0 or (mute_unfocused and not focused))
    var cap := int(BACKGROUND_CAPS[idle_fps])
    Engine.max_fps = fps_limit if focused or cap==0 else (mini(fps_limit,cap) if fps_limit>0 else cap)

func apply_global(window: Window,include_display: bool=false) -> void:
    BINDINGS.install(bindings,pad_bindings if gamepad else {},swap_sticks)
    var headless := DisplayServer.get_name()=="headless"
    if not headless:
        var output := output_device if output_device in AudioServer.get_output_device_list() else "Default"
        if AudioServer.output_device!=output:
            AudioServer.output_device = output
    apply_focus(headless or window.has_focus())
    AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.001,volume)))
    var player_bus := FOLEY.install_bus()
    MIX.set_level(player_bus,player_volume)
    MIX.set_level(MIX.WORLD,ambience_volume,-6.0 if quiet_ambience else 0.0)
    MIX.set_level(MIX.THREAT,threat_volume)
    MIX.set_level(MIX.INTERACTIONS,interaction_volume)
    MIX.set_level(MIX.UI,interface_volume)
    MIX.set_level(MIX.MUSIC,music_volume)
    MIX.set_output_effects(mono,night_audio)
    if headless:
        return
    if include_display:
        apply_display()
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
    window.content_scale_factor = ui_scale
    apply_scene_resolution(window)
    window.mesh_lod_threshold = [2.0,1.0,0.5][mesh_detail]
    window.msaa_3d = msaa as Viewport.MSAA

func apply_lights(sun: DirectionalLight3D,torch: SpotLight3D) -> void:
    if sun!=null:
        sun.shadow_enabled = sun_shadows!=0
        sun.directional_shadow_max_distance = [100.0,45.0,100.0,180.0][sun_shadows]
    if torch!=null:
        torch.shadow_enabled = torch_shadows

# Postprocessing only. No light energy, gameplay exposure or geometry changes.
func apply_field_brightness(environment: Environment) -> void:
    if environment==null:
        return
    environment.adjustment_brightness = clampf(field_brightness,1.0,1.30)
    environment.adjustment_contrast = field_contrast
    environment.adjustment_saturation = field_saturation
    environment.adjustment_enabled = not (is_equal_approx(field_brightness,1.0) and
        is_equal_approx(field_contrast,1.0) and is_equal_approx(field_saturation,1.0))
