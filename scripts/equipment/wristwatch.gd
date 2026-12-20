@tool
extends Node3D
## Standalone watch. The host supplies game minutes; never reads real-world time.
@export_range(0,1439,1) var minutes_of_day: int = 1427:
    set(value):
        minutes_of_day = posmod(value,1440)
        if is_node_ready():
            _refresh()
@export var backlight := false:
    set(value):
        backlight = value
        if is_node_ready():
            _refresh()

func _ready() -> void:
    _refresh()

func _refresh() -> void:
    var digits := $Digits as Label3D
    digits.text = "%02d:%02d" % [floori(minutes_of_day/60.0),minutes_of_day%60]
    digits.modulate = Color("#c8efad") if backlight else Color("#20291c")
    digits.no_depth_test = false
    digits.shaded = not backlight
