extends CanvasLayer
## Editor/debug and designated playtest builds only. F4 or backtick.
const LOOKS = preload("res://scripts/post_lab/looks.gd")
const RIG = preload("res://scripts/post_lab/render_rig.gd")
const PREVIEW = preload("res://scripts/post_lab/preview.gd")
const PANEL = preload("res://scripts/post_lab/dashboard.gd")
const GAME = preload("res://scripts/post_lab/field_debug.gd")
const CONSOLE = preload("res://scripts/post_lab/command_console.gd")

@onready var world = get_parent()
@onready var field = world.get_node("FieldExpedition")
@onready var player_resolution := _player_resolution()
var rig: RIG
var preview: PREVIEW
var panel
var game: GAME
var console: CONSOLE
var opened := false
var bypass := false
var busy := false
var clean := false
var picking := false
var look := LOOKS.defaults()
var label := "Original"
var debug_view := 0
var preview_time := -1.
var undo_stack: Array = []
var redo_stack: Array = []
var drag_start := {}
var pinned: ImageTexture
var pin_label := ""
var pin_look := {}
var frame_times: Array[float] = []
var last_tick: int
var next_stats: int
var slot := 1
var _file_sequence := 0
var cancel_benchmark := false
var comparison := ""

func _ready() -> void:
    layer = 121
    process_mode = Node.PROCESS_MODE_ALWAYS
    process_priority = 90
    hide()
    set_process(false)
    if world.has_method("apply_verbove_style"):
        label = LOOKS.VERBOVE_DEFAULT
        look = LOOKS.preset(label)
        rig = RIG.new(world)
        refresh()
    field.presentation_changed.connect(_refresh_settings)
    get_window().focus_exited.connect(_focus_lost)
    var settings: Button = field.settings_button
    var link := settings.duplicate(0) as Button
    link.name = "PostLab"
    link.text = "[ Debug Dashboard    F4 ]"
    settings.get_parent().add_child(link)
    settings.get_parent().move_child(link,settings.get_index()+1)
    settings.visibility_changed.connect(func(): link.visible = settings.visible)
    link.pressed.connect(_from_menu)
    if "--post-lab" in OS.get_cmdline_user_args() and field.profile.ephemeral:
        _launch_preview.call_deferred()

func _launch_preview() -> void:
    open_lab()
    if not opened: return
    if DisplayServer.get_name()!="headless":
        DisplayServer.window_set_title("Ashfall  |  Debug Dashboard  |  Temporary session")
    if world.has_method("verbove_shot"):
        shot(13)
        set_hour(15.65)
    else:
        shot(2)
        set_hour(13.35)
        replace(LOOKS.preset("Dead Air"),"Dead Air")
        if DisplayServer.get_name()!="headless":
            await capture("original")
    panel.note("Temporary session    /    Looks can be saved. Game progress stays here.")
    print("ASHFALL_POST_READY: ",label,"   shot=",preview.shot,"   paused=",get_tree().paused,"   ephemeral=",field.profile.ephemeral,"   controls=",panel.rows.size(),"   split=",panel.wipe.visible)

func _from_menu() -> void:
    if field.open_view=="pause":
        field._close()
        open_lab()

func _focus_lost() -> void:
    if opened: preview.stop_look()

func _player_resolution() -> Array:
    var options = field.options
    return [options.match_window,options.width,options.height,options.render_scale,options.window_mode,options.monitor]

func _refresh_settings() -> void:
    # A newly confirmed player resolution supersedes a previous Lens override.
    var resolution := _player_resolution()
    if resolution!=player_resolution:
        look.scale = 0
        player_resolution = resolution
    if rig!=null and (opened or rig.active): refresh()

func _exit_tree() -> void:
    if opened:
        get_tree().paused = false
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    if rig!=null: rig.release()

func _can_open() -> bool:
    return world.has_meta("play_ready") and field.ready_for_play and field.open_view.is_empty() \
        and not field.player.controls_locked and not get_tree().paused and not is_instance_valid(field.settings_overlay)

