extends SceneTree
## Run with --headless --fixed-fps 60 --script res://tests/smoke_verbove_ladder.gd -- --verbove
const Spec=preload("res://scripts/verbove/tower_spec.gd")
var failed:=false
var world
var actor
var tower: Node3D
var field
var maximum:=0.

func _initialize() -> void:
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    run.call_deferred()

func check(value: bool, label: String) -> void:
    if not value:
        failed=true
        push_error("FAIL "+label)
    else: print("PASS ",label)

func tap(key: Key) -> void:
    for pressed: bool in [true,false]:
        var event:=InputEventKey.new()
        event.physical_keycode=key
        event.keycode=key
        event.pressed=pressed
        Input.parse_input_event(event)
    Input.flush_buffered_events()

func local() -> Vector3:
    return tower.to_local(actor.global_position)

func frames(n: int) -> void:
    for i in n:
        var p:=local()
        await physics_frame
        if p.distance_to(local())>.054: print("STEP ",p," => ",local())
        maximum=maxf(maximum,p.distance_to(local()))

func check_ladder_hints() -> void:
    var original: Dictionary=field.options.snapshot()
    var requested:=original.duplicate(true)
    requested.hud_prompts=true
    requested.gamepad=true
    requested.pad_bindings.interact=JOY_BUTTON_DPAD_RIGHT
    # Reuse the old interaction key for climbing. A global [E] replacement
    # would silently change the climb hint to the new interaction key.
    requested.bindings.interact=KEY_K
    requested.bindings.forward=KEY_E
    requested.bindings.back=KEY_N
    for swapped: bool in [false,true]:
        requested.swap_sticks=swapped
        field.options.assign_values(requested)
        field._apply_options()
        field._set_control_hints(true)
        field._refresh_hud()
        var stick:="RS" if swapped else "LS"
        var axis:=InputEventJoypadMotion.new()
        axis.axis=JOY_AXIS_RIGHT_Y if swapped else JOY_AXIS_LEFT_Y
        axis.axis_value=-1.
        check(axis.is_action("ashfall_move_up") and field.prompt.visible
            and field.prompt.text.contains("[%s ↑]  Climb"%stick)
            and field.prompt.text.contains("[%s ↓]  Descend"%stick)
            and field.prompt.text.contains("[D-pad Right]  Return to ground"),
            stick+" matches the movement axis and remapped interaction button")
    field._set_control_hints(false)
    field._refresh_hud()
    check(field.prompt.text.contains("[%s]  Climb"%field._binding_name("forward"))
        and field.prompt.text.contains("[%s]  Descend"%field._binding_name("back"))
        and field.prompt.text.contains("[%s]  Return to ground"%field._binding_name("interact")),
        "Remapped climb, descend and interact keys stay distinct")
    field.options.assign_values(original)
    field._apply_options()
    field._refresh_hud()

func run() -> void:
    create_timer(120.).timeout.connect(func(): push_error("Timed out"); quit(2))
    # A map switch can discard a player before _ready ever runs.
    var before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
    var discarded := preload("res://scripts/verbove/climber.gd").new()
    discarded.free()
    check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))==before,"Discarded climber leaves no nodes behind")
    world=load("res://scenes/levels/verbove.tscn").instantiate()
    root.add_child(world)
    current_scene=world
    while not world.has_meta("play_ready"): await process_frame
    field=world.get_node("FieldExpedition")
    actor=world.get_node("Player")
    tower=world.get_node("VillageDestinations/Tower")
    actor.set_arrival(tower.to_global(Vector3(.4,.02,2.98)),tower.global_rotation.y+.45)
    await frames(24)
    maximum=0. # Measure from the settled starting position, after the spawn fall.
    var old_stow: bool=field.arms.stowed
    var old_light: bool=actor.flashlight.visible
    print("BASE ", local()," prompt=",actor.ladder_prompt()," actual=",field.prompt.text)
    check(actor.is_on_floor() and actor.ladder_prompt().contains("Climb"),"Can reach from the ground")
    tap(field.options.bindings.interact)
    await frames(45)
    check(actor.climbing and field.arms.stowed and not actor.flashlight.visible,"Mount and free both hands")
    check_ladder_hints()
    Input.action_press("ashfall_forward")
    await frames(180)
    Input.action_release("ashfall_forward")
    var stopped:=local()
    await frames(25)
    check(stopped.y>3. and stopped.distance_to(local())<.003,"Hold position when input stops")
    Input.action_press("ashfall_back")
    await frames(30)
    Input.action_release("ashfall_back")
    check(local().y<stopped.y-.51,"Reverse direction on the rungs")
    actor.controls_locked=true
    var freeze:=local()
    Input.action_press("ashfall_forward")
    await frames(15)
    check(local().distance_to(freeze)<.003,"Modal input lock")
    actor.controls_locked=false
    await frames(765)
    print("ROOF ",local()," prompt=",actor.ladder_prompt())
    check(actor.is_on_floor() and not actor.climbing and absf(local().y-Spec.ROOF)<.03 and absf(local().z-Spec.LANDING)<.03,"Step onto roof and stay there with forward held")
    Input.action_release("ashfall_forward")
    await frames(15)
    check(actor.ladder_prompt().contains("down"),"Reach ladder from the roof")
    tap(field.options.bindings.interact)
    await frames(69)
    check(actor.climbing,"Reattach at the top")
    Input.action_press("ashfall_back")
    await frames(815)
    Input.action_release("ashfall_back")
    await frames(15)
    print("RETURN ",local()," max travel/tick=",maximum)
    check(actor.is_on_floor() and not actor.climbing and absf(local().y)<.18 and absf(local().z-2.78)<.1,"Step off at the base")
    check(maximum<.055,"No instantaneous position change")
    check(old_stow==field.arms.stowed and old_light==actor.flashlight.visible,"Restore equipment")
    tap(field.options.bindings.interact)
    await frames(35)
    Input.action_press("ashfall_forward")
    await frames(85)
    Input.action_release("ashfall_forward")
    tap(field.options.bindings.interact)
    await frames(145)
    check(actor.is_on_floor() and not actor.climbing and absf(local().y)<.18,"Cancel climb and return safely")
    world.queue_free()
    await process_frame
    await process_frame
    quit(1 if failed else 0)
