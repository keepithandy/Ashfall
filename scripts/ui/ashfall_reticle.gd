extends Control
## Shared between the field and the settings sample. Drawn in canvas units so
## the mark stays sharp at reduced 3D resolutions.
const SHAPES := ["Off","Dot","Cross","Ring"]
const COLORS := ["Ivory","White","Amber","Cyan","Lime","Pink"]
const PALETTE := [Color("#ebe3cc"),Color.WHITE,Color("#ffbc45"),
    Color("#57ebff"),Color("#afff65"),Color("#ff87d3")]
var shape := 0
var tint := Color.WHITE
var radius := 6.0

func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    custom_minimum_size = Vector2(40,40)

func configure(style: int,color_index: int,factor: float,opacity: float) -> void:
    shape = style
    tint = PALETTE[color_index]
    radius = 6.0*factor
    self_modulate.a = opacity
    queue_redraw()

func _draw() -> void:
    var center := (size*0.5).round()
    for outline in [true,false]:
        var ink := Color.BLACK if outline else tint
        var width := maxf(1.5,radius/4.0)+(2.0 if outline else 0.0)
        match shape:
            1:
                draw_circle(center,radius*0.45+(1.2 if outline else 0.0),ink,true,-1.0,true)
            2:
                for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
                    draw_line(center+direction*radius*0.32,center+direction*radius,ink,width,true)
            3:
                draw_arc(center,radius,0.0,TAU,48,ink,width,true)
