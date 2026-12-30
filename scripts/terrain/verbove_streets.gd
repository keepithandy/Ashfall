@tool
extends RefCounted
## We index the same street sections used by the road-surface bake, field
## map, patrols, field signs, vegetation and terrain footsteps.
const Plan = preload("res://scripts/terrain/verbove_plan.gd")
const INDEX_STEP := 24.0
const Fields = preload("res://scripts/terrain/verbove_cropland.gd")
# Connected apron centrelines. Width here is a radius in metres.
const ACCESS := [
    [78,-17,94,-22,2.6],[87,-23,87,-35,1.3],[87,-35,115,-36,1.1],
    [85,-21,89,-3,1.4],[89,-3,99,4,1.4],[77,5,78,-17,1.4],
    [101,24,117,24,3.2],[109,24,108,36,3.4],[125,16,121,2,2.1],
    [134,-44,124,-33,1.6],[126,-33,125,-15,1.1],
    [-311,-130,-311,-119,3.45],[-311,-125,-320,-119,3.4],
    [317,212,325,211,4.2],[332,208,324,209,3.45],
    [56,91,40,90,3.4],[45,90,53,101,1.45],
    [-7,-187,-8,-176,2.6],[244,-260,242,-282,2.08],
    [-358,-180,-344,-193,3.3],[-200,317,-189,329,3.8],
    [-1,181,8,181,1.84],[-1,169,6,169,1.36],
    [373,-242,408,-290,1.35]]
const GROUND := ["asphalt","gravel","gravel","asphalt"]
static var _index := {}
static var _paths := {}
static var _junctions := {}
static var _spatial := {}
static var _civic := []
static var _reaches := PackedFloat32Array()

static func _reserve(center: Vector2,size: Vector2,yaw: float,kind: int,detail: int=0) -> void:
    var axis := Vector2.from_angle(yaw)
    var r := size.length()+7.0
    var lo := Vector2i(((center-Vector2.ONE*r)/INDEX_STEP).floor())
    var hi := Vector2i(((center+Vector2.ONE*r)/INDEX_STEP).floor())
    var box := [center,axis,Vector2(-axis.y,axis.x),size,kind,detail]
    if kind==1: _civic.append(box)
    for z in range(lo.y,hi.y+1):
        for x in range(lo.x,hi.x+1):
            var key := Vector2i(x,z)
            if not _spatial.has(key): _spatial[key]=[]
            _spatial[key].append(box)

static func _passage(a: Vector2,b: Vector2,w: float) -> void:
    _reserve((a+b)*.5,Vector2(a.distance_to(b)*.5+.6,w),(b-a).angle(),2)

static func initialize() -> void:
    if not _index.is_empty():
        return
    for plot: Dictionary in Plan.BUILD_PLOTS:
        var d: Vector2 = plot.road-plot.at
        _reserve(plot.at,Vector2(9.32,6.8),d.angle(),0)
        _passage(plot.at,plot.road,1.55)
    for name: String in Plan.PLACES:
        var size: Vector3 = Plan.CIVIC[name]
        _reserve(Plan.PLACES[name],Vector2(size.x+1.1,size.y+1.1),-size.z,1)
    for r: Array in ACCESS:
        _passage(Vector2(r[0],r[1]),Vector2(r[2],r[3]),r[4])
    Fields.initialize()
    for f:Dictionary in Fields.farms:
        _passage(f.approach,f.gate,1.648)
    _reserve(Vector2(103,-19),Vector2(31,21),-.03,1)
    _reserve(Vector2(93,17),Vector2(31,12),0,1)
    _reserve(Vector2(11,173),Vector2(11,18),0,1)
    _reserve(Vector2(406,-288),Vector2(21,21),0,1)
    for pt: Vector2 in Plan.RIVER:
        _reaches.append(pt.y)
    for id: String in Plan.STREETS:
        var row: Dictionary = Plan.STREETS[id]
        var pts: Array = row.path
        for endpoint: Vector2 in [pts[0],pts[-1]]:
            _junctions[endpoint] = true
        var path := PackedVector2Array(pts)
        _paths[id] = path
        for i in range(1,path.size()):
            var a := path[i-1]
            var b := path[i]
            var width: float = row.width*.5
            var span := b-a
            var record := [a,span,1.0/span.length_squared(),width,row.kind,id]
            var lo := Vector2i(((a.min(b)-Vector2.ONE*(width+10.0))/INDEX_STEP).floor())
            var hi := Vector2i(((a.max(b)+Vector2.ONE*(width+10.0))/INDEX_STEP).floor())
            for z in range(lo.y,hi.y+1):
                for x in range(lo.x,hi.x+1):
                    var key := Vector2i(x,z)
                    if not _index.has(key):
                        _index[key]=[]
                    _index[key].append(record)

static func path(id: String) -> PackedVector2Array:
    initialize()
    return _paths[id]

static func nearby(p: Vector2) -> Array:
    initialize()
    return _index.get(Vector2i((p/INDEX_STEP).floor()),[])

static func edge(p: Vector2,r: Array) -> float:
    var d: Vector2 = p-r[0]
    return (d-r[1]*clampf(d.dot(r[1])*r[2],0.,1.)).length()-r[3]

static func reserved(p: Vector2,margin: float=0.0) -> bool:
    for r: Array in nearby(p):
        if edge(p,r)<margin+(.89 if r[4] in [0,3] else .17):
            return true
    return false

static func surface(p: Vector2) -> String:
    var material := ""
    for r: Array in nearby(p):
        var d := edge(p,r)
        if r[4] in [0,3]:
            if d<=0:
                return "asphalt"
            if d<.89:
                material = "gravel"
        elif d<=0:
            material = GROUND[r[4]]
    return material

static func civic(p: Vector2,margin:=0.) -> bool:
    initialize()
    for box: Array in _civic:
        if contains(box,p,margin):
            return true
    return false

static func contains(box: Array,p: Vector2,margin: float) -> bool:
    var d: Vector2 = p-box[0]
    return absf(d.dot(box[1]))<box[3].x+margin and absf(d.dot(box[2]))<box[3].y+margin

static func lot_at(p: Vector2,margin: float=0.0) -> int:
    initialize()
    for box: Array in _spatial.get(Vector2i((p/INDEX_STEP).floor()),[]):
        if contains(box,p,margin):
            return box[4]
    return -1 if Fields.owner_at(p,margin).is_empty() else 3

static func rows(p: Vector2) -> Vector2:
    return Fields.rows(p)

static func junction(p: Vector2,margin: float) -> bool:
    initialize()
    for key: Vector2 in _junctions:
        if key.distance_squared_to(p)<margin*margin:
            return true
    return false

static func river_x(z: float) -> float:
    initialize()
    var i := clampi(_reaches.bsearch(z),1,_reaches.size()-1)
    return lerpf(Plan.RIVER[i-1].x,Plan.RIVER[i].x,inverse_lerp(_reaches[i-1],_reaches[i],z))

static func bridge(p: Vector2) -> Dictionary:
    for data: Dictionary in Plan.BRIDGES.values():
        if absf(p.x-data.at.x)<=data.span*.5 and absf(p.y-data.at.y)<=data.width*.5:
            return data
    return {}

static func road_x(id: String,z: float) -> float:
    var pts := path(id)
    for i in range(1,pts.size()):
        var a := pts[i-1]
        var b := pts[i]
        if z>=minf(a.y,b.y) and z<=maxf(a.y,b.y) and absf(a.y-b.y)>.0001:
            return lerpf(a.x,b.x,inverse_lerp(a.y,b.y,z))
    return pts[-1].x
