@tool
extends Control
## Approved rural-horror concept: separate title mask, vector studio mark and painted stripe.
const TITLE := preload("res://assets/ui/intro_ashfall_wordmark.png")
const INK := Color(0.83,0.80,0.70)
const RUST := Color(0.76,0.39,0.25)

func _ready() -> void:
    resized.connect(queue_redraw)
    queue_redraw()

func _draw() -> void:
    var scale_factor := minf(size.x/570.0,size.y/172.0)
    if scale_factor<=0.0:
        return
    draw_set_transform(Vector2(0,(size.y-172.0*scale_factor)*0.5),0.0,Vector2.ONE*scale_factor)
    draw_colored_polygon(PackedVector2Array([Vector2(0,22),Vector2(10,0),Vector2(20,22),Vector2(14,22),Vector2(10,12),Vector2(6,22)]),RUST)
    draw_line(Vector2(28,11),Vector2(43,11),RUST,1.5,true)
    draw_string(ThemeDB.fallback_font,Vector2(53,18),"N O R T H L I N E",HORIZONTAL_ALIGNMENT_LEFT,-1,15,INK)
    draw_texture_rect(TITLE,Rect2(0,30,550,130.625),false)
    draw_rect(Rect2(0,165,525,3),RUST)
    for i in range(3):
        var x := 530.0+float(i)*11.0
        draw_colored_polygon(PackedVector2Array([Vector2(x,168),Vector2(x+7,162),Vector2(x+12,162),Vector2(x+5,168)]),RUST)
    draw_set_transform(Vector2.ZERO)
