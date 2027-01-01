extends "res://tools/verbove/traffic_survey.gd"
## Verbove street works, compiled by bake_streets.gd. X east, Z south.
## All distances refer to the same survey as the map and the walkable ground.
const Signs=preload("res://tools/verbove/traffic_signs.gd")
const Furnishings=preload("res://tools/verbove/traffic_props.gd")
const Paint=preload("res://tools/verbove/traffic_paint.gd")
const C="ChumakWay"
const Q="QuarryRoad"
const D="DairyRoad"
const MARKET_T=Vector2(75,33)
const PIT_FORK=Vector2(57,-156)
var paint:Paint
var town:Node3D
var works:=Node3D.new()
var library:Dictionary={}
var occupied:Array[Vector3]=[]
var inventory:Dictionary={}
var failures:=0

func _mark(site:Node3D,kind:String,id:String) -> void:
    site.set_meta("kind",kind)
    site.set_meta("road",id)
    inventory[kind]=inventory.get(kind,0)+1

func _site(kind:String,id:String,p:Vector2,yaw:float,radius:=1.65) -> Node3D:
    var site:=Node3D.new()
    site.name=kind.to_pascal_case()+id.replace(" ","")
    site.position=land.here(p)
    site.rotation.y=yaw
    var owner_node:=town if kind=="streetlight" else works
    owner_node.add_child(site,true)
    _mark(site,kind,id)
    if radius>0.:occupied.append(Vector3(p.x,p.y,radius))
    return site

func gateway(site:Node3D,id:String) -> void:
    var kit:=Signs.new(library)
    kit.gateway()
    kit.finish(site,199.)
    _mark(site,"village_limit",id)
    var s:=chain(id,Vector2(site.position.x,site.position.z))
    site.set_meta("s",s)
    site.set_meta("travel",signf(tangent(id,s).dot(Vector2(-site.basis.z.x,-site.basis.z.z))))

func dress(street:Node3D) -> void:
    town=street
    paint=Paint.new(self)
    for existing in town.get_children():
        var radius:=2.38
        if existing.name.begins_with("Verge"):radius=1.47
        if existing.name=="LastBus":radius=4.55
        if existing.name.begins_with("Post"):radius=3.20
        occupied.append(Vector3(existing.position.x,existing.position.z,radius))
    works.name="Traffic"
    town.add_child(works)
    _signals()
    _crossings()
    _bridges()
    _priority()
    _directions()
    _names()
    _lighting()
    _approaches()
    _drainage()
    _outdoor()
    paint.finish(works)
    paint=null
    works.set_meta("counts",inventory)
    print("TRAFFIC ",inventory," placement errors=",failures)

func _open(p:Vector2,margin:=.42) -> bool:
    if Roads.reserved(p,margin) or access(p,margin):return false
    for other in occupied:
        if p.distance_squared_to(Vector2(other.x,other.y))<pow(other.z+margin,2.):return false
    return true

# Use a short search along this approach to miss farm gates, the line of
# existing telegraph poles and, at acute junctions, the other carriageway.
func _verge(id:String,s:float,travel:float,over:float,drift:float,radius:float) -> Vector3:
    var step:=.64
    for i in range(0,1+floori(drift/step)):
        for side in [-1.,1.]:
            var at:float=s+side*i*step*travel
            if at<.0 or at>length_of(id):continue
            for e in [0.,.23,-.19,.47]:
                var p:=offset(id,at,(half(id)+over+e)*travel)
                if _open(p,radius):return Vector3(p.x,p.y,at)
            if i==0:break
    return Vector3.INF

func _fail(id:String,kind:String,p:Vector2) -> void:
    failures+=1
    push_error("Blocked %s on %s near %s"%[kind,id,p])

