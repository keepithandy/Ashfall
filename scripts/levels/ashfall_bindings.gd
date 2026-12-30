extends RefCounted
## Physical field controls only. Escape, menu shortcuts and text input stay independent.
## Mouse codes are negative so a saved binding is always one plain integer.
const DEFAULTS := {
    "forward":KEY_W, "back":KEY_S, "left":KEY_A, "right":KEY_D,
    "sprint":KEY_SHIFT, "crouch":KEY_C, "jump":KEY_SPACE, "walk":KEY_Z,
    "interact":KEY_E, "pack":KEY_TAB, "flashlight":KEY_F, "watch":KEY_T,
    "inspect":KEY_H, "stow":KEY_X, "swap":KEY_Q, "throw":KEY_G,
    "look_left":KEY_LEFT, "look_right":KEY_RIGHT, "look_up":KEY_UP, "look_down":KEY_DOWN,
    "arrival":KEY_BACKSPACE, "zoom":-MOUSE_BUTTON_MIDDLE, "jog":KEY_J,
    "sidearm":KEY_1, "shotgun":KEY_2, "rifle":KEY_3, "reload":KEY_R,
    "aim":-MOUSE_BUTTON_RIGHT, "bolt":KEY_B,
}
const LABELS := {
    "forward":"Forward", "back":"Backward", "left":"Strafe left", "right":"Strafe right",
    "sprint":"Sprint", "crouch":"Crouch", "jump":"Jump", "walk":"Auto-walk",
    "interact":"Interact", "pack":"Inventory", "flashlight":"Flashlight", "watch":"Watch",
    "inspect":"Inspect", "stow":"Stow", "swap":"Swap item", "throw":"Distraction",
    "look_left":"Look left", "look_right":"Look right", "look_up":"Look up", "look_down":"Look down",
    "arrival":"Return / abandon", "zoom":"Zoom (hold)", "jog":"Toggle jog",
    "sidearm":"1911", "shotgun":"Double barrel", "rifle":"Hunting rifle",
    "reload":"Reload", "aim":"Aim (hold)", "bolt":"Cycle bolt",
}
const MOUSE := {-MOUSE_BUTTON_RIGHT:"Mouse 2", -MOUSE_BUTTON_MIDDLE:"Mouse 3",
    -MOUSE_BUTTON_XBUTTON1:"Mouse 4", -MOUSE_BUTTON_XBUTTON2:"Mouse 5"}
const PAD_DEFAULTS := {
    "jump":JOY_BUTTON_A, "crouch":JOY_BUTTON_B, "interact":JOY_BUTTON_X, "swap":JOY_BUTTON_Y,
    "watch":JOY_BUTTON_LEFT_SHOULDER, "flashlight":JOY_BUTTON_RIGHT_SHOULDER,
    "sprint":JOY_BUTTON_LEFT_STICK, "inspect":JOY_BUTTON_RIGHT_STICK, "pack":JOY_BUTTON_BACK,
    "walk":JOY_BUTTON_DPAD_UP, "stow":JOY_BUTTON_DPAD_DOWN, "throw":JOY_BUTTON_DPAD_LEFT,
}
const PAD_NAMES := {
    JOY_BUTTON_A:"A", JOY_BUTTON_B:"B", JOY_BUTTON_X:"X", JOY_BUTTON_Y:"Y",
    JOY_BUTTON_LEFT_SHOULDER:"LB", JOY_BUTTON_RIGHT_SHOULDER:"RB",
    JOY_BUTTON_LEFT_STICK:"LS", JOY_BUTTON_RIGHT_STICK:"RS", JOY_BUTTON_BACK:"View",
    JOY_BUTTON_DPAD_UP:"D-pad Up", JOY_BUTTON_DPAD_DOWN:"D-pad Down",
    JOY_BUTTON_DPAD_LEFT:"D-pad Left", JOY_BUTTON_DPAD_RIGHT:"D-pad Right",
}

static func allowed(code: int) -> bool:
    return code in MOUSE or (code>=KEY_SPACE and code<=KEY_ASCIITILDE) or \
        (code>=KEY_KP_MULTIPLY and code<=KEY_KP_9) or code in [
        KEY_TAB, KEY_SHIFT, KEY_CTRL, KEY_CAPSLOCK, KEY_BACKSPACE, KEY_INSERT,
        KEY_DELETE, KEY_HOME, KEY_END, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN]

