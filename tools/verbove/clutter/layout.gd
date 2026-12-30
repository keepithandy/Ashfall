extends RefCounted
## Placement pass for this map only. The reusable scenes contain no
## survey coordinates, stream logic, roads or Verbove-specific path nodes.
const Land = preload("res://scripts/verbove/land.gd")
const Habitat = preload("res://scripts/verbove/habitat.gd")
const Roads = Land.Roads
const Plan = Roads.Plan
const Fields = Roads.Fields
const Sites = preload("res://scripts/terrain/verbove_farmsteads.gd")
const Clearance = preload("res://tools/verbove/clutter/clearance.gd")
const Groups = preload("res://tools/verbove/clutter/groups.gd")
const Stock = preload("res://tools/verbove/clutter/stock.gd")
const Layer = preload("res://scripts/verbove/ground_clutter.gd")
const FILE := "res://scenes/levels/verbove_clutter.scn"
const HOME := ["pantry_spill","kitchen_step","garden_pots","wash_day","rain_barrel","fallen_chair",
    "milk_round","kitchen_cabinet","apple_crate","brick_fall","stove_ash","field_tools","rotting_logs","garden_pots"]
const TOWN := ["bin_spill","bottle_cache","newspapers","pantry_spill","brick_fall","fallen_chair","leaf_drift","crate_stack"]
const MECHANIC := ["tool_chest","fuel_stain","drum_dump","roof_sheets","brick_fall","bin_spill","tool_chest","stove_ash","broken_hurdle"]
const COUNTRY := ["field_tools","broken_hurdle","milk_round","roof_sheets","rotting_logs","apple_crate","rain_barrel","crate_stack","tool_chest"]
const ROADSIDE := ["newspapers","bottle_cache","bin_spill","brick_fall","broken_hurdle","leaf_drift",
    "leaf_drift","fuel_stain","roof_sheets","rotting_logs","flood_line","birch_fall","pantry_spill"]
const NATURE := ["birch_fall","leaf_drift","bank_stones","leaf_drift","rotting_logs","birch_fall","leaf_drift","brush_heap","brush_heap"]
const RIVER := ["flood_line","bank_stones","leaf_drift","flood_line","bank_stones","birch_fall","cold_fire"]
const ORCHARD := ["apple_crate","apple_crate","garden_pots","leaf_drift","field_tools","broken_hurdle","crate_stack"]
const BIN := 18.
const OFFSET := Vector2(700.,750.)
const PIXELS := 2.
var land := Land.new()
var survey := Clearance.new()
var habitat := Habitat.new()
var stream := Layer.new()
var rng := RandomNumberGenerator.new()
var dimensions := {}
var occupancy := {}
var total := 0
var zones := {}
var uses := {}
var places := {}
var records := []
var max_error := 0.

func f(a: float,b: float) -> float:
    return rng.randf_range(a,b)

func pick(keys: Array) -> String:
    return keys[rng.randi_range(0,keys.size()-1)]

func bake() -> bool:
    stream.name = "GroundClutter"
    stream.footprint = Image.create(2800,3000,false,Image.FORMAT_R8)
    for key in Groups.GROUPS:
        var scene := load(Stock.OUT+key+".scn") as PackedScene
        stream.catalogue[key] = scene
        var item := scene.instantiate()
        dimensions[key] = [item.get_meta("radius"),item.get_meta("objects"),item.get_meta("extent")]
        item.free()
    rng.seed = 19800824
    focal_points()
    for h: Array in survey.houses:
        perimeter("yard",h[0],h[1],h[2],h[3],HOME,4,3.76)
    for name in Plan.PLACES:
        var scale: Vector3 = Plan.CIVIC[name]
        var mix := MECHANIC
        match name:
            "Church": mix = ["leaf_drift","brick_fall","garden_pots","rotting_logs","fallen_chair"]
            "Market","Militia": mix = TOWN
            "Dairy","Winnowing barn","Mill co-op": mix = COUNTRY
        perimeter("public",name,Plan.PLACES[name],Vector2(scale.x,scale.y),-scale.z,mix,6,4.69)
    for site: Dictionary in Sites.SITES:
        var barn := Sites.barn(site)
        var mix := COUNTRY+["tool_chest","fuel_stain"] if barn else COUNTRY
        if site.id in ["HighRidge","Pear","Bee"]:
            mix = ORCHARD+["roof_sheets","tool_chest"]
        perimeter("barn" if barn else "shed",site.id,site.at,site.span*.5,
            -deg_to_rad(site.angle),mix,6 if barn else 3,4.83)
    margins()
    shoulders()
    banks()
    clearings()
    accents()
    print("Surveyed ",survey.tally," obstacles. Groups ",records.size()," • objects ",total)
    print("Zones ",zones)
    print("Library ",uses)
    print("Cells ",stream.cells.size()," • maximum residual ",max_error)
    var scratch := OS.get_environment("GROUND_WORK")
    if scratch!="":
        var log := FileAccess.open(scratch+"/sites.json",FileAccess.WRITE)
        log.store_string(JSON.stringify(records))
        log.close()
    stream.set_meta("groups",records.size())
    stream.set_meta("objects",total)
    stream.set_meta("zones",zones)
    stream.set_meta("usage",uses)
    stream.set_meta("error",max_error)
    var scene := PackedScene.new()
    var ready := records.size()>900 and uses.size()==Groups.GROUPS.size() and scene.pack(stream)==OK
    stream.free()
    return ready and ResourceSaver.save(scene,FILE,ResourceSaver.FLAG_COMPRESS)==OK