func _sign(kind:String,id:String,at:Vector2,travel:float,setback:float,drift:=4.5,over:=1.66,word:="",arrow:=1.) -> float:
    var s:=chain(id,at)-setback*travel
    var r:=.69 if kind in ["direction","chevron"] else .389
    var point:=_verge(id,s,travel,over,drift,r)
    if not point.is_finite():
        _fail(id,kind,pos(id,s))
        return s
    var p:=Vector2(point.x,point.y)
    var axis:=tangent(id,point.z,3.)*travel
    var site:=_site(kind,id,p,facing(-axis),2.6)
    site.set_meta("s",point.z)
    site.set_meta("travel",travel)
    site.set_meta("target",at)
    if not word.is_empty():
        site.set_meta("legend",word)
        site.set_meta("arrow",arrow)
    var terminal:=kind=="stop" and id==Q
    var key:="sign/%s/%s/%s/%s"%[kind,word,arrow,terminal]
    if library.has(key):
        var prototype:Node3D=library[key]
        for child in prototype.get_children():site.add_child(child.duplicate())
        if prototype.has_meta("studio"):site.set_meta("studio",prototype.get_meta("studio"))
    else:
        var kit:=Signs.new(library)
        kit.sign(kind,word,arrow)
        if terminal:
            kit.end_priority(3.256)
            site.set_meta("ends_priority",true)
        kit.finish(site,147.)
        library[key]=site
    return point.z

func _signals() -> void:
    # The bus corner is the only junction between paved roads in the centre.
    # After the outage the diamond and the inverted triangle still assign priority.
    for approach in [[C,1.,9.],[C,-1.,3.31],[D,1.,7.6]]:
        var id:String=approach[0]
        var travel:float=approach[1]
        # The shelter patrol crosses the mouth diagonally. Set the side
        # signal farther out on the same verge, clear of that walking line.
        var verge:=2.46 if id==D else 1.57
        var s:=_sign("signal_main" if id==C else "signal_side",id,MARKET_T,travel,approach[2],3.5,verge)
        paint.halt(id,s-3.65*travel,travel)
        paint.solid(id,s-6.*travel,11.)
        var warning:=78. if id==D else (73. if travel<0. else 67.)
        _sign("signal_ahead",id,MARKET_T,travel,warning,6.)

func _crossings() -> void:
    for row in [[C,Vector2(102,37)],[C,Vector2(58,-4)],[D,Vector2(-1,169)]]:
        var id:String=row[0]
        var s:=chain(id,row[1])
        paint.crossing(id,s)
        for direction in [-1.,1.]:
            _sign("crossing",id,row[1],direction,2.,.7,1.58)
    _sign("bus",C,Vector2(90,36),-1.,0.,1.4,1.57)
    paint.boarding(C,chain(C,Vector2(91,36)))

func _bridges() -> void:
    # On the single-track decks give the westbound leg priority.
    for pair in [["HorseBridge","HorseLane"],["WillowBridge","WillowStreet"],["HayBridge","ThreshingTrack"]]:
        var bridge:Dictionary=Plan.BRIDGES[pair[0]]
        _sign("bridge_wait",pair[1],bridge.at,1.,bridge.span*.5+4.,3.45,1.59)
        _sign("bridge_first",pair[1],bridge.at,-1.,bridge.span*.5+4.,3.45,1.59)
    for pair in [["MillBridge",C],["DairyBridge",D]]:
        var bridge:Dictionary=Plan.BRIDGES[pair[0]]
        paint.solid(pair[1],chain(pair[1],bridge.at),bridge.span*.5+14.)
        for end in [-1.,1.]:
            for bank in [-1.,1.]:
                _rail(pair[1],bridge,end,bank)

func _rail(id:String,bridge:Dictionary,end:float,bank:float) -> void:
    var start:float=bridge.span*.5+.048
    # A short flared run-out off each abutment. Stop early at Weir Path.
    var count:=1 if id==C and end<0. and bank>0. else 2
    for i in count:
        # Both abutments are straight along X. A fixed run avoids a gap
        # between the beams where the approach centreline starts to curve.
        var angle:=.049
        var along:float=1.6+3.19*i
        var reach:float=bridge.width*.5-.10+sin(angle)*along
        var p:Vector2=bridge.at+Vector2((start+along*cos(angle))*end,reach*bank)
        var yaw:float=(PI if bank>0. else 0.)-end*bank*angle
        var site:=_site("guardrail",id,p,yaw,1.81)
        var kit:=Signs.new(library)
        kit.surface=land.surface_height_at
        kit.footing=site.transform
        kit.prop("roadside_guardrail",{"Porcelain":Signs.ZINC,"Trim":Signs.BACK},false)
        kit.solid(Vector3(0,.385,0),Vector3(3.174,.773,.159))
        for x in [-1.19,1.19]:
            kit.box(Vector3(x,.615,.105),Vector3(.089,.074,.021),Signs.WHITE if bank<0. else Signs.RED)
        kit.finish(site,115.)

