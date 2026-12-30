extends SceneTree
## Non-blocking, deterministic room and verge dressing. Rebuild independently
## of the structural shells and their 419 searchable fixtures.
const Land=preload("res://scripts/verbove/land.gd")
const Roads=Land.Roads
const Plans=preload("res://tools/art/reclamation/village/plans.gd")
const Salvage=preload("res://tools/verbove/salvage.gd")
const Fallout=preload("res://tools/verbove/fallout.gd")
const Habitat=preload("res://scripts/verbove/habitat.gd")
const DEST:="res://scenes/levels/verbove_details.scn"
const ROOMS:={"entry":["clay","pail","tin"],"kitchen":["pot","tin","milk","tin"],
    "preserves":["tin","pot","tin","clay"],"work":["oil","oil","tin"],"roots":["pail","clay","pot"],
    "dry":["pot","milk","tin"],"wash":["pail","clay","milk"],"bed1":["clay","tin"],"bed2":["tin","clay"],
    "bed3":["clay","tin"],"day":["clay","milk","tin"],"den":["tin","oil"],"bay":["oil","water"]}
var land:=Land.new()
var site:=Habitat.new()
var scraps:=Fallout.new()
var assets: Salvage
var result:=Node3D.new()
var rng:=RandomNumberGenerator.new()
var home_totals:={}
var inside:=0
var affected_rooms:=0
var field_count:=0
var outer_count:=0
var water_count:=0
var public_total:=0
var close_to_door:=0
var wall_kits:=0
var public_kits:=0
var current: Node3D

func _initialize() -> void:
    assets=Salvage.new()
    result.name="Aftermath"
    var plans:=Plans.load_sites(true)
    for id: String in plans:
        _house(id,plans[id])
    var blocks:=load("res://scenes/levels/verbove_public.scn") as PackedScene
    var buildings:=blocks.instantiate()
    for lot: Node3D in buildings.get_children():
        if lot.has_meta("interior_size"): _business(lot)
    buildings.free()
    _village()
    assets.protect_field_sites=true
    _landscape()
    assets.protect_field_sites=false
    var yards:=preload("res://tools/verbove/field_scatter.gd").new()
    var outbuildings:=yards.scatter(result,land,assets,scraps)
    assets.emit(result)
    var stats:={"home_counts":home_totals,"indoor":inside,"rooms":affected_rooms,"shops_and_services":public_total,
        "outbuildings":outbuildings,"scraps":scraps.total,"papers":scraps.paper_total,"field":field_count,"forest":outer_count,
        "riverbank":water_count,"door_intrusions":close_to_door,"yard_sites":wall_kits,"public_sites":public_kits}
    result.set_meta("survey",stats)
    print("VERBOVE DETAIL ",JSON.stringify(stats))
    for child in result.find_children("*","",true,false): child.owner=result
    var file:=PackedScene.new()
    var success:=file.pack(result)==OK and ResourceSaver.save(file,DEST,ResourceSaver.FLAG_COMPRESS)==OK
    result.free()
    quit(0 if success else 1)

func rand(a: float,b: float) -> float: return rng.randf_range(a,b)

func _foundation(id: String,transform: Transform3D) -> void:
    rng.seed=hash("lost/"+id)
    current=Node3D.new()
    current.name=id
    current.transform=transform
    result.add_child(current)
    scraps.base=transform
    scraps.grade=Callable()

func _inside(kind: String,p: Vector3,size: float,down: bool) -> void:
    var roll:=0.
    if down:
        roll=PI*.5
        var widths:={"tin":.06,"clay":.135,"oil":.065,"milk":.102,"pot":.122}
        p.y+=size*float(widths.get(kind,.12))
    assets.place(kind,current.transform*p,size,rand(-PI,PI),roll)
    inside+=1

