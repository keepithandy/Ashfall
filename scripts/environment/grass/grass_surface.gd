extends RefCounted
## Sample the same triangles as the actual central and promoted outer terrain.
## Cache height vertices only for the duration of one chunk.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const EVERYDAY = preload("res://scripts/levels/crossroads_everyday_world.gd")
const DESTINATIONS = preload("res://scripts/levels/crossroads_destinations.gd")
const SERVICES = preload("res://scripts/levels/crossroads_village_services.gd")
const VEHICLES = preload("res://scripts/levels/crossroads_vehicles.gd")
var land = PROFILE.new()
var vertices: Dictionary = {}

func clear() -> void:
    vertices.clear()

func _height(x: float,z: float,outer: bool) -> float:
    var key := Vector3(x,z,1.0 if outer else 0.0)
    if not vertices.has(key):
        vertices[key] = land.outer_height_at(x,z) if outer else land.height_at(x,z)
    return float(vertices[key])

func sample(at: Vector2) -> Vector2:
    if absf(at.x)>700.0 or absf(at.y)>750.0:
        return Vector2.INF
    var outer := absf(at.x)>180.0 or absf(at.y)>210.0
    var x0: float
    var z0: float
    var x1: float
    var z1: float
    if outer:
        var side := "WesternFields" if at.x< -180.0 else "EasternFields"
        if at.y< -210.0:
            side = "NorthernFields"
        elif at.y>210.0:
            side = "SouthernFields"
        var axes: Array = land.field_axes(side)
        var xs: PackedFloat32Array = axes[0]
        var zs: PackedFloat32Array = axes[1]
        var ix: int = land._grid_cell(xs,at.x)
        var iz: int = land._grid_cell(zs,at.y)
        x0 = xs[ix]
        x1 = xs[ix+1]
        z0 = zs[iz]
        z1 = zs[iz+1]
    else:
        x0 = clampf(floorf((at.x+180.0)/2.0)*2.0-180.0,-180.0,178.0)
        z0 = clampf(floorf((at.y+210.0)/2.0)*2.0-210.0,-210.0,208.0)
        x1 = x0+2.0
        z1 = z0+2.0
    var tx := clampf((at.x-x0)/(x1-x0),0.0,1.0)
    var tz := clampf((at.y-z0)/(z1-z0),0.0,1.0)
    var a := _height(x0,z0,outer)
    var b := _height(x1,z0,outer)
    var c := _height(x0,z1,outer)
    var d := _height(x1,z1,outer)
    if tx+tz<=1.0:
        return Vector2(a+(b-a)*tx+(c-a)*tz,rad_to_deg(atan(Vector2((b-a)/(x1-x0),(c-a)/(z1-z0)).length())))
    return Vector2(d+(c-d)*(1.0-tx)+(b-d)*(1.0-tz),rad_to_deg(atan(Vector2((d-c)/(x1-x0),(d-b)/(z1-z0)).length())))

func blocked(at: Vector2,margin: float) -> bool:
    if land.is_thoroughfare(at.x,at.y,margin) or land.residential_approach_reserved(at,margin):
        return true
    if land.creek_excludes_planting(at,margin) or land.farm_access_reserved(at,margin) or land.farm_service_reserved(at,margin) or land.farm_turnout_reserved(at,margin) or land.farm_fixture_reserved(at,margin) or land.cultivated_soil(at,margin):
        return true
    if land.terrace_wall_reserved(at,margin) or land.terrace_access_reserved(at,margin) or land.garden_swale_reserved(at,margin):
        return true
    if EVERYDAY.blocks_planting(at,margin) or DESTINATIONS.blocks_planting(at,margin) or SERVICES.blocks_planting(land,at) or VEHICLES.blocks_planting(land,at,margin):
        return true
    if land.has_method("plot_reserved") and bool(land.call("plot_reserved",at,margin)):
        return true
    for site in PROFILE.HOMES:
        var center := Vector2(float(site["x"]),float(site["z"]))
        var d := at-center
        var yaw := float(site["yaw"])
        var local := Vector2(cos(yaw)*d.x-sin(yaw)*d.y,sin(yaw)*d.x+cos(yaw)*d.y)
        var half: Vector2 = land.house_dimensions(str(site["kind"]))*0.5+Vector2(2.0,2.5)
        if absf(local.x)<half.x+margin and absf(local.y)<half.y+margin:
            return true
    return false
