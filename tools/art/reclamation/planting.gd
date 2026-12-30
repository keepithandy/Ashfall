extends RefCounted
## Local stands, in map metres. Give pear trees some breathing room in the
## old gardens and keep the narrow suckering colonies on the damp edges.
const Map = preload("res://scripts/levels/crossroads_scene.gd")
const Patrol = preload("res://scripts/levels/crossroads_threat.gd")
const Land = preload("res://scripts/terrain/crossroads_profile.gd")
const P := 0
const B := 1
const A := 2
# Species, world X and Z, target count, half length, heading, maturity.
const CLUMPS := [
    # Station approach, orchard road and the field behind Sunday bowls.
    [P,-17,168,3,8,-.76,.93], [B,27,169,4,9,.92,1.04],
    [B,-44,148,4,9,1.38,1.05], [P,-47,134,3,9,-.47,1.07],
    [A,-32,122,6,11,-.42,.86], [P,-14,112,2,8,1.3,.91],
    [P,14,139,3,8,-.48,.94], [B,26,101,4,11,.24,1.04],
    [A,-60,151,5,11,-.3,.98], [B,-82,168,4,9,1.13,1.12],
    [P,-31,188,3,8,.33,.87], [A,-50,204,7,13,.22,1.14],
    [B,22,209,6,13,.66,1.18], [P,44,182,3,9,-1.0,1.10],
    [P,79,163,4,11,.17,1.03], [B,95,135,4,12,.92,.98],
    # East hillside and the old farm lane. A gap opens onto the high ground.
    [B,119,105,5,11,1.15,1.04], [A,140,148,8,14,.42,1.02],
    [P,104,181,5,12,-.64,.98], [A,151,48,7,13,.57,1.15],
    [B,110,66,4,12,-.22,1.04], [P,88,76,3,9,.27,.99],
    [B,152,5,5,11,1.33,1.08], [A,101,-12,7,14,-1.18,.91],
    # Centre East Lane around C05. Continue the lone birch into the field.
    [B,46,1,4,7,.38,1.02], [B,26,-6,3,7,-.55,.92],
    [P,16,16,2,6,.68,.86], [A,64,12,8,13,1.14,1.08],
    [P,41,41,3,9,.36,.99], [P,16,53,2,7,1.48,1.05],
    [A,50,70,6,13,.31,1.00], [B,-14,63,3,12,1.21,.98],
    [P,-45,79,4,10,-.51,.92], [B,-66,56,5,11,.83,1.08],
    [P,-48,36,3,8,.46,1.01], [A,-33,4,5,11,.77,.87],
    [B,-56,-9,4,11,-.92,1.04], [P,-43,-28,3,8,.61,.89],
    [P,-66,-61,4,12,.26,1.0], [A,-48,-88,6,12,.37,1.14],
    # West bank and track. Leave the bridge, bank openings and stories alone.
    [A,-110,137,6,10,1.23,1.03], [B,-117,92,5,13,1.12,1.2],
    [A,-111,44,7,14,1.16,1.03], [B,-107,5,3,9,.84,.96],
    [B,-109,-58,6,11,1.38,1.03], [A,-113,-101,6,13,1.41,.97],
    [A,-112,-176,7,12,-1.12,1.16], [B,-154,-108,5,14,.74,1.29],
    [A,-158,-51,7,14,1.33,1.04], [B,-155,24,6,14,-1.36,1.14],
    [A,-159,114,6,13,1.62,1.17], [B,-164,166,6,14,.8,1.13],
    # Northern lanes, kitchen gardens and N04's aspen colony.
    [B,-53,-120,4,10,-.83,.91], [B,-17,-98,5,11,1.07,.98],
    [A,-19,-151,5,11,.37,.96], [P,-58,-157,3,8,1.27,.93],
    [P,-79,-167,2,7,1.18,.9], [A,-78,-201,6,8,.91,1.01],
    [A,-57,-214,9,13,.17,1.18], [B,-39,-202,4,12,-.83,1.08],
    [B,-14,-185,4,11,1.26,1.12], [P,15,-168,3,9,.52,.98],
    [B,31,-193,5,10,.3,1.08], [A,79,-194,7,13,-.93,1.09],
    [P,42,-119,3,9,-.91,.97], [B,75,-111,5,13,.78,1.04],
    [B,44,-81,5,11,.2,.93], [P,14,-82,2,7,-1.3,.95],
    [A,69,-54,8,13,-1.16,1.04], [B,118,-44,5,12,-.76,1.02],
    [B,104,-119,6,13,.54,1.16], [A,148,-152,9,14,.37,1.19],
    # Loose groups along the backs of the fields. No uniform perimeter.
    [A,-194,-164,9,17,1.3,1.25], [B,-212,-64,7,16,.74,1.31],
    [B,-192,63,6,16,.34,1.28], [A,-179,195,9,17,1.1,1.22],
    [A,-109,229,8,17,.22,1.22], [B,82,224,7,16,-.52,1.31],
    [B,158,198,8,17,.23,1.24], [A,192,93,8,17,1.32,1.15],
    [B,182,-31,6,15,1.18,1.24], [A,173,-119,8,17,.19,1.28],
    [A,130,-217,9,16,1.04,1.19], [B,35,-231,8,17,.2,1.24],
    [B,-127,-225,8,16,-.62,1.21],
    # Off the back corners of the newly occupied N01, W01, W02 and
    # E01 lots. Leave their front approaches and uphill lanes open.
    [A,83,-162,6,8,.61,.98], [B,-59,-105,4,8,1.58,1.11],
    [P,-61,9,3,7,-.88,.92], [A,134,13,6,10,1.23,1.06]
]
const STORIES := [Vector2(-106.386,-129.851),Vector2(114.587,-86.078),
    Vector2(126.944,136.331),Vector2(-146.243,52.077)]
