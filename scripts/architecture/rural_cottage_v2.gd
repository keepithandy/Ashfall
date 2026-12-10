extends Node3D
## Standalone residential V2 candidate. No live Crossroads placement, loot IDs,
## or main-scene changes. Metres, floor at y=0, front +Z.
const PLASTER = preload("res://assets/materials/crossroads/grey_plaster.tres")
const ROOF = preload("res://assets/materials/crossroads/corrugated_roof.tres")
const FLOOR = preload("res://assets/materials/production/wood_floor.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const IRON = preload("res://assets/materials/shared/iron.tres")
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const FIXTURES = preload("res://scripts/architecture/production_household_fixtures.gd")
const HINGE = preload("res://scripts/levels/crossroads_benchmark_door.gd")
const FURNITURE = preload("res://scripts/levels/crossroads_benchmark_homestead.gd")
const TABLE_FINISH = preload("res://scripts/architecture/production_table_finish.gd")
const BED_FINISH = preload("res://scripts/architecture/production_bedroom_finish.gd")
const ROOM_FINISH = preload("res://scripts/architecture/production_room_surfaces.gd")
const JOINERY = preload("res://assets/materials/architecture/timber.tres")
const WIDTH := 9.0
const DEPTH := 10.0
const HEIGHT := 2.75
var fixtures = FIXTURES.new()
var furniture = FURNITURE.new()
var doors: Dictionary = {}
var ceramic: StandardMaterial3D
var fabric: StandardMaterial3D
var glazing: StandardMaterial3D

func _ready() -> void:
    if has_node("BuiltCottage"):
        return
    ceramic = _material(Color(0.78,0.77,0.70),0.43)
    fabric = _material(Color(0.40,0.43,0.37),0.98)
    glazing = _material(Color(0.65,0.69,0.66,0.23),0.28)
    glazing.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glazing.cull_mode = BaseMaterial3D.CULL_DISABLED
    var root := Node3D.new()
    root.name = "BuiltCottage"
    add_child(root)
    _shell(root)
    _rooms(root)
    _finish_shell(root,_footprint())
    set_meta("room_count",5)
    set_meta("candidate_only",true)

func _footprint() -> Vector2:
    return Vector2(WIDTH,DEPTH)

func _finish_shell(root: Node3D,size: Vector2) -> void:
    var trim := JOINERY.duplicate() as StandardMaterial3D
    trim.albedo_color = Color(0.50,0.47,0.40)
    var steel := IRON.duplicate() as StandardMaterial3D
    steel.albedo_color = Color(0.52,0.55,0.50)
    var half := size*0.5
    # Rainwater goods and sills are outside the walkable footprint.
    for side in [-1.0,1.0]:
        var s := float(side)
        _mesh(root,"EaveFascia",Vector3(s*(half.x+0.14),HEIGHT+0.025,0),Vector3(0.08,0.18,size.y+0.54),trim,0.004)
        var gutter_points: Array[Vector3] = [Vector3(s*(half.x+0.24),HEIGHT+0.025,-half.y-0.24),Vector3(s*(half.x+0.24),HEIGHT-0.045,half.y+0.24)]
        var gutter := MeshInstance3D.new()
        gutter.name = "RainwaterGutter"
        gutter.mesh = GEOMETRY.tube(gutter_points,0.055,12)
        gutter.material_override = steel
        root.add_child(gutter)
        var down_points: Array[Vector3] = [gutter_points[1],Vector3(s*(half.x+0.19),HEIGHT-0.25,half.y-0.20),Vector3(s*(half.x+0.17),0.28,half.y-0.20),Vector3(s*(half.x+0.34),0.12,half.y-0.20)]
        var downpipe := MeshInstance3D.new()
        downpipe.name = "RainwaterDownpipe"
        downpipe.mesh = GEOMETRY.tube(down_points,0.036,12)
        downpipe.material_override = steel
        root.add_child(downpipe)
        for y in [0.65,1.55,2.35]:
            _mesh(root,"DownpipeBracket",Vector3(s*(half.x+0.13),y,half.y-0.20),Vector3(0.12,0.035,0.075),steel,0.002)
        for face in [-1.0,1.0]:
            var f := float(face)
            for window_x in [-2.69,2.69]:
                if s*float(window_x)<0:
                    continue
                _mesh(root,"WindowSill",Vector3(window_x,0.965,f*(half.y+0.14)),Vector3(1.48,0.058,0.18),CONCRETE,0.005)
                for x in [-0.73,0.73]:
                    _mesh(root,"WindowCasing",Vector3(window_x+float(x),1.625,f*(half.y+0.145)),Vector3(0.07,1.43,0.045),trim,0.004)
    for face in [-1.0,1.0]:
        var f := float(face)
        for x in [-0.58,0.58]:
            _mesh(root,"EntryCasing",Vector3(x,1.08,f*(half.y-0.145)),Vector3(0.075,2.16,0.045),trim,0.004)
        _mesh(root,"EntryHeadCasing",Vector3(0,2.12,f*(half.y-0.145)),Vector3(1.22,0.075,0.045),trim,0.004)
    root.set_meta("shell_finish","rainwater_joinery_v2")

func _material(color: Color,roughness: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    return m

func _mesh(parent: Node3D,label: String,at: Vector3,size: Vector3,mat: Material,bevel: float=0.0) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.position = at
    if bevel>0:
        visual.mesh = GEOMETRY.bevelled_box(size,bevel)
    else:
        var box := BoxMesh.new()
        box.size = size
        visual.mesh = box
    visual.material_override = mat
    parent.add_child(visual)
    return visual

func _solid(parent: Node3D,label: String,at: Vector3,size: Vector3,mat: Material) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = label
    body.position = at
    body.collision_layer = 1
    body.collision_mask = 0
    parent.add_child(body)
    var hit := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    hit.shape = box
    body.add_child(hit)
    _mesh(body,"Surface",Vector3.ZERO,size,mat)
    return body

func _space(root: Node3D,label: String) -> Node3D:
    var room := Node3D.new()
    room.name = label
    root.add_child(room)
    return room

# Each front/rear facade has a 1.08 m central opening and two real window
# openings. The window's glass is physical, but it does not fill the doorway.
func _facade(root: Node3D,z: float) -> void:
    for side_value in [-1.0,1.0]:
        var side := float(side_value)
        for span in [Vector2(0.54,2.0),Vector2(3.38,4.5)]:
            _solid(root,"FacadePier",Vector3(side*(span.x+span.y)*0.5,HEIGHT*0.5,z),Vector3(span.y-span.x,HEIGHT,0.26),PLASTER)
        _solid(root,"WindowSillWall",Vector3(side*2.69,0.49,z),Vector3(1.38,0.98,0.26),PLASTER)
        _solid(root,"WindowHeadWall",Vector3(side*2.69,2.51,z),Vector3(1.38,0.48,0.26),PLASTER)
        _solid(root,"WindowGlass",Vector3(side*2.69,1.625,z),Vector3(1.38,1.29,0.018),glazing)
        for x in [-0.69,0.0,0.69]:
            _mesh(root,"WindowMullion",Vector3(side*2.69+x,1.625,z),Vector3(0.048,1.35,0.12),WOOD)
        for y in [0.98,1.625,2.27]:
            _mesh(root,"WindowRail",Vector3(side*2.69,y,z),Vector3(1.43,0.045,0.12),WOOD)
    _solid(root,"DoorLintel",Vector3(0,2.46,z),Vector3(1.08,0.58,0.26),PLASTER)
    _door(root,"Front" if z>0 else "Rear",Vector3(-0.52,0,z),Vector3(0.52,1.05,0),Vector3(1.04,2.08,0.05),-signf(z)*PI*0.5)

func _door(parent: Node3D,label: String,at: Vector3,offset: Vector3,size: Vector3,open_yaw: float) -> void:
    var hinge := HINGE.new()
    hinge.name = label+"Door"
    hinge.position = at
    parent.add_child(hinge)
    var leaf := AnimatableBody3D.new()
    leaf.name = "Leaf"
    leaf.position = offset
    leaf.sync_to_physics = false
    leaf.collision_layer = 1
    leaf.collision_mask = 0
    hinge.add_child(leaf)
    var hit := CollisionShape3D.new()
    hit.name = "CollisionShape3D"
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    leaf.add_child(hit)
    _mesh(leaf,"TimberPanel",Vector3.ZERO,size,WOOD,0.008)
    _finish_door_leaf(leaf,size,label)
    # Hardware follows the actual moving leaf on both sides.
    if size.x>size.z:
        for face in [-1.0,1.0]:
            _mesh(leaf,"Handle",Vector3(size.x*0.37,0,float(face)*0.052),Vector3(0.12,0.035,0.045),IRON,0.006)
    else:
        for face in [-1.0,1.0]:
            _mesh(leaf,"Handle",Vector3(float(face)*0.052,0,size.z*0.37),Vector3(0.045,0.035,0.12),IRON,0.006)
    hinge.configure_leaf(leaf,hit,"cottage_v2_"+label.to_lower(),open_yaw,0.0)
    doors[label] = hinge

func toggle_door(label: String) -> String:
    var door = doors.get(label)
    return str(door.request_toggle()) if is_instance_valid(door) else ""

func _shell(root: Node3D) -> void:
    _solid(root,"Foundation",Vector3(0,-0.16,0),Vector3(WIDTH,0.30,DEPTH),CONCRETE)
    _solid(root,"Floor",Vector3(0,-0.02,0),Vector3(WIDTH-0.12,0.04,DEPTH-0.12),FLOOR)
    _facade(root,DEPTH*0.5)
    _facade(root,-DEPTH*0.5)
    for side in [-1.0,1.0]:
        _solid(root,"SideWall",Vector3(float(side)*WIDTH*0.5,HEIGHT*0.5,0),Vector3(0.26,HEIGHT,DEPTH),PLASTER)
        var panel := _mesh(root,"PitchedRoof",Vector3(float(side)*2.30,3.43,0),Vector3(4.94,0.13,10.64),ROOF)
        panel.rotation.z = -float(side)*atan2(1.2,4.6)
    _solid(root,"Ceiling",Vector3(0,HEIGHT+0.04,0),Vector3(WIDTH,0.08,DEPTH),PLASTER)
    for z in [-5.0,5.0]:
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        for p in [Vector3(-4.5,HEIGHT,z),Vector3(0,4.03,z),Vector3(4.5,HEIGHT,z),Vector3(4.5,HEIGHT,z),Vector3(0,4.03,z),Vector3(-4.5,HEIGHT,z)]:
            st.set_normal(Vector3(0,0,signf(z)))
            st.set_uv(Vector2(p.x,p.y))
            st.add_vertex(p)
        var gable := MeshInstance3D.new()
        gable.name = "ClosedGable"
        gable.mesh = st.commit()
        gable.material_override = PLASTER
        root.add_child(gable)
    _mesh(root,"RidgeCap",Vector3(0,4.07,0),Vector3(0.26,0.10,10.64),ROOF)

func _partition(root: Node3D,side: float,z: float,label: String) -> void:
    var x := side*0.93
    var lower := z-2.5
    var upper := z+2.5
    var gap_a := z-0.51
    var gap_b := z+0.51
    for span in [Vector2(lower,gap_a),Vector2(gap_b,upper)]:
        _solid(root,"HallPartition",Vector3(x,HEIGHT*0.5,(span.x+span.y)*0.5),Vector3(0.13,HEIGHT,span.y-span.x),PLASTER)
    _solid(root,"InteriorLintel",Vector3(x,2.455,z),Vector3(0.13,0.59,1.02),PLASTER)
    _door(root,label,Vector3(x,0,gap_a+0.02),Vector3(0,1.05,0.49),Vector3(0.045,2.08,0.98),side*PI*0.5)

func _dining_table(parent: Node3D,at: Vector3) -> void:
    var body := _solid(parent,"DiningTable",at,Vector3(1.16,0.80,0.69),WOOD)
    (body.get_child(0) as CollisionShape3D).position.y = 0.40
    body.get_node("Surface").hide()
    TABLE_FINISH.new().build(body,1.16,0.69,0.80)

func _rooms(root: Node3D) -> void:
    var hall := _space(root,"Hall")
    var kitchen := _space(root,"KitchenDining")
    var living := _space(root,"LivingRoom")
    var bedroom := _space(root,"Bedroom")
    var bathroom := _space(root,"Bathroom")
    _partition(hall,-1.0,2.5,"Kitchen")
    _partition(hall,1.0,2.5,"Living")
    _partition(hall,-1.0,-2.5,"Bedroom")
    _partition(hall,1.0,-2.5,"Bathroom")
    for side in [-1.0,1.0]:
        _solid(root,"CrossPartition",Vector3(float(side)*2.71,HEIGHT*0.5,0),Vector3(3.56,HEIGHT,0.13),PLASTER)
    # Furnished kitchen, with existing production range and formed sink.
    var stove := _solid(kitchen,"RangeBase",Vector3(-2.30,0.455,4.15),Vector3(0.74,0.91,0.61),IRON)
    stove.get_node("Surface").hide()
    # The production fixture uses a floor-level origin.
    stove.position.y = 0
    (stove.get_child(0) as CollisionShape3D).position.y = 0.455
    fixtures.cook_range(stove,"white")
    fixtures.kitchen_sink(kitchen,Vector3(-2.30,0,4.15),5.0,"white")
    _dining_table(kitchen,Vector3(-2.75,0,1.45))
    fixtures.bowl(kitchen,Vector3(-2.75,0.80,1.45),0.13,0.07)
    furniture.build_village_piece(living,"sofa",Vector3(3.80,0,2.45),-PI*0.5,"CottageV2",null)
    furniture.build_village_piece(living,"television",Vector3(1.42,0,3.65),PI*0.5,"CottageV2",null)
    # Bedroom and wardrobe with their own access.
    _solid(bedroom,"BedFrame",Vector3(-2.60,0.26,-3.72),Vector3(1.05,0.52,2.00),WOOD)
    _mesh(bedroom,"Mattress",Vector3(-2.60,0.57,-3.72),Vector3(0.98,0.17,1.88),fabric,0.05)
    _mesh(bedroom,"Pillow",Vector3(-2.60,0.69,-4.37),Vector3(0.67,0.11,0.37),ceramic,0.035)
    BED_FINISH.finish_cottage(bedroom)
    furniture.build_village_piece(bedroom,"wardrobe",Vector3(-3.86,0,-1.32),PI*0.5,"CottageV2",null)
    # Dedicated bathroom, with a full bath, toilet, basin and open circulation.
    _mesh(bathroom,"TiledFloor",Vector3(2.70,0.006,-2.51),Vector3(3.25,0.012,4.72),ceramic)
    var tub := _space(bathroom,"Bathtub")
    tub.position = Vector3(3.82,0,-3.78)
    _solid(tub,"BathBase",Vector3(0,0.11,0),Vector3(0.72,0.22,1.65),ceramic)
    for x in [-0.325,0.325]:
        _solid(tub,"BathSide",Vector3(x,0.37,0),Vector3(0.07,0.40,1.65),ceramic)
    for z in [-0.79,0.79]:
        _solid(tub,"BathEnd",Vector3(0,0.37,z),Vector3(0.65,0.40,0.07),ceramic)
    _mesh(tub,"Drain",Vector3(0,0.223,0.56),Vector3(0.055,0.005,0.055),IRON,0.002)
    _mesh(tub,"TapBlock",Vector3(0,0.59,0.76),Vector3(0.18,0.10,0.07),IRON,0.009)
    var wc := _space(bathroom,"Toilet")
    wc.position = Vector3(2.35,0,-4.48)
    fixtures.toilet(wc)
    _solid(wc,"PanCollision",Vector3(0,0.22,0.04),Vector3(0.37,0.44,0.50),ceramic).get_node("Surface").hide()
    _solid(wc,"CisternCollision",Vector3(0,0.64,-0.145),Vector3(0.36,0.40,0.18),ceramic).get_node("Surface").hide()
    var basin := _space(bathroom,"Basin")
    basin.position = Vector3(4.13,0,-1.35)
    fixtures.basin(basin)
    _solid(basin,"BasinCollision",Vector3(0,0.80,0),Vector3(0.36,0.15,0.46),ceramic).get_node("Surface").hide()
    _mesh(bathroom,"Mirror",Vector3(4.32,1.48,-1.35),Vector3(0.025,0.55,0.47),glazing)
    fixtures.tea_towel(bathroom,Vector3(4.23,1.20,-0.80),-PI*0.5,Color(0.49,0.53,0.47))
    fixtures.cottage_bathtub(tub)
    fixtures.cottage_washroom(bathroom)
    _room_joinery(root)
    _interior_window_finish(root)
    ROOM_FINISH.new().finish_cottage(root,Vector2(WIDTH,DEPTH)*0.5,HEIGHT)


# Skirting follows the known V2 wall plan, never a doorway or furnishing
# collider. The wood texture is shared with existing door casing.
func _room_joinery(root: Node3D) -> void:
    var trim := JOINERY.duplicate() as StandardMaterial3D
    trim.albedo_color = Color(0.58,0.50,0.40)
    var group := Node3D.new()
    group.name = "InteriorJoinery"
    root.add_child(group)
    for side in [-1.0,1.0]:
        var s := float(side)
        _mesh(group,"OuterSkirting",Vector3(s*4.351,0.065,0),Vector3(0.038,0.13,9.72),trim,0.003)
        for face in [-1.0,1.0]:
            var z := float(face)
            _mesh(group,"EndSkirting",Vector3(s*2.467,0.065,z*4.851),Vector3(3.76,0.13,0.038),trim,0.003)
            # Cross wall on either side of the central hall.
            _mesh(group,"RoomDividerSkirting",Vector3(s*2.71,0.065,z*0.084),Vector3(3.53,0.13,0.038),trim,0.003)
        for room_center in [-2.5,2.5]:
            for span in [Vector2(float(room_center)-2.5,float(room_center)-0.51),Vector2(float(room_center)+0.51,float(room_center)+2.5)]:
                for face in [-1.0,1.0]:
                    _mesh(group,"HallSkirting",Vector3(s*0.93+float(face)*0.084,0.065,(span.x+span.y)*0.5),Vector3(0.038,0.13,span.y-span.x),trim,0.003)
    GEOMETRY.merge_direct(group,"InteriorTrimSurfaces")
    group.set_meta("finish_revision","room_joinery_v2")


# Raised panel joinery on both faces of each actual moving leaf. The
# hinge, interaction body and collision dimensions remain untouched.
func _finish_door_leaf(leaf: AnimatableBody3D,size: Vector3,label: String) -> void:
    var detail := Node3D.new()
    detail.name = "PanelJoinery"
    leaf.add_child(detail)
    var front_axis := Vector3.BACK if size.x>size.z else Vector3.RIGHT
    var across := Vector3.RIGHT if size.x>size.z else Vector3.BACK
    var width := maxf(size.x,size.z)
    var thickness := minf(size.x,size.z)
    var finish := JOINERY.duplicate() as StandardMaterial3D
    finish.albedo_color = Color(0.53,0.44,0.34) if label in ["Front","Rear"] else Color(0.68,0.61,0.51)
    var inset := finish.duplicate() as StandardMaterial3D
    inset.albedo_color = finish.albedo_color.darkened(0.14)
    for side in [-1.0,1.0]:
        var face := front_axis*float(side)*(thickness*0.5+0.003)
        for y in [-0.43,0.43]:
            var dims := Vector3(width-0.17,0.68,0.005) if size.x>size.z else Vector3(0.005,0.68,width-0.17)
            _mesh(detail,"RecessedPanel",face+Vector3.UP*float(y),dims,inset,0.002)
        for x in [-width*0.5+0.043,width*0.5-0.043]:
            var dims := Vector3(0.065,size.y-0.06,0.009) if size.x>size.z else Vector3(0.009,size.y-0.06,0.065)
            _mesh(detail,"DoorStile",face+across*float(x),dims,finish,0.002)
        for y in [-size.y*0.5+0.055,0.0,size.y*0.5-0.055]:
            var dims := Vector3(width-0.11,0.085,0.009) if size.x>size.z else Vector3(0.009,0.085,width-0.11)
            _mesh(detail,"DoorRail",face+Vector3.UP*float(y),dims,finish,0.002)
    GEOMETRY.merge_direct(detail,"DoorJoinerySurfaces")
    leaf.set_meta("door_finish_revision","panel_joinery_v3")

# Fitted interior reveals and sill boards at the four existing openings.
# These are separate visual pieces, not new wall layers or shadow casters.
func _interior_window_finish(root: Node3D) -> void:
    var trim := JOINERY.duplicate() as StandardMaterial3D
    trim.albedo_color = Color(0.66,0.60,0.51)
    var group := Node3D.new()
    group.name = "InteriorWindowFinish"
    root.add_child(group)
    for side in [-1.0,1.0]:
        var s := float(side)
        for x in [-2.69,2.69]:
            _mesh(group,"InnerSill",Vector3(x,0.987,s*4.82),Vector3(1.50,0.052,0.18),trim,0.005)
            for edge in [-0.72,0.72]:
                _mesh(group,"InnerJamb",Vector3(float(x)+float(edge),1.625,s*4.849),Vector3(0.063,1.35,0.043),trim,0.003)
            _mesh(group,"InnerHead",Vector3(x,2.30,s*4.849),Vector3(1.50,0.070,0.043),trim,0.003)
    GEOMETRY.merge_direct(group,"WindowRevealSurfaces")
    for child in group.get_children():
        if child is MeshInstance3D:
            child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    group.set_meta("window_count",4)