func _house(id: String,plan: Dictionary) -> void:
    _foundation(id,Transform3D(Basis(Vector3.UP,plan.yaw),plan.origin))
    var initial:=inside
    for floor_plan: Dictionary in plan.layers:
        var obstacles: Array[Rect2]=[]
        var doors: Array[Rect2]=[]
        for item: Array in floor_plan.fixtures:
            obstacles.append(Rect2(float(item[3])*.01,float(item[4])*.01,float(item[5])*.01,float(item[6])*.01))
        for door: Array in floor_plan.doors:
            var opening:=Rect2(float(door[3])*.01,float(door[4])*.01,float(door[5])*.01,float(door[6])*.01)
            doors.append(opening.grow(.48 if door[1]=="open" else .87))
        for room: Array in floor_plan.rooms:
            var usage: String=room[0]
            if not ROOMS.has(usage): continue
            var extent:=Rect2(float(room[1])*.01,float(room[2])*.01,float(room[3])*.01,float(room[4])*.01)
            var occupied:=0
            var count:=rng.randi_range(2,4) if usage in ["kitchen","preserves","work"] else rng.randi_range(1,2)
            var chosen: Array=ROOMS[usage]
            var offset:=rng.randi_range(0,chosen.size()-1)
            var first:=Vector2.INF
            for n in count:
                var kind: String=chosen[(offset+n)%chosen.size()]
                var wide:=kind in ["clay","water","pail"]
                var radius:=.223 if wide else .151
                var spot:=_position(extent,obstacles,doors,radius,first)
                if not spot.is_finite(): continue
                if not first.is_finite(): first=spot
                var level: float=floor_plan.y+.019
                var pos:=Vector3(spot.x,level,spot.y)
                var size:=rand(.771,1.052)
                var drop:=kind in ["clay","tin","oil","milk"] and rng.randf()<.413
                _inside(kind,pos,size,drop)
                for door in doors:
                    if door.has_point(spot): close_to_door+=1
                obstacles.append(Rect2(spot-Vector2.ONE*radius,Vector2.ONE*2.*radius))
                if occupied==0:
                    scraps.pieces(pos,.415,rng.randi_range(7,18),usage in ["day","entry","kitchen"])
                    if rng.randf()<.76:
                        scraps.page(pos+Vector3(.16*signf(extent.get_center().x-spot.x),.007,.163*signf(extent.get_center().y-spot.y)),rand(-PI,PI),rand(.657,1.3))
                    if floor_plan.y<.1 and usage in ["day","entry"] and plan.rank>=2 and rng.randf()<.863:
                        var up: Vector3=current.transform*(pos+Vector3(.159,-.033,.146))
                        assets.place("weed",up,rand(.853,2.05),rand(0,TAU))
                occupied+=1
            if occupied>0: affected_rooms+=1
    home_totals[id]=inside-initial
    scraps.flush(current)
    _drift(id,plan)
    # Garden escapees inside broken fences and taller growth along the rear.
    for boundary: PackedVector2Array in plan.fence:
        var side:=boundary[0].direction_to(boundary[1])
        var length:=boundary[0].distance_to(boundary[1])
        for j in ceili(length*.881):
            var u:=rand(.019,.983)
            var p:=boundary[0].lerp(boundary[1],u)+side.orthogonal()*rand(-.516,.488)
            if p.distance_to(plan.path[0])<1.91 or p.distance_to(plan.path[-1])<1.89: continue
            var spot:=current.transform*Vector3(p.x,0,p.y)
            var ground:=Vector2(spot.x,spot.z)
            if Roads.reserved(ground,.58):continue
            var kind: String=["fern","nettles","bloom","grass","thorn","grass","weed"][rng.randi_range(0,6)]
            var size:=rand(.81,1.37)
            if kind=="thorn": size*=.53
            if kind=="nettles":size*=2.127
            if kind=="grass": size*=1.628
            _plant(kind,ground,size)
    var anchor: Vector2=plan.fence[1][1].lerp(plan.fence[1][0],rand(.28,.742))
    var pt:=current.transform*Vector3(anchor.x,0,anchor.y)
    var at:=Vector2(pt.x,pt.z)
    _plant(["water","pail","spade","clay"][rng.randi_range(0,3)],at,.973)
    if rng.randf()<.582: _plant("clay",at+Vector2(.395,.087),rand(.773,1.146))

func _position(rect: Rect2,occupied: Array[Rect2],doors: Array[Rect2],radius: float,nearby: Vector2) -> Vector2:
    var patch:=rect.grow(-radius-.083)
    if patch.size.x<.076 or patch.size.y<.076:return Vector2.INF
    var best:=Vector2.INF
    var score:=INF
    for j in 47:
        var pos:=patch.position+patch.size*Vector2(rand(0.,1.),rand(0.,1.))
        var allowed:=true
        for door in doors:
            if door.has_point(pos):allowed=false;break
        if not allowed:continue
        var q:=(pos-rect.get_center()).abs()
        var dist:=minf(rect.size.x*.5-q.x,rect.size.y*.5-q.y)
        for item in occupied:
            if item.grow(radius+.036).has_point(pos):
                allowed=false
                break
            var clearance:=(pos-item.get_center()).abs()-item.size*.5
            dist=minf(dist,maxf(clearance.x,clearance.y))
        if not allowed: continue
        # Prefer wall edges and the skirts of cupboards. Leave the room's
        # center and the swept flanks of hinged doors to the controller.
        if dist>.571:continue
        var cost:=dist+rand(.0,.23)
        if nearby.is_finite(): cost+=pos.distance_to(nearby)*.298
        if cost<score:
            best=pos
            score=cost
    return best