const C07 := Vector2(29.425,-47.013)
var rng := RandomNumberGenerator.new()
var accepted := PackedVector2Array()
var map := Map.new()
var land: Land = map.land

func clear(p: Vector2) -> bool:
    if p.distance_squared_to(C07)<27.0*27.0 or Land.police_station_excludes_planting(p,7.5):
        return false
    for place: Vector2 in STORIES:
        if place.distance_squared_to(p)<11.5*11.5:
            return false
    if not map._clear(p.x,p.y,2.58) or land.plot_reserved(p,4.25):
        return false
    for route: Array in Patrol.DISTRICT_ROUTES:
        if land.distance_to_line(p,route)<3.26:
            return false
    var y := land.surface_height_at(p.x,p.y)
    for u: Vector2 in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
        var at := p+u*1.8
        if absf(y-land.surface_height_at(at.x,at.y))>.669:
            return false
    return true

func layout() -> Array:
    accepted.clear()
    var result := []
    var counts := [0,0,0]
    for i in CLUMPS.size():
        var row: Array = CLUMPS[i]
        var species: int = row[0]
        var center := Vector2(row[1],row[2])
        var axis := Vector2.RIGHT.rotated(row[5])
        var reach: float = row[4]
        var gap: float = [3.84,2.76,2.03][species]
        var group := []
        rng.seed = hash("grove-"+str(center))
        for j in range(row[3]*13):
            var along := rng.randf_range(-1,1)
            var across := rng.randf_range(-.54,.54)*sqrt(1.0-along*along)
            var p := center+(axis*along+axis.orthogonal()*across)*reach
            var ok := true
            for other in accepted:
                if p.distance_squared_to(other)<gap*gap:
                    ok = false
                    break
            if not ok or not clear(p):
                continue
            var kind := species
            if group.size()>=3 and rng.randf()<.145:
                kind = B if species!=B else A
            var size: float = row[6]*rng.randf_range(.815,1.254)
            if group.size()>1 and rng.randf()<.235:
                size *= .639
            var pos := Vector3(p.x,land.surface_height_at(p.x,p.y),p.y)
            var spread := size*rng.randf_range(.82,1.132)
            var basis := Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(spread,size,spread))
            group.append([kind*2+rng.randi_range(0,1),Transform3D(basis,pos)])
            counts[kind] += 1
            accepted.append(p)
            if group.size()==row[3]:
                break
        if group.is_empty():
            continue
        result.append({"index":i,"trees":group})
    print("FIELD STANDS ",result.size()," trees=",accepted.size()," pear/birch/aspen=",counts)
    return result

func close() -> void:
    map.free()
