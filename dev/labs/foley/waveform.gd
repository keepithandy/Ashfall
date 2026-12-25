extends Button
## Both takes use a shared 400 ms window and one amplitude scale, even when
## the listener position, playback pitch or gain of a deck changes.
const WINDOW := 0.4
const BINS := 200
const Style = preload("res://dev/shared/lab_style.gd")
const SAGE := Color("89c6bd")
const OVER := Color("ff8e70")

var selected := false
var title := ""
var settings := ""
var details := ""
var clip: AudioStream
var peaks := PackedFloat32Array()
var playhead := -1.0

# Decode each recording once, without playing it through the output device.
static func envelope(source: AudioStream) -> PackedFloat32Array:
    var bins := PackedFloat32Array()
    bins.resize(BINS)
    var rate := AudioServer.get_mix_rate()
    var reader := source.instantiate_playback()
    reader.start()
    var frames := reader.mix_audio(1.0, ceili(source.get_length() * rate))
    reader.stop()
    for i in frames.size():
        var bucket := mini(BINS - 1, floori(i * BINS / (rate * WINDOW)))
        bins[bucket] = maxf(bins[bucket], maxf(absf(frames[i].x), absf(frames[i].y)))
    return bins

func _draw() -> void:
    if not clip:
        return
    var font := get_theme_default_font()
    var color := Style.GOLD if name == &"A" else SAGE
    var width := size.x - 40.0
    var bounds := Rect2(Vector2.ZERO, size)
    draw_rect(bounds, Color("1d2627") if is_hovered() else Color("151c1d"))
    draw_rect(bounds.grow(-1), color if selected or is_hovered() else Color("354346"), false, 2)
    draw_rect(Rect2(20, 16, 34, 34), color)
    draw_string(font, Vector2(20, 41), name, HORIZONTAL_ALIGNMENT_CENTER, 34, 22, Style.INK)
    draw_string(font, Vector2(68, 42), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Style.TEXT)
    draw_string(font, Vector2(20, 39), "ACTIVE" if selected else "AUDITION", HORIZONTAL_ALIGNMENT_RIGHT, width, 16, color)
    draw_string(font, Vector2(20, 76), settings, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Style.SUBTLE)

    var graph := Rect2(20, 93, width, size.y - 177)
    var center := graph.get_center().y
    draw_rect(graph, Color("0d1213"))
    for i in 5:
        var x := graph.position.x + i * width / 4.0
        draw_line(Vector2(x, graph.position.y), Vector2(x, graph.end.y), Color("344142"))
        var tag := "%d ms" % (i * 100)
        var left := clampf(x - 26, 20.0, graph.end.x - 52)
        var align := HORIZONTAL_ALIGNMENT_LEFT if i == 0 else (HORIZONTAL_ALIGNMENT_RIGHT if i == 4 else HORIZONTAL_ALIGNMENT_CENTER)
        draw_string(font, Vector2(left, graph.end.y + 20), tag, align, 52, 15, Style.SUBTLE)
    draw_line(Vector2(20, center), Vector2(graph.end.x, center), Color("657674"))
    var amplitude := 0.0
    for i in BINS:
        amplitude = maxf(amplitude, peaks[i])
        var h := minf(peaks[i], 1.25) * graph.size.y * 0.4
        var x := 20 + (i + 0.5) * width / BINS
        if h > 0:
            draw_line(Vector2(x, center - h), Vector2(x, center + h), OVER if peaks[i] > 1.0 else color, width / BINS * 0.76)
    if playhead >= 0:
        var x := 20 + width * clampf(playhead / WINDOW, 0, 1)
        draw_line(Vector2(x, graph.position.y), Vector2(x, graph.end.y), Color.WHITE, 2)
    draw_string(font, Vector2(20, size.y - 22), details, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Style.SUBTLE)
    var source_peak_db := linear_to_db(amplitude)
    draw_string(font, Vector2(20, size.y - 22), "Source peak  %+.1f dBFS" % source_peak_db,
        HORIZONTAL_ALIGNMENT_RIGHT, width, 17, OVER if source_peak_db > 0 else Style.SUBTLE)
