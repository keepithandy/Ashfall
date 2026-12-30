extends RefCounted
## The original plot marks are patch centres, never a uniform lawn.
## Keep both porch turns, the measured through line and the drain clear.
const Layouts = preload("res://tools/art/household/layouts.gd")
const Kit = preload("res://tools/art/reclamation/kit.gd")
const Meadow = preload("res://tools/art/reclamation/meadow.gd")
const Trees = preload("res://tools/art/reclamation/trees.gd")
const Garden = preload("res://scripts/levels/reclamation/garden.gd")
const TREES := ["aspen_1","aspen_2","pear_1","pear_2","birch_1","birch_2"]
const CLIMBERS := ["ivy","hop"]
var k: Kit
var garden := Garden.new()
var bunches := {}
var accents := []
var lawn := Rect2()
var walls := Rect2()

func _init(kit: Kit) -> void:
    k = kit

func build(distant: Kit) -> void:
    garden.name = "Garden"
    k.root.add_child(garden)
    k.rng.seed = hash("groundcover-"+str(k.plan.id))
    var l: Vector2 = k.plan.fence[0][1]
    var corner: Vector2 = k.plan.fence[4][1]
    lawn = Rect2(Vector2(l.x,corner.y),Vector2(corner.x-l.x,l.y-corner.y))
    walls = Rect2(Vector2.ZERO,k.plan.size).grow(k.wall)
    for plant: String in k.plan.yard:
        if plant in TREES:
            continue
        elif plant in CLIMBERS:
            _vine(plant)
        else:
            accents.append(plant)
    _canopy()
    _thickets(distant)
    k.rng.seed = hash("cover-"+str(k.plan.id))
    _carpet()
    _patches()
    _fringe()
    _inside()
    if k.plot=="W04":
        var x: float = k.plan.root.x
        var z := walls.end.y+.12
        for i in 3:
            k.span("timber",k.at(x+i*.292,z),Vector3(x+i*.292+.042,4.93,z),.048,.061)
        for i in 9:
            k.box("oak",Vector3(x+.27,.33+i*.54,z),Vector3(1.17,.044,.068))
        _clump("hop",Vector3(x+.24,1.69,z-.181),.05,Vector3(1.27,1.45,.995))
    if k.plot=="E03":
        for i in 23:
            var p: Vector2 = k.plan.root+Vector2.from_angle(k.pick(-PI,PI))*k.pick(.13,1.56)
            if _clear(p,.07):
                k.ellipsoid("wine" if i%3==0 else "moss",k.at(p.x,p.y,.035),Vector3(.041,.038,.045),Vector3.ZERO,7)
    k.hand_off("YardDetails",59)
    for id: String in bunches:
        var list: Array = bunches[id]
        var buffer := PackedFloat32Array()
        buffer.resize(list.size()*12)
        for i in list.size():
            var tr: Transform3D = list[i]
            for r in 3:
                var start := i*12+4*r
                buffer[start] = tr.basis.x[r]
                buffer[start+1] = tr.basis.y[r]
                buffer[start+2] = tr.basis.z[r]
                buffer[start+3] = tr.origin[r]
        garden.plants.append(load(Layouts.YARD+id+".scn"))
        garden.transforms.append(buffer)
    k.root.set_meta("yard_palette",PackedStringArray(k.plan.yard))

func _clump(id: String,at: Vector3,angle: float,scale: Vector3,up := Vector3.UP) -> void:
    var axes := Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,angle)
    if not bunches.has(id):
        bunches[id] = []
    bunches[id].append(Transform3D(axes.scaled_local(scale),at))

func _tree(id: String,p: Vector3,size: float,rot: float) -> void:
    garden.trees.append(load(Layouts.YARD+id+".scn"))
    garden.roots.append(Transform3D(Basis(Vector3.UP,rot).scaled(Vector3.ONE*size),p))

