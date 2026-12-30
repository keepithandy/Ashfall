@tool
extends Node3D
## Parked civilian vehicles. Original procedural geometry, no driving/loot.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const SURFACES = preload("res://scripts/architecture/production_vehicle_geometry.gd")
const BODY = preload("res://scripts/architecture/production_road_body.gd")
const SITES := [
    {"name":"SouthParkedSaloon","at":Vector2(-21.65,150.5),"offset":-10.6,"z":150.5,"kind":"saloon","yaw":0.06,"paint":Color(0.44,0.48,0.43)},
    {"name":"GardenHatchback","offset":10.7,"z":111.0,"kind":"hatch","yaw":3.06,"paint":Color(0.48,0.31,0.24)},
    {"name":"RepairRoadSaloon","offset":-10.9,"z":51.0,"kind":"saloon","yaw":-0.08,"paint":Color(0.34,0.43,0.51)},
    {"name":"OrchardHatchback","offset":10.8,"z":-61.0,"kind":"hatch","yaw":3.19,"paint":Color(0.63,0.60,0.45)},
    {"name":"NorthernDeliveryVan","offset":10.7,"z":-143.0,"kind":"van","yaw":0.04,"paint":Color(0.66,0.65,0.59)},
    {"name":"FarmTractor","offset":-78.0,"z":105.0,"kind":"tractor","yaw":0.28,"paint":Color(0.36,0.44,0.30)}
]
var land = PROFILE.new()
var vehicles := 0
var wheels := 0
var farm_machines := 0
var wheel_arches := 0
var weathered_vehicles := 0
var windshield_wipers := 0
var rubber: StandardMaterial3D
var metal: StandardMaterial3D
var glass: StandardMaterial3D
var black: StandardMaterial3D
var lamp: StandardMaterial3D
var red: StandardMaterial3D
var amber: StandardMaterial3D
var cache: Dictionary = {}
var paint_grain: NoiseTexture2D
var paint_roughness: NoiseTexture2D

static func site_position(profile,site: Dictionary) -> Vector2:
    if site.has("at"):
        return site["at"]
    var z: float = site["z"]
    var x: float = site["offset"] if site["kind"]=="tractor" else profile.main_road_x(z)+float(site["offset"])
    return Vector2(x,z)

static func blocks_planting(profile,at: Vector2,margin: float=0.0) -> bool:
    for site in SITES:
        var center := site_position(profile,site)
        var offset := at-center
        var yaw: float = site["yaw"]
        var local := Vector2(cos(yaw)*offset.x-sin(yaw)*offset.y,sin(yaw)*offset.x+cos(yaw)*offset.y)
        var half := Vector2(1.25,2.65) if site["kind"]!="tractor" else Vector2(1.55,2.2)
        if absf(local.x)<half.x+margin and absf(local.y)<half.y+margin:
            return true
    return false

func _ready() -> void:
    if not PROFILE.PARKED_VEHICLES:
        return
    if Engine.is_editor_hint() and DisplayServer.get_name()=="headless":
        return
    call_deferred("_build")

func _mat(color: Color,roughness: float=0.85,metallic: float=0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = metallic
    material.metallic_specular = 0.18
    return material

func _mesh(root: Node3D,label: String,mesh: Mesh,mat: Material,at: Vector3=Vector3.ZERO) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = mesh
    visual.material_override = mat
    visual.position = at
    root.add_child(visual)
    return visual

func _box(root: Node3D,label: String,at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
    var radius := 0.030 if "Seat" in label or "Headrest" in label else 0.007
    var key := str(size)+":"+str(radius)
    if not cache.has(key):
        cache[key] = GEOMETRY.bevelled_box(size,radius)
    return _mesh(root,label,cache[key] as Mesh,mat,at)

func _tube(root: Node3D,label: String,a: Vector3,b: Vector3,radius: float,mat: Material,segments: int=16) -> void:
    var cylinder := CylinderMesh.new()
    cylinder.height = a.distance_to(b)
    cylinder.top_radius = radius
    cylinder.bottom_radius = radius
    cylinder.radial_segments = segments
    cylinder.rings = 1
    var visual := _mesh(root,label,cylinder,mat,(a+b)*0.5)
    visual.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))

