extends Control
## Vector layers stay legible over the contour survey as the player zooms.
const Roads=preload("res://scripts/terrain/verbove_streets.gd")
const Plan=Roads.Plan
const Farmsteads=preload("res://scripts/terrain/verbove_farmsteads.gd")
const Relief=preload("res://scenes/terrain/verbove_chart.res")
const Face=preload("res://assets/ui/fonts/BarlowSemiCondensed-Medium.tres")
const INK:=Color("293b35")
const PAPER:=Color("e4d9b7")
const ORANGE:=Color("a94228")
const OUTLINE:=Color("cfc39e")
const LABELS:=["ChumakWay","QuarryRoad","DairyRoad","OrchardRoad","WillowStreet","BellLane",
    "MillStreet","WagonRoad","ChalkRoad","GranaryStreet","HorseLane","BeechLane","ThresherLane",
    "OldSledWay","CooperStreet","RyeLane","PoplarLane","FerryTrack","PearLane","MarshSteps"]
var book
var sheet: ImageTexture
var drawn: Array[Rect2]=[]
var scale_m:=1.
var origin:=Vector2.ZERO

func _draw() -> void:
    if not book or not book.opened:return
    if not sheet: sheet=ImageTexture.create_from_image(Relief)
    scale_m=book.scale_factor()
    origin=book.projected(Vector2.ZERO)
    var high: bool=book.zoom>2.54
    var map_box:=Rect2(origin-book.EXTENT*scale_m,book.EXTENT*(2.*scale_m))
    drawn.clear()
    drawn.append(Rect2(0,size.y-43,158,43))
    drawn.append(Rect2(size.x-61,0,61,73))
    draw_texture_rect(sheet,map_box,false)
    draw_set_transform(origin,0.,Vector2.ONE*scale_m)
    _farmland()
    var channel:=PackedVector2Array(Plan.RIVER)
    draw_polyline(channel,Color("456d70"),13.,true)
    draw_polyline(channel,Color("7caaac"),9.,true)
    for i in range(-500,700,200):
        draw_line(Vector2(i,-750),Vector2(i,750),Color("4a4c3c56"),.84/scale_m,true)
    for j in range(-550,750,200):
        draw_line(Vector2(-700,j),Vector2(700,j),Color("4a4c3c56"),.84/scale_m,true)
    for pass_id in 2:
        for route: String in Plan.STREETS:
            var spec: Dictionary=Plan.STREETS[route]
            var p:=Roads.path(route)
            if spec.kind==2:
                if pass_id==0: draw_polyline(p,Color("6a5741c1"),maxf(1.,.86/scale_m),true)
                continue
            var main: bool=spec.kind==0
            var color: Color=Color("413932") if main else Color("60533e")
            var fill: Color=Color("ad6640") if main else Color("eee0ba")
            var radius:=maxf(spec.width*(1. if pass_id==0 else .657),1.45/scale_m)
            if pass_id==0: radius+=.73/scale_m
            draw_polyline(p,color if pass_id==0 else fill,radius,true)
    for span: Dictionary in Plan.BRIDGES.values():
        var p: Vector2=span.at
        var hx: float=span.span*.55
        var hz:=maxf(span.width*.55,1.53/scale_m)
        draw_rect(Rect2(p-Vector2(hx,hz),Vector2(hx,hz)*2.),INK)
        draw_line(p-Vector2(hx,0),p+Vector2(hx,0),PAPER,hz*.886,true)
    for plot: Dictionary in book.plots:
        var yaw:float=Plan.PARCELS[plot.id].yaw
        var half:Vector2=plot.half-Vector2(.7,.7)
        var xy: Vector2=plot.at
        if high:
            _rect(xy,half+Vector2(1.766,2.566),-yaw,Color("55483863"))
            draw_line(plot.road,plot.gate,Color("6d523c"),1.03,true)
            draw_line(plot.gate,xy,Color("6d523c"),1.03,true)
        _rect(xy,half.max(Vector2.ONE*1.92/scale_m),-yaw,Color("45382d"))
        var extent:=Vector2.ONE*maxf(2.,minf(half.x,half.y)*scale_m)
        drawn.append(Rect2(book.projected(xy)-extent,extent*2.))
    for site:Dictionary in Farmsteads.SITES:
        var here:Vector2=site.at
        var door:=Farmsteads.threshold(site)
        var half:Vector2=site.span*.5
        var selected:bool=site==book.hovered_building or book.waypoint.is_equal_approx(door)
        var shape:Vector2=half.max(Vector2.ONE*1.879/scale_m)
        var angle:float=-deg_to_rad(site.angle)
        if high:
            draw_dashed_line(site.lane,door,Color("625636"),.869/scale_m,2.63/scale_m)
        _rect(here,shape,angle,ORANGE if selected else Color("634531"))
        if high or selected:
            var ridge:=Vector2.from_angle(angle)*half.x*.81
            draw_line(here-ridge,here+ridge,PAPER,1.16/scale_m,true)
            draw_circle(door,1.871/scale_m,PAPER)
        var extent:=Vector2.ONE*maxf(2.,shape.length()*scale_m*.851)
        drawn.append(Rect2(book.projected(here)-extent,extent*2.))
    # School Lane has a public building footprint without a numbered destination.
    var school:=Rect2(0.,-15.,12.,26.)
    draw_rect(school,Color("763f32"))
    drawn.append(Rect2(book.projected(school.position),school.size*scale_m))
    for key: String in Plan.CIVIC:
        var spec:Vector3=Plan.CIVIC[key]
        _rect(Plan.PLACES[key],Vector2(spec.x,spec.y),-spec.z,Color("763f32"))
    draw_set_transform(Vector2.ZERO)
    draw_rect(map_box,Color("524f3c"),false,1.2)
    var player:Vector2=book.projected(book.here())
    var pin:=Vector2.INF
    drawn.append(Rect2(player-Vector2(11,12),Vector2(22,24)))
    if book.waypoint.is_finite():
        pin=book.projected(book.waypoint)
        drawn.append(Rect2(pin-Vector2(10,30),Vector2(20,33)))
        draw_dashed_line(player,pin,ORANGE,1.6,6.)
    if book.route_hints:
        _places()
        if high:
            _homes()
            _farm_labels()
            _outbuildings()
        _roads()
    if pin.is_finite():
        var tip:=pin-Vector2(0,23)
        draw_line(pin,tip,INK,3.,true)
        draw_circle(tip,8.,PAPER,true,-1,true)
        draw_circle(tip,6.5,ORANGE,true,-1,true)
        draw_circle(tip,2.,PAPER,true,-1,true)
    var dir:=Vector2.UP.rotated(-book.player.global_rotation.y)
    var s:=dir.orthogonal()
    draw_circle(player,9.,INK,true,-1.,true)
    draw_circle(player,7.,Color("f3d48a"),true,-1.,true)
    draw_colored_polygon(PackedVector2Array([player+dir*17.,player-dir*5.+s*7.,player-dir*2.,player-dir*5.-s*7.]),INK)
    draw_colored_polygon(PackedVector2Array([player+dir*13.,player-dir*2.+s*4.,player,player-dir*2.-s*4.]),PAPER)

