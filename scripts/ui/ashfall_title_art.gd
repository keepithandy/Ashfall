@tool
extends Control
## Original condensed, heavy-cut title lettering and Northline identity.
## No font atlas, image import, world instantiation or external asset required.
const INK := Color(0.78,0.79,0.72)
const RUST := Color(0.76,0.39,0.25)

func _ready() -> void:
    resized.connect(queue_redraw)
    queue_redraw()

func _draw() -> void:
    _wordmark()

func _wordmark() -> void:
    var scale_factor := minf(size.x/570.0,size.y/130.0)
    draw_set_transform(Vector2(0,(size.y-130.0*scale_factor)*0.5),0.0,Vector2.ONE*scale_factor)
    # Three cut steel plates form the studio's original north-arrow mark.
    draw_colored_polygon(PackedVector2Array([Vector2(0,22),Vector2(10,0),Vector2(20,22),Vector2(14,22),Vector2(10,12),Vector2(6,22)]),RUST)
    draw_line(Vector2(25,11),Vector2(40,11),RUST,1.5,true)
    draw_string(ThemeDB.fallback_font,Vector2(49,18),"N O R T H L I N E",HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK)
    # Custom solid condensed glyphs, with a cut-steel silhouette and broad stems.
    var glyphs: Array = [
        [[Vector2(0,84),Vector2(24,0),Vector2(32,0),Vector2(31,23),Vector2(15,84)],[Vector2(31,0),Vector2(39,0),Vector2(63,84),Vector2(47,84),Vector2(31,23)],[Vector2(18,53),Vector2(45,53),Vector2(49,65),Vector2(14,65)]],
        [[Vector2(61,0),Vector2(61,20),Vector2(50,20),Vector2(47,12),Vector2(18,12),Vector2(13,18),Vector2(13,29),Vector2(19,35),Vector2(48,38),Vector2(61,49),Vector2(61,69),Vector2(51,84),Vector2(0,84),Vector2(0,63),Vector2(11,63),Vector2(15,72),Vector2(43,72),Vector2(48,66),Vector2(48,55),Vector2(42,49),Vector2(13,46),Vector2(0,34),Vector2(0,15),Vector2(11,0)]],
        [[Vector2(0,0),Vector2(16,0),Vector2(16,35),Vector2(47,35),Vector2(47,0),Vector2(63,0),Vector2(63,84),Vector2(47,84),Vector2(47,48),Vector2(16,48),Vector2(16,84),Vector2(0,84)]],
        [[Vector2(0,0),Vector2(62,0),Vector2(62,15),Vector2(16,15),Vector2(16,35),Vector2(49,35),Vector2(49,48),Vector2(16,48),Vector2(16,84),Vector2(0,84)]],
        [[Vector2(0,84),Vector2(24,0),Vector2(32,0),Vector2(31,23),Vector2(15,84)],[Vector2(31,0),Vector2(39,0),Vector2(63,84),Vector2(47,84),Vector2(31,23)],[Vector2(18,53),Vector2(45,53),Vector2(49,65),Vector2(14,65)]],
        [[Vector2(0,0),Vector2(16,0),Vector2(16,69),Vector2(63,69),Vector2(63,84),Vector2(0,84)]],
        [[Vector2(0,0),Vector2(16,0),Vector2(16,69),Vector2(63,69),Vector2(63,84),Vector2(0,84)]],
    ]
    for index in range(glyphs.size()):
        for polygon in glyphs[index]:
            var points := PackedVector2Array()
            for point in polygon:
                points.append(Vector2(point)+Vector2(6+index*80,35))
            draw_colored_polygon(points,INK)
    draw_line(Vector2(6,128),Vector2(560,128),Color(0.32,0.34,0.31),1.0,true)
    draw_line(Vector2(6,128),Vector2(88,128),RUST,3.0,true)
    draw_set_transform(Vector2.ZERO)