func _priority() -> void:
    # Every road-sized minor approach to the asphalt has a control. The shared
    # endpoints are exact survey knots, so no assumption of a square grid.
    for id:String in Plan.STREETS:
        if Plan.STREETS[id].kind!=1:continue
        var path:=Roads.path(id)
        for travel in [-1.,1.]:
            var at:Vector2=path[-1] if travel>0. else path[0]
            for major in PAVED:
                var s:=chain(major,at)
                if pos(major,s).distance_to(at)>.1:continue
                var blind:bool=id in ["MillStreet","WillowStreet","StationYard","GranaryStreet","LimePits"] or (id=="BellLane" and travel>0.)
                # Keep the signs visible from the approach, including under
                # the low branches on Forge Row and the hedge by the dairy.
                if id=="MillStreet" and travel>0.:
                    _sign("stop",id,at,travel,14.8,2.,1.29)
                elif id=="ForgeRow":
                    _sign("yield",id,at,travel,6.73,2.,1.09)
                elif id in ["HorseLane","ElmRoad"]:
                    _sign("yield",id,at,travel,10.84,2.,1.19)
                else:
                    _sign("stop" if blind else "yield",id,at,travel,7.15,10.,1.48)
                break
    var halt:=_sign("stop",Q,PIT_FORK,-1.,7.8)
    paint.halt(Q,halt,-1.)
    paint.solid(Q,halt+7.,10.)
    for row in [[C,Vector2(-319,-166)],[C,Vector2(-37,-176)],[C,PIT_FORK],
            [C,Vector2(68,-37)],[C,Vector2(114,36)],[C,Vector2(205,-22)],[C,Vector2(307,24)],
            [D,Vector2(-210,352)],[D,Vector2(3,220)],[D,Vector2(15,137)],[D,Vector2(42,74)],
            [Q,Vector2(153,-202)],[Q,Vector2(225,-283)]]:
        for travel in [-1.,1.]:
            if row[1]==PIT_FORK:
                _sign("priority_turn",C,PIT_FORK,travel,12.,8.,1.66,"",travel)
            elif row[1]==Vector2(114,36) and travel>0.:
                _sign("priority",C,row[1],travel,5.35,1.4)
            else:
                _sign("priority",row[0],row[1],travel,12.,10.)

func _approaches() -> void:
    for gate in town.get_children():
        if gate.get_meta("kind","")!="village_limit":continue
        var id:String=gate.get_meta("road")
        var inbound:float=gate.get_meta("travel")
        _sign("priority",id,pos(id,gate.get_meta("s")),inbound,-12. if id==D else -24.,5.)
    # The final 30 m lead to the yield plate on the unpowered signal.
    _sign("priority_end",D,MARKET_T,1.,37.6,1.3)
    # A single reduced-speed block between Station Yard and the bank.
    _sign("speed",D,Vector2(3,220),1.,-17.,4.,1.66,"40")
    _sign("speed",D,Vector2(15,137),-1.,-16.,4.,1.66,"40")
    for travel in [-1.,1.]:
        _sign("livestock",D,Vector2(-199,340),travel,71.,8.)
        # Timber wheel boards rise above the gravel. The decks themselves are
        # wider than the tracks, so warn of the bump, not a false narrowing.
        for pair in [["HorseBridge","HorseLane"],["WillowBridge","WillowStreet"],["HayBridge","ThreshingTrack"]]:
            var bridge:Dictionary=Plan.BRIDGES[pair[0]]
            _sign("uneven",pair[1],bridge.at,travel,bridge.span*.5+59.,8.,1.51)