func open_lab() -> void:
    if not _can_open(): return
    if rig==null: rig = RIG.new(world)
    preview = PREVIEW.new()
    preview.begin(world,rig)
    opened = true
    clean = false
    preview_time = -1.
    debug_view = 0
    if panel==null:
        game = GAME.new()
        add_child(game)
        game.setup(self)
        panel = PANEL.new()
        add_child(panel)
        panel.build(self)
        console = CONSOLE.new()
        add_child(console)
        console.setup(self)
    else:
        # The panel outlives the inspection camera. Restore its choices before refresh syncs the controls.
        preview.fly_speed = panel.fly_speed.value
        preview.set_full_map(panel.full_map.button_pressed)
    panel.show()
    panel.set_wipe(false)
    last_tick = Time.get_ticks_usec()
    next_stats = last_tick
    frame_times.clear()
    refresh()
    show()

func toggle_console() -> void:
    if busy: return
    if opened and console.visible:
        if console.from_play: close_lab()
        else: console.leave()
        return
    var direct := not opened
    if direct: open_lab()
    if opened: console.enter(direct)

func close_lab() -> void:
    if not opened or busy: return
    if console.visible: console.leave()
    var editor := get_viewport().gui_get_focus_owner()
    if editor is LineEdit: editor.release_focus()
    end_edit()
    hide()
    preview.end()
    preview = null
    opened = false
    picking = false
    preview_time = -1.
    debug_view = 0
    rig.frozen = false
    refresh()

func refresh() -> void:
    rig.apply(LOOKS.defaults() if bypass else look,debug_view,preview_time)
    set_process(opened or rig.active)
    if opened: panel.sync()

func _process(delta: float) -> void:
    if opened:
        preview.fly(delta)
        var now := Time.get_ticks_usec()
        if not busy:
            frame_times.append(float(now-last_tick)*.001)
            if frame_times.size()>150: frame_times.pop_front()
        last_tick = now
        if now>=next_stats:
            next_stats = now+250000
            panel.metrics(frame_times)
    if opened or rig.active: rig.tick(delta)

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and (event.keycode in [KEY_QUOTELEFT,KEY_ASCIITILDE] or event.physical_keycode==KEY_QUOTELEFT):
        if opened or _can_open():
            get_viewport().set_input_as_handled()
            if not event.echo: toggle_console()
            return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_F4 and (opened or _can_open()):
            get_viewport().set_input_as_handled()
            if busy: return
            if event.shift_pressed:
                if rig!=null: reset()
            elif opened: close_lab()
            else: open_lab()
            return
    if not opened: return
    if console.visible:
        if console.handle(event): get_viewport().set_input_as_handled()
        return
    if busy:
        if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
            cancel_benchmark = true
        get_viewport().set_input_as_handled()
        return
    if not clean and not preview.looking and event is InputEventMouse and (panel.wipe.dragging or panel.on_world(event.position)) and panel.wipe.drag(event):
        get_viewport().set_input_as_handled()
        return
    if event is InputEventMouseMotion and preview.looking:
        preview.turn(event.relative)
        get_viewport().set_input_as_handled()
    if event is InputEventMouseButton:
        if event.button_index==MOUSE_BUTTON_RIGHT and not event.pressed and preview.looking:
            preview.stop_look()
            get_viewport().set_input_as_handled()
        elif event.pressed and (clean or panel.on_world(event.position)):
            if event.button_index==MOUSE_BUTTON_RIGHT:
                preview.start_look(event.position)
            elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
                preview.camera.fov = clampf(preview.camera.fov+(-2. if event.button_index==MOUSE_BUTTON_WHEEL_UP else 2.),18.,110.)
            elif event.button_index==MOUSE_BUTTON_LEFT and picking:
                pick_focus(event.position)
            else: return
            get_viewport().set_input_as_handled()
    if not event is InputEventKey or not event.pressed or event.echo: return
    var focused := get_viewport().gui_get_focus_owner()
    if focused is LineEdit:
        if event.keycode==KEY_ESCAPE:
            focused.release_focus()
            get_viewport().set_input_as_handled()
        return
    if event.keycode==KEY_ESCAPE:
        if picking: picking = false; panel.note("Focus pick canceled")
        elif clean: toggle_clean()
        else: close_lab()
    elif event.keycode==KEY_H: toggle_clean()
    elif event.keycode==KEY_B: set_bypass(not bypass)
    elif event.keycode==KEY_P: capture("save")
    elif event.keycode==KEY_L: toggle_lamp()
    elif event.keycode==KEY_Z and event.ctrl_pressed: travel(event.shift_pressed)
    elif event.keycode==KEY_Y and event.ctrl_pressed: travel(true)
    elif event.keycode==KEY_F and event.ctrl_pressed: panel.find_effect()
    else: return
    get_viewport().set_input_as_handled()

