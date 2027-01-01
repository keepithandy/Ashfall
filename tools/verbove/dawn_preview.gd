extends SceneTree
## Temporary sunrise and sunset walks. Only the time of day is accelerated.
## All mist, lighting and dispersal come from the regular weather system.
const Scene=preload("res://scenes/levels/verbove.tscn")
const DAWN:=[5.45,6.1,7.05,8.,9.5]
const DUSK:=[16.,17.1,18.,19.25,20.65]
const CYCLE_MINUTES:=6.4 # 16 real seconds per field hour

func _initialize() -> void:
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    start.call_deferred()

func start() -> void:
    var evening:=OS.get_cmdline_user_args().has("--verbove-dusk")
    var stages:=DUSK if evening else DAWN
    var world=Scene.instantiate()
    world.sky_hour=stages.front()
    world.sky_cycle_minutes=0.
    root.add_child(world)
    current_scene=world
    await world.construction_ready
    if not world.has_meta("play_ready") or not world.has_node("PostLab") or not world.weather:
        push_error("Fog previews require the Godot desktop playtest.")
        quit(1)
        return
    var field=world.get_node("FieldExpedition")
    var lab=world.get_node("PostLab")
    var player=field.player
    # Hold the front clear for one uninterrupted transition. F5-F8 still work.
    world.weather_front.change(world.weather.Front.Mode.DRY,0.,false)
    world.weather._hint_time=0.
    field.options.reduced_flash=true
    field.options.god_rays=true
    lab.look.shafts=1.
    lab.look.overcast=-.55
    lab.refresh()
    # Bell Bridge frames sunset and moonrise together. The dawn walk starts
    # at the market. Leave the player free to look around after arrival.
    var start_at:=Vector2(-94.,146.) if evening else Vector2(84.4,22.4)
    player.set_arrival(world.land.here(start_at,.09),atan2(-.14 if evening else -.73,1.))
    player.pitch=.075 if evening else .044
    player.head.rotation.x=player.pitch
    var controls:=SkyClock.new()
    controls.name="PreviewClock"
    controls.evening=evening
    controls.stages=stages
    world.add_child(controls)
    DisplayServer.window_set_title("Ashfall  |  Verbove  |  "+("Dusk and moonlight" if evening else "Morning fog"))
    world.sky_cycle_minutes=CYCLE_MINUTES
    for i in 12:await process_frame
    print("VERBOVE_DUSK_READY" if evening else "VERBOVE_DAWN_READY"," hour=",world.sky_hour,
        " fog=",world.weather.ground_fog," position=",player.global_position,
        " grounded=",player.is_on_floor()," unlocked=",not player.controls_locked,
        " ephemeral=",field.profile.ephemeral," settings_isolated=",field.options.memory_only)

class SkyClock extends CanvasLayer:
    var evening:bool
    var stages:Array
    @onready var world=get_parent()
    @onready var field=world.get_node("FieldExpedition")
    @onready var lab=world.get_node("PostLab")
    var title:=Label.new()
    var keys:=Label.new()

    func _ready() -> void:
        layer=6
        var box:=PanelContainer.new()
        box.mouse_filter=Control.MOUSE_FILTER_IGNORE
        box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
        box.grow_vertical=Control.GROW_DIRECTION_BEGIN
        box.offset_left=24.
        box.offset_bottom=-24.
        var bg:=StyleBoxFlat.new()
        bg.bg_color=Color("0f1519d9")
        bg.border_color=Color("deb276")
        bg.border_width_left=3
        bg.set_content_margin_all(11)
        box.add_theme_stylebox_override("panel",bg)
        add_child(box)
        var column:=VBoxContainer.new()
        column.mouse_filter=Control.MOUSE_FILTER_IGNORE
        box.add_child(column)
        for line in [title,keys]:
            line.mouse_filter=Control.MOUSE_FILTER_IGNORE
            line.add_theme_font_size_override("font_size",16 if line==title else 14)
            column.add_child(line)
        title.add_theme_color_override("font_color",Color("f2c483"))
        keys.add_theme_color_override("font_color",Color("d3e1df"))

    func _phase() -> String:
        var hour:float=world.sky_hour
        if evening:
            if hour<17.7:return "Late afternoon" if world.weather.ground_fog.x<=0. else "Gathering fog"
            if hour<18.35:return "Sunset"
            if hour<19.:return "Moonrise"
            if world.weather_front.state.x>=.60:return "Overcast night"
            return "Moonlit fog"
        if world.weather.ground_fog.x<=0.:return "Clear of morning fog"
        if world.weather.ground_fog.x>=.91:return "Sunrise"
        return "Gathering fog" if hour<6.15 else "Lifting fog"

    func _process(_delta:float) -> void:
        if world.sky_hour>=stages.back() and world.sky_cycle_minutes>0.:
            world.sky_hour=stages.back()
            world.sky_cycle_minutes=0.
        visible=field.open_view.is_empty() and not lab.opened
        if not visible:return
        var m:=floori(world.sky_hour*60.)
        title.text="VERBOVE     %02d:%02d     /     %s"%[m/60,m%60,_phase()]
        var hold:bool=world.sky_cycle_minutes==0.
        if world.sky_hour>=stages.back():
            keys.text="F1  Replay     F3  Back to start"
        else:
            keys.text="F1  Replay     F2  %s     F3  Next stage"%("Resume" if hold else "Hold time")

    func _input(event:InputEvent) -> void:
        if not event is InputEventKey or not event.pressed or event.echo:return
        if not field.field_time_active() or lab.opened or not field.open_view.is_empty():return
        match event.keycode:
            KEY_F1:
                world.sky_hour=stages.front()
                world.sky_cycle_minutes=CYCLE_MINUTES
            KEY_F2:
                if world.sky_hour>=stages.back():world.sky_hour=stages.front()
                world.sky_cycle_minutes=CYCLE_MINUTES if world.sky_cycle_minutes==0. else 0.
            KEY_F3:
                world.sky_cycle_minutes=0.
                var next:float=stages.front()
                for h:float in stages:
                    if h>world.sky_hour+.001:
                        next=h
                        break
                world.sky_hour=next
            _:return
        get_viewport().set_input_as_handled()
