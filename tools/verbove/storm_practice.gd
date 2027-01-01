extends SceneTree
## Playable comparison on the market road. Launched only with --script.
## Uses disposable settings and the dashboard's non-damaging practice units.
const Scene = preload("res://scenes/levels/verbove.tscn")

func _initialize() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    start.call_deferred()

func start() -> void:
    var village=Scene.instantiate()
    root.add_child(village)
    current_scene=village
    while not village.has_meta("play_ready"):
        if village.get_node("FieldExpedition").installation_failed:
            quit(1)
            return
        await process_frame
    if not village.has_node("PostLab") or not village.weather:
        push_error("Storm practice requires the Godot desktop debug build.")
        quit(1)
        return
    var drill:=Practice.new()
    drill.name="StormPractice"
    village.add_child(drill)

class Practice extends CanvasLayer:
    const Front=preload("res://scripts/verbove/weather/front.gd")
    const Rain=preload("res://scripts/verbove/weather/rainfall.gd")
    const Brain=preload("res://scripts/levels/crossroads_threat_brain.gd")
    const START:=Vector2(82.,35.2)
    const LANE:=Vector2(.995037,.099504)
    const CROSSING:=Vector2(-.70710678,.70710678)
    const STATES:=["Patrolling","Investigating","Pursuing","Searching","Returning"]
    @onready var world=get_parent()
    @onready var field=world.get_node("FieldExpedition")
    @onready var actor=field.player
    @onready var audio=world.get_node("EnvironmentalAudio")
    @onready var lab=world.get_node("PostLab")
    @onready var front:Front=world.weather_front
    var unit
    var info:=Label.new()
    var title:=Label.new()
    var hint:=Label.new()
    var pending:=0
    var test:=0
    var heavy:=false
    var clap:=false
    var spotted_at:=-1.
    var heard_at:=-1.
    var strike_due:=-1.
    var lit_when_spotted:=false
    var left_shelter:=false

    func _ready() -> void:
        layer=6
        process_mode=Node.PROCESS_MODE_ALWAYS
        world.weather._hint_time=0.
        var box:=PanelContainer.new()
        box.mouse_filter=Control.MOUSE_FILTER_IGNORE
        box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
        box.grow_vertical=Control.GROW_DIRECTION_BEGIN
        box.offset_left=26.
        box.offset_right=475.
        box.offset_bottom=-26.
        box.offset_top=-130.
        var bg:=StyleBoxFlat.new()
        bg.bg_color=Color("0f1519e8")
        bg.border_color=Color("deb276")
        bg.border_width_left=3
        bg.set_content_margin_all(12)
        box.add_theme_stylebox_override("panel",bg)
        add_child(box)
        var column:=VBoxContainer.new()
        box.add_child(column)
        for label:Label in [title,info,hint]:
            label.mouse_filter=Control.MOUSE_FILTER_IGNORE
            label.add_theme_font_size_override("font_size",17 if label==info else 15)
            column.add_child(label)
        title.add_theme_color_override("font_color",Color("f2c483"))
        hint.add_theme_color_override("font_color",Color("b8cbc9"))
        _instructions()

    func _instructions() -> void:
        title.text="VERBOVE    /    PATROL PRACTICE"
        info.text="F1   Shelter crossing     F11   Sight     F12   Footsteps"
        hint.text="Press the same key to replay or compare conditions."

    func available() -> bool:
        return field.profile.ephemeral and lab._can_open() and field.profile.craft_job.is_empty() \
            and field.ledger.phase!=field.STATE.Phase.ACTIVE

    func _input(event:InputEvent) -> void:
        if event is InputEventKey and event.pressed and not event.echo and available():
            if event.keycode in [KEY_F1,KEY_F11,KEY_F12]:
                pending=event.keycode
                get_viewport().set_input_as_handled()

    func _start(key:int) -> void:
        var crossing:=key==KEY_F1
        var vision:=key==KEY_F11
        var lane:=CROSSING if crossing else LANE
        var start:Vector3=world.land.here(START,.075)
        if crossing:
            start=world.get_node("EverydayWorld/LastBus").to_global(Vector3(.1,.42,.12))
        var home:Vector3=actor.spawn_position
        var heading:float=actor.spawn_yaw
        actor.set_arrival(start,atan2(-lane.x,-lane.y))
        actor.spawn_position=home
        actor.spawn_yaw=heading
        actor.flashlight.hide()
        # Rewinding a short walk must not register as another stride.
        audio.last_position=actor.global_position
        audio.travel=0.
        audio.foot.stop()
        unit=null
        test=0
        strike_due=-1.
        lit_when_spotted=false
        left_shelter=false
        # Reuse the regular console's collision checks, hit handling and senses.
        lab.open_lab()
        if not lab.opened:return
        lab.game.spawn(1,21.5 if crossing else (18. if vision else 8.5))
        lab.close_lab()
        if lab.game.patrols.is_empty():
            _instructions()
            info.text="Road blocked. Press the same key to retry."
            return
        if vision:heavy=not heavy
        elif key==KEY_F12:clap=not clap
        test=key
        spotted_at=-1.
        heard_at=-1.
        unit=lab.game.patrols.back()
        unit.rotation.y=atan2(lane.x,lane.y)+(PI if key==KEY_F12 else 0.)
        unit.patrol_route.clear()
        if crossing:
            # The patrol approaches during lightning and turns as the clap
            # reaches the shelter. Let its normal senses decide the outcome.
            var stop:=Vector2(start.x,start.z)
            unit.patrol_route.append(stop+lane*13.3)
            unit.patrol_route.append(stop+lane*30.)
        else:
            unit.patrol_route.append(START+lane*(-3. if vision else 30.))
            unit.patrol_route.append(Vector2(unit.global_position.x,unit.global_position.z))
        unit.patrol_index=0
        unit.patrol_direction=1
        # A fresh comparison must not inherit sound or concealment from the last one.
        for voice in world.weather.mix.rolls:voice.stop()
        front.rolls.clear()
        front.thunder_due=-1.
        front.change(Front.Mode.DRY,0.)
        if not vision or heavy:front.change(Front.Mode.HEAVY if vision else Front.Mode.STORM,1.)
        front._next_strike=INF
        front.advance(.56,actor.global_position,false)
        # The bus stop comparison begins in a settled storm with wet paving.
        front.advance(24. if crossing else 1.,actor.global_position,false)
        if crossing:
            strike_due=front.seconds+1.7
        elif not vision and clap:
            front.strike(actor.global_position,Vector3(.92,0.,-.14),343.,not field.options.reduced_flash)
        world.weather._hint_time=0.

    func _incoming() -> bool:
        if front.thunder_due>=0.:return true
        for roll in front.rolls:
            if (front.seconds-roll.start)*roll.pitch<roll.envelope.y:return true
        return false

    func _condition() -> String:
        if front.lightning>0.:return "LIGHTNING"
        if front.footstep_mask>.25:return "THUNDER"
        if _incoming():return "BEFORE THUNDER"
        return ["CLEAR ROAD","STEADY RAIN","RAIN ONLY","LIGHT RAIN","HEAVY RAIN"][front.mode]

    func _crossing_hint() -> void:
        var p:Vector3=actor.global_position
        var covered:=Rain.ceiling(Vector2(p.x,p.z))>=p.y+(.8 if actor.crouched else 1.38)
        var cover:="UNDER ROOF" if covered else "OPEN GROUND"
        hint.text="%s     /     F1   Retry     F11   Sight     F12   Footsteps"%cover
        if heard_at>=0. and not lit_when_spotted:
            info.text="Heard you at %.1f m"%heard_at
        elif spotted_at>=0.:
            info.text=("Spotted in the flash at %.1f m" if lit_when_spotted else "Spotted at %.1f m")%spotted_at
        elif strike_due>=0.:
            info.text="Stay under the roof for the flash." if covered else "Get back under the roof."
        elif front.lightning>0.:
            info.text="The roof blocks the flash." if covered else "Exposed to the flash"
        elif front.footstep_mask>.25:
            if not covered:left_shelter=true
            info.text="Walking unheard" if left_shelter else "Thunder • walk forward now"
        elif _incoming():
            info.text="Flash over • wait for thunder"
        else:
            info.text="Left shelter unnoticed" if left_shelter else "Thunder faded • press F1 to try again"

    func _physics_process(_delta:float) -> void:
        visible=available()
        if not visible:
            pending=0
            if field.ledger.phase==field.STATE.Phase.ACTIVE and is_instance_valid(unit):
                if unit in lab.game.patrols:lab.game.remove(unit)
                unit=null
            return
        if pending!=0:
            _start(pending)
            pending=0
        if not is_instance_valid(unit) or not unit.active:
            if test!=0:
                test=0
                _instructions()
            return
        if strike_due>=0. and front.seconds>=strike_due:
            strike_due=-1.
            front.strike(actor.global_position,Vector3(CROSSING.x,0.,CROSSING.y),620.,not field.options.reduced_flash)
            front._next_strike=INF
        var gap:float=actor.global_position.distance_to(unit.global_position)
        if spotted_at<0. and unit.brain.sight_count>0:
            spotted_at=gap
            lit_when_spotted=unit.last_silhouette_light>0.
        if heard_at<0. and unit.heard_events>0:heard_at=gap
        title.text="%s    /    %s    /    %.1f m"%[_condition(),STATES[unit.brain.mode],gap]
        if test==KEY_F1:
            _crossing_hint()
        elif test==KEY_F11:
            info.text="Stay still and watch when the patrol gives chase."
            if spotted_at>=0.:info.text="Spotted at %.1f m"%spotted_at
            hint.text="F1   Crossing     F11   Compare sight     F12   Steps"
        else:
            var hearing:float=Brain.hearing_radius(actor.crouched,actor.sprinting,audio.inside)*unit._footstep_transmission()
            var action:="Walk now"
            if front.footstep_mask>.25:action="Walk now • steps muffled"
            elif _incoming():action="Wait for thunder"
            elif clap:action="Thunder faded"
            if heard_at>=0.:action="Heard you at %.1f m"%heard_at
            elif spotted_at>=0.:action="Spotted at %.1f m"%spotted_at
            info.text="%s    /    Footstep range %.1f m"%[action,hearing]
            hint.text="F1   Crossing     F11   Sight     F12   Compare steps"
