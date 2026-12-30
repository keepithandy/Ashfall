extends Control
## Native draw primitives keep the instruments sharp at any game UI scale.
const GOLD := Color("e6bd82")
const FAINT := Color("667678")
const GREEN := Color("93c7b3")
var mode := ""
var samples: Array[float] = []
var bins: Array = []
var clip_text := ""
var photo: ImageTexture
var split := .36
var dragging := false
var tag := ""
signal moved

func _init(kind: String) -> void:
    mode = kind
    mouse_filter = MOUSE_FILTER_IGNORE

func measure(image: Image) -> void:
    bins.clear()
    for channel in 4:
        var counts := PackedFloat32Array()
        counts.resize(96)
        bins.append(counts)
    var blacks := 0
    var whites := 0
    var total := 0
    var step := maxi(1,image.get_width()/230)
    for y in range(0,image.get_height(),step):
        for x in range(0,image.get_width(),step):
            var pixel := image.get_pixel(x,y)
            var lum := pixel.get_luminance()
            if lum<=.022: blacks += 1
            if maxf(maxf(pixel.r,pixel.g),pixel.b)>=.985: whites += 1
            total += 1
            for ch in 4:
                var v: float = lum if ch==3 else pixel[ch]
                bins[ch][clampi(int(v*96),0,95)] += 1.
    clip_text = "Black  %.2f%%       White  %.2f%%" % [100.*blacks/total,100.*whites/total]
    queue_redraw()

func drag(event: InputEvent) -> bool:
    if not visible: return false
    if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
        if not event.pressed and dragging:
            dragging = false
            return true
        if event.pressed and absf(event.position.x-size.x*split)<16.:
            dragging = true
            return true
    if event is InputEventMouseMotion and dragging:
        split = clampf(event.position.x/size.x,.035,.965)
        moved.emit()
        queue_redraw()
        return true
    return false

func _draw() -> void:
    var c := size*.5
    match mode:
        "aperture":
            for i in 6:
                var a := TAU*i/6.
                var p := PackedVector2Array()
                for v in [Vector2(-6.8,-13.5),Vector2(6.2,-13.5),Vector2(1.4,-5.1),Vector2(-11.6,-5.1)]:
                    p.append(c+v.rotated(a))
                draw_colored_polygon(p,GOLD)
            for i in 6:
                var a := TAU*i/6.
                draw_line(c+Vector2(2.8,-4.8).rotated(a),c+Vector2(8.,-14.).rotated(a),Color("121a1d"),1.5,true)
        "scope":
            draw_rect(Rect2(Vector2.ZERO,size),Color("0d1417"))
            for i in 5:
                draw_line(Vector2(size.x*i/4.,0),Vector2(size.x*i/4.,size.y),Color("273235"))
            if bins.is_empty(): return
            for k in [3,0,1,2]:
                var limit := maxf(Array(bins[k]).max(),1.)
                var points := PackedVector2Array()
                for i in 96:
                    var y := size.y-2.-sqrt(bins[k][i]/limit)*(size.y-6.)
                    points.append(Vector2(size.x*i/95.,y))
                var tint: Color = [Color("f0836f"),Color("90cc86"),Color("7cadf6"),Color("d4dfdc")][k]
                if k==3:
                    var fill := points.duplicate()
                    fill.append(size)
                    fill.append(Vector2(0,size.y))
                    draw_colored_polygon(fill,Color(tint,.14))
                draw_polyline(points,tint,1.25,true)
        "graph":
            var chart := PackedVector2Array()
            var peak := 33.3
            if samples.size()>1: peak=maxf(peak,minf(samples.max(),70.))
            var line := size.y-16.67/peak*size.y
            draw_line(Vector2(0,line),Vector2(size.x,line),Color(FAINT,.6))
            for i in samples.size():
                chart.append(Vector2(size.x*(1.-(samples.size()-1-i)/150.),size.y-clampf(samples[i]/peak,0.,1.)*size.y))
            if chart.size()>1: draw_polyline(chart,GREEN,1.35,true)
        "wipe":
            if photo==null: return
            var x := size.x*split
            draw_texture_rect_region(photo,Rect2(0,0,x,size.y),Rect2(0,0,photo.get_width()*split,photo.get_height()))
            draw_line(Vector2(x,0),Vector2(x,size.y),GOLD,2.)
            draw_circle(Vector2(x,c.y),14.,Color("192224"),true,-1.,true)
            draw_circle(Vector2(x,c.y),14.,GOLD,false,1.5,true)
            for sign_x in [-1.,1.]:
                draw_colored_polygon(PackedVector2Array([Vector2(x+sign_x*3,c.y-4.),Vector2(x+sign_x*8,c.y),Vector2(x+sign_x*3,c.y+4.)]),GOLD)
            var font := get_theme_default_font()
            var tw := font.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+24.
            var left := maxf(4.,x-tw-12.)
            draw_rect(Rect2(left,c.y+26,tw,27),Color("111a1df2"))
            draw_string(font,Vector2(left+12,c.y+45),tag,HORIZONTAL_ALIGNMENT_LEFT,-1,15,GOLD)
        "guides":
            for f in [1./3.,2./3.]:
                draw_line(Vector2(size.x*f,0),Vector2(size.x*f,size.y),Color(1,1,1,.35))
                draw_line(Vector2(0,size.y*f),Vector2(size.x,size.y*f),Color(1,1,1,.35))
            draw_circle(c,6,Color(1,1,1,.75),false,1.,true)
            draw_rect(Rect2(size*.05,size*.9),Color(1,1,1,.25),false,1.)