func _directions() -> void:
    # Follow all three turns to the chalk pit. Infer the arrow from the
    # outgoing branch, including the approach via Mill Street to the dairy.
    for row in [[C,"MillStreet",0,"МЛИН"],[C,Q,0,"КАР’ЄР"],
            [C,"GranaryStreet",0,"ЗЕРНОСКЛАД"],[D,"MillStreet",-1,"ФЕРМА"],
            [Q,"LimePits",0,"КАР’ЄР"],["LimePits","QuarrySpur",0,"КАР’ЄР"]]:
        var id:String=row[0]
        var branch:=Roads.path(row[1])
        var at:Vector2=branch[row[2]]
        var out:=at.direction_to(branch[1 if row[2]==0 else -2])
        var turn:=signf(tangent(id,chain(id,at)).cross(out))
        for travel in [1.,-1.]:
            _sign("direction",id,at,travel,34.,8.,2.08,row[3],travel*turn)
    _sign("repair",D,Vector2(40,90),1.,16.,6.)
    _sign("dead_end","QuarrySpur",Vector2(327,-216),1.,-9.)
    _sign("works","QuarrySpur",Vector2(403,-280),1.,63.,6.)
    _bend("FerryLane",Vector2(-147,86),1.)
    _bend("MillStreet",Vector2(-328,-130),-1.)

func _bend(id:String,at:Vector2,side:float) -> void:
    # One board on the outside of the bend, perpendicular to the sightline.
    var s:=chain(id,at)
    var before:=pos(id,s-21.)
    for delta in [4.,6.,2.,8.,0.,-2.,10.]:
        var p:=offset(id,s+delta,-side*(half(id)+2.12))
        if not _open(p,1.12):continue
        var site:=_site("chevron",id,p,facing(p.direction_to(before)),3.)
        var kit:=Signs.new(library)
        kit.sign("chevron","",side)
        kit.finish(site)
        return
    _fail(id,"chevron",at)

# Local names follow the survey's English map labels. Only inhabited streets
# and the decision points on longer routes get a pair of enamel blades.
const NAMES={
    C:"ЧУМАЦЬКИЙ ШЛЯХ",Q:"КАР’ЄРНА ДОРОГА",D:"МОЛОЧНА ДОРОГА",
    "BellLane":"ДЗВОНОВИЙ ПРОВ.","WillowStreet":"ВУЛ. ВЕРБОВА",
    "OrchardRoad":"САДОВА ДОРОГА","MillStreet":"ВУЛ. МЛИНОВА",
    "GranaryStreet":"ВУЛ. ЗЕРНОВА","HorseLane":"КІННИЙ ПРОВ.",
    "CemeteryLane":"ЦВИНТАРНИЙ ПРОВ.","LimeLane":"ВАПНЯНИЙ ПРОВ.",
    "LindenRow":"ЛИПОВИЙ РЯД","AlderStreet":"ВУЛ. ВІЛЬХОВА",
    "BakeryLane":"ПЕКАРСЬКИЙ ПРОВ.","FerryLane":"ПЕРЕВОЗНИЙ ПРОВ.",
    "LowerBank":"НИЖНЯ НАБЕРЕЖНА","PottersLane":"ГОНЧАРНИЙ ПРОВ.",
    "SchoolLane":"ШКІЛЬНИЙ ПРОВ.","EastYards":"СХІДНІ ДВОРИ",
    "ChalkRoad":"КРЕЙДЯНА ДОРОГА","ApiaryLane":"ПАСІЧНИЙ ПРОВ.",
    "ElmRoad":"В’ЯЗОВА ДОРОГА",
    "CooperStreet":"ВУЛ. БОНДАРСЬКА","StationYard":"СТАНЦІЙНИЙ ДВІР",
    "PlumLane":"СЛИВОВИЙ ПРОВ.","PoplarLane":"ТОПОЛИНИЙ ПРОВ.",
    "RyeLane":"ЖИТНІЙ ПРОВ.",
    "KilnLane":"ПІЧНИЙ ПРОВ.","WagonRoad":"ВОЗОВА ДОРОГА",
    "PearLane":"ГРУШЕВИЙ ПРОВ.","BarleyRoad":"ЯЧМІННА ДОРОГА",
    "BeechLane":"БУКОВИЙ ПРОВ.","ThresherLane":"МОЛОТИЛЬНИЙ ПРОВ."}