func _business(lot: Node3D) -> void:
    _foundation(str(lot.name),lot.transform)
    var before:=inside
    var size: Vector2=lot.get_meta("interior_size")
    var w:=size.x*.5
    var d:=size.y*.5
    var market:=lot.name in ["Market","MillCoop"]
    var chapel:=lot.name=="StMichael"
    var hit: Array[Rect2]=[Rect2(-1.23,d-2.05,2.46,3.46)]
    for part: CollisionShape3D in lot.get_node("Structure").get_children():
        if not part.shape is BoxShape3D: continue
        var half: Vector3=part.shape.size*.5
        var bounds:=part.transform*AABB(-half,half*2.)
        if bounds.end.y<=.039 or bounds.position.y>.45:continue
        hit.append(Rect2(bounds.position.x,bounds.position.z,bounds.size.x,bounds.size.z))
    if lot.has_node("Storage"):
        for store in lot.get_node("Storage").get_children():
            hit.append(Rect2(store.position.x-.74,store.position.z-.769,1.48,1.528))
    var count:=13 if market else (8 if chapel else 11)
    for j in count:
        var spot:=_position(Rect2(-w+.173,-d+.161,2.*w-.346,2.*d-.322),hit,[],.206,Vector2.INF)
        if not spot.is_finite(): continue
        var pos:=Vector3(spot.x,.018,spot.y)
        var type: String=["oil","tin","water","pail","twig"][j%5]
        if market:type=["tin","clay","tin","pot","milk","tin"][j%6]
        if chapel:type=["clay","milk","clay","pail"][j%4]
        _inside(type,pos,rand(.793,1.086),type in ["tin","oil","clay"] and j%3!=0)
        hit.append(Rect2(spot.x-.226,spot.y-.229,.452,.458))
        scraps.pieces(pos,rand(.481,.881),rng.randi_range(13,33),true)
        if j%2==0: scraps.page(pos+Vector3(rand(-.133,.173),.008,.201),rand(-PI,PI),rand(.819,1.213))
    if market:
        # A single load spilled under the broken shelf. A few cans have
        # rolled down the aisle. At the smaller shop it collects behind the counter.
        var spill:=Vector3(-1.787,.015,-.895) if lot.name=="Market" else Vector3(-3.891,.015,-1.51)
        scraps.pieces(spill,.593,57,true)
        for j in 7:
            var q:=spill+Vector3(rand(-.155,.552),.0,rand(-.426,.421))
            scraps.page(q+Vector3.UP*rand(.004,.018),rand(-PI,PI),rand(.792,1.177),j!=2)
        for j in 51:
            var t:=rand(0.,1.)
            var q:=spill+Vector3((1.-sqrt(1.-t))*2.464,0.,rand(-.483,.341)-t*.79)
            if j%12==0: scraps.page(q,rand(-PI,PI),rand(.73,1.148))
            scraps.pieces(q,rand(.21,.46),rng.randi_range(1,3),j%2==0)
        var scatter: Array[Vector2]=[Vector2(.054,.227),Vector2(.172,-.331),Vector2(-.081,-.09),
            Vector2(.433,.201),Vector2(.946,-.621),Vector2(1.617,-.179),Vector2(2.884,-1.421)]
        for point in scatter:
            var q:=spill+Vector3(point.x,0.,point.y)
            _inside("tin",q,rand(.806,1.168),point.x>.11)
        for edge: Vector2 in [Vector2(-w+.896,1.874),Vector2(-2.655,-d+.882),Vector2(w-1.387,d-1.074)]:
            var q:=Vector3(edge.x,.017,edge.y)
            scraps.pieces(q,rand(.723,1.486),rng.randi_range(44,96),true)
            for j in rng.randi_range(2,6):
                scraps.page(q+Vector3(rand(-.531,.413),.005,rand(-.43,.36)),rand(0,TAU),rand(.725,1.17))
        if lot.name=="Market":
            for row in [[1.927,-1.222],[1.521,-1.77],[2.792,-1.756],[2.916,-2.441],[-1.607,1.688]]:
                var q:=Vector3(row[0],.017,row[1])
                scraps.pieces(q,rand(.228,.618),rng.randi_range(8,27),true)
                if rng.randf()<.53: _inside("tin",q,rand(.762,1.02),true)
        for s: float in [-1.,1.]:
            for j in 14:
                var p:=Vector3(s*rand(w-1.983,w-.419),.012,rand(d-2.43,d-.286))
                assets.place("grass" if j%3 else "fern",lot.transform*p,rand(.825,1.329),rand(0,TAU))
            for j in 3: scraps.pieces(Vector3(s*rand(1.836,w-.621),.014,d+.846),.619,28,true)
    if chapel:
        for j in 5:
            var p:=Vector3(rand(-.87,.88),.013,rand(-4.,5.9))
            scraps.pieces(p,.537,22,true)
            scraps.page(p,rand(0.,TAU),rand(.86,1.326))
    scraps.flush(current,32.)
    public_total+=inside-before