func _shell(root: Node3D,label: String,sections: Array,mat: Material) -> void:
    _mesh(root,label,SURFACES.rounded_shell(sections),mat)

func _wheel(root: Node3D,at: Vector3,radius: float,width: float,tractor: bool=false) -> void:
    _mesh(root,"Tyre",SURFACES.tyre(radius,width,tractor),rubber,at)
    var s := signf(at.x)
    var face := at+Vector3.RIGHT*s*(width*0.5+0.008)
    var brake_radius := radius*(0.45 if tractor else 0.49)
    _tube(root,"BrakeDrum",face-Vector3.RIGHT*s*0.052,face-Vector3.RIGHT*s*0.038,brake_radius,black,32)
    var rim := _mesh(root,"SteelWheel",SURFACES.steel_rim(radius,tractor),metal,face)
    if s<0:
        rim.rotation.y = PI
    _tube(root,"Hub",face-Vector3.RIGHT*s*0.005,face+Vector3.RIGHT*s*0.032,radius*0.16,black,20)
    for i in range(5):
        var a := float(i)*TAU/5.0
        var p := face+Vector3(-s*0.006,cos(a)*radius*0.28,sin(a)*radius*0.28)
        _tube(root,"Lug",p,p+Vector3.RIGHT*s*0.015,radius*0.032,metal,6)
    wheels += 1

