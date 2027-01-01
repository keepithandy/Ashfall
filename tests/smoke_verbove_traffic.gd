extends SceneTree
## --headless --fixed-fps 60 --script res://tests/smoke_verbove_traffic.gd -- --verbove
## Run against the saved map, including placed houses, the patrol and woodland.
const Survey=preload("res://tools/verbove/traffic_survey.gd")
const Roads=Survey.Roads
const Plan=Survey.Plan
const LIDS=["manhole_cover","storm_drain_grate"]
const SIGNAL=["signal_main","signal_side"]
var road:=Survey.new()
var world:Node3D
var space:PhysicsDirectSpaceState3D
var errors:Dictionary={}
var totals:Dictionary={}
var sources:Dictionary={}
var sites:Array[Node3D]=[]
var ironwork:Dictionary={}
var marks:Array
var feet:=0
var sights:=0
var paint_points:=0
var shelter_start:Vector2
var shelter_end:Vector2

func _initialize() -> void:
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    run.call_deferred()

func check(ok:bool,note:String) -> void:
    if ok or errors.has(note):return
    errors[note]=true
    print("FAIL ",note)

func run() -> void:
    create_timer(180.).timeout.connect(func():push_error("Traffic test stalled");quit(2))
    world=load("res://scenes/levels/verbove.tscn").instantiate()
    root.add_child(world)
    current_scene=world
    while not world.has_meta("play_ready"):await process_frame
    for i in 4:await physics_frame
    space=world.get_world_3d().direct_space_state
    var street:=world.get_node("EverydayWorld")
    var works:=street.get_node("Traffic")
    # Same route as the F1 crossing in storm_practice.gd.
    var exit_point:Vector3=street.get_node("LastBus").to_global(Vector3(.1,.42,.12))
    shelter_start=Vector2(exit_point.x,exit_point.z)
    shelter_end=shelter_start+Vector2(-1.,1.).normalized()*30.
    var paint:=works.get_node("RoadPaint")
    marks=paint.get_meta("markings")
    for node in street.get_children()+works.get_children():
        if not node.has_meta("kind"):continue
        sites.append(node)
        var kind:String=node.get_meta("kind")
        totals[kind]=totals.get(kind,0)+1
        for model in node.get_meta("studio",PackedStringArray()):
            sources[model]=sources.get(model,0)+1
        inspect(node,kind)
    check(totals==works.get_meta("counts"),"Complete street inventory")
    for requirement in [["signal_main",2],["signal_side",1],["signal_ahead",3],["village_limit",4],
            ["bridge_first",3],["bridge_wait",3],["bus",1],["crossing",6]]:
        check(totals.get(requirement[0],0)==requirement[1],"Count for "+requirement[0])
    for kind in ["yield","stop","priority","dead_end","chevron","repair","works","direction","names","yard"]:
        check(totals.get(kind,0)>0,"Missing "+kind)
    for source in ["street_name_sign","stop_sign","traffic_light","streetlight","manhole_cover",
            "roadside_guardrail","storm_drain_grate","traffic_cone","bicycle_rack","abandoned_bicycle"]:
        check(sources.has(source),"Missing Studio mesh "+source)
    check(street.find_children("Gate*","Node3D",false,false).size()==60 and street.has_node("LastBus"),"Gate IDs and shelter")
    check(world.get_node("FieldExpedition").furniture.size()==419,"Unchanged search points")
    check(works.find_children("*","Area3D",true,false).is_empty(),"Decoration contains an Area3D")
    for piece in paint.get_children():
        check(piece is MeshInstance3D and piece.material_override!=null,"Baked road paint")
        for vertex in piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
            paint_points+=1
            var p:=Vector2(vertex.x,vertex.z)
            check(Roads.surface(p)=="asphalt","Off-asphalt paint "+str(piece.name))
            check(absf(vertex.y-road.land.surface_height_at(p.x,p.y)-.009)<.001,"Grade on "+str(piece.name))
            for lid:Vector2 in ironwork:
                if p.distance_squared_to(lid)<.46*.46:check(false,"Paint over "+ironwork[lid])
    check(paint_points>1000 and marks.size()==8,"Three crossings, four stop bars and a boarding area")
    check_network()
    print("SURVEY ",totals)
    print("STUDIO ",sources.size()," types, ",sources.values().reduce(func(a,b):return a+b,0)," placements ",sources)
    print("TRAFFIC CHECK ",sites.size()," sites, ",feet," solids, ",sights," approach sightlines, ",
        paint_points," paint vertices, ",errors.size()," errors")
    world.queue_free()
    for i in 4:await process_frame
    quit(0 if errors.is_empty() else 1)

