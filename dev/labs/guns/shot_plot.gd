extends Control
## Draw impact points in the local metre-wide paper frame, independent of range.
const Style = preload("res://dev/shared/lab_style.gd")
const NAMES := ["1911", "Double barrel", "Hunting rifle"]
const HISTORY := 32
var card := 0
var points: Array[Vector2] = []
var newest := 0
var last := ""
var shots := 0
var hits := 0
var pulse := 0.0
var show_group := false
var crosshair := 0.0

func clear() -> void:
    points.clear()
    card = 0
    shots = 0
    hits = 0
    last = ""
    pulse = 0

func record(contacts: Array[Dictionary], pellets: int, origin: Vector3) -> void:
    shots += 1
    newest = 0
    if contacts.is_empty():
        last = "Miss"
        return
    hits += 1
    pulse = 0.14
    var first: Dictionary = contacts[0]
    var body: Node3D = first.collider
    var distance := origin.distance_to(first.position)
    var next := int(body.get_meta("paper", 0))
    if next != card:
        card = next
        points.clear()
    for contact in contacts:
        if card and contact.collider == body:
            var pos := body.to_local(contact.position)
            points.push_back(Vector2(pos.x, -pos.y))
            newest += 1
    while points.size() > HISTORY:
        points.pop_front()
    last = ("Paper" if card else "Steel") + "    %.1f m" % distance
    if pellets > 1:
        last += "    %d/%d pellets" % [contacts.size(), pellets]

func diameter() -> float:
    var widest := 0.0
    for i in points.size():
        for j in i:
            widest = maxf(widest, points[i].distance_squared_to(points[j]))
    return sqrt(widest) * 100

func _text(pos: Vector2, value: String, height: int, tint := Style.TEXT) -> void:
    draw_string(get_theme_default_font(), pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)

func _draw() -> void:
    var center := size * 0.5
    for i in 4:
        var axis := Vector2.RIGHT.rotated(i * PI / 2)
        if crosshair > 0:
            var start := center + axis * crosshair
            draw_line(start, start + axis * 6, Color("131815a0"), 3)
            draw_line(start, start + axis * 6, Color("fff9e8ce"), 1.5)
        if pulse > 0:
            axis = axis.rotated(PI / 4)
            draw_line(center + axis * 7, center + axis * 13, Style.GOLD, 2, true)
    if not show_group or shots == 0:
        return
    var start := Vector2(20, 70)
    var offset := 118.0 if points.size() else 16.0
    draw_rect(Rect2(start, Vector2(offset + 268, 112)), Color("101516e8"))
    if points.size():
        var bull := start + Vector2(57, 56)
        for r in range(1, 6):
            draw_arc(bull, 7.8 * r, 0, TAU, 52, Style.LINE, 1, true)
        for i in points.size():
            draw_circle(bull + points[i] * 86, 2.5, Style.GOLD if i >= points.size() - newest else Style.SUBTLE, true, -1, true)
    _text(start + Vector2(offset, 30), last, 18, Style.GOLD)
    var count := "%d / %d shots on target" % [hits, shots]
    _text(start + Vector2(offset, 59), count, 18)
    var summary := "T    Clear results"
    if points.size():
        summary = "%d impacts    ·    %.1f cm group" % [points.size(), diameter()]
    _text(start + Vector2(offset, 89), summary, 16, Style.SUBTLE)