func toggle_clean() -> void:
    clean = not clean
    panel.visible = not clean

func set_bypass(value: bool) -> void:
    bypass = value
    debug_view = 0
    refresh()

func toggle_lamp() -> void:
    preview.lamp.visible = not preview.lamp.visible
    panel.sync()

func set_hour(value: float) -> void:
    preview_time = value
    refresh()

func shot(index: int) -> void:
    preview.set_shot(index)
    if index==7: preview_time=17.45
    panel.set_wipe(false)
    refresh()

func set_view(index: int) -> void:
    debug_view = index
    bypass = false
    refresh()

func pick_focus(position: Vector2) -> void:
    picking = false
    var distance := preview.pick(position)
    if distance<=0. or distance>100.:
        panel.note("No solid surface within 100 m")
        return
    var values := look.duplicate()
    values.focus = snappedf(distance,.1)
    values.focus = maxf(.2,values.focus)
    values.af = 0
    if values.dof==0.: values.dof = 6.
    replace(values,label)
    panel.note("Focus locked at %.1f m" % values.focus)

func _snapshot() -> Dictionary:
    return {"settings":look.duplicate(),"label":label}

func _remember(snapshot: Dictionary) -> void:
    undo_stack.append(snapshot)
    if undo_stack.size()>64: undo_stack.pop_front()
    redo_stack.clear()

func begin_edit() -> void:
    drag_start = _snapshot()

func end_edit() -> void:
    if not drag_start.is_empty() and drag_start.settings!=look: _remember(drag_start)
    drag_start = {}
    if opened: panel.sync()

func edit(key: String, value: Variant) -> void:
    if key=="lut" and value==4 and rig.tables.load_table(4)==null:
        panel.note(rig.tables.message)
        panel.sync()
        return
    if look[key]==value: return
    if drag_start.is_empty(): _remember(_snapshot())
    look[key] = value
    bypass = false
    refresh()

func replace(values: Dictionary, name_text: String) -> void:
    end_edit()
    if values!=look or name_text!=label: _remember(_snapshot())
    label = name_text
    look = values.duplicate()
    bypass = false
    debug_view = 0
    refresh()

func reset() -> void:
    if game!=null: game.reset()
    if opened:
        panel.set_wipe(false)
        preview_time = -1.
        picking = false
    replace(LOOKS.defaults(),"Original")

func travel(forward: bool) -> void:
    end_edit()
    var stack := redo_stack if forward else undo_stack
    if stack.is_empty(): return
    var other := undo_stack if forward else redo_stack
    other.append(_snapshot())
    var past: Dictionary = stack.pop_back()
    look = past.settings
    label = past.label
    bypass = false
    refresh()

func describe() -> String:
    var custom := not LOOKS.PRESETS.has(label) or LOOKS.preset(label)!=look
    return label+("  *" if custom else "")

func save_slot() -> void:
    var path := LOOKS.ROOT.path_join("look_%d.json"%slot)
    if _write(path,LOOKS.encode(look,{"look":describe()})):
        panel.note("Saved look in slot %d"%slot)
    else: panel.note("Could not write slot %d"%slot)
    panel.sync()

func load_slot() -> void:
    var path := LOOKS.ROOT.path_join("look_%d.json"%slot)
    if not FileAccess.file_exists(path):
        panel.note("Slot %d is empty"%slot)
        return
    read_look(FileAccess.get_file_as_string(path),"Slot %d"%slot)

func read_look(source: String, title: String) -> void:
    var values := LOOKS.decode(source)
    if values.is_empty():
        panel.note("Invalid look. Kept current settings.")
        return
    if values.lut==4 and rig.tables.load_table(4)==null:
        panel.note(rig.tables.message)
        return
    replace(values,title)
    panel.note("Loaded "+title)