func focal_points() -> void:
    # Select visible but off-route spots first so random scatter cannot
    # occupy the landmarks. Search locally if a tree or sign has moved.
    var anchors := [
        ["crate_stack",79.46,28.57,-.527,"LastBus"],["newspapers",90.76,30.512,-.31,"LastBus"],
        ["bin_spill",87.86,24.53,.56,"LastBus"],["leaf_drift",78.81,26.34,.22,"LastBus"],
        ["garden_pots",76.93,17.13,.29,"Noticeboard"],["wash_day",82.44,13.77,.85,"Well"],
        ["pantry_spill",92.78,18.83,-1.69,"FruitStand"],["apple_crate",93.63,14.14,-1.54,"FruitStand"],
        ["garden_pots",92.76,9.78,-1.81,"CabbageStand"],["crate_stack",97.33,22.47,-.68,"Market"],
        ["bin_spill",99.25,28.23,.383,"Market"],["bottle_cache",117.88,26.2,-.28,"Market"],
        ["newspapers",112.05,27.48,.03,"Market"],["brick_fall",91.9,-12.68,-1.84,"Church"],
        ["brush_heap",82.495,-23.169,-1.71,"Church"],["garden_pots",92.76,-32.77,-1.85,"Church"],["leaf_drift",75.157,-20.98,.06,"Church"],
        ["fallen_chair",81.37,-11.14,.92,"RiverBench"],["milk_round",-308.1,-113.5,-1.09,"MillStand"],
        ["crate_stack",-314.872,-114.536,-2.12,"MillStand"],["bin_spill",-314.835,-125.51,-.83,"MillStand"],
        ["drum_dump",65.22,100.32,1.759,"Repair"],["tool_chest",53.745,95.47,-1.321,"Repair"],["fuel_stain",54.11,85.531,-1.532,"Repair"],
        ["drum_dump",-405.24,105.44,-.78,"LongStubble"],["field_tools",286.52,343.39,.26,"Barley"],
        ["roof_sheets",-406.91,331.478,-2.1,"SledWay"],["apple_crate",-36.98,-389.41,2.167,"HighRidge"]
    ]
    for row in anchors:
        for attempt in 54:
            var p := Vector2(row[1],row[2])
            if attempt:
                p += Vector2.from_angle(f(-PI,PI))*sqrt(attempt/54.)*3.42
            if try_group(row[0],p,row[3]+f(-.24,.24),"landmark",row[4],3.16):
                break

func perimeter(zone: String,id: String,center: Vector2,half: Vector2,angle: float,keys: Array,
        target: int,spacing: float) -> void:
    var start := rng.randi_range(0,3)
    var placed := 0
    for attempt in target*33:
        var side := (start+attempt)%4
        var axis := Vector2.from_angle(side*PI*.5)
        var pad := f(1.47,3.47)+minf(3.75,attempt*.026)
        var dist := absf(axis.dot(half))+pad
        var span := absf(axis.orthogonal().dot(half))
        var offset := axis*dist+axis.orthogonal()*f(-span-.99,span+.99)
        var point: Vector2 = center+offset.rotated(angle)
        var yaw := (PI*.5)-angle-axis.angle()+f(-.537,.537)
        if try_group(pick(keys),point,yaw,zone,id,spacing):
            placed += 1
        if placed>=target:
            return