func _solid(root: Node3D,size: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = "VehicleCollision"
    body.collision_layer = 1
    body.collision_mask = 0
    root.add_child(body)
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    hit.position.y = size.y*0.5
    body.add_child(hit)

func _seam(root: Node3D,points: Array[Vector3]) -> void:
    _mesh(root,"PanelGap",GEOMETRY.tube(points,0.0025,6),black)

func _car(root: Node3D,kind: String,paint: StandardMaterial3D) -> void:
    var van := kind=="van"
    var hatch := kind=="hatch"
    var length := 4.7 if van else (3.85 if hatch else 4.45)
    var half := length*0.5
    var w := 0.93 if van else 0.84
    var roof := 2.13 if van else 1.48
    var axle := half-0.75
    var form := BODY.new(kind,half,w,roof,axle)
    for z in [-axle,axle]:
        for side in [-1.0,1.0]:
            _wheel(root,Vector3(float(side)*(w-0.045),0.35,float(z)),0.35,0.20)
    _box(root,"Underbody",Vector3(0,0.39,0),Vector3((w-0.24)*2.0,0.16,length-0.25),black)
    var road_worn := paint.duplicate() as StandardMaterial3D
    road_worn.albedo_color = paint.albedo_color.lerp(Color(0.36,0.32,0.26),0.12)
    road_worn.roughness = 0.76
    var shapes := form.meshes()
    _mesh(root,"CutWheelArchPanels",shapes["CutWheelArchPanels"],road_worn)
    _mesh(root,"WheelHousingReturns",shapes["WheelHousingReturns"],black)
    _mesh(root,"FrontAndRearValances",shapes["FrontAndRearValances"],road_worn)
    for panel in ["CrownedDecks","CrownedRoof","ShapedWindowFrames"]:
        _mesh(root,panel,shapes[panel],paint)
    if van:
        _mesh(root,"CargoBody",shapes["CargoBody"],paint)
        _cargo_panel(root,form)
    _detailed_cabin(root,form,shapes,paint)
    wheel_arches += 4
    root.set_meta("wheel_arches",4)

    for side in [-1.0,1.0]:
        var s := float(side)
        var divider := lerpf(form.rear_base,form.front_base,0.469)
        var door_rear := divider if kind=="saloon" else divider-0.17
        _door_outline(root,form,s,door_rear,form.front_base-0.09)
        _door_handle(root,form,s,door_rear+0.15)
        if kind=="saloon":
            _door_outline(root,form,s,form.rear_base+0.10,divider-0.028)
            _door_handle(root,form,s,form.rear_base+0.23)
        var path: Array[Vector3] = []
        for i in range(13):
            var z := lerpf(-axle+0.38,axle-0.36,float(i)/12.0)
            path.append(form.skin(z,form.shoulder(z)-0.205,s)+Vector3.RIGHT*s*0.007)
        _mesh(root,"SideMoulding",GEOMETRY.tube(path,0.018,8),black)
        var mount := form.side_window(0.94,0.13,s)
        var outer := Vector3(s*(w+0.135),mount.y+0.012,mount.z+0.01)
        _tube(root,"MirrorArm",mount,outer,0.017,black,8)
        var housing := _box(root,"MirrorHousing",outer+Vector3.UP*0.037,Vector3(0.15,0.10,0.105),black)
        housing.rotation.y = -s*0.16
        var mirror := _box(root,"MirrorPane",outer+Vector3(0,0.037,-0.053),Vector3(0.12,0.069,0.008),glass)
        mirror.rotation.y = housing.rotation.y

        var u := s*0.49
        var pivot := form.windscreen(u,0.084)+Vector3.BACK*0.014
        var tip := form.windscreen(u+0.095,0.31)+Vector3.BACK*0.014
        _tube(root,"WiperPivot",pivot-Vector3.BACK*0.013,pivot+Vector3.BACK*0.015,0.018,black,8)
        _tube(root,"WiperArm",pivot,tip,0.008,metal,8)
        _tube(root,"WiperBlade",form.windscreen(u-0.155,0.275)+Vector3.BACK*0.014,
            form.windscreen(u+0.25,0.333)+Vector3.BACK*0.014,0.009,black,8)
        windshield_wipers += 1

    _car_fascia(root,form)
    _solid(root,Vector3(w*2.0+0.20,roof,length+0.24))

func _door_outline(root: Node3D,form: BODY,side: float,rear: float,front: float) -> void:
    var path: Array[Vector3] = []
    var offset := Vector3.RIGHT*side*0.0035
    path.append(form.skin(rear,form.shoulder(rear)-0.02,side)+offset)
    for i in range(13):
        var z := lerpf(rear,front,float(i)/12.0)
        path.append(form.skin(z,maxf(0.32,form.arch_height(z)+0.026),side)+offset)
    path.append(form.skin(front,form.shoulder(front)-0.02,side)+offset)
    _seam(root,path)

func _door_handle(root: Node3D,form: BODY,side: float,z: float) -> void:
    var skin := form.skin(z,form.shoulder(z)-0.13,side)
    _box(root,"HandleRecess",skin+Vector3.RIGHT*side*0.005,Vector3(0.017,0.047,0.148),black)
    _box(root,"DoorPull",skin+Vector3.RIGHT*side*0.020,Vector3(0.020,0.022,0.114),metal)

func _car_fascia(root: Node3D,form: BODY) -> void:
    var half := form.half
    var w := form.width
    var hatch := form.kind=="hatch"
    var van := form.kind=="van"
    var y := 0.704 if hatch else (0.73 if van else 0.704)
    var grille_width := 0.48 if hatch else (0.55 if van else 0.50)
    var grille_height := 0.122 if van else 0.092
    _box(root,"GrilleRecess",Vector3(0,y,half+0.009),Vector3(grille_width,grille_height,0.036),black)
    for i in range(3):
        _box(root,"RadiatorLouvre",Vector3(0,y+float(i-1)*grille_height*0.28,half+0.027),
            Vector3(grille_width-0.034,0.009,0.017),metal)
    for side in [-1.0,1.0]:
        var x := float(side)*w*0.565
        if hatch:
            var center := Vector3(x,y,half)
            _tube(root,"RoundLampBezel",center,center+Vector3.BACK*0.039,0.106,black,24)
            _tube(root,"RoundLens",center+Vector3.BACK*0.022,center+Vector3.BACK*0.043,0.086,lamp,24)
        else:
            var size := Vector3(0.276,0.158,0.055) if van else Vector3(0.279,0.124,0.046)
            _box(root,"HeadlampBezel",Vector3(x,y,half+0.009),size,black)
            _box(root,"HeadlampLens",Vector3(x,y,half+0.031),size-Vector3(0.032,0.028,0.025),lamp)
            for i in range(2):
                _box(root,"LensRib",Vector3(x,y+float(i*2-1)*0.021,half+0.047),
                    Vector3(size.x-0.05,0.0035,0.003),metal)
        _box(root,"FrontIndicator",Vector3(x,0.589,half+0.017),Vector3(0.13,0.047,0.028),amber)
        var rear_x := float(side)*w*0.63
        var rear_size := Vector3(0.101,0.256,0.036) if van else (Vector3(0.104,0.172,0.038) if hatch else Vector3(0.190,0.123,0.039))
        var rear_y := 0.831 if van else (0.782 if hatch else 0.734)
        _box(root,"RearLampFrame",Vector3(rear_x,rear_y,-half-0.009),rear_size,black)
        _box(root,"BrakeLens",Vector3(rear_x,rear_y-0.018,-half-0.031),
            Vector3(rear_size.x-0.019,rear_size.y*0.54,0.020),red)
        _box(root,"RearIndicator",Vector3(rear_x,rear_y+rear_size.y*0.31,-half-0.031),
            Vector3(rear_size.x-0.019,rear_size.y*0.27,0.021),amber)
    for end in [-1.0,1.0]:
        var e := float(end)
        var z := e*half
        var bumper_wrap := form.skin(z-e*0.158,0.489,1.0).x+0.026
        var face := form.skin(z,0.489,1.0).x+0.043
        var sections := [[z-e*0.158,bumper_wrap,0.438,0.534,0.032],
            [z-e*0.019,face+0.023,0.425,0.548,0.039],
            [z+e*0.064,face,0.428,0.54,0.039],
            [z+e*0.091,face-0.028,0.452,0.519,0.029]]
        if e<0.0:
            sections.reverse()
        _shell(root,"WraparoundBumper",sections,metal if form.kind=="saloon" else black)
        _box(root,"PlateRecess",Vector3(0,0.593,z+e*0.008),Vector3(0.398,0.105,0.030),black)
        _box(root,"RegistrationPlate",Vector3(0,0.593,z+e*0.026),Vector3(0.348,0.074,0.012),lamp)

func _cargo_panel(root: Node3D,form: BODY) -> void:
    for side in [-1.0,1.0]:
        var s := float(side)
        var track: Array[Vector3] = []
        for i in range(11):
            var z := lerpf(-2.04,-0.76,float(i)/10.0)
            track.append(form.cargo_side(z,0.43,s)+Vector3.RIGHT*s*0.009)
        _mesh(root,"SlidingDoorTrack",GEOMETRY.tube(track,0.011,8),metal)
        var edge: Array[Vector3] = []
        for yz in [Vector2(0.05,-1.78),Vector2(0.05,-0.75),Vector2(0.83,-0.75),
                Vector2(0.83,-1.78),Vector2(0.05,-1.78)]:
            edge.append(form.cargo_side(yz.y,yz.x,s)+Vector3.RIGHT*s*0.0035)
        _seam(root,edge)
        var pull_at := form.cargo_side(-0.85,0.28,s)
        _box(root,"SlidingDoorHandle",pull_at+Vector3.RIGHT*s*0.01,Vector3(0.023,0.045,0.148),black)
    var rear := -form.half-0.006
    var seam: Array[Vector3] = [Vector3(0,1.042,rear),Vector3(0,form.roof-0.105,rear)]
    _seam(root,seam)
    _box(root,"CargoLatch",Vector3(0.083,1.266,rear-0.012),Vector3(0.038,0.135,0.039),metal)

func _tractor(root: Node3D,paint: StandardMaterial3D) -> void:
    var rear_axle := -0.85
    var front_axle := 1.20
    for side in [-1.0,1.0]:
        var s := float(side)
        var rear_wheel := Vector3(s*1.02,0.74,rear_axle)
        _wheel(root,rear_wheel,0.74,0.43,true)
        _wheel(root,Vector3(s*0.72,0.39,front_axle),0.39,0.25,true)
        _mesh(root,"LeftRearMudguard" if s<0 else "RightRearMudguard",
            SURFACES.wheel_fender(0.776,0.445,1.06),paint,rear_wheel)
        _box(root,"FootPlate",Vector3(s*0.535,0.655,-0.25),Vector3(0.465,0.049,0.68),metal)
        _box(root,"LowerStep",Vector3(s*0.66,0.386,-0.19),Vector3(0.25,0.063,0.34),metal)
        _tube(root,"StepBracket",Vector3(s*0.49,0.386,-0.19),Vector3(s*0.49,0.655,-0.19),0.028,black,8)
        for i in range(5):
            _box(root,"StepTread",Vector3(s*0.66,0.419,-0.319+float(i)*0.064),Vector3(0.234,0.011,0.013),black)
        for z in [-1.28,-0.47]:
            _tube(root,"FenderStay",Vector3(s*0.67,0.93,z),Vector3(s*0.824,1.40,z),0.024,metal,8)
        _box(root,"RearMarker",Vector3(s*0.995,1.322,-1.45),Vector3(0.09,0.072,0.060),red)
        for i in range(6):
            var z := 0.87+float(i)*0.089
            var vent := _box(root,"BonnetVent",Vector3(s*0.378,1.12,z),Vector3(0.025,0.107,0.018),black)
            vent.rotation.x = -0.24
    _shell(root,"CastTransmission",[[rear_axle-0.36,0.34,0.44,0.82,0.12],
        [rear_axle,0.41,0.36,0.91,0.13],[-0.32,0.31,0.43,0.83,0.10],
        [0.37,0.32,0.44,0.77,0.075],[1.46,0.29,0.42,0.71,0.07]],metal)
    _tube(root,"RearAxle",Vector3(-0.93,0.74,rear_axle),Vector3(0.93,0.74,rear_axle),0.117,black,20)
    _tube(root,"FrontAxle",Vector3(-0.68,0.39,front_axle),Vector3(0.68,0.39,front_axle),0.081,metal,16)
    _tube(root,"SteeringTieRod",Vector3(-0.63,0.432,1.095),Vector3(0.63,0.432,1.095),0.022,black,12)
    _shell(root,"RolledEngineBonnet",[[-0.14,0.32,0.76,1.294,0.07],
        [0.07,0.425,0.716,1.414,0.14],[0.44,0.423,0.714,1.408,0.15],
        [0.98,0.397,0.714,1.347,0.145],[1.46,0.379,0.737,1.293,0.136],
        [1.63,0.335,0.767,1.234,0.115],[1.689,0.292,0.800,1.189,0.103]],paint)
    _box(root,"RadiatorShroud",Vector3(0,1.00,1.698),Vector3(0.518,0.326,0.029),black)
    for i in range(12):
        _box(root,"RadiatorFin",Vector3(-0.228+float(i)*0.0415,1.0,1.716),Vector3(0.016,0.288,0.016),metal)
    _tube(root,"ExhaustPipe",Vector3(0.30,1.24,0.79),Vector3(0.30,1.98,0.79),0.034,metal,16)
    _tube(root,"ExhaustSilencer",Vector3(0.30,1.45,0.79),Vector3(0.30,1.86,0.79),0.056,black,20)
    _tube(root,"RainFlap",Vector3(0.30,1.979,0.79),Vector3(0.30,1.992,0.79),0.048,metal,16)
    _box(root,"SeatCushion",Vector3(0,1.02,-0.87),Vector3(0.46,0.10,0.45),black)
    _box(root,"SeatBack",Vector3(0,1.25,-1.08),Vector3(0.43,0.38,0.08),black)
    _tube(root,"SteeringColumn",Vector3(0,0.88,0.20),Vector3(0,1.49,-0.18),0.035,metal)
    var ring := TorusMesh.new()
    ring.inner_radius = 0.17
    ring.outer_radius = 0.205
    ring.rings = 24
    ring.ring_segments = 8
    var steering := _mesh(root,"SteeringWheel",ring,black,Vector3(0,1.49,-0.18))
    steering.rotation.x = -0.42
    for x in [-0.59,0.59]:
        _tube(root,"CanopySupport",Vector3(x,0.82,-1.19),Vector3(x*0.935,2.41,-1.15),0.041,metal)
        _tube(root,"CanopySupport",Vector3(x,0.81,-0.04),Vector3(x*0.935,2.42,0.064),0.041,metal)
        _tube(root,"LampBracket",Vector3(x*0.62,0.94,1.51),Vector3(x*0.86,1.10,1.51),0.026,metal,12)
        _box(root,"WorkLampHousing",Vector3(x*0.88,1.135,1.54),Vector3(0.188,0.157,0.104),black)
        _box(root,"WorkLampLens",Vector3(x*0.88,1.135,1.597),Vector3(0.151,0.116,0.022),lamp)
    _shell(root,"PressedCanopy",[[-1.37,0.571,2.391,2.476,0.026],
        [-1.24,0.694,2.374,2.52,0.048],[-0.83,0.716,2.374,2.539,0.055],
        [0.03,0.715,2.382,2.529,0.052],[0.21,0.657,2.409,2.495,0.032],
        [0.245,0.591,2.428,2.48,0.02]],paint)
    _solid(root,Vector3(2.50,2.55,3.55))
    farm_machines += 1

func _placements() -> Array:
    return SITES

func _build() -> void:
    if get_child_count()>0:
        return
    var noise := FastNoiseLite.new()
    noise.seed = 73105
    noise.frequency = 0.075
    noise.fractal_octaves = 4
    var ramp := Gradient.new()
    ramp.set_color(0,Color(0.94,0.94,0.93))
    ramp.set_color(1,Color(0.98,0.98,0.96))
    ramp.add_point(0.28,Color(0.95,0.95,0.94))
    ramp.add_point(0.72,Color(0.97,0.97,0.95))
    paint_grain = NoiseTexture2D.new()
    paint_grain.width = 128
    paint_grain.height = 128
    paint_grain.seamless = true
    paint_grain.noise = noise
    paint_grain.color_ramp = ramp
    var matte := Gradient.new()
    matte.set_color(0,Color(0.70,0.70,0.70))
    matte.set_color(1,Color(0.99,0.99,0.99))
    paint_roughness = NoiseTexture2D.new()
    paint_roughness.width = 128
    paint_roughness.height = 128
    paint_roughness.seamless = true
    paint_roughness.noise = noise
    paint_roughness.color_ramp = matte
    rubber = _mat(Color(0.068,0.072,0.069),0.88)
    metal = _mat(Color(0.28,0.29,0.27),0.68,0.30)
    glass = _mat(Color(0.18,0.25,0.26),0.40)
    black = _mat(Color(0.13,0.15,0.14),0.93)
    lamp = _mat(Color(0.72,0.71,0.63),0.52)
    red = _mat(Color(0.38,0.09,0.055),0.62)
    amber = _mat(Color(0.60,0.36,0.11),0.63)
    glass.cull_mode = BaseMaterial3D.CULL_DISABLED
    black.cull_mode = BaseMaterial3D.CULL_DISABLED
    for site in _placements():
        var at := site_position(land,site)
        var vehicle := Node3D.new()
        vehicle.name = str(site["name"])
        vehicle.set_meta("vehicle_kind",str(site["kind"]))
        vehicle.position = Vector3(at.x,land.surface_height_at(at.x,at.y)+0.012,at.y)
        _ground_vehicle(vehicle,at,float(site["yaw"]),str(site["kind"]))
        add_child(vehicle)
        var original: Color = site["paint"]
        var paint := _mat(original.lerp(Color(0.40,0.41,0.38),0.10),0.50,0.16)
        paint.metallic_specular = 0.40
        paint.cull_mode = BaseMaterial3D.CULL_DISABLED
        paint.albedo_texture = paint_grain
        paint.roughness_texture = paint_roughness
        paint.uv1_triplanar = true
        paint.uv1_scale = Vector3.ONE*0.8
        if site["kind"]=="tractor":
            _tractor(vehicle,paint)
        else:
            _car(vehicle,str(site["kind"]),paint)
        vehicle.set_meta("saved_static_draws",GEOMETRY.merge_direct(vehicle,"VehicleSurfaces"))
        weathered_vehicles += 1
        vehicle.set_meta("weathered_paint",true)
        vehicles += 1
    print("CROSSROADS_VEHICLES: vehicles=",vehicles," wheels=",wheels," farm=",farm_machines)

func _ground_vehicle(vehicle: Node3D,at: Vector2,yaw: float,kind: String) -> void:
    var heading := Basis(Vector3.UP,yaw)
    var half_x := 1.0 if kind=="tractor" else 0.76
    var half_z := 1.10 if kind=="tractor" else (1.60 if kind=="van" else 1.40)
    var right := Vector2(heading.x.x,heading.x.z)
    var fore := Vector2(heading.z.x,heading.z.z)
    var left_front := at-right*half_x+fore*half_z
    var right_front := at+right*half_x+fore*half_z
    var left_back := at-right*half_x-fore*half_z
    var right_back := at+right*half_x-fore*half_z
    var lf: float = land.surface_height_at(left_front.x,left_front.y)
    var rf: float = land.surface_height_at(right_front.x,right_front.y)
    var lb: float = land.surface_height_at(left_back.x,left_back.y)
    var rb: float = land.surface_height_at(right_back.x,right_back.y)
    var dx := ((rf+rb)-(lf+lb))/(4.0*half_x)
    var dz := ((lf+rf)-(lb+rb))/(4.0*half_z)
    var axis_x := (heading.x+Vector3.UP*dx).normalized()
    var axis_z := (heading.z+Vector3.UP*dz).normalized()
    var up := axis_z.cross(axis_x).normalized()
    vehicle.basis = Basis(axis_x,up,axis_x.cross(up).normalized())
    vehicle.position.y = (lf+rf+lb+rb)*0.25+0.012

func _detailed_cabin(root: Node3D,form: BODY,shapes: Dictionary,paint: Material) -> void:
    var cabin := Node3D.new()
    cabin.name = "DetailedCabin"
    root.add_child(cabin)
    var glazing := _mat(Color(0.56,0.65,0.63,0.22),0.30)
    glazing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glazing.cull_mode = BaseMaterial3D.CULL_DISABLED
    var pane := _mesh(cabin,"ClearGlazing",shapes["ClearGlazing"],glazing)
    pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var cloth := _mat(Color(0.23,0.25,0.22),0.98)
    var vinyl := _mat(Color(0.16,0.17,0.15),0.88)
    _mesh(cabin,"Headliner",shapes["Headliner"],cloth)
    var front := form.front_base-0.12
    var rear := maxf(form.rear_base+0.11,-1.28)
    var length := front-rear
    var center := (front+rear)*0.5
    _box(cabin,"CabinFloor",Vector3(0,0.492,center),Vector3((form.width-0.19)*2.0,0.042,length),vinyl)
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(cabin,"PaintedDoorBelt",Vector3(s*(form.width-0.114),0.775,center),Vector3(0.068,0.31,length),paint)
        _box(cabin,"DoorCard",Vector3(s*(form.width-0.163),0.864,center),Vector3(0.050,0.24,length-0.10),vinyl)
        var x := s*0.36
        _box(cabin,"FrontSeatBase",Vector3(x,0.865,0.03),Vector3(0.49,0.18,0.49),cloth)
        for rail in [-0.16,0.16]:
            _box(cabin,"SeatRail",Vector3(x+rail,0.49,0.03),Vector3(0.045,0.045,0.54),black)
            for z in [-0.16,0.20]:
                _tube(cabin,"SeatRiser",Vector3(x+rail,0.51,z),Vector3(x+rail,0.79,z),0.018,metal,8)
        var back := _box(cabin,"FrontSeatBack",Vector3(x,1.105,-0.19),Vector3(0.46,0.52,0.13),cloth)
        back.rotation.x = 0.16
        for rail in [-0.12,0.12]:
            _tube(cabin,"HeadrestPost",Vector3(x+rail,1.31,-0.23),Vector3(x+rail,1.39,-0.23),0.011,metal,8)
        _box(cabin,"Headrest",Vector3(x,1.366,-0.23),Vector3(0.27,0.107,0.12),cloth)
        for seam in [-0.13,0.13]:
            _box(cabin,"SeatSeam",Vector3(x+seam,0.958,0.03),Vector3(0.008,0.005,0.43),vinyl)
        _box(cabin,"SeatBeltBuckle",Vector3(x-s*0.23,0.99,-0.05),Vector3(0.044,0.082,0.047),black)
    if form.kind!="van":
        _box(cabin,"RearBench",Vector3(0,0.88,-0.79),Vector3(1.27,0.19,0.39),cloth)
        var rear_back := _box(cabin,"RearBackrest",Vector3(0,1.09,-1.01),Vector3(1.25,0.42,0.13),cloth)
        rear_back.rotation.x = 0.15
    _box(cabin,"Dashboard",Vector3(0,1.05,0.665),Vector3(1.27,0.17,0.33),vinyl)
    _box(cabin,"InstrumentBinnacle",Vector3(0.34,1.16,0.58),Vector3(0.40,0.12,0.20),black)
    for x in [0.24,0.40]:
        _tube(cabin,"GaugeRim",Vector3(x,1.16,0.514),Vector3(x,1.16,0.500),0.046,metal,20)
        _tube(cabin,"GaugeFace",Vector3(x,1.16,0.499),Vector3(x,1.16,0.494),0.039,black,20)
        _box(cabin,"GaugeNeedle",Vector3(x,1.17,0.491),Vector3(0.006,0.037,0.005),lamp)
    for x in [-0.44,-0.16,0.0]:
        _box(cabin,"VentOpening",Vector3(x,1.08,0.558),Vector3(0.11,0.07,0.018),black)
        for i in range(3):
            _box(cabin,"VentSlat",Vector3(x,1.058+float(i)*0.020,0.547),Vector3(0.10,0.005,0.010),metal)
    _tube(cabin,"SteeringColumn",Vector3(0.36,1.05,0.62),Vector3(0.36,1.00,0.38),0.035,black,12)
    var ring := TorusMesh.new()
    ring.inner_radius = 0.15
    ring.outer_radius = 0.178
    ring.rings = 24
    ring.ring_segments = 8
    var wheel := _mesh(cabin,"SteeringWheel",ring,black,Vector3(0.36,1.00,0.37))
    wheel.rotation.x = PI*0.5-0.30
    _box(cabin,"SteeringSpoke",Vector3(0.36,1.00,0.37),Vector3(0.27,0.038,0.036),black)
    for x in [0.25,0.41,0.56]:
        _tube(cabin,"PedalArm",Vector3(x,0.79,0.72),Vector3(x,0.56,0.52),0.012,metal,8)
        var pedal := _box(cabin,"PedalRubber",Vector3(x,0.56,0.52),Vector3(0.07,0.025,0.10),black)
        pedal.rotation.x = -0.45
    _box(cabin,"CentreConsole",Vector3(0,0.90,0.33),Vector3(0.21,0.25,0.39),vinyl)
    _tube(cabin,"GearLever",Vector3(0,1.02,0.29),Vector3(0,1.17,0.27),0.016,metal,10)
    _tube(cabin,"GearKnob",Vector3(0,1.17,0.27),Vector3(0,1.21,0.27),0.031,black,12)
    _box(cabin,"RearViewMirror",Vector3(0,1.34,form.windscreen(0.0,0.74).z-0.055),Vector3(0.21,0.057,0.035),metal)
    # Keep the separate transparent pane and its disabled shadow casting.
    # Static opaque trim can share surfaces without changing its range.
    pane.hide()
    cabin.set_meta("saved_static_draws",GEOMETRY.merge_direct(cabin,"CabinSurfaces"))
    pane.show()
    root.set_meta("detailed_cabin",true)