# A staggered grove outside the access strips. Split the canopy between
# the back corners, the weathered face and the broken edge of the roof.
func _canopy() -> void:
    k.rng.seed = hash("canopy-"+str(k.plan.id))
    var side := -1. if k.plan.window.x<k.width*.5 else 1.
    var featured := ""
    for id: String in k.plan.yard:
        if id in TREES:
            featured = id
    var fruit := "pear_1" if k.plot.hash()%2 else "pear_2"
    var silver := "birch_2" if k.plot.hash()%2 else "aspen_1"
    var species := featured if not featured.is_empty() else fruit
    var edge := k.width+1.27 if side>0 else -1.27
    var other := -1.33 if side>0 else k.width+1.33
    var face := Vector2(edge,k.depth+.94)
    match k.plot:
        "N01": face = Vector2(1.22,k.depth+1.997)
        "E02": face = Vector2(-1.72,k.depth*.783)
        "E03": face = Vector2(k.width+.907,k.depth+1.15)
        "N08": face = Vector2(k.width-.22,k.depth+1.272)
        "N06": face = Vector2(k.width+.728,k.depth-.044)
    _find_root(species,face,k.pick(.838,1.045),1.53)
    _find_root(silver,Vector2(other,k.pick(.23,3.96)),k.pick(.72,1.04),1.86)
    _find_root(fruit,Vector2(edge,k.pick(-1.52,.58)),k.pick(.68,.953),1.71)
    if k.plot not in ["N01","N05","C03"]:
        var tree_id: String = ["birch_1","pear_1","aspen_2","pear_2"][k.plot.hash()%4]
        _find_root(tree_id,Vector2(other,k.depth+k.pick(-1.67,1.591)),k.pick(.64,.858),2.3)
    if k.plan.rank>=3:
        _find_root("aspen_2",Vector2(edge+side*.092,k.depth*k.pick(.45,.729)),k.pick(.803,1.029),1.51)
    for i in k.plan.room_trees.size():
        var p: Vector3 = k.plan.room_trees[i]
        _tree("aspen_2" if i==0 else "aspen_1",Vector3(p.x,.015,p.y),[.82,.537,.389][i],i*1.81+.35)
    # Thickets rise from floor joints only in open shells. Leave the
    # search faces and door arcs free on both sides of each room.
    match k.plot:
        "N01":
            _find_root("birch_2",Vector2(k.width+.826,k.depth+.264),.895,1.57)
        "N05":
            _find_root("aspen_1",Vector2(3.24,k.depth+1.01),.866,1.38)
        "C03":
            _find_root("pear_1",Vector2(2.977,k.depth+.954),.834,1.44)
        "C04":
            _find_root("birch_1",Vector2(1.289,k.depth+1.26),1.129,1.57)
        "N03","S02","W01","E05":
            _find_root("aspen_2",Vector2(k.width-1.097,k.depth+1.32),.768,1.225)
        "N06","N07","S05","W04":
            _find_root("pear_2",Vector2(.599,k.depth+1.65),.733,1.213)
        "W02","S01","C08":
            _find_root("birch_2",Vector2(3.323,k.depth+.999),.85,1.35)
        "E02","N08":
            _find_root("aspen_1",Vector2(k.width*.5+side*1.312,k.depth+1.121),.691,1.14)
        "E03":
            _find_root("pear_1",Vector2(k.width-1.516,k.depth+1.325),.834,1.54)
        "W03":
            _find_root("aspen_1",Vector2(6.986,k.depth+.967),.748,1.01)
            _find_root("aspen_2",Vector2(3.63,k.depth+1.196),.652,.88)
        "E01":
            _tree("aspen_1",Vector3(1.153,.015,8.22),.831,.27)
            _tree("birch_1",Vector3(2.168,.015,8.051),.682,-1.39)
            _find_root("aspen_2",Vector2(2.88,k.depth+1.32),.935,1.18)
        "E04":
            _tree("aspen_2",Vector3(4.411,.015,8.21),.747,-.641)
            _tree("aspen_1",Vector3(5.512,.015,8.15),.527,1.928)
            _find_root("birch_1",Vector2(6.23,k.depth+.994),.849,1.12)

func _find_root(id: String,ideal: Vector2,size: float,space: float) -> void:
    # A different resident's garden can fill the near corner. Search the
    # entire plot while preserving both root spacing and walking clearances.
    var candidates := 220 if k.plan.has("blueprint") else 52
    for i in candidates:
        var p := ideal+Vector2.from_angle(i*2.399963)*i*.074
        if not lawn.grow(-.255).has_point(p) or not _clear(p,.488):
            continue
        if walls.grow(.399).has_point(p):
            continue
        var overlap := false
        for root in garden.roots:
            if p.distance_to(Vector2(root.origin.x,root.origin.z))<space:
                overlap = true
                break
        if overlap:
            continue
        _tree(id,k.at(p.x,p.y,-.031),size,k.pick(0,TAU))
        return
    push_error(str(k.plan.id)+" no planting pocket for "+id)