func margins() -> void:
    for farm: Dictionary in Fields.farms:
        var count := clampi(roundi(farm.length*.011),4,9)
        var length: float = farm.length/count
        var start := f(0.,length)
        var keys := ORCHARD if farm.crop==3 else ["field_tools","broken_hurdle","rotting_logs","brush_heap",
            "roof_sheets","leaf_drift","birch_fall","milk_round","leaf_drift"]
        for n in count:
            for i in 15:
                var t := fposmod(start+length*n+f(-.39,.39)*length,farm.length)
                var p := Fields.on_margin(farm,t,f(1.439,4.65))
                var outside := Fields.on_margin(farm,t,0.).direction_to(p)
                if Fields.in_gateway(farm,p,6.2):
                    continue
                if try_group(pick(keys),p,(PI*.5)-outside.angle()+f(-.734,.734),
                        "field",str(farm.number),11.67):
                    break

func shoulders() -> void:
    for id in Plan.STREETS:
        var pts := Roads.path(id)
        var width: float = Plan.STREETS[id].width*.5
        var next := f(3.32,15.51)
        var before := records.size()
        for j in range(1,pts.size()):
            var dist := pts[j-1].distance_to(pts[j])
            var along := pts[j-1].direction_to(pts[j])
            while next<dist:
                var point := pts[j-1]+along*next
                var side := -1. if rng.randf()<.5 else 1.
                var town := (point-Vector2(82,12)).length()<155.
                for trial in 12:
                    var edge := along.orthogonal()*side
                    var p := point+along*f(-4.37,4.36)+edge*(width+f(2.18,4.416+trial*.23))
                    var keys := ROADSIDE
                    if town:
                        keys = TOWN+["garden_pots","apple_crate","broken_hurdle"]
                    elif habitat.canopy(p)>.619 and rng.randf()<.72:
                        keys = NATURE+["cold_fire","bottle_cache"]
                    if try_group(pick(keys),p,(PI*.5)-(-edge).angle()+f(-.793,.793),"verge",id,7.65):
                        break
                    side = -side
                next += f(12.2,23.73) if town else f(20.974,41.377)
            next -= dist
        # The short walks through the centre may only have space for
        # a low drift beside a fence. Keep the same clearance as above.
        if records.size()==before:
            for trial in 65:
                var i := rng.randi_range(1,pts.size()-1)
                var along := pts[i-1].direction_to(pts[i])
                var edge := along.orthogonal()*(1. if trial%2==0 else -1.)
                var p := pts[i-1].lerp(pts[i],f(0.,1.))+edge*(width+f(2.07,5.67))
                if try_group(pick(["leaf_drift","newspapers","garden_pots"]),p,
                        (PI*.5)-(-edge).angle(),"verge",id,4.125):
                    break

func banks() -> void:
    for side in [-1.,1.]:
        var z := f(-729.,-717.)
        while z<737.:
            for i in 15:
                var y := z+f(-6.,6.)
                var p := Vector2(land.creek_x(y)+side*f(5.83,12.43+i*.38),y)
                if try_group(pick(RIVER),p,(PI*.5)*side+f(-.693,.63),"bank","River",10.15):
                    break
            z += f(20.31,36.39)

func clearings() -> void:
    # Jittered sampling prevents repeated rows at the scale of the map.
    # Keep rubbish clustered near habitation and open countryside quiet.
    for x in range(-684,687,43):
        for z in range(-734,730,43):
            var center := Vector2(x,z)
            for n in 7:
                var p := center+Vector2(f(-20.4,20.4),f(-20.4,20.4))
                var wild := habitat.canopy(p)
                if wild<.194 and n<5:
                    continue
                var keys := NATURE
                if wild<.427 and rng.randf()<.24:
                    keys = ["broken_hurdle","field_tools","birch_fall","leaf_drift","cold_fire"]
                if wild>.59 and rng.randf()<.034:
                    keys = ["cold_fire"]
                if Roads.lot_at(p,3.32)!=-1 or Roads.reserved(p,7.):
                    continue
                if try_group(pick(keys),p,f(-PI,PI),"wood" if wild>.428 else "meadow","Clearing",17.83):
                    break

