extends SceneTree
## Bake the town furniture separately so plot, road and weather edits can be tested in isolation.
const Kit=preload("res://tools/verbove/green.gd")
const Roads=Kit.Land.Roads
const Traffic=preload("res://tools/verbove/traffic.gd")
const Plan=Kit.Plan
const SCENE="res://scenes/levels/verbove_streets.scn"
var traffic:=Traffic.new()
var land:=traffic.land
var palette:=Kit.palette()
var street:=Node3D.new()

func site(label: String,x: float,z: float,yaw:=0.) -> Kit:
    var root:=Node3D.new()
    root.name=label
    root.position=land.here(Vector2(x,z))
    root.rotation.y=yaw
    street.add_child(root,true)
    return Kit.new(root,palette)

func _initialize() -> void:
    street.name="EverydayWorld"
    site("LastBus",85.51,27.63,-.304).stop()
    site("Well",79.16,11.49,-.589).well()
    site("FruitStand",95.02,16.14,-1.56).stall()
    site("CabbageStand",95.02,11.73,-1.55).stall(true)
    site("MillStand",-311.,-115.,-1.006).stall(true)
    var seat:=site("RiverBench",81.86,-14.66,-1.859)
    seat.bench(Vector3.ZERO)
    seat.batch("Bench",86.)
    _streets()
    for node in street.find_children("*","",true,false): node.owner=street
    var packed:=PackedScene.new()
    var success:=traffic.failures==0 and packed.pack(street)==OK and ResourceSaver.save(packed,SCENE,ResourceSaver.FLAG_COMPRESS)==OK
    print("STREET WORKS ",street.get_child_count()," clusters, ",street.find_children("*","CollisionShape3D",true,false).size()," shapes, saved=",success)
    street.free()
    quit(0 if success else 1)

var poles: Array[Vector2]=[]
var bulbs:=0
var houses:=0
var gateways:=0

func _streets() -> void:
    site("Noticeboard",75.73,19.92,-.449).bulletin()
    site("WhiteCut",406.,-288.).chalk()
    for row in [[-1.,15.,1.18],[88.6,-18.11,-1.68],[90.,7.5,.29],[120.87,27.05,.165],[-315.,-131.,-2.6]]:
        var site_kit:=site("Bench",row[0],row[1],row[2])
        if Roads.reserved(Vector2(row[0],row[1]),1.5):
            site_kit.root.free()
            continue
        site_kit.bench(Vector3(0,.028,0),2.41,"wood" if row[1]<0 else "teal")
        site_kit.batch("Rest",83.)
    for row in [[73,8,73,17],[74,23,79,25],[65,8,70,8],[82,8,86,8],
        [89,23,92,23],[99,29,104,29],[114,29,122,29],[124,28,125,22],
        [80,-28,80,-34],[91,-39,104,-39],[75,-11,75,-6],[89,-6,100,-6],
        [-317,-131,-317,-125],[-317,-115,-318,-110],[304,202,318,202],
        [302,222,311,222],[335,217,349,217],[-222,305,-209,305],[-210,326,-199,326]]:
        _fence(Vector2(row[0],row[1]),Vector2(row[2],row[3]),row[0]>55 and row[0]<131)
    for i in Plan.BUILD_PLOTS.size():
        var plot: Dictionary=Plan.BUILD_PLOTS[i]
        var direction: Vector2=plot.at.direction_to(plot.road)
        var mark: Vector2=plot.at+direction*(Plan.HOMES[i].gate_v+.227)+direction.orthogonal()*1.588
        var kit:=site("Gate"+plot.id,mark.x,mark.y,atan2(direction.x,direction.y))
        kit.address(plot.id)
        houses+=1
    _gateway("ChumakWay",false,202.)
    _gateway("ChumakWay",true,201.)
    _gateway("QuarryRoad",true,335.)
    _gateway("DairyRoad",false,304.)
    for id: String in ["ChumakWay","QuarryRoad","DairyRoad","WillowStreet","GranaryStreet",
            "BellLane","MillStreet","LindenRow","KilnLane","StationYard","LimeLane","OrchardRoad",
            "LowerBank","UpperWell","ElmRoad","AlderStreet","BarleyRoad","CooperStreet"]:
        _wire(id)
    traffic.dress(street)
    print("LAYOUT ",houses," gate plates, ",gateways," gateways, ",poles.size()-gateways," line posts, ",bulbs," lamps")

func _fence(a: Vector2,b: Vector2,low: bool) -> void:
    var start:=a
    var end:=b
    for i in range(0,11):
        var pt:=a.lerp(b,i*.1)
        if Roads.reserved(pt,.68):
            if i>0 and i<10: return
            if i==0: start=a.lerp(b,.10)
            else: end=a.lerp(b,.90)
    var centre:=(start+end)*.5
    var kit:=site("Verge",centre.x,centre.y,-(end-start).angle())
    kit.split_rail(start.distance_to(end),"trim" if low else "wood",low)

func _gateway(name: String,backwards: bool,length: float) -> void:
    var path:=Roads.path(name).duplicate()
    if backwards: path.reverse()
    var w: float=Plan.STREETS[name].width*.5
    var at:=0.
    for i in range(1,path.size()):
        at+=path[i-1].distance_to(path[i])
        if at<length: continue
        var direction:=path[i-1].direction_to(path[i])
        var p:=path[i]-direction.orthogonal()*(w+2.57)
        if Roads.reserved(p,1.01) or Roads.lot_at(p,1.5) in [0,1,2]: continue
        if Roads.Fields.access_reserved(p,1.26):continue
        var kit:=site("Entering"+name,p.x,p.y,atan2(-direction.x,-direction.y))
        traffic.gateway(kit.root,name)
        poles.append(p)
        gateways+=1
        return

func _wire(id: String) -> void:
    var path:=Roads.path(id)
    var width: float=Plan.STREETS[id].width*.5
    var offset:=width+2.07
    var travelled:=0.
    var sign_axis: float=1. if hash(id)%2 else -1.
    var min_spacing:=31. if width>2.5 else 38.
    var prev: Kit
    var prev_face:=Vector2.ZERO
    var index:=0
    for i in range(1,path.size()):
        travelled+=path[i-1].distance_to(path[i])
        if travelled<(min_spacing if prev!=null else 7.): continue
        var normal:=path[i-1].direction_to(path[i]).orthogonal()*sign_axis
        var p:=path[i]+normal*offset
        if absf(p.x)>597. or absf(p.y)>597.: continue
        # Keep the stop name and its boarding point clear of poles.
        if Rect2(75.,23.,19.,11.).has_point(p): continue
        if Roads.reserved(p,.72) or Roads.lot_at(p,.426) in [0,1,2]: continue
        if absf(p.x-land.creek_x(p.y))<10.5: continue
        if Roads.Fields.access_reserved(p,.33):continue
        var clear:=true
        for pt in poles:
            if p.distance_squared_to(pt)<8.4*8.4: clear=false; break
        if not clear: continue
        var k:=site("Post"+id,p.x,p.y,atan2(-normal.x,-normal.y))
        var lamp:=index%3==1 and p.length()<306.
        k.pole(lamp)
        if lamp: bulbs+=1
        if prev!=null and travelled<64.:
            var delta:=k.root.position-prev.root.position
            k.conductors(k.root.basis.inverse()*(-delta),Vector3.ZERO,
                prev_face.rotated(k.root.rotation.y),Vector2.DOWN)
        poles.append(p)
        prev=k
        prev_face=-normal
        travelled=0.
        index+=1
