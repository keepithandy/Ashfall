extends Control
## A and B retain independent conditions and share the selected foot and take.
## Compare the shipped recordings in isolation, without ambience or RNG jitter.
const LabHud = preload("res://dev/shared/lab_hud.gd")
const Style = preload("res://dev/shared/lab_style.gd")
const Waveform = preload("res://dev/labs/foley/waveform.gd")
const Explorer = preload("res://scripts/levels/exploration_player.gd")
const Mix = preload("res://scripts/levels/player_foley_mix.gd")
const Acoustics = preload("res://scripts/levels/field_acoustics.gd")
const BANK = preload("res://scripts/levels/crossroads_audio.gd").FIELD_FOLEY
const SURFACES := ["grass", "gravel", "wood", "metal", "concrete", "shallow_water"]
const GAITS := ["Walk", "Crouch", "Sprint"]
const SPEEDS := [Explorer.WALK_SPEED, Explorer.CROUCH_SPEED, Explorer.SPRINT_SPEED]
const DISTANCES := [1.5, 3.0, 7.5]
# Crossroads assigns takes 1–2 to the left foot and 3–4 to the right.
const ORDER := [0, 2, 1, 3]
const TAKES := ["Left 1", "Right 1", "Left 2", "Right 2"]

class Deck:
    var surface: String
    var gait := 0
    var distance := 0
    var indoor := false

    func _init(material_id: String) -> void:
        surface = material_id

    func gain_db() -> float:
        return Mix.step_db(surface, gait == Explorer.Stance.CROUCH, gait == Explorer.Stance.SPRINT)

    func pitch() -> float:
        return Mix.step_pitch(gait == Explorer.Stance.CROUCH, gait == Explorer.Stance.SPRINT)

@onready var hud := LabHud.new()
var decks: Array[Deck] = [Deck.new("grass"), Deck.new("gravel")]
var active := 0
var take := 0
var looping := false
var countdown := 0.0
var output_peak := -60.0
var intervals: Array[float] = []
var cache: Dictionary[AudioStream, PackedFloat32Array] = {}
var bus_name: StringName
var buttons: Dictionary[int, Button] = {}
@onready var foot: AudioStreamPlayer3D = $Footstep
@onready var cards: Array[Waveform] = [$Bench/Compare/A, $Bench/Compare/B]
@onready var meter: ProgressBar = $Bench/Transport/Meter
@onready var peak: Label = $Bench/Transport/Peak

func _ready() -> void:
    add_child(hud)
    hud.setup("Foley", "A / B   Select and hear     1–6   Surface     G   Gait     D   Distance     R   Room     C   Copy to other side\nQ / E   Previous or next take     Enter   One step     Space   Start or stop loop")
    hud.ui_toggled.connect(_show_controls)
    # Query the controller without starting movement, binding actions or capturing the mouse.
    var player := Explorer.new()
    for i in GAITS.size():
        player.crouched = i == Explorer.Stance.CROUCH
        player.sprinting = i == Explorer.Stance.SPRINT
        intervals.append(player.stride_length() / SPEEDS[i])
    player.free()

    # Route through a private bus to avoid changing the live mix or Master settings.
    bus_name = StringName("FoleyLab_%d" % get_instance_id())
    var bus := Acoustics.bus(bus_name)
    AudioServer.add_bus_effect(bus, Acoustics.room_effect())
    foot.bus = bus_name
    for i in SURFACES.size():
        _button($Bench/Materials, KEY_1 + i, "%d    %s" % [i + 1, SURFACES[i].capitalize()])
    cards[0].pressed.connect(_choose.bind(KEY_A))
    cards[1].pressed.connect(_choose.bind(KEY_B))
    for key in [KEY_G, KEY_D, KEY_R, KEY_C]:
        _button($Bench/Conditions, key)
    _button($Bench/Transport, KEY_Q, "Previous take")
    _button($Bench/Transport, KEY_E, "Next take")
    _button($Bench/Transport, KEY_ENTER, "Play once")
    _button($Bench/Transport, KEY_SPACE)
    _refresh_controls()
    _refresh_cards()

func _exit_tree() -> void:
    foot.stop()
    foot.stream = null
    var bus := AudioServer.get_bus_index(bus_name)
    if bus > 0:
        AudioServer.remove_bus(bus)

func _show_controls(shown: bool) -> void:
    for row in [$Bench/Heading, $Bench/Materials, $Bench/Conditions, $Bench/Transport]:
        row.visible = shown

func _button(row: Container, key: int, title := "") -> void:
    var button := Style.button(title, _choose.bind(key), key == KEY_ENTER)
    button.focus_mode = Control.FOCUS_NONE
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(button)
    buttons[key] = button