func _plant(kind: String,p: Vector2,size: float,angle:=INF,roll:=0.) -> void:
    var y:=land.ground(p.x,p.y)
    if y<land.creek_water_y(p.y)-.09: return
    if kind=="spade":
        assets.place(kind,Vector3(p.x,y+.028*size,p.y),size,rand(-PI,PI),0.,-1,PI*.5,_normal(p))
        return
    var sink: float=.011 if kind in Salvage.GREEN else .0
    assets.place(kind,Vector3(p.x,y-sink,p.y),size,rand(-PI,PI) if is_inf(angle) else angle,roll)


func _village() -> void:
    # Give each wall a broken, uneven drip line. The entry corridor and
    # tower ladder stay open even when the verge height slider is at maximum.
    for id: String in Land.Plan.PLACES:
        var box: Vector3=Land.Plan.CIVIC[id]
        var center: Vector2=Land.Plan.PLACES[id]
        _foundation("Foot"+id.replace(" ",""),Transform3D(Basis(Vector3.UP,box.z),land.here(center)))
        scraps.grade=land.ground
        var half:=Vector2(box.x-.659,box.y-.636)
        if id=="Church":half=Vector2(4.72,8.61)
        if id=="Tower":half=Vector2(1.71,1.68)
        if id=="Militia":half=Vector2(10.1,10.4)
        for side: float in [-1.,1.]:
            for ix in 2:
                var other:=1-ix
                for j in ceili(half[ix]*1.78):
                    var p:=Vector2.ZERO
                    p[ix]=rand(-half[ix],half[ix])
                    p[other]=side*(half[other]+rand(.198,1.134))
                    if ix==0 and p.y>0. and absf(p.x)<3.05: continue
                    if id=="Tower" and p.y>0. and absf(p.x)<1.861:continue
                    var ground:=center+p.rotated(-box.z)
                    if Roads.reserved(ground,.331):continue
                    var q:=Vector3(p.x,land.ground(ground.x,ground.y)-current.position.y,p.y)
                    if j%3==0:
                        scraps.pieces(q,.423,rng.randi_range(6,14),true)
                    var shade: String=["thorn","fern","grass","fern","nettles","bloom"][rng.randi_range(0,5)]
                    if j%5==0: _plant("twig",ground,rand(.395,.758))
                    _plant(shade,ground,rand(.56,.986) if shade=="thorn" else rand(1.,2.149))
                    for k in 3:
                        var local:=ground+Vector2.from_angle(rand(0,TAU))*rand(.105,.55)
                        _plant("grass" if k!=1 else "weed",local,rand(1.04,2.1))
                    if j%6==0: _plant("clay" if j%4 else "tin",ground,rand(.73,1.121))
        _forecourt(id,half)
        scraps.flush(current,43.)
    # Under eaves, at gates and round the ruined stall. Keep the historic
    # nameboard and the path between the shelter and the green legible.
    for row in [[81.69,26.76,1.42],[82.2,25.05,1.561],[89.11,25.87,1.413],[89.6,28.68,.839],
        [87.02,24.42,1.13],[82.04,29.06,.574],[78.05,24.47,.933],[74.51,22.51,.734],[76.01,19.9,.527],
        [72.66,12.1,1.56],[74.12,8.36,.93],[80.126,10.07,1.361],[77.95,11.18,.719],[71.61,8.13,.86],
        [90.89,9.96,1.37],[96.05,15.24,1.24],[94.566,18.1,.951],[90.11,23.54,.973],[98.25,27.64,1.17],
        [104.08,27.39,1.046],[115.56,27.074,.81],[121.35,27.85,1.413],[124.63,26.021,1.319],
        [83.25,-19.,.826],[88.119,-25.95,.99],[89.35,-14.21,1.682],[87.58,-10.,1.25],
        [91.,-10.,1.3],[96.,-13.871,1.312],[105.,-14.,1.163],[113.,-13.,1.016],[116.,-30.01,1.36],
        [-312.3,-120.,1.01],[-314.216,-114.,1.341],[-315.,-128.13,.871],[303.,220.,1.081]]:
        var p:=Vector2(row[0],row[1])
        var scale: float=row[2]
        _plant("thorn",p,scale*.79)
        for j in 9:
            var q:=p+Vector2.from_angle(rand(-PI,PI))*rand(.086,1.04)
            if Roads.reserved(q,.215):continue
            _plant(["grass","fern","nettles","grass","bloom"][j%5],q,rand(1.13,2.23))
    _foundation("BusTurn",Transform3D(Basis.IDENTITY,land.here(Vector2(82.,24.))))
    scraps.grade=land.ground
    for row in [[82.17,30.214],[89.4,29.634],[78.51,24.223],[74.899,19.37],
        [94.218,13.285],[96.117,18.11],[78.11,12.08],[77.936,10.866],[89.21,22.431]]:
        var p:=Vector2(row[0],row[1])
        scraps.pieces(land.here(p)-current.position,.995,39,true)
        for j in 3:
            var where:=p+Vector2.from_angle(rand(-PI,PI))*rand(.152,.597)
            _plant(["tin","twig","clay"][j],where,rand(.703,.952))
    _cache("queue",Vector2(82.64,29.41),-.35)
    _cache("spill",Vector2(89.82,28.08),.21)
    _cache("sweep",Vector2(95.39,15.81),.88)
    _cache("spill",Vector2(76.25,10.87),1.96)
    _cache("spill",Vector2(82.31,-14.23),.87)
    _cache("sweep",Vector2(88.31,-25.38),-.86)
    _cache("spill",Vector2(85.87,-16.335),1.71)
    scraps.flush(current,38.)
    for at in [[82.12,27.77],[93.915,18.747],[78.527,10.491],[118.964,19.668],[-312.374,-114.65]]:
        _plant("pail",Vector2(at[0],at[1]),rand(.826,1.1))
    for at in [[91.09,25.43],[78.69,9.931],[75.71,-7.778],[119.165,23.041],[114.102,-38.473]]:
        _plant("stump",Vector2(at[0],at[1]),rand(.639,.91))