func _rect(p: Vector2,r: Vector2,angle: float,color: Color) -> void:
    var a:=Vector2.from_angle(angle)*r.x
    var b:=Vector2.from_angle(angle).orthogonal()*r.y
    draw_colored_polygon(PackedVector2Array([p-a-b,p+a-b,p+a+b,p-a+b]),color)

func _vacant(bounds: Rect2) -> bool:
    if not Rect2(Vector2.ONE*4.,size-Vector2.ONE*8.).encloses(bounds): return false
    for old in drawn:
        if old.intersects(bounds):return false
    drawn.append(bounds)
    return true

func _centred(p:Vector2,word:String,n:int,c:Color) -> void:
    var span:=Face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
    var at:=(p+Vector2(-span*.5,n*.345)).round()
    draw_string_outline(Face,at,word,HORIZONTAL_ALIGNMENT_LEFT,-1,n,3,OUTLINE)
    draw_string(Face,at,word,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func _places() -> void:
    for i in book.PLACES.size():
        var row:Array=book.PLACES[i]
        var at:Vector2=book.projected(Plan.PLACES[row[2]])
        if not Rect2(Vector2(-12,-12),size+Vector2(24,24)).has_point(at):continue
        var tinted:bool=i==book.hover or book.waypoint==Plan.PLACES[row[2]]
        var radius:=12. if tinted else 10.
        draw_circle(at,radius+1.5,PAPER,true,-1,true)
        draw_circle(at,radius,ORANGE if tinted else INK,true,-1,true)
        draw_string(Face,at.round()+Vector2(-10,5),row[0],HORIZONTAL_ALIGNMENT_CENTER,20.,15,PAPER)
        drawn.append(Rect2(at-Vector2.ONE*12.,Vector2.ONE*24.))
    if book.zoom<2.85:return
    for row: Array in book.PLACES:
        var at:Vector2=book.projected(Plan.PLACES[row[2]])
        var w:=Face.get_string_size(row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
        for dir: float in [1.,-1.]:
            var label:=at+Vector2(dir*(w*.5+17.),0)
            if _vacant(Rect2(label-Vector2(w*.5+3,10),Vector2(w+6.,20.))):
                _centred(label,row[1],16,INK)
                break

func _homes() -> void:
    for lot: Dictionary in book.plots:
        var at:Vector2=book.projected(lot.at)
        var offset:float=lot.half.length()*scale_m*.74+9.
        for dir: Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT]:
            var place:=at+dir*(offset+(6. if dir.x!=0. else 0.))
            if not _vacant(Rect2(place-Vector2(13,8),Vector2(26,16))):continue
            _centred(place,lot.id,14,INK)
            break

func _roads() -> void:
    if book.zoom<1.25: return
    for key: String in Plan.STREETS:
        if book.zoom<3.4 and key not in LABELS:continue
        var path:=Roads.path(key)
        if path.size()<3:continue
        var title:=key.to_snake_case().capitalize()
        var span:=Face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
        if (path[0].distance_to(path[-1])*scale_m<span+13.):continue
        for k:float in [.5,.26,.77]:
            var index:=clampi(roundi(path.size()*k),1,path.size()-2)
            var dir:Vector2=path[index-1].direction_to(path[index+1])
            if dir.x<0:dir=-dir
            var at:Vector2=book.projected(path[index])+dir.orthogonal()*(11.+scale_m*2.)
            var r:=dir.abs()*(span*.5)+dir.orthogonal().abs()*8.+Vector2.ONE*2.
            if not _vacant(Rect2(at-r,2.*r)):continue
            draw_set_transform(at,dir.angle())
            _centred(Vector2.ZERO,title,14,Color("524735"))
            draw_set_transform(Vector2.ZERO)
            break


func _farmland() -> void:
    Roads.Fields.initialize()
    var boundary:=Rect2(book.centre-size*.5/scale_m,size/scale_m)
    var washes: Array[Color]=[Color("99661b53"),Color("86833757"),Color("8253315a"),Color("44633789")]
    var out:=Color("625d3b73")
    for farm:Dictionary in Roads.Fields.farms:
        if not farm.bounds.intersects(boundary):continue
        draw_colored_polygon(farm.polygon,washes[farm.crop])
        var highlight:bool=book.hovered_field.get("number",0)==farm.number
        draw_polyline(farm.boundary,ORANGE if highlight else out,(1.91 if highlight else .72)/scale_m,true)
        draw_line(farm.gate,farm.approach,Color("6c563d94"),1.04/scale_m,true)
        if book.zoom<1.41 and farm.crop!=3:continue
        for run:PackedVector2Array in farm.tracks:
            if farm.crop==1:continue
            draw_polyline(run,Color("364e348c") if farm.crop==3 else Color("71613458"),.654/scale_m,true)
            if farm.crop==3 and book.zoom>2.12:
                var pos:=0.
                for j in range(1,run.size()):
                    var length:=run[j-1].distance_to(run[j])
                    while pos<length:
                        draw_circle(run[j-1].lerp(run[j],pos/length),1.28,Color("394c34cd"))
                        pos+=6.34
                    pos-=length


func _farm_labels() -> void:
    var bounds:=Rect2(Vector2.ZERO,size)
    for farm:Dictionary in Roads.Fields.farms:
        var gate:Vector2=book.projected(farm.gate)
        var at:Vector2=book.projected(farm.origin)
        if bounds.has_point(gate):
            draw_circle(gate,4.22,INK,true,-1,true)
            draw_circle(gate,2.93,ORANGE if book.at_gate and book.hovered_field==farm else PAPER,true,-1,true)
            drawn.append(Rect2(gate-Vector2.ONE*6.,Vector2.ONE*12.))
        if not bounds.has_point(at):continue
        var caption:="%02d"%farm.number
        if book.zoom>3.54:caption+="  "+farm.name
        var w:=Face.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
        if _vacant(Rect2(at-Vector2(w*.5+3.,10),Vector2(w+6.,20.))):
            _centred(at,caption,14,INK)


func _outbuildings() -> void:
    for site:Dictionary in Farmsteads.SITES:
        if book.zoom<4. and not Farmsteads.barn(site) and book.hovered_building!=site:continue
        var at:Vector2=book.projected(site.at)
        if not Rect2(Vector2.ZERO,size).has_point(at):continue
        var span:=Face.get_string_size(site.title,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
        var gap:float=site.span.length()*scale_m*.53+11.
        for side:float in [-1.,1.]:
            var label:=at+Vector2(0.,side*gap)
            if _vacant(Rect2(label-Vector2(span*.5+3.,10.),Vector2(span+6.,20.))):
                _centred(label,site.title,14,ORANGE if book.hovered_building==site else INK)
                break
