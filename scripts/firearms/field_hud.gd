extends Control
## Field-only readout. The spread marks project the exact current shot cone.
const Specs = preload("res://scripts/firearms/specs.gd")
const Marker = preload("res://scripts/ui/ashfall_reticle.gd")
const Options = preload("res://scripts/levels/crossroads_options.gd")
const Impacts = preload("res://scripts/firearms/field_impacts.gd")
const GOLD := Color("f5c26f")
const PAPER := Color("f3f1e8")
const INK := Color("0c1115d9")
var settings: Options
var plot: Impacts
var show_group := false
var radius := 0.0
var blocked := false
var pulse := 0.0
var _opacity := 0.0
var _slot := -1
var _rounds := 0
var _state := ""
var _note := ""
var _ttl := 0.0
var _was_down := false

func _ready() -> void:
    name = "WeaponReadout"
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hide()

func message(words: String, seconds := 2.5) -> void:
    _note = words
    _ttl = seconds * (1.6 if settings.extended_feedback else 1.0)

func dismiss() -> void:
    hide()
    _ttl = 0.0
    pulse = 0.0

func has_message() -> bool:
    return _ttl>0.0

func hit(down: bool) -> void:
    _was_down = down
    pulse = 0.24 if down else 0.15

func update_kit(dt: float, slot: int, ammo: int, status: String, cone: float, fov: float, locked: bool, opacity: float) -> void:
    pulse = maxf(pulse - dt, 0.0)
    _ttl = maxf(_ttl - dt, 0.0)
    _slot = slot
    _rounds = ammo
    _state = status
    blocked = locked
    radius = tan(cone) * size.y * 0.5 / tan(deg_to_rad(fov * 0.5))
    _opacity = opacity * settings.reticle_opacity
    visible = slot >= 0 or (_ttl > 0.0 and settings.hud_prompts)
    if visible:
        queue_redraw()

func _words(at: Vector2, value: String, height: int, color := PAPER, alignment := HORIZONTAL_ALIGNMENT_LEFT, span := -1.0) -> void:
    var font := get_theme_default_font()
    draw_string_outline(font, at, value, alignment, span, height, 4, Color(0.01,0.01,0.01,0.82))
    draw_string(font, at, value, alignment, span, height, color)

func _draw() -> void:
    if _ttl > 0.0 and settings.hud_prompts:
        # Reserve the upper corners for the assignment and telemetry.
        _words(Vector2(0, size.y - (102 if settings.hud_keys else 31)), _note, 16, PAPER, HORIZONTAL_ALIGNMENT_CENTER, size.x)
    if _slot < 0:
        return
    var c := (size * 0.5).round()
    if settings.weapon_spread and _opacity > 0.001 and radius > 0:
        var tint: Color = GOLD if blocked else Marker.PALETTE[settings.reticle_color]
        tint.a = _opacity
        for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
            var a: Vector2 = c + direction * radius
            var b: Vector2 = a + direction * 8.0 * settings.reticle_size
            draw_line(a, b, Color(INK, _opacity * 0.8), 4.0, true)
            draw_line(a, b, tint, 2.0, true)
    if pulse > 0.0 and settings.weapon_spread:
        for i in 4:
            var axis := Vector2.RIGHT.rotated(PI / 4 + i * PI / 2)
            draw_line(c + axis * 7.0, c + axis * (16 if _was_down else 12), GOLD if _was_down else PAPER, 2.2, true)
    if settings.hud_indicators:
        var at := Vector2(size.x - 250, size.y - 74)
        var count: int = Specs.LOADOUT[_slot].capacity
        var tint := GOLD if _rounds == 0 else PAPER
        _words(at, Specs.NAMES[_slot].to_upper(), 16)
        _words(at+Vector2(152,1), "%d / %d" % [_rounds,count], 19,tint,HORIZONTAL_ALIGNMENT_RIGHT,70)
        var pitch := 220.0 / count
        for i in count:
            var edge := at + Vector2(i * pitch, 6)
            draw_rect(Rect2(edge,Vector2(pitch-2,5)),INK)
            if i < _rounds:
                draw_rect(Rect2(edge+Vector2.ONE,Vector2(pitch-4,3)),PAPER)
        if not _state.is_empty():
            _words(at - Vector2(0,23),_state,15,GOLD,HORIZONTAL_ALIGNMENT_RIGHT,222)
    if show_group:
        _draw_group()

func _draw_group() -> void:
    var origin := Vector2(22, size.y * 0.31 if settings.hud_objective else 62)
    draw_rect(Rect2(origin, Vector2(345,120)),INK)
    var center := origin + Vector2(60,60)
    for i in range(1,6):
        draw_arc(center,9.5*i,0,TAU,52,Color("687471"),1.0,true)
    var scale_m := 90.0
    for point in plot.points:
        scale_m = minf(scale_m,47.0/maxf(0.01,point.length()))
    for point in plot.points:
        draw_circle(center + point * scale_m,2.4,GOLD,true,-1,true)
    var left := origin + Vector2(122,28)
    _words(left,"SHOT GROUP    /    F3 clear",14,GOLD)
    _words(left + Vector2(0,25),"Shots  %d     On target  %d" % [plot.shots,plot.hits],16)
    var latest := "No contact" if plot.contacts==0 else "%.1f m    Hits  %d / %d" % [plot.distance,plot.contacts,plot.pellets]
    _words(left + Vector2(0,50),latest,16)
    _words(left + Vector2(0,75),"Marks  %d     %.1f cm" % [plot.points.size(),plot.diameter],16)
