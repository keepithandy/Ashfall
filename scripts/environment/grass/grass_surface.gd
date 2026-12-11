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
var woodland_mask: Image
var woodland_rect := Rect2()

func clear() -> void:
    vertices.clear()

func _height(x: float,z: float,outer: bool) -> float:
    var key := Vector3(x,z,1.0 if outer else 0.0)
    if not vertices.has(key):
        vertices[key] = land.outer_height_at(x,z) if outer else land.height_at(x,z)
    return float(vertices[key])

func sample(at: Vector2) -> Vector2:
    var frame := sample_frame(at)
    if not is_finite(frame.x):
        return Vector2.INF
    return Vector2(frame.x,rad_to_deg(acos(clampf(frame.z,0.0,1.0))))

## Height and exact upward face normal of the rendered terrain triangle.
## x is height, yzw is the normal. Cache the existing height vertices.
func sample_frame(at: Vector2) -> Vector4:
    if absf(at.x)>700.0 or absf(at.y)>750.0:
        return Vector4(INF,0.0,0.0,0.0)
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
    var gradient: Vector2
    var height: float
    if tx+tz<=1.0:
        height = a+(b-a)*tx+(c-a)*tz
        gradient = Vector2((b-a)/(x1-x0),(c-a)/(z1-z0))
    else:
        height = d+(c-d)*(1.0-tx)+(b-d)*(1.0-tz)
        gradient = Vector2((d-c)/(x1-x0),(d-b)/(z1-z0))
    var normal := Vector3(-gradient.x,1.0,-gradient.y).normalized()
    return Vector4(height,normal.x,normal.y,normal.z)

## Same continuous field as crossroads_living_earth.gdshader.
## Analytic world-space functions avoid per-chunk random seams.
static func exposed_weight(at: Vector2) -> float:
    var broad := sin(at.x*0.087+sin(at.y*0.049)*1.7)*sin(at.y*0.071+at.x*0.023)
    var fine := sin(at.x*0.29-at.y*0.16)*sin(at.y*0.23+at.x*0.11)
    return smoothstep(0.44,0.85,broad*0.72+fine*0.28)

## Existing central terrain canopy mask; sample at pixel centres.
func set_woodland_mask(mask: Image, rect: Rect2) -> void:
    woodland_mask = mask
    woodland_rect = rect

func canopy_weight(at: Vector2) -> float:
    if woodland_mask==null or woodland_mask.is_empty() or not woodland_rect.has_area() or not woodland_rect.has_point(at):
        return 0.0
    var size := Vector2(woodland_mask.get_size())
    var pixel := ((at-woodland_rect.position)/woodland_rect.size*size-Vector2(0.5,0.5)).clamp(Vector2.ZERO,size-Vector2.ONE)
    var a := Vector2i(floori(pixel.x),floori(pixel.y))
    var b := Vector2i(mini(a.x+1,int(size.x)-1),mini(a.y+1,int(size.y)-1))
    var f := pixel-Vector2(a)
    return lerpf(lerpf(woodland_mask.get_pixel(a.x,a.y).r,woodland_mask.get_pixel(b.x,a.y).r,f.x),
        lerpf(woodland_mask.get_pixel(a.x,b.y).r,woodland_mask.get_pixel(b.x,b.y).r,f.x),f.y)

## x maintained verge, y neglected plot edge, z damp bank, w woodland.
## Only modifies accepted grass cells: blocked() remains the authority.
func habitat(at: Vector2) -> Vector4:
    var road_distance: float = land.distance_to_line(at,PROFILE.MAIN_ROAD)-PROFILE.MAIN_WIDTH*0.5-2.6
    var verge := 1.0-smoothstep(1.0,5.0,road_distance)
    if land.district_walk_reserved(at,3.0) or land.plot_access_reserved(at,2.5):
        verge = maxf(verge,0.75)
    if EVERYDAY.blocks_planting(at,3.5) or DESTINATIONS.blocks_planting(at,3.5):
        verge = maxf(verge,0.8)
    var plot := 0.0
    for site in PROFILE.BUILD_PLOTS:
        var center: Vector2 = site["at"]
        var delta := at-center
        if absf(delta.x)>24.0 or absf(delta.y)>24.0:
            continue
        var forward := (Vector2(site["road"])-center).normalized()
        var across := Vector2(-forward.y,forward.x)
        var half: Vector2 = site["half"]
        var edge := Vector2(maxf(absf(delta.dot(across))-half.x,0.0),maxf(absf(delta.dot(forward))-half.y,0.0)).length()
        plot = maxf(plot,1.0-smoothstep(2.0,9.0,edge))
    var damp := 0.0
    if absf(at.y)<PROFILE.CREEK_REACH_END and absf(at.x-land.creek_x(at.y))<30.0:
        var offset: float = at.x-land.creek_x(at.y)
        var side := -1.0 if offset<0.0 else 1.0
        var bank: float = land.creek_bank_width(at.y,side)
        var flood: float = land.creek_flood_width(at.y,side)
        damp = (1.0-smoothstep(bank+1.0,flood+4.0,absf(offset)))*(1.0-smoothstep(PROFILE.CREEK_REACH_END-25.0,PROFILE.CREEK_REACH_END,absf(at.y)))
    var woodland := canopy_weight(at)
    for i in range(PROFILE.BACKGROUND_WOODLAND_CENTERS.size()):
        var center: Vector2 = PROFILE.BACKGROUND_WOODLAND_CENTERS[i]
        var radius := 34.0 if i<4 else 26.0
        woodland = maxf(woodland,1.0-smoothstep(radius*0.45,radius+7.0,at.distance_to(center)))
    return Vector4(verge,plot,damp,woodland)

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