func _names() -> void:
    # Through street, intersecting street, start/end of the latter.
    for pair in [[C,D,-1],[C,"OrchardRoad",0],[C,"WillowStreet",-1],[C,"BellLane",0],
            [C,"CemeteryLane",0],[C,Q,0],[C,"MillStreet",0],[C,"GranaryStreet",0],
            [C,"HorseLane",0],[C,"BakeryLane",0],[C,"LimeLane",0],[C,"KilnLane",0],
            [C,"EastYards",0],[C,"CemeteryLane",-1],[C,"OrchardRoad",-1],
            [D,"AlderStreet",-1],[D,"StationYard",0],[D,"LowerBank",-1],[D,"PlumLane",0],
            [D,"PoplarLane",0],[D,"FerryLane",-1],[D,"MillStreet",-1],
            [Q,"ChalkRoad",0],[Q,"ElmRoad",-1],["BellLane","ApiaryLane",0],
            ["CemeteryLane","BeechLane",0],["WillowStreet","AlderStreet",0],
            ["WillowStreet","SchoolLane",-1],["WillowStreet","LowerBank",0],
            ["MillStreet","WillowStreet",0],["MillStreet","BakeryLane",-1],
            ["MillStreet","FerryLane",0],["MillStreet","RyeLane",-1],
            ["RyeLane","WagonRoad",-1],["LimeLane","PottersLane",0],
            ["LimeLane","LindenRow",0],["OrchardRoad","PlumLane",-1],
            ["OrchardRoad","CooperStreet",-1],["OrchardRoad","GranaryStreet",-1],
            ["GranaryStreet","ThresherLane",-1],["BarleyRoad","PearLane",-1]]:
        _blades(pair[0],pair[1],Roads.path(pair[1])[pair[2]])

func _blades(a:String,b:String,knot:Vector2) -> void:
    var sa:=chain(a,knot)
    var sb:=chain(b,knot)
    assert(pos(a,sa).distance_to(knot)<.1,"%s does not join %s here"%[a,b])
    var yaw:=-tangent(a,sa,7.).angle()
    var other:=-tangent(b,sb,7.).angle()
    var turn:=wrapf(other-yaw-PI*.5,-PI*.5,PI*.5)
    for dist in [5.75,6.8,4.6,8.2,9.65,11.,13.2]:
        for corner in [Vector2(-1,-1),Vector2(1,1),Vector2(-1,1),Vector2(1,-1)]:
            var s:float=sa+dist*corner.x
            if s<0. or s>length_of(a):continue
            var p:=offset(a,s,corner.y*(half(a)+1.86))
            if not _open(p,.76):continue
            var site:=_site("names",a,p,yaw,2.41)
            site.set_meta("other",b)
            site.set_meta("target",knot)
            site.set_meta("legend",NAMES[a]+" / "+NAMES[b])
            site.set_meta("skew",turn)
            var kit:=Signs.new(library)
            kit.blades(NAMES[a],NAMES[b],turn)
            kit.finish(site,91.)
            return
    _fail(a,"nameplate "+b,knot)


func _lighting() -> void:
    # Fill gaps between wired lamps at crossings, work entrances and the safe
    # house. The normal dusk/power-failure selection handles the new fittings.
    for row in [[C,56,-13,-1.],[C,62,18,1.],[C,94,36,-1.],[C,116,35,1.],
            [C,-313,-162,1.],[C,-9,-174,-1.],[C,295,15,1.],[C,200,-20,1.],
            [Q,152,-201,-1.],[Q,231,-296,1.],[D,-191,332,-1.],[D,-1,169,-1.],
            [D,0,190,1.],[D,23,128,1.],[D,54,54,-1.],["MillStreet",-325,-121,1.],
            ["BellLane",145,-16,-1.],["GranaryStreet",322,206,1.],
            ["GranaryStreet",324,224,-1.],["WillowStreet",-51,40,1.]]:
        var id:String=row[0]
        var s:=chain(id,Vector2(row[1],row[2]))
        var point:=_verge(id,s,row[3],1.73,7.5,.613)
        if not point.is_finite():
            point=_verge(id,s,-row[3],1.78,6.5,.613)
        if not point.is_finite():
            _fail(id,"lamp",pos(id,s))
            continue
        var p:=Vector2(point.x,point.y)
        var inward:=p.direction_to(pos(id,point.z))
        var site:=_site("streetlight",id,p,-inward.angle(),3.2)
        site.set_meta("lamp",Vector3(1.31,5.71,0))
        var kit:=Signs.new(library)
        kit.prop("streetlight",{"Cylinder0":Signs.DARK,"Cylinder1":Signs.POST,
            "Box2":Signs.ZINC,"Box3":Signs.BACK,"Box4":Signs.WHITE})
        kit.sleeve(0,-.25,.082,.166,Signs.BACK)
        kit.finish(site,154.)