func inspect(site:Node3D,kind:String) -> void:
    var p:=Vector2(site.position.x,site.position.z)
    var id:String=site.get_meta("road")
    var label:=str(site.name)
    var model:=site.get_node("Metalwork") as MeshInstance3D
    var body:=site.get_node_or_null("Structure") as StaticBody3D
    check(site.get_script()==null and model.mesh.get_surface_count()==1,"Static geometry "+label)
    check(site.global_position.distance_to(road.land.here(p))<.002,"Unseated "+label)
    if kind in LIDS:
        ironwork[p]=label
        check(body==null and Roads.surface(p)=="asphalt" and Roads.bridge(p).is_empty(),"Unsafe service cover "+label)
        for v in model.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
            var point:Vector3=site.to_global(v)
            check(point.y-road.land.ground(point.x,point.z)<.017,"Raised ironwork "+label)
        return
    check(body!=null and body.collision_mask==0,"Structure "+label)
    if body:
        for part in body.get_children():footprint(site,part)
    if kind=="names":
        var other:String=site.get_meta("other")
        var knot:Vector2=site.get_meta("target")
        var turn:float=site.get_meta("skew")
        var first:=Vector2.from_angle(-site.rotation.y)
        var second:=first.rotated(-PI*.5-turn)
        for pair in [[id,first],[other,second]]:
            var s:=road.chain(pair[0],knot)
            check(road.pos(pair[0],s).distance_to(knot)<.1,"Phantom street "+label)
            check(absf(road.tangent(pair[0],s,7.).dot(pair[1]))>.999,"Blade direction "+label)
    if kind=="streetlight":
        var beam:Vector3=site.to_global(site.get_meta("lamp"))
        var axis:=road.pos(id,road.chain(id,p))
        check(axis.distance_to(Vector2(beam.x,beam.z))<axis.distance_to(p)-1.28,"Outward lamp "+label)
    if not site.has_meta("travel"):return
    var s:float=site.get_meta("s")
    var move:float=site.get_meta("travel")
    var along:=road.tangent(id,s,3.)*move
    var face:=Vector2(site.basis.z.x,site.basis.z.z)
    var side:=(p-road.pos(id,s)).dot(-along.orthogonal())-road.half(id)
    check(side>1.0 and side<2.7 and along.dot(face)<-.999,"Wrong way "+label)
    if kind in ["signal_ahead","livestock","works","uneven"]:
        var distance:float=absf(s-road.chain(id,site.get_meta("target")))
        check(distance>=50. and distance<=100.,"Advance warning distance "+label)
    if kind in SIGNAL or (kind=="stop" and id in Survey.PAVED):
        var match_bar:=false
        for mark in marks:
            if mark.type!="halt" or mark.road!=id or mark.dir!=move:continue
            var upstream:float=(s-mark.at)*move
            if (kind=="stop" and absf(upstream)<.1) or (kind in SIGNAL and upstream>=3. and upstream<=5.):
                match_bar=true
        check(match_bar,"Missing stop line "+label)
    var eye:=road.land.here(road.offset(id,s-move*15.,road.half(id)*move*.5),1.52)
    var centre:=site.global_position+Vector3.UP*(2.93 if kind in SIGNAL else 2.39)
    var ray:=PhysicsRayQueryParameters3D.create(eye,centre,1,[body.get_rid()])
    var hit:=space.intersect_ray(ray)
    sights+=1
    if not hit.is_empty():check(false,"Occluded %s by %s"%[label,hit.collider.get_path()])