func _thickets(distant: Kit) -> void:
    var trees := Trees.new(k,distant)
    k.rng.seed = hash("hedgerow-"+k.plot)
    var selected := PackedVector2Array()
    var center: Vector2 = k.plan.root
    var sign_x := signf(center.x-k.width*.5)
    # Pick some volunteers under the secondary canopy, away from the
    # principal bed. Preserve the gate and the outer shoulder of the path.
    for root: Transform3D in garden.roots:
        var at := Vector2(root.origin.x,root.origin.z)
        if at.y<k.depth-1.281 or at.distance_to(center)<1.51:
            continue
        for j in 4:
            var p := at+Vector2.from_angle(j*2.39+k.pick(-.43,.43))*k.pick(.31,.898)
            if walls.grow(.375).has_point(p) or not _clear(p,.455):
                continue
            selected.append(p)
            trees._shrub(k.at(p.x,p.y,-.017),k.pick(.762,1.295))
            break
    var under_canopy := selected.size()
    for i in 111:
        var p := center+Vector2(k.pick(-1.438,1.414),k.pick(.156,1.207))
        if i>=28:
            var row: Vector3 = k.plan.growth[i%k.plan.growth.size()]
            p = Vector2(row.x,row.y)+Vector2.from_angle(i*2.4)*k.pick(0,.592)
        if not _clear(p,.287) or walls.grow(.375).has_point(p):
            continue
        var near := false
        for pt in selected:
            if pt.distance_to(p)<.729:
                near = true
                break
        if near:
            continue
        selected.append(p)
        var height := k.pick(.54,1.18)
        if p.y<k.depth or absf(p.x-center.x)>1.0:
            height *= k.pick(1.1,1.664)
        trees._shrub(k.at(p.x,p.y,-.012),height)
        if selected.size()>=under_canopy+12+k.plan.rank:
            break
    if k.plan.rank>=3 and k.plot!="W04":
        var x := clampf(k.plan.window.x+.57*sign_x,.42,k.width-.42)
        var p := Vector2(x,k.depth-.172)
        if _interior_clear(p,0.,.174):
            trees._shrub(Vector3(p.x,.012,p.y),.651)
    k.hand_off("Trunks",103)
    trees.twigs.finish("Twigs",62,true)
    if not trees.under.is_empty():
        trees._foliage("Scrub",trees.under,2)
    k.root.set_meta("thickets",selected.size())

func _interior_clear(p: Vector2,y: float,margin: float) -> bool:
    if not k.clear_route(p,.67+margin):
        return false
    for f: Dictionary in k.fixtures:
        var point: Vector3 = f.pose.affine_inverse()*Vector3(p.x,y,p.y)
        if absf(point.y)<.25 and absf(point.x)<f.width*.5+margin and absf(point.z)<f.depth*.5+margin:
            return false
    return true

func _vine(id: String) -> void:
    var door: Array = k.plan.doors[0]
    var door_x: float = (door[3]+door[5]*.5)*.01
    var window_x: float = k.plan.window.x
    var sign_x := signf(window_x-door_x)
    var x := window_x+sign_x*.568
    var z := walls.end.y-.174
    var base := k.grade(x,z+.253)
    var top := 1.83 if id=="ivy" else 2.414
    var scale := (top-base)/(1.12 if id=="ivy" else 2.07)
    _clump(id,Vector3(x,base-.026,z),0.,Vector3(.944,scale,1.))
    if id=="ivy":
        _clump("ivy",Vector3(x+sign_x*.286,top-.468,z),.026,Vector3(.732,.923,1.04))
    elif k.plot in ["C03","C04","C06"]:
        _clump("hop",Vector3(x-sign_x*.313,base,z-.013),-.04,Vector3(.657,scale*.83,1.1))
    if k.plot in ["W02","C03","E01","N05","C06"]:
        _clump("ivy",Vector3(window_x+sign_x*.22,.962,k.depth+.134),PI,Vector3(.624,.781,.826))

func _clear(p: Vector2,r: float) -> bool:
    if not lawn.has_point(p) or walls.grow(.021).has_point(p):
        return false
    for pad: Rect2 in k.pads:
        if pad.grow(r).has_point(p):
            return false
    if Geometry2D.get_closest_point_to_segment(p,k.plan.drain[0],k.plan.drain[1]).distance_to(p)<.148+r:
        return false
    return k.clear_route(p,.59+r)

