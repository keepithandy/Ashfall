@tool
extends Node3D
## Authored Crossroads village infrastructure. Positions use the same height
## field and plot schedule as the roads and homesteads. No shared asset edits.
const EXPEDITION_SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const WAYFINDING = preload("res://scripts/levels/crossroads_wayfinding.gd")
const DESTINATIONS = preload("res://scripts/levels/crossroads_destinations.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const IRON = preload("res://assets/materials/shared/iron.tres")
const BARK = preload("res://assets/materials/crossroads_bark.tres")
const CORRUGATED = preload("res://assets/materials/crossroads/corrugated_roof.tres")
const POLE_Z: Array[float] = [190.0,160.0,125.0,107.0,76.0,57.0,20.0,-3.0,-43.0,-59.0,-96.0,-113.0,-148.0,-184.0]
var land = PROFILE.new()
var poles := 0
var wire_spans := 0
var drains := 0
var mailboxes := 0
var address_plates := 0
var benches := 0
var barrels := 0
var wells := 0
var clotheslines := 0
var wheelbarrows := 0
var shelters := 0
var signs := 0
var evacuation_landmarks := 0
var timber: StandardMaterial3D
var painted: StandardMaterial3D
var steel: StandardMaterial3D
var galvanised: StandardMaterial3D
var concrete: StandardMaterial3D
var wire: StandardMaterial3D
var porcelain: StandardMaterial3D
var roof_mat: StandardMaterial3D
var glass: StandardMaterial3D
var drain_mat: StandardMaterial3D
var profiles: Dictionary = {}

func _ready() -> void:
    if Engine.is_editor_hint() and DisplayServer.get_name()=="headless":
        return
    call_deferred("_build")

func _mat(tint: Color,roughness: float,metallic: float=0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = tint
    m.roughness = roughness
    m.metallic = metallic
    return m

func _build() -> void:
    if has_node("VillageServices"):
        return
    timber = WOOD.duplicate() as StandardMaterial3D
    timber.albedo_color = Color(0.78,0.68,0.52)
    painted = WOOD.duplicate() as StandardMaterial3D
    painted.albedo_color = Color(0.48,0.65,0.48)
    steel = _mat(Color(0.24,0.27,0.25),0.72,0.62)
    galvanised = _mat(Color(0.60,0.62,0.58),0.66,0.55)
    concrete = CONCRETE.duplicate() as StandardMaterial3D
    concrete.albedo_color = Color(0.72,0.70,0.64)
    wire = _mat(Color(0.085,0.092,0.085),0.68,0.36)
    porcelain = _mat(Color(0.78,0.80,0.73),0.31)
    roof_mat = CORRUGATED.duplicate() as StandardMaterial3D
    glass = _mat(Color(0.72,0.77,0.67),0.32)
    drain_mat = CONCRETE.duplicate() as StandardMaterial3D
    drain_mat.albedo_color = Color(0.66,0.64,0.59)
    drain_mat.normal_scale = 0.24
    drain_mat.ao_light_affect = 0.12
    drain_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
    var services := Node3D.new()
    services.name = "VillageServices"
    add_child(services)
    _powerline(services)
    _drainage(services)
    _arrival_landmarks(services)
    _properties(services)
    var navigation := WAYFINDING.new()
    navigation.name = "VillageWayfinding"
    services.add_child(navigation)
    navigation.build(DESTINATIONS.SITES)
    print("CROSSROADS_SERVICES: poles=",poles," spans=",wire_spans," drains=",drains," mailboxes=",mailboxes," benches=",benches," barrels=",barrels," wells=",wells," clotheslines=",clotheslines," wheelbarrows=",wheelbarrows," shelters=",shelters," signs=",signs)

func _ground(at: Vector2) -> Vector3:
    return Vector3(at.x,land.surface_height_at(at.x,at.y),at.y)

func _node(parent: Node3D,label: String,at: Vector3,yaw: float=0.0) -> Node3D:
    var root := Node3D.new()
    root.name = label
    root.position = at
    root.rotation.y = yaw
    parent.add_child(root)
    return root

func _visual(root: Node3D,label: String,mesh: Mesh,at: Vector3,mat: Material) -> MeshInstance3D:
    var v := MeshInstance3D.new()
    v.name = label
    v.mesh = mesh
    v.material_override = mat
    v.position = at
    root.add_child(v)
    return v

func _box(root: Node3D,label: String,at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
    var key := str(size)
    if not profiles.has(key):
        var box := BoxMesh.new()
        box.size = size
        profiles[key] = box
    return _visual(root,label,profiles[key] as Mesh,at,mat)

func _beam(root: Node3D,label: String,a: Vector3,b: Vector3,r0: float,r1: float,mat: Material,sides: int=12) -> MeshInstance3D:
    var length := a.distance_to(b)
    var mesh := CylinderMesh.new()
    mesh.height = length
    mesh.bottom_radius = r0
    mesh.top_radius = r1
    mesh.radial_segments = sides
    mesh.rings = 1
    var item := _visual(root,label,mesh,(a+b)*0.5,mat)
    item.basis = Basis(Quaternion(Vector3.UP,(b-a).normalized()))
    return item

func _collision(root: Node3D,label: String,at: Vector3,size: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = label
    body.collision_layer = 1
    body.collision_mask = 0
    root.add_child(body)
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    hit.position = at
    body.add_child(hit)

func _lathe(key: String,section: Array[Vector2]) -> ArrayMesh:
    if profiles.has(key):
        return profiles[key] as ArrayMesh
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    const SIDES := 32
    for j in range(section.size()-1):
        var n := Vector2(section[j+1].y-section[j].y,section[j].x-section[j+1].x).normalized()
        for i in range(SIDES):
            for k in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i,j+1),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
                var a := float(k.x)*TAU/float(SIDES)
                var p := section[k.y]
                st.set_normal(Vector3(cos(a)*n.x,n.y,sin(a)*n.x))
                st.set_uv(Vector2(float(k.x)/SIDES,float(k.y)/float(section.size()-1)))
                st.add_vertex(Vector3(cos(a)*p.x,p.y,sin(a)*p.x))
    var mesh := st.commit()
    profiles[key] = mesh
    return mesh

func _ring(root: Node3D,label: String,at: Vector3,inner: float,outer: float,mat: Material) -> MeshInstance3D:
    var mesh := TorusMesh.new()
    mesh.inner_radius = inner
    mesh.outer_radius = outer
    mesh.rings = 24
    mesh.ring_segments = 8
    return _visual(root,label,mesh,at,mat)

func _cable(st: SurfaceTool,a: Vector3,b: Vector3,sag: float,radius: float) -> void:
    # Circular cross section with a continuous parabolic sag. Shared mesh
    # for the whole line, not dozens of disconnected cylinder nodes.
    const SIDES := 6
    const STEPS := 20
    var points: Array[Vector3] = []
    for i in range(STEPS+1):
        var t := float(i)/STEPS
        points.append(a.lerp(b,t)-Vector3.UP*(4.0*sag*t*(1.0-t)))
    for i in range(STEPS):
        var tangent := (points[i+1]-points[i]).normalized()
        var across := tangent.cross(Vector3.UP).normalized()
        var up := across.cross(tangent).normalized()
        for j in range(SIDES):
            for index in [Vector2i(i,j),Vector2i(i,j+1),Vector2i(i+1,j),Vector2i(i,j+1),Vector2i(i+1,j+1),Vector2i(i+1,j)]:
                var theta := float(index.y)*TAU/SIDES
                var n := across*cos(theta)+up*sin(theta)
                st.set_normal(n)
                st.add_vertex(points[index.x]+n*radius)

func _powerline(parent: Node3D) -> void:
    var root := _node(parent,"WestRoadPowerline",Vector3.ZERO)
    var tips: Array[Vector3] = []
    var zs := POLE_Z
    for i in range(zs.size()):
        var z := zs[i]
        var at := Vector2(land.main_road_x(z)-8.5,z)
        var ground := _ground(at)
        var pole := _node(root,"UtilityPole_%02d" % i,ground)
        _beam(pole,"TaperedTreatedTimber",Vector3(0,-0.12,0),Vector3(0,7.75,0),0.155,0.092,BARK)
        _beam(pole,"FootingCollar",Vector3(0,-0.035,0),Vector3(0,0.18,0),0.205,0.19,concrete)
        _box(pole,"Crossarm",Vector3(0,7.36,0),Vector3(1.98,0.12,0.12),timber)
        for x in [-0.64,0.64]:
            _beam(pole,"GalvanisedBrace",Vector3(0,6.80,0),Vector3(x,7.31,0),0.016,0.016,galvanised)
        for x in [-0.78,0.0,0.78]:
            var p := Vector3(x,7.42,0)
            _beam(pole,"InsulatorPin",p,p+Vector3.UP*0.18,0.018,0.018,steel)
            for y in [0.055,0.105,0.155]:
                _beam(pole,"PorcelainSkirt",p+Vector3.UP*(float(y)-0.020),p+Vector3.UP*(float(y)+0.020),0.074,0.044,porcelain,16)
        if i%3==0:
            _beam(pole,"LampArm",Vector3(0,6.0,0),Vector3(1.12,6.38,0),0.027,0.027,galvanised)
            var lamp := _node(pole,"UnpoweredStreetLamp",Vector3(1.12,6.38,0))
            _box(lamp,"PressedMetalHousing",Vector3(0.13,0.035,0),Vector3(0.42,0.13,0.23),steel)
            _box(lamp,"Diffuser",Vector3(0.13,-0.039,0),Vector3(0.34,0.026,0.17),glass)
        _collision(pole,"TrunkCollision",Vector3(0,3.8,0),Vector3(0.31,7.6,0.31))
        tips.append(ground+Vector3.UP*7.60)
        poles += 1
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(wire)
    for i in range(tips.size()-1):
        for x in [-0.78,0.0,0.78]:
            var offset := Vector3(x,0,0)
            _cable(st,tips[i]+offset,tips[i+1]+offset,clampf(tips[i].distance_to(tips[i+1])*0.023,0.42,1.02),0.012)
        wire_spans += 1
    var mesh := MeshInstance3D.new()
    mesh.name = "ThreeContinuousConductors"
    mesh.mesh = st.commit()
    root.add_child(mesh)

func _drainage(parent: Node3D) -> void:
    # Shallow lined runoff strips follow existing terrain, not fictitious
    # sunken trenches. Break at every private approach and leave crossings flat.
    var root := _node(parent,"RoadsideRunoff",Vector3.ZERO)
    for side in [-1.0,1.0]:
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        st.set_material(drain_mat)
        for i in range(77):
            var z := -190.0+float(i)*5.0
            var clear := true
            for site in PROFILE.HOMES:
                if float(site["side"])==float(side) and absf(land.door_approach(site).y-(z+2.5))<5.8:
                    clear = false
                    break
            if clear and float(side)>0.0:
                for destination in DESTINATIONS.SITES:
                    var center: Vector2 = destination["center"]
                    if center.x>0.0 and absf(center.y-(z+2.5))<5.8:
                        clear = false
                        break
            # Public pedestrian approaches also cross the runoff strips.
            if (float(side)>0.0 and absf(z+2.5-42.0)<4.0) or (float(side)<0.0 and absf(z+2.5+163.0)<4.0):
                clear = false
            if not clear:
                continue
            for k in range(5):
                var a := z+float(k)
                var b := a+1.0
                # An open shallow U-section, with low concrete lips; no
                # step or invisible collider in the pedestrian corridor.
                var points: Array[Vector3] = []
                for row in [a,b]:
                    for j in range(4):
                        var x: float = land.main_road_x(float(row))+float(side)*(5.45+float(j)*0.18)
                        var h := 0.070 if j==0 or j==3 else 0.022
                        points.append(_ground(Vector2(x,float(row)))+Vector3.UP*h)
                for j in range(3):
                    var indices := [j,j+1,j+4,j+1,j+5,j+4]
                    if float(side)<0.0:
                        indices = [j,j+4,j+1,j+1,j+4,j+5]
                    for index in indices:
                        var p := points[index]
                        st.set_uv(Vector2(p.x,p.z))
                        st.set_normal(Vector3.UP)
                        st.add_vertex(p)
            drains += 1
        var mesh := MeshInstance3D.new()
        mesh.name = "WestRunoff" if float(side)<0.0 else "EastRunoff"
        mesh.mesh = st.commit()
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        root.add_child(mesh)

func _bench(root: Node3D) -> void:
    for x in [-0.67,0.67]:
        for z in [-0.17,0.17]:
            _box(root,"BenchFoot",Vector3(x,0.225,z),Vector3(0.09,0.45,0.09),timber)
        _beam(root,"BackStay",Vector3(x,0.32,0.18),Vector3(x,0.92,0.25),0.035,0.028,steel)
        _box(root,"SeatBearer",Vector3(x,0.41,0),Vector3(0.11,0.10,0.52),timber)
    for z in [-0.16,0.0,0.16]:
        _box(root,"SeatSlat",Vector3(0,0.475,z),Vector3(1.68,0.065,0.145),painted)
    for y in [0.68,0.83]:
        _box(root,"BackSlat",Vector3(0,y,0.23),Vector3(1.68,0.115,0.045),painted)
    _collision(root,"BenchCollision",Vector3(0,0.46,0.02),Vector3(1.69,0.92,0.53))
    benches += 1

func _text(root: Node3D,label: String,words: String,at: Vector3,pixel: float) -> void:
    var sign := Label3D.new()
    sign.name = label
    sign.text = words
    sign.font_size = 64
    sign.pixel_size = pixel
    sign.outline_size = 0
    sign.modulate = Color(0.15,0.20,0.17)
    sign.position = at
    root.add_child(sign)

func _arrival_landmarks(parent: Node3D) -> void:
    var sign_z := 182.0
    var sign := _node(parent,"SouthVillageNameplate",_ground(Vector2(land.main_road_x(sign_z)+8.0,sign_z)),0.0)
    for x in [-0.69,0.69]:
        _beam(sign,"SignPost",Vector3(x,-0.05,0),Vector3(x,2.10,0),0.052,0.052,galvanised)
        _collision(sign,"PostCollision",Vector3(x,1.0,0),Vector3(0.11,2.0,0.11))
    _box(sign,"EnamelSignFace",Vector3(0,1.78,0),Vector3(1.86,0.46,0.045),porcelain)
    _box(sign,"UpperTrim",Vector3(0,2.0,0.027),Vector3(1.86,0.025,0.018),painted)
    _box(sign,"LowerTrim",Vector3(0,1.56,0.027),Vector3(1.86,0.025,0.018),painted)
    _text(sign,"VillageName","CROSSROADS",Vector3(0,1.78,0.027),0.0036)
    signs += 1
    var shelter_z := 158.0
    var stop := _node(parent,"SouthboundBusShelter",_ground(Vector2(land.main_road_x(shelter_z)+10.8,shelter_z)),-PI*0.5)
    # Road-facing open shelter: real posts, frame, plank bench and rolled
    # corrugations. No powered lighting or fabricated signs in the air.
    _box(stop,"RaisedSlab",Vector3(0,0.075,0),Vector3(3.16,0.15,1.65),concrete)
    _collision(stop,"SlabCollision",Vector3(0,0.075,0),Vector3(3.16,0.15,1.65))
    for x in [-1.40,1.40]:
        for dz in [-0.67,0.67]:
            var h := 2.35 if dz<0.0 else 2.48
            _box(stop,"SquareSteelPost",Vector3(x,h*0.5+0.10,dz),Vector3(0.075,h,0.075),steel)
            _collision(stop,"ShelterPostCollision",Vector3(x,h*0.5+0.10,dz),Vector3(0.09,h,0.09))
    for dz in [-0.67,0.67]:
        _box(stop,"RoofSupport",Vector3(0,2.58+float(dz)*0.075-0.065,dz),Vector3(3.0,0.12,0.075),steel)
    for y in [0.64,1.25,1.88]:
        _box(stop,"BackFrame",Vector3(0,float(y),-0.66),Vector3(2.88,0.055,0.055),steel)
    for i in range(13):
        _box(stop,"BackBoard",Vector3(-1.29+float(i)*0.215,1.24,-0.70),Vector3(0.205,1.83,0.045),timber)
    _collision(stop,"RearWall",Vector3(0,1.24,-0.70),Vector3(2.82,1.83,0.065))
    # Continuous sinusoidal sheet with true corrugations and sloped fall.
    var roof := SurfaceTool.new()
    roof.begin(Mesh.PRIMITIVE_TRIANGLES)
    roof.set_material(roof_mat)
    for i in range(240):
        for index in [Vector2i(i,0),Vector2i(i+1,0),Vector2i(i,1),Vector2i(i+1,0),Vector2i(i+1,1),Vector2i(i,1)]:
            var x := -1.60+float(index.x)*3.20/240.0
            var roof_z := -0.91+float(index.y)*1.82
            var y := 2.58+roof_z*0.075+0.020*cos(x*TAU/0.107)
            roof.set_uv(Vector2(x*1.25,roof_z*1.25))
            roof.add_vertex(Vector3(x,y,roof_z))
    roof.generate_normals()
    var sheet := MeshInstance3D.new()
    sheet.name = "RolledCorrugatedRoof"
    sheet.mesh = roof.commit()
    stop.add_child(sheet)
    for edge_z in [-0.91,0.91]:
        _box(stop,"RoofEdgeTrim",Vector3(0,2.58+float(edge_z)*0.075,edge_z),Vector3(3.22,0.055,0.036),galvanised)
    var seating := _node(stop,"ShelterSeating",Vector3(0,0.15,-0.35),PI)
    _bench(seating)
    _box(stop,"StopNameplate",Vector3(0,2.25,0.70),Vector3(1.28,0.27,0.04),porcelain)
    _text(stop,"StopName","VILLAGE STOP",Vector3(0,2.25,0.725),0.0026)
    _evacuation_stop(stop)
    shelters += 1

func _evacuation_stop(stop: Node3D) -> void:
    # A missed evacuation in miniature. Use the rear wall and bench ends,
    # not the arrival road or open approach. Props have no new floor blockers.
    var group := _node(stop,"MissedEvacuation",Vector3.ZERO)
    var cloth := _mat(Color(0.26,0.29,0.25),0.96)
    var paper := _mat(Color(0.65,0.59,0.46),0.93)
    var suitcase := _node(group,"AbandonedSuitcase",Vector3(-0.94,0.15,-0.43),0.08)
    _box(suitcase,"LeatherBody",Vector3(0,0.24,0),Vector3(0.49,0.46,0.28),cloth)
    _box(suitcase,"Seam",Vector3(0,0.24,0.147),Vector3(0.46,0.012,0.012),steel)
    for x in [-0.16,0.16]:
        _box(suitcase,"MetalLatch",Vector3(x,0.32,0.151),Vector3(0.043,0.045,0.014),galvanised)
    _beam(suitcase,"CarryHandle",Vector3(-0.08,0.49,0),Vector3(0.08,0.49,0),0.018,0.018,cloth)
    _box(group,"EvacuationNotice",Vector3(0.68,1.46,-0.667),Vector3(0.65,0.44,0.014),paper)
    _text(group,"EvacuationNoticeTitle","SOUTH ROAD",Vector3(0.68,1.57,-0.655),0.0023)
    _text(group,"EvacuationNoticeBody","LAST BUS CANCELLED",Vector3(0.68,1.43,-0.655),0.00175)
    _text(group,"EvacuationNoticeFoot","WAIT FOR FURTHER NOTICE",Vector3(0.68,1.33,-0.655),0.00125)
    group.set_meta("story","Missed evacuation")
    evacuation_landmarks += 1

func _yard(site: Dictionary,offset: float,z: float) -> Vector3:
    return _ground(Vector2(float(site["x"])+float(site["side"])*offset,float(site["z"])+z))

func _mailbox(parent: Node3D,site: Dictionary,index: int) -> void:
    var side := float(site["side"])
    var z: float = land.door_approach(site).y+3.10
    var front: float = land.main_road_x(float(site["z"]))+side*(14.0+float(index%3)*0.6)
    var root := _node(parent,"Mailbox",_ground(Vector2(front-side*0.68,z)),side*PI*0.5)
    var paint := _mat([Color(0.28,0.39,0.34),Color(0.35,0.43,0.52),Color(0.50,0.35,0.24)][index%3],0.72,0.26)
    _beam(root,"Post",Vector3(0,-0.04,0),Vector3(0,1.13,0),0.055,0.045,timber)
    _box(root,"BottomBracket",Vector3(0,1.10,0),Vector3(0.22,0.05,0.38),steel)
    _box(root,"FoldedSteelCase",Vector3(0,1.25,0),Vector3(0.30,0.27,0.43),paint)
    _box(root,"InsetAccessDoor",Vector3(0,1.24,-0.221),Vector3(0.26,0.21,0.018),paint)
    _box(root,"MailSlot",Vector3(0,1.31,-0.232),Vector3(0.19,0.025,0.012),wire)
    _box(root,"SlotHood",Vector3(0,1.335,-0.242),Vector3(0.23,0.018,0.04),galvanised)
    _box(root,"Latch",Vector3(0,1.18,-0.235),Vector3(0.035,0.038,0.018),galvanised)
    for x in [-0.085,0.085]:
        _box(root,"DoorHinge",Vector3(x,1.142,-0.224),Vector3(0.04,0.03,0.026),steel)
    _collision(root,"PostCollision",Vector3(0,0.56,0),Vector3(0.13,1.12,0.13))
    _collision(root,"BoxCollision",Vector3(0,1.25,0),Vector3(0.30,0.27,0.43))
    # Permanent house number on the approach-facing mailbox; even and odd
    # addresses follow the opposite sides of the main road.
    _box(root,"EnamelAddressPlate",Vector3(0,1.225,-0.247),Vector3(0.112,0.048,0.006),porcelain)
    var address := Label3D.new()
    address.name = "HouseNumber"
    address.text = "%02d" % (index+1)
    address.font_size = 48
    address.pixel_size = 0.00075
    address.outline_size = 0
    address.modulate = Color(0.15,0.20,0.17)
    address.position = Vector3(0,1.225,-0.252)
    address.rotation.y = PI
    root.add_child(address)
    address_plates += 1
    mailboxes += 1

func _barrel(parent: Node3D,at: Vector3) -> void:
    var root := _node(parent,"RainwaterDrum",at)
    var section: Array[Vector2] = [Vector2(0.001,0.05),Vector2(0.245,0.05),Vector2(0.28,0.08),Vector2(0.29,0.26),Vector2(0.30,0.28),Vector2(0.29,0.31),Vector2(0.29,0.59),Vector2(0.30,0.62),Vector2(0.29,0.65),Vector2(0.28,0.88),Vector2(0.29,0.90),Vector2(0.27,0.92),Vector2(0.26,0.88),Vector2(0.26,0.10),Vector2(0.001,0.10)]
    var paint := _mat(Color(0.29,0.43,0.39),0.72,0.24)
    _visual(root,"RolledDrumShell",_lathe("rain_drum",section),Vector3.ZERO,paint)
    for y in [0.10,0.29,0.63,0.89]:
        _ring(root,"RolledBand",Vector3(0,float(y),0),0.278,0.305,paint)
    var water := _mat(Color(0.16,0.24,0.19),0.18)
    _beam(root,"StandingRainwater",Vector3(0,0.72,0),Vector3(0,0.725,0),0.255,0.255,water,32)
    _beam(root,"TapBody",Vector3(0,0.25,0.28),Vector3(0,0.25,0.39),0.025,0.025,galvanised)
    _beam(root,"TapSpout",Vector3(0,0.25,0.39),Vector3(0,0.18,0.39),0.018,0.018,galvanised)
    _box(root,"TapLever",Vector3(0,0.29,0.35),Vector3(0.09,0.015,0.025),steel)
    _collision(root,"DrumCollision",Vector3(0,0.46,0),Vector3(0.60,0.92,0.60))
    barrels += 1

func _well(parent: Node3D,at: Vector3) -> void:
    var root := _node(parent,"HandPumpWell",at)
    var section: Array[Vector2] = [Vector2(0.001,0),Vector2(0.64,0),Vector2(0.69,0.09),Vector2(0.69,0.40),Vector2(0.62,0.46),Vector2(0.001,0.46)]
    _visual(root,"CircularConcreteCapping",_lathe("well_cap",section),Vector3.ZERO,concrete)
    _ring(root,"LidEdge",Vector3(0,0.46,0),0.46,0.49,steel)
    _beam(root,"WellCover",Vector3(0,0.455,0),Vector3(0,0.49,0),0.46,0.46,galvanised,32)
    _beam(root,"PumpPedestal",Vector3(0,0.49,0),Vector3(0,1.17,0),0.082,0.068,painted)
    _beam(root,"PumpHead",Vector3(0,1.12,0),Vector3(0,1.40,0),0.105,0.084,steel)
    _beam(root,"Spout",Vector3(0,1.21,0.05),Vector3(0,1.18,0.31),0.039,0.031,steel)
    _beam(root,"SpoutEnd",Vector3(0,1.18,0.31),Vector3(0,1.10,0.34),0.031,0.027,steel)
    _beam(root,"HandLever",Vector3(0,1.34,-0.03),Vector3(0,1.14,-0.68),0.023,0.019,steel)
    _beam(root,"WoodGrip",Vector3(0,1.14,-0.68),Vector3(0,1.09,-0.79),0.032,0.032,timber)
    _collision(root,"CappedWellCollision",Vector3(0,0.245,0),Vector3(1.38,0.49,1.38))
    _collision(root,"PumpCollision",Vector3(0,0.96,0),Vector3(0.22,0.94,0.22))
    wells += 1

func _laundry(parent: Node3D,at: Vector3) -> void:
    var root := _node(parent,"LaundryLine",at)
    # Each end samples its own ground height so the poles never float.
    var tips: Array[Vector3] = []
    for x in [-1.65,1.65]:
        var g := _ground(Vector2(at.x+float(x),at.z))-at
        _beam(root,"LinePost",g-Vector3.UP*0.08,g+Vector3.UP*2.25,0.045,0.045,galvanised)
        _box(root,"Crossbar",g+Vector3.UP*2.20,Vector3(0.075,0.075,0.62),steel)
        _collision(root,"LaundryPostCollision",g+Vector3.UP*1.10,Vector3(0.10,2.20,0.10))
        tips.append(g+Vector3.UP*2.20)
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(wire)
    for z in [-0.24,0.24]:
        _cable(st,tips[0]+Vector3(0,0,z),tips[1]+Vector3(0,0,z),0.095,0.005)
    var mesh := MeshInstance3D.new()
    mesh.name = "TwinLaundryWires"
    mesh.mesh = st.commit()
    root.add_child(mesh)
    # A forgotten folded towel with a sewn hem, not a rigid rectangle.
    var fabric := _mat(Color(0.70,0.68,0.55),0.97)
    fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
    var cloth := SurfaceTool.new()
    cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
    cloth.set_material(fabric)
    for row in range(8):
        for col in range(12):
            for index in [Vector2i(col,row),Vector2i(col+1,row),Vector2i(col,row+1),Vector2i(col+1,row),Vector2i(col+1,row+1),Vector2i(col,row+1)]:
                var u := float(index.x)/12.0
                var v := float(index.y)/8.0
                var t := 0.34+u*0.27
                var p := tips[0].lerp(tips[1],t)-Vector3.UP*(4.0*0.095*t*(1.0-t))
                cloth.set_uv(Vector2(u,v))
                cloth.add_vertex(p+Vector3(0,-v*0.64+sin(u*TAU*2.0)*0.018*v,0.24+sin(u*TAU*3.0)*0.028*v))
    cloth.generate_normals()
    var towel := MeshInstance3D.new()
    towel.name = "HangingLinen"
    towel.mesh = cloth.commit()
    root.add_child(towel)
    clotheslines += 1

func _wheelbarrow(parent: Node3D,at: Vector3) -> void:
    var root := _node(parent,"GardenWheelbarrow",at,0.24)
    # Folded steel tub with sloping side walls, open interior and rolled edge.
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(galvanised)
    var lower := [Vector3(-0.20,0.49,-0.36),Vector3(0.20,0.49,-0.36),Vector3(0.16,0.42,0.22),Vector3(-0.16,0.42,0.22)]
    var upper := [Vector3(-0.36,0.75,-0.48),Vector3(0.36,0.75,-0.48),Vector3(0.30,0.62,0.41),Vector3(-0.30,0.62,0.41)]
    for i in range(4):
        var j := (i+1)%4
        for p in [lower[i],upper[i],lower[j],lower[j],upper[i],upper[j],lower[i],lower[j],upper[i],lower[j],upper[j],upper[i]]:
            st.add_vertex(p)
        _beam(root,"RolledTubEdge",upper[i],upper[j],0.014,0.014,steel)
    for p in [lower[0],lower[1],lower[2],lower[0],lower[2],lower[3],lower[0],lower[2],lower[1],lower[0],lower[3],lower[2]]:
        st.add_vertex(p)
    st.generate_normals()
    var tub := MeshInstance3D.new()
    tub.name = "PressedSteelTub"
    tub.mesh = st.commit()
    root.add_child(tub)
    for x in [-0.23,0.23]:
        _beam(root,"FrameRail",Vector3(float(x)*0.35,0.25,0.57),Vector3(x,0.52,-0.91),0.018,0.018,steel)
        _beam(root,"RubberGrip",Vector3(x,0.52,-0.91),Vector3(x,0.54,-1.04),0.027,0.027,wire)
        _beam(root,"ParkingLeg",Vector3(x,0.48,-0.30),Vector3(x,0.045,-0.43),0.020,0.020,steel)
    var tire := _ring(root,"PneumaticTyre",Vector3(0,0.21,0.57),0.125,0.21,wire)
    tire.rotation.z = PI*0.5
    _beam(root,"WheelHub",Vector3(-0.06,0.21,0.57),Vector3(0.06,0.21,0.57),0.125,0.125,steel,24)
    _beam(root,"Axle",Vector3(-0.13,0.21,0.57),Vector3(0.13,0.21,0.57),0.025,0.025,galvanised)
    _collision(root,"BarrowTubCollision",Vector3(0,0.57,-0.02),Vector3(0.72,0.34,0.90))
    _collision(root,"BarrowWheelCollision",Vector3(0,0.21,0.57),Vector3(0.13,0.42,0.42))
    wheelbarrows += 1

func _properties(parent: Node3D) -> void:
    var properties := _node(parent,"PropertyDetails",Vector3.ZERO)
    for i in range(PROFILE.HOMES.size()):
        var site: Dictionary = PROFILE.HOMES[i]
        var root := _node(properties,str(site["name"]),Vector3.ZERO)
        _mailbox(root,site,i)
        var purpose := str(site["garden"])
        if purpose in ["small-vegetable","vegetable","garden","chicken-yard"]:
            _barrel(root,_yard(site,7.3,-8.8))
        if purpose in ["orchard","laundry","garden"]:
            var seat := _node(root,"YardBench",_yard(site,-7.8,8.5),float(site["side"])*PI*0.5)
            _bench(seat)
        match purpose:
            "well": _well(root,_yard(site,8.3,-9.0))
            "laundry": _laundry(root,_yard(site,9.2,-8.6))
            "workyard","equipment": _wheelbarrow(root,_yard(site,7.7,9.2))


static func blocks_planting(profile,at: Vector2) -> bool:
    if WAYFINDING.blocks_planting(at):
        return true
    var board_at := Vector2(profile.main_road_x(EXPEDITION_SITES.BOARD_Z)+EXPEDITION_SITES.BOARD_OFFSET,EXPEDITION_SITES.BOARD_Z)
    if at.distance_to(board_at)<1.05:
        return true
    # Reserve only actual service footprints and narrow maintenance margins.
    if at.y>-195.0 and at.y<196.0:
        var road_offset: float = absf(at.x-profile.main_road_x(at.y))
        if road_offset>5.2 and road_offset<6.20:
            return true
        for z in POLE_Z:
            if absf(at.y-z)<0.70 and absf(at.x-(profile.main_road_x(z)-8.5))<0.70:
                return true
    if at.distance_to(Vector2(profile.main_road_x(182.0)+8.0,182.0))<1.20:
        return true
    if at.distance_to(Vector2(profile.main_road_x(158.0)+10.8,158.0))<2.05:
        return true
    for i in range(PROFILE.HOMES.size()):
        var site: Dictionary = PROFILE.HOMES[i]
        var center := Vector2(float(site["x"]),float(site["z"]))
        if at.distance_to(center)>25.0:
            continue
        var side := float(site["side"])
        var front: float = profile.main_road_x(center.y)+side*(14.0+float(i%3)*0.6)
        var gate: Vector2 = profile.door_approach(site)
        if at.distance_to(Vector2(front-side*0.68,gate.y+3.10))<0.48:
            return true
        var purpose := str(site["garden"])
        if purpose in ["small-vegetable","vegetable","garden","chicken-yard"] and at.distance_to(center+Vector2(side*7.3,-8.8))<0.55:
            return true
        if purpose in ["orchard","laundry","garden"] and at.distance_to(center+Vector2(-side*7.8,8.5))<1.15:
            return true
        if purpose=="well" and at.distance_to(center+Vector2(side*8.3,-9.0))<0.98:
            return true
        if purpose=="laundry" and at.distance_to(center+Vector2(side*9.2,-8.6))<1.9:
            return true
        if purpose in ["workyard","equipment"] and at.distance_to(center+Vector2(side*7.7,9.2))<1.20:
            return true
    return false