static func code_for(event: InputEvent) -> int:
    if event is InputEventJoypadButton:
        return event.button_index
    if event is InputEventKey:
        return event.physical_keycode if event.physical_keycode else event.keycode
    if event is InputEventMouseButton:
        return -event.button_index
    return 0

static func label(code: int) -> String:
    if code in MOUSE:
        return MOUSE[code]
    var local := code as Key
    if DisplayServer.get_name()!="headless":
        local = DisplayServer.keyboard_get_keycode_from_physical(code as Key)
    return OS.get_keycode_string(local if local!=KEY_NONE else code)

static func validated(value: Variant,pad:=false) -> Dictionary:
    var defaults := PAD_DEFAULTS if pad else DEFAULTS
    var result := defaults.duplicate()
    if value is Dictionary:
        for action in defaults:
            var code: Variant = value.get(action,defaults[action])
            if code is int and (code in PAD_NAMES if pad else allowed(code)):
                result[action] = code
    # Upgrade pre-firearm profiles. Preserve explicit remaps. Only relocate
    # old stock J / R actions, then fill any occupied new keys with free slots.
    if not pad and value is Dictionary:
        var added := ["zoom","jog","sidearm","shotgun","rifle","reload","aim","bolt"]
        if not value.has("jog") and result.stow==KEY_J:
            result.stow = DEFAULTS.stow
            added.push_front("stow")
        if not value.has("reload") and result.arrival==KEY_R:
            result.arrival = DEFAULTS.arrival
            added.push_front("arrival")
        for action in added:
            if value.has(action) and action not in ["stow","arrival"]:
                continue
            if result.values().count(result[action])<2:
                continue
            for fallback in [KEY_N,KEY_M,KEY_Y,KEY_L,KEY_K,KEY_U,KEY_P,KEY_0,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_I,KEY_O,KEY_MINUS,KEY_EQUAL,KEY_COMMA,KEY_PERIOD,KEY_SLASH,KEY_SEMICOLON]:
                if fallback not in result.values():
                    result[action] = fallback
                    break
    # A partial or damaged profile must never leave two actions on the same key.
    var used := {}
    for code in result.values():
        if used.has(code):
            return defaults.duplicate()
        used[code] = true
    return result

static func install(keys: Dictionary,pad: Dictionary={},swap_sticks:=false) -> void:
    for action in DEFAULTS:
        var name := StringName("ashfall_"+action)
        var code := int(keys[action])
        if not InputMap.has_action(name):
            InputMap.add_action(name)
        var retained := false
        for existing in InputMap.action_get_events(name):
            if existing is InputEventJoypadButton:
                InputMap.action_erase_event(name,existing)
                Input.action_release(name)
            if existing is InputEventKey or existing is InputEventMouseButton:
                if code_for(existing)==code:
                    retained = true
                else:
                    InputMap.action_erase_event(name,existing)
        if action in pad:
            var button := InputEventJoypadButton.new()
            button.device = -1
            button.button_index = int(pad[action]) as JoyButton
            InputMap.action_add_event(name,button)
        if retained:
            continue
        if Input.is_action_pressed(name):
            Input.action_release(name)
        if code<0:
            var mouse := InputEventMouseButton.new()
            mouse.button_index = -code as MouseButton
            InputMap.action_add_event(name,mouse)
        else:
            var key := InputEventKey.new()
            key.physical_keycode = code as Key
            InputMap.action_add_event(name,key)
    _stick("move",not swap_sticks,not pad.is_empty())
    _stick("view",swap_sticks,not pad.is_empty())

static func _stick(prefix: String,left: bool,enabled: bool) -> void:
    for direction in ["left","right","up","down"]:
        var action := StringName("ashfall_"+prefix+"_"+direction)
        if not InputMap.has_action(action):
            InputMap.add_action(action)
        Input.action_release(action)
        InputMap.action_erase_events(action)
        if enabled:
            var event := InputEventJoypadMotion.new()
            event.device = -1
            if direction in ["left","right"]:
                event.axis = JOY_AXIS_LEFT_X if left else JOY_AXIS_RIGHT_X
            else:
                event.axis = JOY_AXIS_LEFT_Y if left else JOY_AXIS_RIGHT_Y
            event.axis_value = -1.0 if direction in ["left","up"] else 1.0
            InputMap.action_add_event(action,event)
