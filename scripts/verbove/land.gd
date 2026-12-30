@tool
extends RefCounted
## One physical survey for play, scenery, the audio system and the field map.
const Roads = preload("res://scripts/terrain/verbove_streets.gd")
const Terrain = preload("res://scenes/terrain/verbove_relief.res")
const Plan = Roads.Plan
const HOMES = Plan.HOMES

func _init() -> void:
    Terrain.prepare()
    Roads.initialize()

func ground(x: float,z: float) -> float:
    return Terrain.at(x,z)

func surface_height_at(x: float,z: float) -> float:
    var span := Roads.bridge(Vector2(x,z))
    if not span.is_empty():
        return span.deck
    return Terrain.at(x,z)

func here(p: Vector2,extra:=0.) -> Vector3:
    return Vector3(p.x,surface_height_at(p.x,p.y)+extra,p.y)

func refuge(at: Vector3) -> bool:
    return at.is_finite() and Rect2(-12.,151.,41.,51.).has_point(Vector2(at.x,at.z))

func main_road_x(z: float) -> float:
    return Roads.road_x("DairyRoad",z)

func police_station_pad_height() -> float:
    var p: Vector2 = Plan.PLACES["Militia"]
    return Terrain.at(p.x,p.y)

func creek_x(z: float) -> float:
    return Roads.river_x(z)

func creek_water_y(z: float) -> float:
    return .0045*z-.65

func outdoor_surface(p: Vector2) -> String:
    if p.distance_squared_to(Plan.PLACES.Tower)<2.35: return "metal"
    var span := Roads.bridge(p)
    if not span.is_empty():
        return "wood" if span.kind>0 else "asphalt"
    if absf(p.y-181.)<1.2 and p.x>1.8 and p.x<7.3:
        return "concrete"
    var base := Roads.surface(p)
    if not base.is_empty():
        return base
    var usage := Roads.lot_at(p)
    if usage==2:
        return "gravel"
    if usage==3:
        return "soil"
    var depth := creek_water_y(p.y)-Terrain.at(p.x,p.y)
    if depth>-.58:
        return "shallow_water" if depth>-.08 else "wet_soil"
    return "grass"


static func fringe(p: Vector2) -> float:
    # Fold the surrounding woods up into the horizon, keeping a channel
    # for the continuation of the river past the navigable limits.
    var d:=maxf(0.,maxf(absf(p.x)-700.,absf(p.y)-750.))
    var h:=smoothstep(0.,210.,d)*(18.+11.*sin(p.x*.019+p.y*.017))
    var z:=clampf(p.y,-750.,750.)
    var bank:=smoothstep(6.5,16.,absf(p.x-Roads.river_x(z)))
    return lerpf((p.y-z)*.0045,h,bank)