func _landscape() -> void:
    rng.seed=833771
    var begin:=assets.count
    for key: String in Land.Plan.STREETS:
        var path:=Roads.path(key)
        var spec: Dictionary=Land.Plan.STREETS[key]
        var dist:=rand(1.,7.)
        var side:=1.
        for i in range(1,path.size()):
            dist-=path[i-1].distance_to(path[i])
            if dist>0.:continue
            var axis:=path[i-1].direction_to(path[i])
            if rand(0,1)<.55: side*=-1.
            dist=rand(5.1,16.214)
            var p: Vector2=path[i]+axis.orthogonal()*side*(spec.width*.5+rand(1.086,3.485))
            if Roads.lot_at(p,.52) in [0,1,2] or Roads.reserved(p,.239) or Roads.junction(p,4.):continue
            if absf(p.x-land.creek_x(p.y))<9.:continue
            var present:=rng.randf()
            if present<.391:
                _plant("thorn",p,rand(.46,1.087))
            elif present<.461:
                _plant("rock",p,rand(.14,.42))
            elif present<.581:
                _plant("twig",p,rand(.475,1.241))
            for m in rng.randi_range(3,8):
                var q:=p+axis*rand(-1.563,1.971)+axis.orthogonal()*rand(-.712,.617)
                if Roads.reserved(q,.12) or Roads.lot_at(q,.12) in [0,2]:continue
                _plant("grass" if m%3!=1 else ("weed" if m>1 else "fern"),q,rand(1.158,2.013))
    _banks()
    field_count=assets.count-begin
    begin=assets.count
    for i in 8216:
        var p:=Vector2(rand(-694.,694.),rand(-741.,741.))
        if Roads.lot_at(p,.5)>=0 or Roads.reserved(p,.991) or site.canopy(p)<.527:continue
        var coin:=rng.randf()
        if coin<.16:_plant("rock",p,rand(.151,.426))
        elif coin<.244:_plant("stump",p,rand(.41,1.1))
        elif coin<.541:_plant("twig",p,rand(.861,1.751))
        else:_plant("thorn",p,rand(.786,1.241))
        for k in 3: _plant("fern",p+Vector2(rand(-1.07,1.23),rand(-1.071,1.11)),rand(.983,1.711))
    outer_count=assets.count-begin
    begin=assets.count
    for j in 773:
        var z:=rand(-740.,740.)
        var p:=Vector2(land.creek_x(z)+rand(6.46,12.07)*(-1. if j%2 else 1.),z)
        if Roads.reserved(p,.885) or Roads.lot_at(p,.51) in [0,1,2]:continue
        if j%5==0: _plant("rock",p,rand(.16,.51))
        _plant("fern" if j%3 else "thorn",p,rand(.914,1.389))
        for k in 3: _plant("grass",p+Vector2(rand(-.648,.748),rand(-.74,.673)),rand(1.181,2.346))
    water_count=assets.count-begin
    _deadwood()