func _drainage() -> void:
    # Short service runs in the built-up areas, no lids out on the farms.
    for row in [[C,79,34,1.02],[C,44,-161,.91],[C,83,-79,-1.33],[C,58,-16,.79],
            [C,61,13,-1.23],[C,108,37,.91],[C,146,25,-1.08],[C,203,-22,.91],
            [C,-312,-160,-.86],[C,-261,-136,1.04],[C,-4,-175,-1.11],
            [D,58,49,-1.19],[D,41,91,.98],[D,19,132,-.91],[D,-1,176,1.07],
            [D,1,210,1.08],[D,-198,339,-.88],[Q,86,-171,1.04],[Q,152,-202,.94]]:
        var s:=chain(row[0],Vector2(row[1],row[2]))
        _iron(row[0],s,row[3],false)
    for row in [[C,59,8,-1.],[C,65,21,1.],[C,96,36,1.],[C,109,36,-1.],
            [C,120,35,1.],[C,-314,-162,1.],[D,-1,177,1.],[D,-1,187,1.],
            [D,41,96,1.],[D,48,63,-1.]]:
        var s:=chain(row[0],Vector2(row[1],row[2]))
        _iron(row[0],s,(half(row[0])-.349)*row[3],true)

func _iron(id:String,s:float,lateral:float,grate:bool) -> void:
    var p:=offset(id,s,lateral)
    var model:="storm_drain_grate" if grate else "manhole_cover"
    var site:=_site(model,id,p,-tangent(id,s).angle(),0.)
    var kit:=Signs.new(library)
    kit.surface=land.surface_height_at
    kit.footing=site.transform
    # The ground, feet and wheels use the unmodified road collision. Sink the
    # casting into the grade, retaining only the lip and the raised relief.
    if grate:
        kit.box(Vector3(0,-.015,0),Vector3(.725,.039,.417),Color("201e1a"))
        kit.frame.origin.y=-.039
        kit.prop(model,{"Trim":Color("453f37"),"Porcelain":Color("65594d")},false)
    else:
        kit.sleeve(0,-.044,.004,.419,Color("3f3a34"))
        kit.frame.origin.y=-.027
        kit.prop(model,{"Trim":Color("65574a"),"Porcelain":Color("484238")},false)
    kit.finish(site,57.)
    site.get_node("Metalwork").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _outdoor() -> void:
    # The road is the approach, not a placement line. Clusters sit on the
    # open side of each existing facade, clear of doors and loading lanes.
    _yard("Market",C,[
        ["cycles",101.52,29.94,.022],["public_payphone",97.74,26.52,.63],
        ["concrete_bollard",104.03,30.76],["concrete_bollard",112.6,30.58],
        ["concrete_bollard",104.35,28.91],["concrete_bollard",112.83,28.72],
        ["wheelbarrow",91.8,20.65,-.7],["wooden_shipping_crate",92.24,10.54,.23],
        ["delivery",119.64,20.68,-.28],["collection",122.59,20.73,-.13]])
    _yard("Green",C,[
        ["trash_bin",80.21,22.65],["park_bench",68.82,10.18,2.78],
        ["seat",84.12,-28.43,-1.46],["concrete_bollard",80.45,-13.54],
        ["concrete_bollard",78.24,-20.72]])
    _yard("Militia",D,[
        ["seat",3.03,175.1,-1.57],["bicycle_rack",3.02,185.94,-1.57],
        ["concrete_bollard",2.95,178.51],["concrete_bollard",2.95,183.52]])
    _yard("Mill","MillStreet",[
        ["cycles",-315.04,-128.73,-1.562],["trash_bin",-313.1,-115.83],
        ["wheelbarrow",-306.23,-112.73,.44],["delivery",-307.27,-116.1,1.51]])
    _yard("Repair",D,[
        ["shop",52.31,85.89,-1.51],["oil",53.1,94.77,-1.67],
        ["loose_vehicle_tire",56.75,98.9,-.5],["construction_sawhorse",50.01,85.26,.28]])
    _yard("Dairy",D,[
        ["industrial_water_tank",-197.44,309.41,.66],["wheelbarrow",-198.86,325.58,.11],
        ["wooden_pallet",-196.78,311.77,1.62],["wooden_fence_section",-197.67,327.11,-.12]])
    _yard("Depot","GranaryStreet",[
        ["delivery",318.21,204.78,1.5],["sacks",317.9,206.47,.18],
        ["wheelbarrow",314.13,224.16,-1.23],["wooden_shipping_crate",311.24,224.27,.19]])
    _yard("Machinery","GranaryStreet",[
        ["oil",329.71,202.24,-1.46],["portable_generator",329.6,213.61,.044],
        ["loose_vehicle_tire",328.77,216.12],["wooden_pallet",337.63,218.89,.15]])
    _yard("Substation",C,[
        ["electrical_transformer_box",.28,-191.55,1.392],["cables",-13.38,-185.86,.08],
        ["cable_spool",-14.92,-187.28],["screen",.51,-194.56],
        ["utility_pole",-21.65,-192.,-PI*.5]])
    _yard("Winnowing",C,[
        ["carpentry",-355.69,-171.9,-.7],["sacks",-354.99,-175.96,-.03],
        ["wheelbarrow",-355.43,-189.87,.18]])
    _yard("Tower",Q,[
        ["stacked_concrete_pipes",251.33,-266.58,-2.6],["construction_sawhorse",249.2,-266.36,-.93]])
    _yard("WhiteCut","QuarrySpur",[
        ["warning",410.41,-282.72,-.329],["stacked_concrete_pipes",410.55,-285.63,-.37],
        ["stacked_concrete_pipes",412.12,-285.78,-.31],["cables",398.52,-284.01,-.31],
        ["steel_oil_drum",397.32,-285.85],["traffic_cone",400.08,-282.58,.48]])
    # A few widely separated outbuildings. Keep both the approach and the
    # full width of the wagon openings untouched.
    const Fields=preload("res://scripts/terrain/verbove_farmsteads.gd")
    # Offsets from the nearest gable end, then a fraction of building depth.
    # These spaces are clear of the older buckets, logs and field equipment.
    const equipment={
        "LongStubble":["wheelbarrow",2.79,-.15],
        "SledWay":["wooden_pallet",1.24,0.],
        "HighRidge":["folding_stepladder",-1.5,.43],
        "Barley":["wheelbarrow",-1.5,.43],
        "LowerChalk":["wooden_shipping_crate",-1.24,.32],
        "Rye":["construction_sawhorse",-1.24,.43],
        "Hops":["wooden_shipping_crate",-1.24,0.],
        "Bee":["folding_stepladder",-1.24,-.29],
        "Birch":["construction_sawhorse",-1.24,.32],
        "Wagon":["wheelbarrow",-1.24,-.29],
        "Milk":["steel_oil_drum",-1.5,0.],
        "Pear":["wooden_shipping_crate",1.24,-.41]}
    for farm in Fields.SITES:
        if not equipment.has(farm.id):continue
        var yaw:=deg_to_rad(farm.angle)
        var row:Array=equipment[farm.id]
        var x:float=farm.span.x*.5*signf(row[1])+row[1]
        var p:Vector2=farm.at+Vector2(x,farm.span.y*row[2]).rotated(-yaw)
        var road:=""
        var best:=INF
        for r in Roads.nearby(farm.lane):
            var d:=Roads.edge(farm.lane,r)
            if d<best:
                road=r[5]
                best=d
        _yard(farm.id,road,[[row[0],p.x,p.y,yaw+.15]])

func _yard(label:String,id:String,slots:Array) -> void:
    for row in slots:
        var site:=_site("yard",id,Vector2(row[1],row[2]),row[3] if row.size()>3 else 0.)
        site.set_meta("place",label)
        var kit:=Furnishings.new(library)
        kit.furnish(site,land.surface_height_at,row[0])
