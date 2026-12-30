extends SceneTree
## Run on the current debug/editor build with --fixed-fps 60 --script res://tests/smoke_post_lab.gd -- --desk-playtest
const WORLD = preload("res://scenes/levels/crossroads.tscn")
const LOOKS = preload("res://scripts/post_lab/looks.gd")
var errors: Array[String] = []
var checks := 0
var world
var lab
var field

func _initialize() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    _run.call_deferred()

func check(condition: bool, detail: String) -> void:
    checks += 1
    if not condition:
        push_error(detail)
        errors.append(detail)

func key(code: Key, ctrl:=false, shift:=false) -> void:
    for pressed in [true,false]:
        var event := InputEventKey.new()
        event.keycode = code
        event.pressed = pressed
        event.ctrl_pressed=ctrl
        event.shift_pressed=shift
        root.push_input(event,true)
        await process_frame

func click(at: Vector2, button:=MOUSE_BUTTON_LEFT) -> void:
    for pressed in [true,false]:
        var event := InputEventMouseButton.new()
        event.button_index=button
        event.position=at
        event.global_position=at
        event.pressed=pressed
        root.push_input(event,true)
        await process_frame

func _run() -> void:
    create_timer(180.).timeout.connect(func(): push_error("Post Lab test timeout"); quit(1))
    for label in LOOKS.PRESETS:
        var values := LOOKS.preset(label)
        var decoded := LOOKS.decode(LOOKS.encode(values))
        check(decoded==values,"Settings round trip "+label)
    for invalid in ["","null","[]","{}","bad",LOOKS.encode({"ao":-1.}),LOOKS.encode({"msaa":2.1}),LOOKS.encode({"focus":"file"}),LOOKS.encode({"extra":100})]:
        check(LOOKS.decode(invalid).is_empty(),"Reject invalid settings")
    world = WORLD.instantiate()
    root.add_child(world)
    current_scene=world
    field=world.get_node("FieldExpedition")
    while not world.has_meta("play_ready") and not field.installation_failed:
        await process_frame
    for i in 6: await physics_frame
    lab=world.get_node_or_null("PostLab")
    if lab==null:
        push_error("Missing dev dashboard")
        quit(1)
        return
    check(not lab.opened and lab.rig==null and not lab.is_processing(),"Lab must be dormant on launch")
    var original: Dictionary = field.options.snapshot()
    var actual_camera: Camera3D = root.get_camera_3d()
    var hud: bool = field.ui.visible
    var light_mask: int = field.beam.light_cull_mask
    var lamp_on: bool = field.beam.visible
    var env: Environment = world.get_node("Atmosphere").environment
    var fog := env.fog_density
    var original_mouse := Input.mouse_mode
    await key(KEY_F4)
    check(paused and lab.opened and field.player.controls_locked and not field.ui.visible,"F4 suspends gameplay and HUD")
    if not lab.opened:
        quit(1)
        return
    var time: float = world.sky_hour
    var charge: float = field._flashlight_remaining_ms()
    var start: Vector3 = field.player.global_position
    var panel=lab.panel
    var rig=lab.rig
    check(panel.rows.size()==LOOKS.defaults().size(),"Every setting has a row")
    check(panel.dock.get_global_rect().end.x<=root.get_visible_rect().size.x and panel.dock.get_global_rect().end.y<=root.get_visible_rect().size.y,"Inspector fits screen")
    await click(panel.tabs[2].get_global_rect().get_center())
    check(panel.selected==2,"Select Depth by pointer")
    var slider=panel.rows.ao.slider
    await click(slider.get_global_rect().get_center())
    check(lab.look.ao>0. and rig.quad.visible,"Enable SSAO by pointer")
    await click(slider.get_global_rect().get_center(),MOUSE_BUTTON_RIGHT)
    check(lab.look.ao==0.,"Right-click resets one slider")
    lab.replace(LOOKS.preset("Dead Air"),"Dead Air")
    check(rig.quad.visible and rig.plane.visible and rig.flakes.visible,"Stack activated")
    check(rig.depth.get_shader_parameter("ao")==lab.look.ao and rig.finish.get_shader_parameter("fringe")==lab.look.fringe,"Uniform binding")
    var undo_count: int = lab.undo_stack.size()
    lab.begin_edit()
    for v in [1.2,1.3,1.4]: lab.edit("ao",v)
    lab.end_edit()
    check(lab.undo_stack.size()==undo_count+1,"One undo per drag")
    await key(KEY_Z,true)
    check(lab.look.ao==LOOKS.PRESETS["Dead Air"].ao,"Undo")
    await key(KEY_Y,true)
    check(lab.look.ao==1.4,"Redo")
    await key(KEY_B)
    check(lab.bypass and not rig.plane.visible and not rig.flakes.visible and not rig.quad.visible and env.fog_density==fog,"Bypass restores original")
    await key(KEY_B)
    check(not lab.bypass and rig.quad.visible,"Bypass reversible")
    await key(KEY_H)
    check(not panel.visible and paused,"Clean preview")
    await key(KEY_H)
    await key(KEY_L)
    check(lab.preview.lamp.visible!=lamp_on and field.beam.visible==lamp_on,"Isolated light")
    lab.pick_focus(root.get_visible_rect().get_center())
    check(lab.look.dof>0. and lab.look.focus>0.,"Pick focus on station desk")
    for i in LOOKS.SHOTS.size():
        lab.shot(i)
        check(lab.preview.camera.current and lab.preview.camera.global_transform.is_finite(),"Shot "+str(i))
    lab.shot(0)
    lab.set_hour(0.)
    check(rig.effective_hour()==0. and is_equal_approx(env.tonemap_exposure,1.) and is_equal_approx(env.ambient_light_energy,.03),"Protected night")
    lab.set_hour(12.)
    check(is_equal_approx(env.tonemap_exposure,.88),"Day grade")
    lab.edit("ao_mode",1)
    check(env.ssao_enabled and is_equal_approx(env.ssao_intensity,1.4),"Native SSAO")
    lab.edit("msaa",2)
    lab.edit("scale",2)
    if DisplayServer.get_name()!="headless":
        check(root.msaa_3d==Viewport.MSAA_2X and is_equal_approx(root.scaling_3d_scale,.85),"Resolution + AA")
    for i in LOOKS.VIEWS.size():
        lab.set_view(i)
        check(lab.debug_view==i,"Diagnostic "+str(i))
        await process_frame
    lab.edit("motion",1.)
    lab.edit("flare",.9)
    field.options.reduced_motion=true
    field.options.reduced_flash=true
    field._apply_options()
    check(rig.state.motion==0. and rig.state.flare==0. and lab.look.motion==1.,"Accessibility guardrails")
    field.options.assign_values(original)
    field._apply_options()
    check(world.sky_hour==time and field.player.global_position==start and field._flashlight_remaining_ms()==charge,"No time, movement or charge changes")
    if DisplayServer.get_name()!="headless":
        lab.set_view(0)
        await lab.capture("original")
        check(panel.wipe.visible and lab.pinned!=null,"Pin and split")
        await lab.capture("scope")
        check(panel.scope.bins.size()==4 and not panel.scope.clip_text.is_empty(),"Frame analysis")
    await key(KEY_F4)
    check(not paused and not lab.opened and not field.player.controls_locked and field.ui.visible==hud,"Resume game with HUD")
    check(root.get_camera_3d()==actual_camera and field.beam.light_cull_mask==light_mask and Input.mouse_mode==original_mouse,"Restore camera, flashlight and cursor")
    check(lab.debug_view==0 and lab.preview_time<0. and rig.active and rig.plane.visible,"Only look retained")
    check(field.options.snapshot()==original,"Player settings unchanged")
    field._open("pause")
    await key(KEY_F4)
    check(not lab.opened and field.open_view=="pause","Do not steal another modal")
    var link = field.settings_button.get_parent().get_node("PostLab")
    link.pressed.emit()
    check(lab.opened and paused and field.open_view.is_empty(),"Pause menu entry")
    await key(KEY_F4)
    await key(KEY_F4,false,true)
    check(not lab.is_processing() and not env.ssao_enabled and not rig.quad.visible and not rig.plane.visible and not rig.flakes.visible,"Emergency reset deactivates all passes")
    check(is_equal_approx(env.tonemap_exposure,1.) and env.fog_density==fog and not env.adjustment_enabled,"Reset player grade")
    if DisplayServer.get_name()!="headless":
        check(root.msaa_3d==field.options.msaa and is_equal_approx(root.scaling_3d_scale,field.options.render_scale),"Graphics restored")
    await key(KEY_F4)
    await key(KEY_ESCAPE)
    check(not lab.opened and not paused and field.open_view.is_empty(),"Escape returns cleanly")
    world.get_node("EnvironmentalAudio").shutdown_audio()
    field.cues.shutdown()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream=null
    current_scene = null
    world.queue_free()
    for i in 24: await process_frame
    print("POST LAB ", "PASS" if errors.is_empty() else "FAIL","   checks=",checks,"  failures=",errors)
    quit(0 if errors.is_empty() else 1)