func _clear_path(point: Vector2,plan: Dictionary,margin: float) -> bool:
    for i in range(1,plan.path.size()):
        var hit:=Geometry2D.get_closest_point_to_segment(point,plan.path[i-1],plan.path[i])
        if point.distance_to(hit)<margin: return false
    for paved: Array in plan.paving:
        var footprint: Rect2=paved[1]
        if footprint.grow(margin*.552).has_point(point): return false
    return true

func _drift(id: String,plan: Dictionary) -> void:
    # Place material where limewash and the last things hung on the wall
    # came down. Keep the paths, landings and gate swings free of large props.
    _foundation("Yard"+id,current.transform)
    scraps.grade=land.ground
    var anchors: Array[Vector2]=[plan.window+Vector2(.0,.712),Vector2(-.599,plan.size.y*rand(.236,.824)),
        Vector2(plan.size.x+.742,plan.size.y*rand(.186,.8)),Vector2(plan.size.x*rand(.29,.76),-.648)]
    var which:=absi(id.hash())%4
    var kits:=[["clay","clay","water","twig"],["tin","twig","pail","tin","rock"],
        ["oil","tin","twig","spade","rock"],["twig","rock","rock","tin","clay","twig"]]
    var kit: Array=kits[which]
    for j in anchors.size():
        var local:=anchors[j]
        if j>0 and j!=which and rng.randf()<.517: continue
        if not _clear_path(local,plan,1.212): continue
        var q:=Vector3(local.x,0.,local.y)
        var p:=current.transform*q
        q.y=land.ground(p.x,p.z)-current.position.y
        scraps.pieces(q,rand(.489,1.18),rng.randi_range(21,51),true)
        var face:=Vector2.RIGHT if j==0 or j==3 else Vector2.DOWN
        var occupied:=PackedVector2Array()
        for k in rng.randi_range(6,11):
            var seed:=local+face*rand(-.866,1.11)+face.orthogonal()*rand(-.131,.374)
            if not _clear_path(seed,plan,.953):continue
            var pos:=current.transform*Vector3(seed.x,0.,seed.y)
            var ground:=Vector2(pos.x,pos.z)
            if Roads.reserved(ground,.515):continue
            var tag: String=["grass","weed","fern","grass","nettles","bloom"][rng.randi_range(0,5)]
            _plant(tag,ground,rand(.917,2.062))
            if k>=kit.size() or (j!=0 and k>1):continue
            var overlaps:=false
            for other in occupied:
                if seed.distance_squared_to(other)<.113:overlaps=true
            if overlaps:continue
            var kind: String=kit[k]
            var scale:=rand(.735,1.071)
            if kind=="rock" or kind=="twig": scale*=.624
            if kind=="tin" and k%2==1:
                assets.place("tin",land.here(ground,.059*scale),scale,rand(-PI,PI),PI*.5)
            else: _plant(kind,ground,scale)
            occupied.append(seed)
    _backyard(id,plan)
    scraps.flush(current,31.)


func _normal(p: Vector2) -> Vector3:
    var x:=land.ground(p.x-.81,p.y)-land.ground(p.x+.81,p.y)
    var z:=land.ground(p.x,p.y-.81)-land.ground(p.x,p.y+.81)
    return Vector3(x,1.62,z).normalized()