func _soil(key: String,p: Vector2,factor: float) -> void:
    var point := k.at(p.x,p.y)
    var slope := Vector3(k.grade(p.x-.17,p.y)-k.grade(p.x+.17,p.y),.34,k.grade(p.x,p.y-.17)-k.grade(p.x,p.y+.17)).normalized()
    if key=="leaves":
        point.y += .017
    else:
        point.y -= .025*factor
        slope = slope.lerp(Vector3.UP,.42).normalized()
    var wide := factor*k.pick(.79,1.14)
    _clump(key,point,k.pick(0,TAU),Vector3(wide,factor,wide),slope)

# Keep the same wind, earth layer, density and distance falloffs as the
# three earlier yards. Feed the scatter into shared clumps instead of
# baking another set of leaf prototypes per plot.
func _carpet() -> void:
    var cover := Meadow.new(k)
    cover._earth()
    cover._patches()
    cover._plantings()
    bunches["bent_grass"] = cover.grass
    bunches["rye"] = cover.straw
    bunches["clover"] = cover.clover
    bunches["fern"] = cover.ferns
    bunches["wild_carrot"] = cover.umbel
    bunches["burdock"] = cover.dock
    bunches["nettles"] = cover.shrub
    if not cover.weed.is_empty():
        bunches["fireweed"] = cover.weed

func _patches() -> void:
    if accents.is_empty():
        accents.append("nettles")
    var cereals := ["rye","clover","bent_grass"]
    for i in k.plan.growth.size():
        var row: Vector3 = k.plan.growth[i]
        var center := Vector2(row.x,row.y)
        var accent: String = accents[i%accents.size()]
        var reach := row.z
        if _clear(center,.102):
            _soil(accent,center,k.pick(.75,1.32))
        for j in 12+k.plan.rank*2:
            var p := center+Vector2.from_angle(k.pick(0,TAU))*k.pick(.026,reach*2.07)
            if not _clear(p,.051):
                continue
            var species: String = cereals[(j+i)%3]
            if j%7==0 and accent not in ["burdock","fern"]:
                species = accent
            elif j%10==0:
                species = "leaves"
            _soil(species,p,k.pick(.63,1.52))
    # Slope plants stop at the outside edges of the two return flights.
    if k.plot=="S05":
        for j in 22:
            var p := Vector2(k.pick(2.66,5.94),k.pick(-4.48,-4.17))
            if _clear(p,.12):
                _soil("fern",p,k.pick(.71,1.12))

func _fringe() -> void:
    for edge: PackedVector2Array in k.plan.fence:
        var count := ceili(edge[0].distance_to(edge[1])*6.)
        for j in count:
            var p := edge[0].lerp(edge[1],float(j)/count)
            p += p.direction_to(lawn.get_center())*k.pick(.051,.386)
            if not _clear(p,.105) or sin(p.x*2.+p.y*2.48)<-.51:
                continue
            _soil("rye" if j%4 else "bent_grass",p,k.pick(.88,1.56))
            if j%11==2:
                _soil("nettles",p,.953)

func _inside() -> void:
    if k.plan.rank<2:
        return
    var y: float = k.plan.damage_y
    var center: Vector2 = k.plan.window
    for i in (906 if k.plan.rank>2 else 122):
        var p := Vector2(k.pick(.083,k.width-.083),k.pick(.09,k.depth-.09))
        if k.plan.rank<=2:
            p = center+Vector2(k.pick(-.85,.85),-k.pick(.04,1.34))
        if not Geometry2D.is_point_in_polygon(p,k.plan.exposure) or not k.clear_route(p,.64):
            continue
        if not _interior_clear(p,y,.051):
            continue
        var key := "leaves"
        if k.plan.rank>=3 and i%3!=0:
            key = "clover" if i%2 else "bent_grass"
            if (p.y>k.depth-.74 or p.x<.36 or p.x>k.width-.36) and i%6==1:
                key = "nettles"
        _clump(key,Vector3(p.x,y+(.017 if key=="leaves" else -.008),p.y),k.pick(-PI,PI),Vector3.ONE*k.pick(.64,1.28))
    for root in garden.roots:
        var origin := root.origin
        if not Rect2(Vector2.ZERO,k.plan.size).has_point(Vector2(origin.x,origin.z)):
            continue
        for i in 98:
            var pos := Vector2(origin.x,origin.z)+Vector2.from_angle(k.pick(0,TAU))*k.pick(.081,.857)
            if not Rect2(Vector2.ZERO,k.plan.size).has_point(pos) or not _interior_clear(pos,0,.033):
                continue
            var key := "nettles" if i%4==1 else "bent_grass"
            _clump(key,Vector3(pos.x,.001,pos.y),k.pick(0,TAU),Vector3.ONE*k.pick(.48,1.015))