func footprint(site:Node3D,part:CollisionShape3D) -> void:
    feet+=1
    var label:=str(site.name)
    var shape:=part.shape
    var box:Vector3=shape.get_debug_mesh().get_aabb().size*.5
    for dx in [-1.,0.,1.]:
        for dz in [-1.,0.,1.]:
            var q:=part.to_global(Vector3(dx*box.x,0,dz*box.z))
            var p:=Vector2(q.x,q.z)
            if part.position.y-box.y<2.:
                var nearest:=Geometry2D.get_closest_point_to_segment(p,shelter_start,shelter_end)
                check(p.distance_to(nearest)>.52,"Shelter crossing obstruction "+label)
            for r in Roads.nearby(p):
                check(Roads.edge(p,r)>.05,"Road obstruction %s on %s"%[label,r[5]])
            check(not road.access(p,.02),"Access obstruction "+label)
    var query:=PhysicsShapeQueryParameters3D.new()
    query.shape=shape
    query.transform=part.global_transform
    query.collision_mask=1
    query.exclude=[part.get_parent().get_rid()]
    for hit in space.intersect_shape(query,16):
        var node:Node=hit.collider
        if world.get_node("Terrain").is_ancestor_of(node):continue
        check(false,"Overlapping %s and %s"%[label,node.get_path()])

func check_network() -> void:
    # Signed destinations must be reachable from both approaches. Compare
    # with a point down the outgoing road, not the placement script's angle.
    for turn in [["ChumakWay","MillStreet","МЛИН"],["DairyRoad","MillStreet","ФЕРМА"],
            ["ChumakWay","GranaryStreet","ЗЕРНОСКЛАД"],["ChumakWay","QuarryRoad","КАР’ЄР"],
            ["QuarryRoad","LimePits","КАР’ЄР"],["LimePits","QuarrySpur","КАР’ЄР"]]:
        var approaches:Dictionary={}
        for site in sites:
            if site.get_meta("kind")!="direction" or site.get_meta("road")!=turn[0]:continue
            if site.get_meta("legend")!=turn[2]:continue
            var knot:Vector2=site.get_meta("target")
            var along:=road.chain(turn[1],knot)
            var move:float=site.get_meta("travel")
            var lead:=road.pos(turn[0],road.chain(turn[0],knot)-move*8.)
            var next:=road.pos(turn[1],along+(10. if along<1. else -10.))
            check(road.pos(turn[1],along).distance_to(knot)<.1,"Turn misses "+turn[1])
            check(signf((knot-lead).cross(next-knot))==site.get_meta("arrow"),"Wrong arrow toward "+turn[1])
            approaches[move]=true
        check(approaches.size()==2,"Missing directions on "+turn[0]+" to "+turn[1])
    for id:String in Plan.STREETS:
        if Plan.STREETS[id].kind!=1:continue
        var path:=Roads.path(id)
        for p in [path[0],path[-1]]:
            for major in Survey.PAVED:
                var s:=road.chain(major,p)
                if road.pos(major,s).distance_to(p)>.1:continue
                var count:=0
                for site in sites:
                    if site.get_meta("road")!=id or site.get_meta("kind") not in ["yield","stop"]:continue
                    if site.get_meta("target")==p:count+=1
                check(count==1,"Priority on "+id+" at "+major+str(p))
    for key:String in Plan.BRIDGES:
        var bridge:Dictionary=Plan.BRIDGES[key]
        if bridge.kind!=1:continue
        var directions:=0.
        var types:Dictionary={}
        for site in sites:
            if site.get_meta("kind") not in ["bridge_first","bridge_wait"]:continue
            if site.get_meta("target")!=bridge.at:continue
            directions+=site.get_meta("travel")
            types[site.get_meta("kind")]=true
        check(directions==0. and types.size()==2,"Single-track priority "+key)