func _deadwood() -> void:
    rng.seed=810366
    # Long wreckage lies along the ditch. Roots break the banks of the stream
    # where soil has washed away. Pick a new site if either end bridges a hollow.
    for i in 2886:
        var river:=i<552
        var p:=Vector2(rand(-695.,695.),rand(-739.,739.))
        if river:
            p.x=land.creek_x(p.y)+rand(6.02,13.72)*(-1. if i%2 else 1.)
        elif site.canopy(p)<.694:continue
        if Roads.lot_at(p,2.12)>=0 or Roads.reserved(p,2.42): continue
        var y:=land.ground(p.x,p.y)
        if y<land.creek_water_y(p.y)+.041: continue
        var kind: String="roots" if rng.randf()<(.679 if river else .213) else ("log" if i%3 else "limb")
        var size:=rand(.57,.987)
        var yaw:=rand(-PI,PI)
        var normal:=_normal(p)
        var radius: float={"roots":.854,"log":1.53,"limb":1.91}[kind]*size
        var axis:=Vector2.from_angle(-yaw)*radius
        var a:=land.ground(p.x+axis.x,p.y+axis.y)
        var b:=land.ground(p.x-axis.x,p.y-axis.y)
        if absf(y-.5*(a+b))>.064:continue
        var lift:=.103 if kind=="limb" else -.017
        assets.place(kind,Vector3(p.x,y+lift*size,p.y),size,yaw,0.,-1,0.,normal)
        if river:water_count+=1
        else:outer_count+=1


func _banks() -> void:
    for farm:Dictionary in Roads.Fields.farms:
        rng.seed=hash("boundary/"+farm.name)
        var s:=rand(.17,3.)
        var cover:=rand(.151,.775)
        var phase:=rand(-PI,PI)
        while s<farm.length:
            var p:=Roads.Fields.on_margin(farm,s,rand(-.562,1.68))
            var gap:=sin(s*.043+phase)+sin(s*.138+phase)*.571
            s+=rand(1.877,5.136)
            if gap<-.862 or Roads.Fields.in_gateway(farm,p):continue
            if Roads.lot_at(p,.625) in [0,1,2] or Roads.reserved(p,1.):continue
            var dense:=gap+cover>.65
            if dense and rng.randf()<cover:
                _plant("thorn",p,rand(.521,1.09))
            for i in rng.randi_range(1,4 if dense else 2):
                var q:=p+Vector2(rand(-.852,.98),rand(-.973,1.13))
                if Roads.reserved(q,.45):continue
                _plant("nettles" if i==3 else ("fern" if i==2 else "grass"),q,rand(1.19,2.076))
        if farm.crop==3 or farm.crop==1:
            var pos:Vector2=farm.gate
            for j in 3:
                var where:=pos+Vector2.from_angle(rand(0.,TAU))*rand(3.6,5.88)
                if Roads.reserved(where,1.844) or Roads.lot_at(where,1.) in [0,1,2]:continue
                _plant("twig" if j<2 else "stump",where,rand(.37,.829))
    rng.seed=14101980


# The yaw of the group runs along the wall. The principal item sets a
# reason for the other objects to be together. These never grant new loot.
const TRACES:={
    "rain":[["drum",0.,0.,.1],["pail",.597,.22,1.56],["clay",-.604,-.063,-1.9],["tin",.731,.504,.79]],
    "mend":[["stool",0.,0.,.64],["saw",-.57,.13,-1.652],["oiler",.273,.18,-.08],["oil",.541,.021,-.73]],
    "wait":[["seat",0.,0.,.57],["milk",.418,-.207,-1.02],["tin",-.29,.349,2.506]],
    "queue":[["seat",0.,0.,-.631],["tin",.385,.14,.71],["pail",-.431,.162,-2.04]],
    "spill":[["pot",-.21,.261,-1.32],["tin",.043,.104,1.92],["tin",.303,.259,.332],["milk",.362,-.04,-1.018]],
    "sweep":[["broom",-.627,.259,1.39],["clay",-.28,-.285,2.15],["pail",.332,-.291,-2.78],["tin",.704,.054,.931]],
    "fuel":[["drum",-.265,.0,.12],["drum",.377,-.161,1.399],["oil",.165,.391,.14],["oiler",-.69,.26,1.57]],
    "discard":[["drum",.451,.189,-.215,true],["tin",-.776,.124,-.274],["oil",.631,-.29,-.61],["saw",-.489,-.343,1.35]],
    "fall":[["seat",.335,-.074,-.25,true],["tin",-.486,.496,-.66],["clay",.87,.195,-2.77]],
}

