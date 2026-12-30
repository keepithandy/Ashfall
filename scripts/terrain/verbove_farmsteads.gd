extends RefCounted
## Verbove's outlying barns and sheds. Keep the occupied rectangle, its
## threshold and the worn approach together across terrain and scenery bakes.
## Angles are Y rotations in degrees, local +Z points out of the doorway.
const SITES:=[
    {"id":"LongStubble","title":"Long Stubble barn","field":9,"kind":"timber",
        "at":Vector2(-395.3,102.5),"angle":-55.8,"span":Vector2(15.8,9.4),"opening":3.76,"lane":Vector2(-412.427,120.542)},
    {"id":"SledWay","title":"Sled Way byre","field":13,"kind":"byre",
        "at":Vector2(-406.1,324.5),"angle":-123.9,"span":Vector2(18.3,8.4),"opening":3.24,"lane":Vector2(-417.819,316.652)},
    {"id":"HighRidge","title":"Orchard barn","field":17,"kind":"thatch",
        "at":Vector2(-44.2,-389.9),"angle":121.6,"span":Vector2(13.2,8.2),"opening":3.32,"lane":Vector2(-28.797,-405.101)},
    {"id":"Barley","title":"Hay barn","field":35,"kind":"hay",
        "at":Vector2(290.5,336.0),"angle":15.5,"span":Vector2(16.4,10.0),"opening":4.05,"lane":Vector2(291.699,347.816)},
    {"id":"Wagon","title":"Harness shed","field":7,"kind":"lean",
        "at":Vector2(-415.5,-138.7),"angle":-90.5,"span":Vector2(5.3,4.4),"opening":1.83,"lane":Vector2(-423.24,-138.324)},
    {"id":"Bee","title":"Bee shed","field":19,"kind":"gable",
        "at":Vector2(151.6,-440.4),"angle":7.0,"span":Vector2(4.8,3.8),"opening":1.46,"lane":Vector2(148.523,-422.324)},
    {"id":"LowerChalk","title":"Chalk shed","field":27,"kind":"stone",
        "at":Vector2(363.3,-107.6),"angle":-19.0,"span":Vector2(6.2,4.4),"opening":2.46,"lane":Vector2(362.967,-90.969)},
    {"id":"Birch","title":"Birch tool shed","field":40,"kind":"lean",
        "at":Vector2(-9.7,470.3),"angle":128.7,"span":Vector2(5.6,4.2),"opening":1.52,"lane":Vector2(-2.791,467.184)},
    {"id":"Rye","title":"Sickle shed","field":8,"kind":"gable",
        "at":Vector2(-304.6,-17.9),"angle":172.0,"span":Vector2(5.6,4.1),"opening":1.93,"lane":Vector2(-303.561,-39.805)},
    {"id":"Hops","title":"Hop store","field":23,"kind":"crib",
        "at":Vector2(-15.2,-238.6),"angle":46.7,"span":Vector2(5.8,4.7),"opening":2.18,"lane":Vector2(-8.888,-233.338)},
    {"id":"Milk","title":"Milk room","field":13,"kind":"stone",
        "at":Vector2(-401.1,308.5),"angle":-101.0,"span":Vector2(4.9,3.9),"opening":1.49,"lane":Vector2(-408.723,303.833)},
    {"id":"Pear","title":"Pear store","field":32,"kind":"crib",
        "at":Vector2(307.6,332.7),"angle":-7.4,"span":Vector2(4.9,3.9),"opening":2.45,"lane":Vector2(306.689,348.386)}]

static func barn(site:Dictionary) -> bool:
    return site.kind in ["timber","byre","thatch","hay"]

static func threshold(site:Dictionary) -> Vector2:
    return site.at+Vector2(0.,site.span.y*.5).rotated(-deg_to_rad(site.angle))

static func foundation(site:Dictionary,land) -> Transform3D:
    # Bed the stone plinth below the downhill edge, with the floor just above
    # the highest ground. Never flatten a road shoulder or a planted furrow.
    var half:Vector2=site.span*.5
    var face:=Basis(Vector3.UP,deg_to_rad(site.angle))
    var level:=-INF
    for i in range(-ceili(half.x),ceili(half.x)+1):
        for j in range(-ceili(half.y),ceili(half.y)+1):
            var local:=Vector3(clampf(i,-half.x,half.x),0.,clampf(j,-half.y,half.y))
            var p:=face*local
            level=maxf(level,land.ground(site.at.x+p.x,site.at.y+p.z))
    return Transform3D(face,Vector3(site.at.x,level+.056,site.at.y))

# Cached spatial bins keep the footprint check local even at a half-million
# grass samples. The margin covers the crown radius and the largest deadwood.
const CELL:=32.
static var _bins:Dictionary={}

static func nearby(p:Vector2) -> Array:
    if _bins.is_empty():
        for s:Dictionary in SITES:
            var reach:float=s.span.length()*.5+5.
            var rect:=Rect2(s.at-Vector2.ONE*reach,Vector2.ONE*reach*2.).expand(s.lane).grow(4.)
            var lo:=Vector2i((rect.position/CELL).floor())
            var hi:=Vector2i((rect.end/CELL).floor())
            var item:=[s.at,s.span*.5,deg_to_rad(s.angle),threshold(s),s.lane,1.67 if barn(s) else .91]
            for x in range(lo.x,hi.x+1):
                for z in range(lo.y,hi.y+1):
                    var key:=Vector2i(x,z)
                    if not _bins.has(key):_bins[key]=[]
                    _bins[key].append(item)
    return _bins.get(Vector2i((p/CELL).floor()),[])

static func reserved(p:Vector2,margin:=0.) -> bool:
    for item:Array in nearby(p):
        var q:Vector2=(p-item[0]).rotated(item[2]).abs()-item[1]
        if maxf(q.x,q.y)<margin:return true
        var closest:=Geometry2D.get_closest_point_to_segment(p,item[3],item[4])
        if closest.distance_to(p)<item[5]+margin:return true
    return false

static func grass_limit(p:Vector2) -> float:
    var cap:=2.
    for item:Array in nearby(p):
        var q:Vector2=(p-item[0]).rotated(item[2]).abs()-item[1]
        var edge:=maxf(q.x,q.y)
        if edge<1.1:cap=minf(cap,lerpf(-1.82,.947,smoothstep(.23,1.1,edge)))
        var d:=Geometry2D.get_closest_point_to_segment(p,item[3],item[4]).distance_to(p)
        if d<item[5]+1.1:
            var lean:=smoothstep(item[5]*.61,item[5]+1.1,d)
            cap=minf(cap,lerpf(.156,.838,lean))
    return cap