func _unhandled_key_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and not event.is_command_or_control_pressed():
        var key: int = event.physical_keycode if event.physical_keycode else event.keycode
        if key in buttons or key in [KEY_A, KEY_B]:
            _choose(key)
            get_viewport().set_input_as_handled()

func _choose(key: int) -> void:
    var deck := decks[active]
    match key:
        KEY_A, KEY_B:
            active = 0 if key == KEY_A else 1
        KEY_G:
            deck.gait = (deck.gait + 1) % GAITS.size()
        KEY_D:
            deck.distance = (deck.distance + 1) % DISTANCES.size()
        KEY_R:
            deck.indoor = not deck.indoor
        KEY_C:
            active = 1 - active
            decks[active].surface = deck.surface
            decks[active].gait = deck.gait
            decks[active].distance = deck.distance
            decks[active].indoor = deck.indoor
        KEY_Q, KEY_E:
            take = posmod(take + (1 if key == KEY_E else -1), ORDER.size())
        KEY_ENTER:
            looping = false
        KEY_SPACE:
            looping = not looping
            if not looping:
                foot.stop()
                _refresh_controls()
                return
        _:
            deck.surface = SURFACES[key - KEY_1]
    _refresh_controls()
    countdown = intervals[decks[active].gait]
    _play()

func _play() -> void:
    _refresh_cards()
    output_peak = meter.min_value
    var deck := decks[active]
    foot.stop()
    foot.stream = cards[active].clip
    foot.pitch_scale = deck.pitch()
    foot.volume_db = deck.gain_db()
    foot.position = Vector3.FORWARD * DISTANCES[deck.distance]
    Acoustics.set_room(bus_name, 0, 1.0 if deck.indoor else 0.0)
    foot.play()

func _refresh_controls() -> void:
    var deck := decks[active]
    var tint := Style.GOLD if active == 0 else Waveform.SAGE
    for i in SURFACES.size():
        var button := buttons[KEY_1 + i]
        var selected: bool = deck.surface == SURFACES[i]
        button.add_theme_color_override("font_color", tint if selected else Style.SUBTLE)
        button.add_theme_stylebox_override("normal", Style.surface(Color("1c2324"), tint if selected else Style.LINE, 14, 5))
    buttons[KEY_G].text = "Gait     %s" % GAITS[deck.gait]
    buttons[KEY_D].text = "Distance     %.1f m" % DISTANCES[deck.distance]
    buttons[KEY_R].text = "Room     %s" % ("Indoor" if deck.indoor else "Dry")
    buttons[KEY_C].text = "Copy %s to %s" % [cards[active].name, cards[1 - active].name]
    buttons[KEY_SPACE].text = "Stop loop" if looping else "Start loop"
    buttons[KEY_SPACE].add_theme_color_override("font_color", tint)

func _refresh_cards() -> void:
    for i in cards.size():
        var setup := decks[i]
        var card := cards[i]
        card.selected = i == active
        card.clip = BANK[setup.surface][ORDER[take]]
        if card.clip not in cache:
            cache[card.clip] = Waveform.envelope(card.clip)
        card.peaks = cache[card.clip]
        card.title = "%s    /    %s" % [setup.surface.capitalize(), TAKES[take]]
        card.settings = "%s    ·    %d ms per step    ·    %.1f m    ·    %s    ·    %.1f dB    ·    %.3fx" % [
            GAITS[setup.gait], roundi(1000 * intervals[setup.gait]), DISTANCES[setup.distance],
            "Indoor" if setup.indoor else "Dry", setup.gain_db(), setup.pitch()]
        card.details = "%s     %d ms" % [card.clip.resource_path.get_file(), roundi(1000 * card.clip.get_length())]
        card.playhead = -1
        card.queue_redraw()

func _process(delta: float) -> void:
    if looping:
        countdown -= delta
        if countdown <= 0.0:
            var interval := intervals[decks[active].gait]
            countdown = interval - fmod(-countdown, interval)
            take = (take + 1) % ORDER.size()
            _play()
    var card := cards[active]
    if foot.playing or card.playhead >= 0:
        card.playhead = foot.get_playback_position() if foot.playing else -1.0
        card.queue_redraw()
    if not foot.stream:
        return
    var bus := AudioServer.get_bus_index(bus_name)
    var db := maxf(AudioServer.get_bus_peak_volume_left_db(bus, 0), AudioServer.get_bus_peak_volume_right_db(bus, 0))
    meter.value = maxf(db, meter.value - 32.0 * delta)
    output_peak = maxf(db, output_peak)
    peak.text = "%.1f dBFS" % output_peak if output_peak > meter.min_value else "— dBFS"
