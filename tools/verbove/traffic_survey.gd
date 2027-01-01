extends RefCounted
## Offsets along the surveyed street centrelines, in metres. A positive offset
## across the street is on the right when travelling towards increasing s.
const Land=preload("res://scripts/verbove/land.gd")
const Roads=Land.Roads
const Plan=Land.Plan
const PAVED=["ChumakWay","QuarryRoad","DairyRoad"]
var land:=Land.new()
var lengths:Dictionary={}
var junctions:Dictionary={}

func _init() -> void:
    for id:String in Plan.STREETS:
        var path:=Roads.path(id)
        var ss:=PackedFloat64Array([0.])
        for i in range(1,path.size()):
            ss.append(ss[-1]+path[i-1].distance_to(path[i]))
        lengths[id]=ss
    for id:String in PAVED:
        var nodes:=PackedFloat64Array()
        # True street mouths only. Do not break the centre stripe at every
        # terrain sample, pedestrian path or private driveway.
        for other:String in Plan.STREETS:
            if id==other or Plan.STREETS[other].kind==2:continue
            var path:=Roads.path(other)
            for point:Vector2 in [path[0],path[-1]]:
                var s:=chain(id,point)
                if pos(id,s).distance_to(point)<.1 and not nodes.has(s):nodes.append(s)
        nodes.sort()
        junctions[id]=nodes

func half(id:String) -> float:
    return Plan.STREETS[id].width*.5

func length_of(id:String) -> float:
    return lengths[id][-1]

func chain(id:String,near:Vector2) -> float:
    var path:=Roads.path(id)
    var ss:PackedFloat64Array=lengths[id]
    var best:=INF
    var result:=0.
    for i in range(1,path.size()):
        var nearest:=Geometry2D.get_closest_point_to_segment(near,path[i-1],path[i])
        var distance:=near.distance_squared_to(nearest)
        if distance>=best:continue
        best=distance
        result=ss[i-1]+nearest.distance_to(path[i-1])
    return result

func pos(id:String,s:float) -> Vector2:
    var path:=Roads.path(id)
    var ss:PackedFloat64Array=lengths[id]
    var i:=clampi(ss.bsearch(s),1,ss.size()-1)
    return path[i-1].lerp(path[i],clampf(inverse_lerp(ss[i-1],ss[i],s),0.,1.))

func tangent(id:String,s:float,reach:=1.8) -> Vector2:
    return pos(id,s-reach).direction_to(pos(id,s+reach))

func offset(id:String,s:float,right:float) -> Vector2:
    return pos(id,s)-tangent(id,s).orthogonal()*right

func facing(dir:Vector2) -> float:
    return atan2(dir.x,dir.y)

func access(p:Vector2,margin:float) -> bool:
    for r in Roads.ACCESS:
        var a:=Vector2(r[0],r[1])
        var b:=Vector2(r[2],r[3])
        if Geometry2D.get_closest_point_to_segment(p,a,b).distance_to(p)<r[4]+margin:return true
    return Roads.Fields.access_reserved(p,margin) or Roads.lot_at(p,margin) in [0,2]
