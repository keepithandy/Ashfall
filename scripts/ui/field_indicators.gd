extends Control
## Compact field readings in the order health, food, water, stamina, load, battery.
const STEP := 40
const WHITE := Color("#f2f3eb")
const AMBER := Color("#ffc268")
const RED := Color("#ff7963")
const ICONS := [
    [0,6, 0,3, 3,0, 6,0, 10,4, 14,0, 17,0, 20,3, 20,6, 18,10, 10,18, 2,10],
    [1,16, 2,11, 6,6, 13,3, 17,4, 19,8, 18,12, 14,16, 7,18, 3,18],
    [10,0, 16,9, 17,13, 15,17, 12,19, 8,19, 5,17, 3,13, 4,9],
    [11,0, 18,0, 12,8, 18,8, 5,21, 8,12, 2,12],
    [2,19, 2,8, 4,4, 7,3, 7,0, 13,0, 13,3, 16,4, 18,8, 18,19],
    [1,5, 18,5, 18,8, 21,8, 21,13, 18,13, 18,16, 1,16]
]
var readings := PackedInt32Array()
var lit := false

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    offset_left = -STEP * ICONS.size() - 16
    offset_right = -16
    offset_top = -55
    offset_bottom = -16

func update_values(values: PackedInt32Array, light_on: bool) -> void:
    if values != readings or lit != light_on:
        readings = values
        lit = light_on
        queue_redraw()

func _draw() -> void:
    for i in readings.size():
        var value := clampi(readings[i],0,100)
        var remaining := 100-value if i==4 else value
        var ink := RED if remaining<=10 else (AMBER if remaining<=25 else WHITE)
        if i==5 and lit and remaining>25:
            ink = Color("#ffde92")
        var points := PackedVector2Array()
        for j in range(0,ICONS[i].size(),2):
            points.append(Vector2(ICONS[i][j],ICONS[i][j+1]))
        points.append(points[0])
        draw_set_transform(Vector2(i*STEP+10,4))
        draw_polyline(points,Color(0,0,0,0.8),4.5,true)
        draw_colored_polygon(points.slice(0,-1),Color(0,0,0,0.46))
        draw_polyline(points,ink,2,true)
        if i==1:
            for x in [6,10,14]:
                draw_line(Vector2(x,12),Vector2(x+2,9),ink,1.6,true)
        elif i==4:
            draw_line(Vector2(5,12),Vector2(15,12),ink,2,true)
        elif i==5 and lit:
            draw_rect(Rect2(4,8,11,5),ink)
        draw_rect(Rect2(-5,26,30,5),Color(0,0,0,0.78))
        draw_rect(Rect2(-4,27,28*value/100.0,3),ink)
