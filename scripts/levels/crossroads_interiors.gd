extends Node3D
## Architectural interior finishing and threshold collision, placed at runtime on the existing houses.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const WOOD = preload("res://assets/materials/shared/wood.tres")
const PLASTER = preload("res://assets/materials/grey_plaster/albedo.jpg")
const PLASTER_NORMAL = preload("res://assets/materials/grey_plaster/normal.jpg")
const CONCRETE = preload("res://assets/crossroads_kit/materials/concrete.tres")
var land = PROFILE.new()
var houses_finished := 0
var ramps := 0
var modular_ceilings := 0

func _ready() -> void:
    call_deferred("_finish_all")

func _finish_all() -> void:
    var houses := get_node("../Houses")
    for site in PROFILE.HOMES:
        var home := houses.get_node_or_null(str(site["name"])) as Node3D
        if home != null:
            _finish(home,site)

func _finish(home: Node3D,site: Dictionary) -> void:
    var kind := str(site["kind"])
    var dimensions: Vector2 = land.house_dimensions(kind)
    var modular := kind in ["blue_sill","lane_brick"]
    var floor_y := 0.01 if modular else 0.16
    var entry_x := -2.0 if kind == "lane_brick" else 0.0
    var root := Node3D.new()
    root.name = "InteriorFinish"
    home.add_child(root)
    var trim := WOOD.duplicate() as StandardMaterial3D
    trim.albedo_color = Color(0.47,0.41,0.34)
    var width := dimensions.x
    var depth := dimensions.y
    # Skirting sits against the wall, leaving the original entrances untouched.
    for side in [-1.0,1.0]:
        _box(root,"SideSkirting",Vector3(float(side)*(width*0.5-0.19),floor_y+0.065,0),Vector3(0.055,0.13,depth-0.36),trim)
    _end_trim(root,width,depth*0.5-0.19,entry_x,1.0,floor_y,trim)
    if modular:
        _box(root,"RearSkirting",Vector3(0,floor_y+0.065,-depth*0.5+0.19),Vector3(width-0.38,0.13,0.055),trim)
        var ceiling := StandardMaterial3D.new()
        ceiling.albedo_texture = PLASTER
        ceiling.albedo_color = Color(0.67,0.65,0.59)
        ceiling.normal_enabled = true
        ceiling.normal_texture = PLASTER_NORMAL
        ceiling.normal_scale = 0.25
        ceiling.roughness = 0.94
        ceiling.uv1_triplanar = true
        ceiling.uv1_scale = Vector3(0.65,0.65,0.65)
        _box(root,"OldPlasterCeiling",Vector3(0,3.05,0),Vector3(width-0.3,0.12,depth-0.3),ceiling)
        for j in range(3):
            _box(root,"CeilingJoist",Vector3(0,2.94,-depth*0.3+float(j)*depth*0.3),Vector3(width-0.32,0.14,0.11),trim)
        modular_ceilings += 1
    else:
        _end_trim(root,width,-depth*0.5+0.19,0.0,1.0,floor_y,trim)
    _ramp(root,home,entry_x,depth*0.5,floor_y,1.0)
    if not modular:
        _ramp(root,home,0.0,depth*0.5,floor_y,-1.0)
    home.set_meta("interior_floor_y",floor_y)
    home.set_meta("entry_local",Vector3(entry_x,floor_y,depth*0.5))
    houses_finished += 1

func _end_trim(root: Node3D,width: float,z: float,door_x: float,half_gap: float,y: float,mat: Material) -> void:
    var left := -width*0.5+0.20
    var right := width*0.5-0.20
    for pair in [Vector2(left,door_x-half_gap),Vector2(door_x+half_gap,right)]:
        var length: float = pair.y-pair.x
        if length > 0.05:
            _box(root,"EndSkirting",Vector3((pair.x+pair.y)*0.5,y+0.065,z),Vector3(length,0.13,0.055),mat)

func _box(root: Node3D,label: String,at: Vector3,size: Vector3,mat: Material) -> void:
    var part := MeshInstance3D.new()
    part.name = label
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh.material = mat
    part.mesh = mesh
    part.position = at
    root.add_child(part)

func _ramp(root: Node3D,home: Node3D,x: float,edge: float,y: float,side: float) -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(CONCRETE)
    # A short collision-matched sill transition, with the far edge sampled from
    # the same world-space triangles that carry the player.
    var inner_left := Vector3(x-0.67,y+0.008,side*(edge-0.18))
    var inner_right := Vector3(x+0.67,y+0.008,side*(edge-0.18))
    var outer_left := Vector3(x-0.67,0,side*(edge+1.05))
    var outer_right := Vector3(x+0.67,0,side*(edge+1.05))
    for point in [0,1]:
        var local: Vector3 = outer_left if point==0 else outer_right
        var world: Vector3 = home.to_global(local)
        world.y = land.surface_height_at(world.x,world.z)+0.025
        if point==0:
            outer_left = home.to_local(world)
        else:
            outer_right = home.to_local(world)
    var verts := [inner_left,inner_right,outer_left,inner_right,outer_right,outer_left]
    if side < 0.0:
        verts = [inner_left,outer_left,inner_right,inner_right,outer_left,outer_right]
    for v in verts:
        st.set_uv(Vector2(v.x,v.z))
        st.add_vertex(v)
    st.generate_normals()
    st.generate_tangents()
    var mesh := st.commit()
    var body := StaticBody3D.new()
    body.name = "EntranceSill" if side>0 else "RearSill"
    body.collision_layer = 1
    body.collision_mask = 0
    root.add_child(body)
    var visual := MeshInstance3D.new()
    visual.mesh = mesh
    body.add_child(visual)
    var hit := CollisionShape3D.new()
    var shape := mesh.create_trimesh_shape() as ConcavePolygonShape3D
    shape.backface_collision = true
    hit.shape = shape
    body.add_child(hit)
    ramps += 1
