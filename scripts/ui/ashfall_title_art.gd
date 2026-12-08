@tool
extends Control
## Purpose-built vector identity and a schematic of the actual Crossroads map.
## No font atlas, image import, world instantiation or external asset required.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const INK := Color(0.78,0.79,0.72)
const MUTED := Color(0.48,0.52,0.48)
const RUST := Color(0.76,0.39,0.25)
@export_enum("Wordmark","Survey") var artwork := 0

func _ready() -> void:
    resized.connect(queue_redraw)
    queue_redraw()

func _draw() -> void:
    if artwork==0:
        _wordmark()
    else:
        _survey()

func _wordmark() -> void:
    var scale_factor := minf(size.x/570.0,size.y/130.0)
    draw_set_transform(Vector2(0,(size.y-130.0*scale_factor)*0.5),0.0,Vector2.ONE*scale_factor)
    # Three cut steel plates form the studio's original north-arrow mark.
    draw_colored_polygon(PackedVector2Array([Vector2(0,22),Vector2(10,0),Vector2(20,22),Vector2(14,22),Vector2(10,12),Vector2(6,22)]),RUST)
    draw_line(Vector2(25,11),Vector2(40,11),RUST,1.5,true)
    draw_string(ThemeDB.fallback_font,Vector2(49,18),"N O R T H L I N E",HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK)
    # Individual angular strokes form the title, not a stock text label.
    var glyphs: Array = [
        [[Vector2(4,83),Vector2(27,1),Vector2(46,1),Vector2(69,83)],[Vector2(15,54),Vector2(58,54)]],
        [[Vector2(66,4),Vector2(12,4),Vector2(4,13),Vector2(4,35),Vector2(13,43),Vector2(57,43),Vector2(66,52),Vector2(66,73),Vector2(57,82),Vector2(3,82)]],
        [[Vector2(4,1),Vector2(4,83)],[Vector2(65,1),Vector2(65,83)],[Vector2(4,42),Vector2(65,42)]],
        [[Vector2(4,83),Vector2(4,4),Vector2(66,4)],[Vector2(4,43),Vector2(52,43)]],
        [[Vector2(4,83),Vector2(27,1),Vector2(46,1),Vector2(69,83)],[Vector2(15,54),Vector2(58,54)]],
        [[Vector2(4,1),Vector2(4,81),Vector2(65,81)]],
        [[Vector2(4,1),Vector2(4,81),Vector2(65,81)]]
    ]
    for index in range(glyphs.size()):
        for stroke in glyphs[index]:
            var points := PackedVector2Array()
            for point in stroke:
                points.append(Vector2(point)+Vector2(6+index*80,35))
            draw_polyline(points,INK,8.0,true)
    draw_line(Vector2(6,128),Vector2(560,128),Color(0.32,0.34,0.31),1.0,true)
    draw_line(Vector2(6,128),Vector2(88,128),RUST,3.0,true)
    draw_set_transform(Vector2.ZERO)

func _point(x: float,z: float) -> Vector2:
    return Vector2(280.0+x*1.12,347.0+z*1.12)

func _road(points: Array, color: Color, width: float) -> void:
    var route := PackedVector2Array()
    for point in points:
        if absf(point.y)<=206.0:
            route.append(_point(point.x,point.y))
    if route.size()>1:
        draw_polyline(route,color,width,true)

func _survey() -> void:
    var s := minf(size.x/560.0,size.y/720.0)
    draw_set_transform((size-Vector2(560,720)*s)*0.5,0.0,Vector2.ONE*s)
    var font := ThemeDB.fallback_font
    draw_rect(Rect2(24,30,512,660),Color(0.095,0.105,0.101))
    draw_rect(Rect2(24,30,512,660),Color(0.29,0.32,0.28),false,1.0)
    draw_string(font,Vector2(48,65),"CROSSROADS",HORIZONTAL_ALIGNMENT_LEFT,-1,25,INK)
    draw_string(font,Vector2(48,87),"SECTOR 01  /  FIELD SURVEY",HORIZONTAL_ALIGNMENT_LEFT,-1,12,MUTED)
    var frame := Rect2(48,110,464,477)
    draw_rect(frame,Color(0.070,0.080,0.077))
    for x in range(80,513,40):
        draw_line(Vector2(x,110),Vector2(x,587),Color(0.19,0.22,0.20),1)
    for y in range(120,588,40):
        draw_line(Vector2(48,y),Vector2(512,y),Color(0.19,0.22,0.20),1)
    _road(PROFILE.WEST_CART_TRACK,Color(0.42,0.45,0.38),2.0)
    _road(PROFILE.EAST_FARM_LANE,Color(0.42,0.45,0.38),2.0)
    _road(PROFILE.MAIN_ROAD,Color(0.60,0.58,0.49),7.0)
    _road(PROFILE.MAIN_ROAD,Color(0.12,0.14,0.12),2.0)
    for site in PROFILE.HOMES:
        var at := _point(float(site["x"]),float(site["z"]))
        var footprint := Rect2(at-Vector2(8,6),Vector2(16,12))
        draw_rect(footprint.grow(6),Color(0.27,0.30,0.25),false,1.0)
        draw_rect(footprint,Color(0.51,0.53,0.44))
    var arrival := _point(8.0,158.0)
    draw_arc(arrival,13,0,TAU,32,RUST,2.0,true)
    draw_circle(arrival,3.5,RUST)
    draw_line(arrival+Vector2(12,0),arrival+Vector2(71,0),RUST,1.0,true)
    draw_string(font,arrival+Vector2(75,4),"SOUTH ROAD",HORIZONTAL_ALIGNMENT_LEFT,-1,11,RUST)
    draw_line(Vector2(472,159),Vector2(472,127),INK,1.5,true)
    draw_colored_polygon(PackedVector2Array([Vector2(472,119),Vector2(467,130),Vector2(477,130)]),INK)
    draw_string(font,Vector2(467,115),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,12,INK)
    draw_line(Vector2(63,568),Vector2(119,568),INK,2.0,true)
    draw_line(Vector2(63,564),Vector2(63,572),INK,1.0)
    draw_line(Vector2(119,564),Vector2(119,572),INK,1.0)
    draw_string(font,Vector2(63,560),"50 m",HORIZONTAL_ALIGNMENT_LEFT,-1,10,INK)
    draw_line(Vector2(48,606),Vector2(512,606),Color(0.28,0.31,0.27),1)
    draw_rect(Rect2(48,625,12,9),Color(0.51,0.53,0.44))
    draw_string(font,Vector2(68,634),"Residence",HORIZONTAL_ALIGNMENT_LEFT,-1,12,INK)
    draw_line(Vector2(174,630),Vector2(195,630),Color(0.60,0.58,0.49),3)
    draw_string(font,Vector2(203,634),"Main road",HORIZONTAL_ALIGNMENT_LEFT,-1,12,INK)
    draw_circle(Vector2(327,630),4,RUST)
    draw_string(font,Vector2(338,634),"South Road arrival",HORIZONTAL_ALIGNMENT_LEFT,-1,12,INK)
    draw_string(font,Vector2(48,666),"SCHEMATIC  /  NOT A TACTICAL OVERLAY",HORIZONTAL_ALIGNMENT_LEFT,-1,11,MUTED)
    draw_set_transform(Vector2.ZERO)
