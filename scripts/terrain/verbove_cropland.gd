@tool
extends RefCounted
## One polygonal farm survey for vegetation, surfaces, footsteps and the map.
## Indexing by 24 m cells avoids an all-fields search for every blade of grass.
const Source=preload("res://scripts/terrain/verbove_fields.gd")
const STEP:=24.
const COLLAR:=7.
const ENTRY_DEPTH:=6.25
const ENTRY_HALF_WIDTH:=2.25
static var farms:Array[Dictionary]=[]
static var _tiles:Dictionary={}

static func _cell(p:Vector2) -> Vector2i:
    return Vector2i((p/STEP).floor())

static func initialize() -> void:
    if not farms.is_empty():return
    for row:Dictionary in Source.PARCELS:
        var field:=row.duplicate()
        var polygon:=PackedVector2Array(row.outline)
        var rect:=Rect2(polygon[0],Vector2.ZERO)
        var edge:=PackedVector2Array(polygon)
        edge.append(polygon[0])
        var length:=0.
        var twice_area:=0.
        for i in polygon.size():
            rect=rect.expand(polygon[i])
            length+=edge[i].distance_to(edge[i+1])
            twice_area+=edge[i].cross(edge[i+1])
        field.number=farms.size()+1
        field.hectares=absf(twice_area)*.00005
        field.polygon=polygon
        field.boundary=edge
        field.bounds=rect
        field.length=length
        field.axis=Vector2.from_angle(row.angle)
        field.tracks=[]
        for line:Array in row.runs:field.tracks.append(PackedVector2Array(line))
        farms.append(field)
        # A gateway is a passage from the road, through the hedge, into the field.
        # Some approaches are longer than the collar used for crop lookups.
        var start:Vector2=field.approach
        var opening:Vector2=field.gate
        field.entry_end=opening+start.direction_to(opening)*ENTRY_DEPTH
        var box:=rect.expand(start).expand(field.entry_end).grow(COLLAR)
        var lo:=_cell(box.position)
        var hi:=_cell(box.end)
        for y in range(lo.y,hi.y+1):
            for x in range(lo.x,hi.x+1):
                var key:=Vector2i(x,y)
                if not _tiles.has(key): _tiles[key]=[]
                _tiles[key].append(field)

static func distance_to_edge(field:Dictionary,p:Vector2,limit:=1000.) -> float:
    var radius:=limit*limit
    var edge: PackedVector2Array=field.boundary
    for i in range(1,edge.size()):
        var a:=edge[i-1]
        var b:=edge[i]
        if p.x>maxf(a.x,b.x)+limit or p.x<minf(a.x,b.x)-limit or p.y>maxf(a.y,b.y)+limit or p.y<minf(a.y,b.y)-limit:
            continue
        radius=minf(radius,Geometry2D.get_closest_point_to_segment(p,a,b).distance_squared_to(p))
    return sqrt(radius)

static func owner_at(p:Vector2,margin:=0.) -> Dictionary:
    initialize()
    var near:Dictionary={}
    for field: Dictionary in _tiles.get(_cell(p),[]):
        var box:Rect2=field.bounds
        if not box.grow(maxf(margin,.003)).has_point(p): continue
        var inside:=Geometry2D.is_point_in_polygon(p,field.polygon)
        if inside:
            if margin>=0. or distance_to_edge(field,p,-margin)>=-margin:
                return field
        elif margin>0. and distance_to_edge(field,p,margin)<margin:
            near=field
    return near

static func chart(p:Vector2) -> Vector4:
    var field:=owner_at(p,2.962)
    if field.is_empty():return Vector4.ZERO
    var diff:Vector2=p-field.origin
    var u:=diff.dot(field.axis)
    var v:=diff.dot(field.axis.orthogonal())
    # A continuous local coordinate keeps neighbouring vertices on the same
    # curved furrow, even where the old headland bends into a taper.
    var row:float=v-(field.curve+field.turn*u)*u*u
    var inset:=distance_to_edge(field,p,5.2)
    if not Geometry2D.is_point_in_polygon(p,field.polygon):inset=-inset
    return Vector4(row,inset,u,field.angle)

static func rows(p:Vector2) -> Vector2:
    var q:=chart(p)
    return Vector2(q.x,q.y)

static func at_distance(points:PackedVector2Array,travel:float) -> Vector2:
    for i in range(1,points.size()):
        var a:=points[i-1]
        var b:=points[i]
        var length:=a.distance_to(b)
        if travel<=length:return a.lerp(b,clampf(travel/maxf(.001,length),0.,1.))
        travel-=length
    return points[-1]

static func on_margin(field:Dictionary,s:float,width:float) -> Vector2:
    var outline: PackedVector2Array=field.boundary
    var p:=at_distance(outline,s)
    var a:=at_distance(outline,fposmod(s-.75,field.length))
    var b:=at_distance(outline,fposmod(s+.75,field.length))
    var dir:=a.direction_to(b).orthogonal()
    if Geometry2D.is_point_in_polygon(p+dir*.23,field.polygon):dir=-dir
    return p+dir*width

# These two soft masks share the ground lattice. The wider one lets the
# earth shader recognise a farm turnoff. The narrower one flattens grain
# along the cart track without clearing the grassy strip between the ruts.
static func entrance_cover(p:Vector2) -> Vector2:
    initialize()
    var cover:=Vector2.ZERO
    for farm:Dictionary in _tiles.get(_cell(p),[]):
        var start:Vector2=farm.approach
        var end:Vector2=farm.entry_end
        var feet:=Geometry2D.get_closest_point_to_segment(p,start,end)
        var d:=p.distance_to(feet)
        if d>=5.2:continue
        var t:=start.distance_to(feet)
        var blend:=smoothstep(.4,3.3,t)*(1.-smoothstep(2.1,5.2,d))
        var trampled:=smoothstep(.45,2.75,t)*(1.-smoothstep(.84,2.77,d))
        trampled*=smoothstep(.0,3.68,feet.distance_to(end))
        cover=cover.max(Vector2(blend,trampled))
    return cover

static func access_reserved(p:Vector2,extra:=0.) -> bool:
    initialize()
    var radius:=ENTRY_HALF_WIDTH+extra
    for farm:Dictionary in _tiles.get(_cell(p),[]):
        var nearest:=Geometry2D.get_closest_point_to_segment(p,farm.approach,farm.entry_end)
        if nearest.distance_squared_to(p)<radius*radius:return true
    return false

static func in_gateway(field:Dictionary,p:Vector2,margin:=3.9) -> bool:
    return Geometry2D.get_closest_point_to_segment(p,field.gate,field.approach).distance_squared_to(p)<margin*margin
