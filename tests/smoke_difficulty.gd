extends SceneTree
## Run headless with --fixed-fps 60. Never writes the player's selection.
const Boot=preload("res://scenes/levels/ashfall_startup.tscn")
const Store=preload("res://scripts/levels/crossroads_progress.gd")
const State=preload("res://scripts/levels/crossroads_expedition_state.gd")
var failures:=0

func _initialize() -> void:
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    create_timer(100).timeout.connect(func(): quit(2))
    run.call_deferred()

func check(ok: bool, label: String) -> void:
    if ok:
        print("PASS ",label)
    else:
        push_error(label)
        failures+=1

func run() -> void:
    var menu=Boot.instantiate()
    menu.start_in_verbove=true
    root.add_child(menu)
    current_scene=menu
    while menu.enter_button.disabled: await process_frame
    var legacy:=Store.game_prefix()+"123_456"
    check(Store.valid_session_profile(legacy) and Store.RULES.from_profile(legacy)=="medium","Legacy balance")
    check(not Store.valid_session_profile(legacy+"_fake") and Store.selection_path()!=Store.blackout_selection(),"Independent selection and strict validation")
    for mode in Store.RULES.RATES:
        check(Store.valid_session_profile(legacy+"_"+mode) and Store.RULES.from_profile(legacy+"_"+mode)==mode,"Profile round trip "+mode)
    menu.enter_button.pressed.emit()
    var picker=menu.picker
    await process_frame
    check(picker.start.text=="Start Medium" and picker.get_combined_minimum_size().y<=720 and picker.get_combined_minimum_size().x<=1280,"Default selection and layout")
    picker.find_child("Easy",true,false).pressed.emit()
    check(picker.start.text=="Start Easy","Easy shortcut")
    picker.slider.value=2
    check(picker.start.text=="Start Hard","Slider")
    menu._change_map()
    check(Store.verbove,"Cannot change location behind picker")
    picker.canceled.emit()
    check(menu.picker==null and not has_meta("ashfall_profile_path"),"Cancel without a profile")
    await process_frame
    menu.enter_button.pressed.emit()
    menu.picker.blackout.pressed.emit()
    while current_scene==menu or current_scene==null: await process_frame
    var world=current_scene
    var slides=world.briefing
    check(slides!=null and slides.status.text.contains("1980"),"Location card")
    await create_timer(2.5).timeout
    check(slides.title.text=="The last broadcast" and not world.has_meta("play_ready"),"Lore before play")
    await create_timer(8.5).timeout
    check(slides.title.text.contains("police station") and slides.body.text.contains("Military patrols") and not slides.body.text.contains("map"),"Mapless instructions")
    while not world.has_meta("play_ready"): await process_frame
    var field=world.get_node("FieldExpedition")
    check(field.difficulty=="blackout" and field.selected_tier==3,"Blackout expedition rules")
    var book=world.get_node("FieldMap")
    book.toggle()
    check(not book.opened and not paused and not world.get_node("Interface/Controls").text.contains("M  Map"),"Blackout map disabled")
    field.difficulty="medium"
    book.toggle()
    check(book.opened and paused,"Standard map available")
    book.toggle()
    field.difficulty="blackout"
    var totals:=[]
    var plan:=State.LOOT.layout(81,field.furniture,{})
    var ledger:=State.new()
    check(ledger.begin_live(81,field.furniture,plan,false),"Live village supply distribution")
    for mode in ["easy","medium","hard","blackout"]:
        var stock:=ledger.remaining.duplicate(true)
        Store.RULES.adjust(stock,State.ITEMS,State.OBJECTIVE,81,mode)
        var count:=0
        for items in stock.values():
            for quantity in items.values(): count+=quantity
        totals.append(count)
        check(stock[plan.records][State.OBJECTIVE]==1,"Records protected on "+mode)
    check(totals[0]>totals[1] and totals[1]>totals[2] and totals[2]>totals[3],"Loot decreases "+str(totals))
    field.open_view="briefing"
    field._accept()
    check(field.run_tier==3 and field.ledger.phase==State.Phase.ACTIVE,"Blackout starts a live expedition")
    print("DIFFICULTY failures=",failures)
    quit(1 if failures else 0)