func _write(path: String, data: String) -> bool:
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))!=OK: return false
    var file := FileAccess.open(path,FileAccess.WRITE)
    if file==null: return false
    file.store_string(data)
    file.flush()
    return file.get_error()==OK

func open_folder() -> void:
    var path := ProjectSettings.globalize_path(LOOKS.ROOT)
    if DirAccess.make_dir_recursive_absolute(path)!=OK or OS.shell_open(path)!=OK:
        panel.note("Cannot open capture folder")

func capture(kind: String) -> void:
    if not opened or busy: return
    if DisplayServer.get_name()=="headless":
        panel.note("Image capture needs a graphics device")
        return
    busy = true
    panel.hide()
    var was_frozen := rig.frozen
    rig.frozen = true
    var compare_original := kind=="original"
    if compare_original:
        rig.apply(LOOKS.defaults(),0,preview_time)
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var image := get_viewport().get_texture().get_image()
    if compare_original: refresh()
    rig.frozen = was_frozen
    panel.visible = not clean
    busy = false
    if image==null or image.is_empty():
        panel.note("Could not read the frame")
        return
    if kind=="pin" or compare_original:
        pinned = ImageTexture.create_from_image(image)
        pin_label = "Original" if compare_original or bypass else describe()
        if debug_view!=0 and not compare_original: pin_label=LOOKS.VIEWS[debug_view]
        pin_look = LOOKS.defaults() if compare_original or bypass else look.duplicate()
        panel.set_wipe(compare_original)
        panel.note("A pinned   /   "+pin_label)
    elif kind=="save":
        _save_frame(image)
    elif kind=="scope":
        panel.sample(image)
    panel.sync()

# Paired wall-clock render timings, not GPU timestamps. Respect the player's VSync
# and frame limiter. Compare without overlay draw calls or readback in the sample.
func benchmark() -> void:
    if busy or not opened or DisplayServer.get_name()=="headless": return
    busy = true
    cancel_benchmark = false
    preview.stop_look()
    var was_frozen := rig.frozen
    rig.frozen = true
    panel.hide()
    var times: Array[float] = []
    for values in [LOOKS.defaults(),look]:
        rig.apply(values,0,preview_time)
        var samples: Array[float] = []
        var last := Time.get_ticks_usec()
        for n in range(-20,100):
            await RenderingServer.frame_post_draw
            if cancel_benchmark: break
            var now := Time.get_ticks_usec()
            if n>=0: samples.append(float(now-last)*.001)
            last=now
        if cancel_benchmark: break
        samples.sort()
        times.append(samples[94])
    rig.frozen = was_frozen
    busy = false
    panel.show()
    frame_times.clear()
    last_tick = Time.get_ticks_usec()
    if cancel_benchmark:
        panel.note("Timing canceled")
    else:
        comparison = "p95    Original  %.2f     Look  %.2f     %+.2f ms"%[times[0],times[1],times[1]-times[0]]
        panel.note(comparison)
    refresh()

func _save_frame(image: Image) -> void:
    _file_sequence += 1
    var name_text := "AF_"+Time.get_datetime_string_from_system().replace(":","-")+"_%d_%02d"%[Time.get_ticks_msec(),_file_sequence]
    var stem := LOOKS.ROOT.path_join("captures").path_join(name_text)
    var cam := preview.camera
    var details := {"look":"Original" if bypass else describe(),"view":LOOKS.VIEWS[debug_view],
        "time":rig.effective_hour(),"lamp":preview.lamp.visible,"position":[cam.global_position.x,cam.global_position.y,cam.global_position.z],
        "rotation":[cam.rotation.x,cam.rotation.y,cam.rotation.z],"fov":cam.fov,
        "width":image.get_width(),"height":image.get_height(),"msaa":get_viewport().msaa_3d,
        "scale":get_viewport().scaling_3d_scale,"reduced_motion":field.options.reduced_motion,
        "reduced_flash":field.options.reduced_flash,"seconds":rig.seconds}
    if _write(stem+".json",LOOKS.encode(LOOKS.defaults() if bypass else look,details)) and image.save_png(stem+".png")==OK:
        panel.note("Saved PNG + settings   /   Tools  >  Folder")
        print("ASHFALL_POST_CAPTURE ",ProjectSettings.globalize_path(stem+".png"))
    else:
        panel.note("Capture failed. Check disk space.")
