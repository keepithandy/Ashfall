@tool
extends Node3D
## Parked civilian vehicles. Original procedural geometry, no driving/loot.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const SURFACES = preload("res://scripts/architecture/production_vehicle_geometry.gd")
const SITES := [
    {"name":"SouthParkedSaloon","at":Vector2(-21.65,150.5),"offset":-10.6,"z":150.5,"kind":"saloon","yaw":0.06,"paint":Color(0.44,0.48,0.43)},
    {"name":"GardenHatchback","offset":10.7,"z":111.0,"kind":"hatch","yaw":3.06,"paint":Color(0.48,0.31,0.24)},
    {"name":"RepairRoadSaloon","offset":-10.9,"z":51.0,"kind":"saloon","yaw":-0.08,"paint":Color(0.34,0.43,0.51)},
    {"name":"OrchardHatchback","offset":10.8,"z":-61.0,"kind":"hatch","yaw":3.19,"paint":Color(0.63,0.60,0.45)},
    {"name":"NorthernDeliveryVan","offset":10.7,"z":-135.0,"kind":"van","yaw":0.04,"paint":Color(0.66,0.65,0.59)},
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

func _face(st: SurfaceTool,points: Array,normal: Vector3) -> void:
    var face_normal: Vector3 = (points[1]-points[0]).cross(points[2]-points[0]).normalized()
    if face_normal.dot(normal)<0:
        face_normal = -face_normal
    var indices := [0,1,2,0,2,3]
    if (points[1]-points[0]).cross(points[2]-points[0]).dot(face_normal)>0:
        indices = [0,2,1,0,3,2]
    for index in indices:
        var p: Vector3 = points[index]
        st.set_normal(face_normal)
        st.set_uv(Vector2(p.x+p.z,p.y))
        st.add_vertex(p)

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
    var belt := 1.10 if van else 1.03
    var axle := half-0.75
    for z in [-axle,axle]:
        for side in [-1.0,1.0]:
            _wheel(root,Vector3(float(side)*(w-0.045),0.35,float(z)),0.35,0.20)
    # Separate the belt, narrow underbody and cut side panels. The old
    # solid lower shell occupied the tyre volume and hid the upper wheels.
    _shell(root,"PressedUpperBody",[[-half,w-0.13,0.765,belt-0.10,0.025],[-half+0.18,w,0.755,belt,0.025],[-0.64,w,0.755,belt+0.025,0.025],[0.85,w,0.755,belt,0.025],[half-0.22,w-0.045,0.755,belt-0.12,0.025],[half,w-0.12,0.765,belt-0.19,0.025]],paint)
    _box(root,"Underbody",Vector3(0,0.39,0),Vector3((w-0.24)*2.0,0.16,length-0.25),black)
    var road_worn := paint.duplicate() as StandardMaterial3D
    road_worn.albedo_color = paint.albedo_color.lerp(Color(0.36,0.32,0.26),0.15)
    road_worn.roughness = 0.78
    _wheel_arch_panels(root,half,w,axle,road_worn)
    for end in [-1.0,1.0]:
        var z_end := float(end)*half
        _box(root,"LowerEndApron",Vector3(0,0.50,z_end),Vector3((w-0.13)*2.0,0.52,0.045),paint)
    var rear := -half+0.20 if hatch or van else -1.15
    var roof_rear := rear+0.18 if hatch or van else rear+0.40
    var front := 0.94
    var roof_front := 0.53 if not van else 0.72
    var u := w-0.15
    var lower_y := belt-0.015
    # Continuous dark glazing with actual pitched windshield and rear glass.
    # Opaque tinted glazing avoids costly transparency and an unfinished cab.
    _detailed_cabin(root,w,belt,roof,rear,roof_rear,front,roof_front,half,kind)
    _shell(root,"PressedRoof",[[roof_rear-0.07,u-0.03,roof-0.09,roof-0.015,0.025],[roof_rear,u+0.035,roof-0.075,roof,0.025],[roof_front,u+0.035,roof-0.075,roof,0.025],[roof_front+0.07,u-0.04,roof-0.09,roof-0.015,0.025]],paint)
    for side in [-1.0,1.0]:
        var s := float(side)
        var pillar_z := -0.36 if hatch else (-0.52 if van else -0.15)
        for pair in [[Vector3(s*(w-0.08),belt,rear),Vector3(s*u,roof-0.055,roof_rear)],[Vector3(s*(w-0.08),belt,front),Vector3(s*u,roof-0.055,roof_front)],[Vector3(s*(w-0.08),belt,pillar_z),Vector3(s*u,roof-0.055,pillar_z)]]:
            _tube(root,"WindowPillar",pair[0],pair[1],0.034,paint,8)
        var x := s*(w+0.004)
        var low_front := minf(front,axle-0.45)
        var front_door: Array[Vector3] = [Vector3(x,belt-0.025,pillar_z),Vector3(x,0.28,pillar_z),Vector3(x,0.28,low_front),Vector3(x,belt-0.025,front),Vector3(x,belt-0.025,pillar_z)]
        _seam(root,front_door)
        var handles: Array[float] = [pillar_z+0.15]
        if not hatch and not van:
            var rear_door: Array[Vector3] = [Vector3(x,belt-0.025,rear),Vector3(x,0.28,-axle+0.45),Vector3(x,0.28,pillar_z),Vector3(x,belt-0.025,pillar_z)]
            _seam(root,rear_door)
            handles.append(rear+0.18)
        if van:
            var cargo_door: Array[Vector3] = [Vector3(x,roof-0.13,-0.62),Vector3(x,0.80,-0.62),Vector3(x,0.80,-1.72),Vector3(x,roof-0.13,-1.72),Vector3(x,roof-0.13,-0.62)]
            _seam(root,cargo_door)
            handles.append(-0.78)
        for z in handles:
            _box(root,"HandleRecess",Vector3(s*(w+0.008),belt-0.15,z),Vector3(0.014,0.054,0.16),black)
            _box(root,"DoorPull",Vector3(s*(w+0.020),belt-0.15,z),Vector3(0.025,0.026,0.12),metal)
        _box(root,"RubbingStrip",Vector3(s*(w+0.012),belt-0.20,0),Vector3(0.04,0.06,length*0.58),black)
        _tube(root,"MirrorArm",Vector3(s*(w-0.04),belt+0.08,0.82),Vector3(s*(w+0.16),belt+0.12,0.82),0.014,metal,8)
        _box(root,"MirrorHousing",Vector3(s*(w+0.16),belt+0.15,0.82),Vector3(0.11,0.11,0.16),black)
        _box(root,"MirrorPane",Vector3(s*(w+0.218),belt+0.15,0.82),Vector3(0.006,0.085,0.13),glass)
        _box(root,"Headlamp",Vector3(s*(w-0.29),belt-0.29,half+0.012),Vector3(0.28,0.14,0.045),lamp)
        _box(root,"RearLens",Vector3(s*(w-0.17),belt-0.16,-half-0.012),Vector3(0.21,0.13,0.045),red)
        _box(root,"Indicator",Vector3(s*(w-0.14),belt-0.34,half+0.018),Vector3(0.11,0.08,0.04),amber)
    # Windshield wiper assemblies follow the actual sloped glass plane.
    for side in [-1.0,1.0]:
        var x := float(side)*0.30
        var pivot := Vector3(x,lower_y+0.105,front+0.013)
        var tip := Vector3(x+0.12,lerpf(lower_y+0.10,roof-0.045,0.45),lerpf(front,roof_front,0.45)+0.015)
        _tube(root,"WiperPivot",pivot-Vector3.UP*0.018,pivot+Vector3.UP*0.018,0.021,black,8)
        _tube(root,"WiperArm",pivot,tip,0.008,metal,8)
        _tube(root,"WiperBlade",tip-Vector3.RIGHT*0.14,tip+Vector3.RIGHT*0.14,0.010,black,8)
        windshield_wipers += 1
    _box(root,"RadiatorGrille",Vector3(0,belt-0.29,half+0.018),Vector3(0.56,0.15,0.035),black)
    for i in range(6):
        _box(root,"GrilleSlat",Vector3(-0.225+float(i)*0.09,belt-0.29,half+0.04),Vector3(0.035,0.13,0.016),metal)
    for end in [-1.0,1.0]:
        _box(root,"Bumper",Vector3(0,0.51,float(end)*(half+0.07)),Vector3(w*1.88,0.13,0.18),black)
        _box(root,"RegistrationPlate",Vector3(0,0.69,float(end)*(half+0.025)),Vector3(0.38,0.105,0.018),lamp)
    if van:
        var doors: Array[Vector3] = [Vector3(0,0.81,-half-0.006),Vector3(0,roof-0.16,-half-0.006)]
        _seam(root,doors)
        for side in [-1.0,1.0]:
            var outline: Array[Vector3] = [Vector3(float(side)*(w-0.15),0.81,-half-0.006),Vector3(float(side)*(w-0.15),roof-0.16,-half-0.006),Vector3(0,roof-0.16,-half-0.006)]
            _seam(root,outline)
        _box(root,"CargoLatch",Vector3(0.09,1.18,-half-0.018),Vector3(0.035,0.16,0.035),metal)
    _solid(root,Vector3(w*2.0+0.20,roof,length+0.24))

func _tractor(root: Node3D,paint: StandardMaterial3D) -> void:
    for side in [-1.0,1.0]:
        var s := float(side)
        _wheel(root,Vector3(s*1.02,0.74,-0.85),0.74,0.43,true)
        _wheel(root,Vector3(s*0.72,0.39,1.20),0.39,0.25,true)
        _box(root,"RearMudguard",Vector3(s*0.98,1.54,-0.85),Vector3(0.50,0.10,1.20),paint)
        _box(root,"FootPlate",Vector3(s*0.56,0.63,-0.25),Vector3(0.50,0.07,0.65),metal)
    _box(root,"EngineChassis",Vector3(0,0.52,0.18),Vector3(0.87,0.20,3.2),metal)
    _shell(root,"EngineBonnet",[[0.0,0.42,0.71,1.35,0.07],[1.48,0.43,0.72,1.32,0.07],[1.65,0.37,0.78,1.27,0.07]],paint)
    for i in range(10):
        _box(root,"RadiatorFin",Vector3(-0.30+float(i)*0.066,1.04,1.665),Vector3(0.035,0.36,0.023),black)
    _tube(root,"Exhaust",Vector3(0.37,1.17,0.81),Vector3(0.37,2.05,0.81),0.048,metal)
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
        _tube(root,"CanopySupport",Vector3(x,0.75,-1.10),Vector3(x,2.43,-1.10),0.045,metal)
        _tube(root,"CanopySupport",Vector3(x,0.80,0.0),Vector3(x,2.43,0.0),0.045,metal)
        _box(root,"WorkLamp",Vector3(x,1.22,1.49),Vector3(0.20,0.17,0.11),lamp)
    _box(root,"Canopy",Vector3(0,2.47,-0.54),Vector3(1.48,0.12,1.65),paint)
    _solid(root,Vector3(2.50,2.55,3.55))
    farm_machines += 1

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
    for site in SITES:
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

func _panel_width(z: float,half: float,w: float) -> float:
    if z<-half+0.18:
        return lerpf(w-0.13,w,clampf((z+half)/0.18,0,1))
    if z>half-0.22:
        return lerpf(w-0.045,w-0.12,clampf((z-half+0.22)/0.22,0,1))
    return w if z<0.85 else lerpf(w,w-0.045,clampf((z-0.85)/(half-0.22-0.85),0,1))

func _arch_edge(z: float,axle: float) -> float:
    var offset := minf(absf(z-axle),absf(z+axle))
    # 400 mm opening around a 350 mm tyre, with clearance above the tread.
    return 0.24 if offset>0.40 else 0.35+sqrt(maxf(0.0,0.40*0.40-offset*offset))

func _wheel_arch_panels(root: Node3D,half: float,w: float,axle: float,paint: Material) -> void:
    var panel := SurfaceTool.new()
    panel.begin(Mesh.PRIMITIVE_TRIANGLES)
    panel.set_material(paint)
    var liner := SurfaceTool.new()
    liner.begin(Mesh.PRIMITIVE_TRIANGLES)
    liner.set_material(black)
    # Sample the circular aperture explicitly rather than painting a fake
    # arch onto an opaque box. Same shape on both sides, full 3D return lip.
    var stations: Array[float] = [-half,-half+0.18,-0.64,0.85,half-0.22,half]
    for center in [-axle,axle]:
        stations.append(float(center)-0.401)
        stations.append(float(center)+0.401)
        for i in range(25):
            stations.append(float(center)+lerpf(-0.40,0.40,float(i)/24.0))
    stations.sort()
    for side in [-1.0,1.0]:
        var s := float(side)
        for i in range(stations.size()-1):
            var a := stations[i]
            var b := stations[i+1]
            if b-a<0.0001:
                continue
            var x0 := s*_panel_width(a,half,w)
            var x1 := s*_panel_width(b,half,w)
            var low_a := _arch_edge(a,axle)
            var low_b := _arch_edge(b,axle)
            var p := Vector3(x0,low_a,a)
            var q := Vector3(x1,low_b,b)
            _face(panel,[p,q,Vector3(x1,0.782,b),Vector3(x0,0.782,a)],Vector3.RIGHT*s)
            _face(liner,[p,p-Vector3.RIGHT*s*0.075,q-Vector3.RIGHT*s*0.075,q],Vector3(0,-(b-a),low_b-low_a).normalized())
        wheel_arches += 2
    _mesh(root,"CutWheelArchPanels",panel.commit(),paint)
    _mesh(root,"WheelHousingReturns",liner.commit(),black)
    root.set_meta("wheel_arches",4)

func _detailed_cabin(root: Node3D,w: float,belt: float,roof: float,rear: float,roof_rear: float,front: float,roof_front: float,half: float,kind: String) -> void:
    # Generic older saloon, not a replica of a branded vehicle. The glass
    # uses only open quads, with no opaque top/bottom cap across the cabin.
    var cabin := Node3D.new()
    cabin.name = "DetailedCabin"
    root.add_child(cabin)
    var glazing := _mat(Color(0.56,0.65,0.63,0.22),0.30)
    glazing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glazing.cull_mode = BaseMaterial3D.CULL_DISABLED
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(glazing)
    var u := w-0.15
    var lower := w-0.08
    var upper_y := roof-0.052
    var base_y := belt-0.01
    _face(st,[Vector3(-lower,base_y,front),Vector3(lower,base_y,front),Vector3(u,upper_y,roof_front),Vector3(-u,upper_y,roof_front)],Vector3(0,0.65,0.76).normalized())
    var cabin_rear := -0.52 if kind=="van" else rear
    var cabin_roof_rear := -0.52 if kind=="van" else roof_rear
    if kind!="van":
        _face(st,[Vector3(lower,base_y,rear),Vector3(-lower,base_y,rear),Vector3(-u,upper_y,roof_rear),Vector3(u,upper_y,roof_rear)],Vector3(0,0.65,-0.76).normalized())
    for side in [-1.0,1.0]:
        var s := float(side)
        _face(st,[Vector3(s*lower,base_y,cabin_rear),Vector3(s*lower,base_y,front),Vector3(s*u,upper_y,roof_front),Vector3(s*u,upper_y,cabin_roof_rear)],Vector3.RIGHT*s)
    var pane := _mesh(cabin,"ClearGlazing",st.commit(),glazing)
    pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var cloth := _mat(Color(0.23,0.25,0.22),0.98)
    var vinyl := _mat(Color(0.16,0.17,0.15),0.88)
    _box(cabin,"Headliner",Vector3(0,roof-0.085,(roof_rear+roof_front)*0.5),Vector3((w-0.20)*2,0.018,roof_front-roof_rear),cloth)
    # The existing upper shell is a belt-level solid. Keep its exterior
    # surfaces, but remove its hidden cabin-spanning cap by replacing it
    # with separate front/rear hulls and two painted longitudinal sills.
    var upper := root.get_node("PressedUpperBody") as MeshInstance3D
    var paint := upper.material_override
    upper.hide()
    _shell(root,"Bonnet",[[front,w,0.755,belt,0.025],[half-0.22,w-0.045,0.755,belt-0.12,0.025],[half,w-0.12,0.765,belt-0.19,0.025]],paint)
    _shell(root,"Boot", [[-half,w-0.13,0.765,belt-0.10,0.025],[-half+0.18,w,0.755,belt,0.025],[rear,w,0.755,belt,0.025]],paint)
    if kind=="van":
        _shell(root,"CargoBody",[[-half,w-0.13,0.755,roof-0.09,0.045],[-half+0.18,w,0.755,roof-0.035,0.045],[-0.52,w,0.755,roof-0.035,0.045]],paint)
    for side in [-1.0,1.0]:
        var s := float(side)
        _box(cabin,"PaintedDoorBelt",Vector3(s*(w-0.055),(belt+0.755)*0.5,(front+cabin_rear)*0.5),Vector3(0.11,belt-0.755,front-cabin_rear),paint)
        _box(cabin,"DoorCard",Vector3(s*(w-0.122),0.94,(front+cabin_rear)*0.5),Vector3(0.045,0.27,front-cabin_rear-0.10),vinyl)
        var x := s*0.36
        _box(cabin,"FrontSeatBase",Vector3(x,0.865,0.03),Vector3(0.49,0.18,0.49),cloth)
        for rail in [-0.16,0.16]:
            _box(cabin,"SeatRail",Vector3(x+rail,0.49,0.03),Vector3(0.045,0.045,0.54),black)
            for z in [-0.16,0.20]:
                _tube(cabin,"SeatRiser",Vector3(x+rail,0.51,z),Vector3(x+rail,0.79,z),0.018,metal,8)
        var back := _box(cabin,"FrontSeatBack",Vector3(x,1.105,-0.19),Vector3(0.46,0.52,0.13),cloth)
        back.rotation.x = 0.16
        for rail in [-0.12,0.12]:
            _tube(cabin,"HeadrestPost",Vector3(x+rail,1.31,-0.23),Vector3(x+rail,1.40,-0.23),0.011,metal,8)
        _box(cabin,"Headrest",Vector3(x,1.38,-0.23),Vector3(0.27,0.13,0.12),cloth)
        for seam in [-0.13,0.13]:
            _box(cabin,"SeatSeam",Vector3(x+seam,0.958,0.03),Vector3(0.008,0.005,0.43),vinyl)
        _box(cabin,"SeatBeltBuckle",Vector3(x-s*0.23,0.99,-0.05),Vector3(0.044,0.082,0.047),black)
    if kind!="van":
        _box(cabin,"RearBench",Vector3(0,0.88,-0.79),Vector3(1.27,0.19,0.39),cloth)
        var rear_back := _box(cabin,"RearBackrest",Vector3(0,1.09,-1.01),Vector3(1.25,0.42,0.13),cloth)
        rear_back.rotation.x = 0.15
    _box(cabin,"Dashboard",Vector3(0,1.04,0.72),Vector3(1.35,0.20,0.31),vinyl)
    _box(cabin,"InstrumentBinnacle",Vector3(0.34,1.17,0.62),Vector3(0.40,0.12,0.20),black)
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
    _box(cabin,"RearViewMirror",Vector3(0,1.34,0.57),Vector3(0.21,0.057,0.035),metal)
    # Keep the separate transparent pane and its disabled shadow casting.
    # Static opaque trim can share surfaces without changing its range.
    pane.hide()
    cabin.set_meta("saved_static_draws",GEOMETRY.merge_direct(cabin,"CabinSurfaces"))
    pane.show()
    root.set_meta("detailed_cabin",true)