func _cache(kit:String,at:Vector2,yaw:float) -> void:
    var q:=current.transform.affine_inverse()*land.here(at)
    scraps.pieces(q,1.463,rng.randi_range(36,76),true)
    for row: Array in TRACES[kit]:
        var kind:String=row[0]
        var size:=rand(.892,1.034)
        var p:=at+Vector2(row[1],row[2]).rotated(-yaw)
        var angle:float=yaw+row[3]+rand(-.112,.112)
        var roll:=0.
        var tilt:=0.
        var offset:=-.002
        if kind=="broom" or kind=="saw":
            tilt=PI*.5
            offset=.056 if kind=="broom" else .017
        if row.size()>4 or (kind=="tin" and rng.randf()<.69):
            roll=PI*.5
            offset={"drum":.316,"seat":.215,"tin":.059}[kind]
        assets.place(kind,land.here(p,offset*size),size,angle,roll,-1,tilt,_normal(p))
    # Wind gathers litter in the lee of the heavier pieces.
    for j in rng.randi_range(1,4):
        var p:=at+Vector2(rand(-1.074,1.19),rand(.384,1.446)).rotated(-yaw)
        var local:=current.transform.affine_inverse()*land.here(p)
        scraps.page(Vector3(local.x,.008,local.z),rand(-PI,PI),rand(.52,1.07),j%3!=0)
    for j in rng.randi_range(6,14):
        var p:=at+Vector2(rand(-1.294,1.19),rand(-.659,.458)).rotated(-yaw)
        if Roads.reserved(p,.07):continue
        _plant(["nettles","grass","grass","weed","fern"][j%5],p,rand(.78,1.872))

func _backyard(id:String,plan:Dictionary) -> void:
    rng.seed=hash("before-the-rains/"+id)
    if rng.randf()<.19:return
    var options:=["wait","sweep","rain","mend","spill","fall"]
    var side:float=-1. if rng.randi()%2 else 1.
    for attempt in 4:
        var flank:=side if attempt%2 else -side
        var u:float=plan.size.x+.914 if flank>0. else -.914
        var point:=Vector2(u,rand(1.54,plan.size.y-1.54))
        if not _clear_path(point,plan,1.779):continue
        var at:=current.transform*Vector3(point.x,.0,point.y)
        var p:=Vector2(at.x,at.z)
        if Roads.reserved(p,1.814):continue
        _cache(options[rng.randi_range(0,options.size()-1)],p,current.rotation.y+flank*PI*.5)
        wall_kits+=1
        break

func _forecourt(id:String,half:Vector2) -> void:
    var placements:=[]
    match id:
        "Market":
            placements=[["queue",-5.36,7.981,.319],["spill",4.048,7.991,-.3],["sweep",6.665,8.236,.15],
                ["rain",8.995,-2.885,PI*.5],["spill",-4.72,10.12,-.31]]
        "Mill co-op":
            placements=[["wait",-4.97,7.381,.611],["spill",3.84,7.19,-.134],["rain",-7.993,.333,-PI*.5]]
        "Depot","Machinery","Winnowing barn","Repair","Dairy":
            var workshop:=id in ["Depot","Machinery","Repair"]
            placements=[["fuel" if workshop else "rain",half.x-1.04,half.y+1.458,.085],
                ["mend" if workshop else "sweep",-half.x+.814,half.y+1.213,-.18],
                ["discard",-half.x-1.27,half.y*.537,-1.532]]
            if id=="Depot":placements.append(["fuel",-half.x-1.23,-1.335,-1.76])
            if id=="Dairy":placements.append(["spill",half.x+1.279,2.816,PI*.5])
            if id=="Repair":placements.append(["fall",half.x+1.376,-.121,PI*.5])
        "Church":
            placements=[["fall",-5.683,12.23,-.258],["sweep",4.291,9.83,.283],["rain",5.889,-6.16,PI*.5]]
            for row in 4:
                for j in 6:
                    var local:=Vector2((j-2.51)*2.136+rand(-.26,.273),-12.55-2.87*row)
                    for i in 4:
                        var t:=local+Vector2(rand(-.59,.57),rand(-.4,.076))
                        var q:=current.transform*Vector3(t.x,0.,t.y)
                        _plant("fern" if i%2 else "nettles",Vector2(q.x,q.z),rand(.793,1.74))
            for side:float in [-1.,1.]:
                for j in 21:
                    var p:=Vector2(side*rand(7.65,8.324),rand(-22.881,11.14))
                    var q:=current.transform*Vector3(p.x,0.,p.y)
                    _plant("thorn" if j%4==0 else "nettles",Vector2(q.x,q.z),rand(.706,1.261))
    for row:Array in placements:
        var at:=current.transform*Vector3(row[1],0.,row[2])
        _cache(row[0],Vector2(at.x,at.z),current.rotation.y+row[3])
        public_kits+=1