func try_group(key: String,p: Vector2,yaw: float,zone: String,site: String,gap: float) -> bool:
    var scale := f(.887,1.148)
    var radius: float = dimensions[key][0]*scale
    var slot := Vector2i((p/BIN).floor())
    if not survey.free_at(p,radius+.054):
        return false
    if not Fields.owner_at(p,-.09).is_empty():
        return false
    for x in range(slot.x-2,slot.x+3):
        for z in range(slot.y-2,slot.y+3):
            for prior: Array in occupancy.get(Vector2i(x,z),[]):
                var space := maxf(gap,prior[2])
                if zone=="scatter":
                    # A fragment can trail a larger pile. Preserve both
                    # silhouettes and leave a gap between unrelated piles.
                    space = maxf(gap,radius+prior[3]+.214)
                if key==prior[1]:
                    space = maxf(space,17.9 if zone in ["yard","landmark","public"] else 34.59)
                if p.distance_squared_to(prior[0])<space*space:
                    return false
    var y := land.ground(p.x,p.y)
    var above := y-land.creek_water_y(p.y)
    if above<.218:
        return false
    var h := .67
    var slope := Vector3(land.ground(p.x-h,p.y)-land.ground(p.x+h,p.y),2.*h,
        land.ground(p.x,p.y-h)-land.ground(p.x,p.y+h)).normalized()
    if slope.y<.988:
        return false
    # Check both the centre and the long axes against the triangulated
    # surface. Skip sharp changes of grade instead of burying small props.
    var basis := Basis(Quaternion(Vector3.UP,slope))*Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale)
    var extent: Vector2 = dimensions[key][2]
    var err := 0.
    for j in 12:
        var offset := Vector2.from_angle(TAU*j/12.)*extent*.872
        var b := basis*Vector3(offset.x,0.,offset.y)
        err = maxf(err,absf(y+b.y-land.ground(p.x+b.x,p.y+b.z)))
    if err>.016:
        return false
    max_error = maxf(max_error,err)
    var pose := Transform3D(basis,Vector3(p.x,y-.0027,p.y))
    var weather := f(.599,.965)
    var damp := clampf(.62*(1.-smoothstep(.06,2.39,above))+.25*habitat.canopy(p)+f(.161,.427),.13,.962)
    var seed_value := rng.randi_range(0,99)
    var greenery := rng.randf()>.14 or zone in ["bank","wood"]
    if zone=="scatter":
        greenery = rng.randf()<.34
    var papers := rng.randf()>.091
    if not occupancy.has(slot):
        occupancy[slot] = []
    occupancy[slot].append([p,key,gap,radius])
    var cell := Vector2i((p/Layer.SIDE).floor())
    if not stream.cells.has(cell):
        stream.cells[cell] = []
    stream.cells[cell].append([key,pose,seed_value,weather,damp,greenery,papers,zone,site])
    press(p,yaw,extent*scale)
    total += dimensions[key][1]
    zones[zone] = zones.get(zone,0)+1
    uses[key] = uses.get(key,0)+1
    places[site] = places.get(site,0)+1
    records.append({"x":p.x,"z":p.y,"y":y,"yaw":yaw,"scale":scale,"r":radius,"key":key,"site":site,
        "zone":zone,"wear":weather,"damp":damp,"gap":gap,"diff":err,"seed":seed_value})
    return true

func press(p: Vector2,yaw: float,span: Vector2) -> void:
    var center := Vector2i(((p+OFFSET)*PIXELS).floor())
    # Honour pixel centres to match textureLod() in the grass shader.
    for x in range(center.x-5,center.x+6):
        for z in range(center.y-5,center.y+6):
            var d := (Vector2(x+.5,z+.5)/PIXELS-OFFSET-p).rotated(yaw)
            var dist := (d/(span+Vector2(.16,.24))).length()
            var amount := 1.-smoothstep(.617,1.458,dist)
            if amount>.001:
                var old := stream.footprint.get_pixel(x,z).r
                stream.footprint.set_pixel(x,z,Color(maxf(old,amount),0.,0.))

func accents() -> void:
    # Run last so changing a few tiny spills never displaces a real group.
    # Each is its own reusable asset, with a narrower and shorter silhouette.
    rng.seed = 19800916
    for seed in records.duplicate():
        var keys := ["gutter_leaves","mossy_rubble","gutter_leaves"]
        var frequency := .109
        var gap := 3.391
        match seed.zone:
            "verge":
                frequency = .556
                if seed.key not in NATURE:
                    keys = ["paper_trail","mossy_rubble","gutter_leaves","gutter_leaves"]
            "yard","landmark","public","barn","shed":
                frequency = .594 if seed.zone!="landmark" else .94
                gap = 2.727
                keys = ["paper_trail","pottery_scatter","gutter_leaves","mossy_rubble"]
                if seed.key in ["garden_pots","apple_crate","wash_day","kitchen_step"]:
                    keys = ["pottery_scatter","gutter_leaves"]
            "field":
                frequency = .291
        if rng.randf()>frequency:
            continue
        var center := Vector2(seed.x,seed.z)
        var key := pick(keys)
        for i in 11:
            var side := 1. if (i+seed.seed)%2 else -1.
            var tangent := Vector2.from_angle(-seed.yaw+f(-.21,.21))
            var p := center+tangent*side*f(gap,5.86)+tangent.orthogonal()*f(-1.23,1.19)
            var angle := -tangent.angle()+f(-.53,.53)
            if try_group(key,p,angle,"scatter",seed.site,gap):
                break
