extends RefCounted
## Shared non-colliding bedroom finish. Existing bed collision and furniture
## placement remain authoritative; no additional search targets.
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const TIMBER = preload("res://assets/materials/architecture/timber.tres")
const IRON = preload("res://assets/materials/shared/iron.tres")
static var quilts: Dictionary = {}
static var weave: ImageTexture

static func textile(tint: Color) -> StandardMaterial3D:
    if weave==null:
        var image := Image.create_empty(128,128,false,Image.FORMAT_RGB8)
        for y in range(128):
            for x in range(128):
                var warp := 0.92 if x%4<2 else 0.78
                var weft := 0.94 if y%4<2 else 0.83
                var value := clampf(warp*weft+float(posmod(x*37+y*53+x*y*7,17))/140.0,0.0,1.0)
                image.set_pixel(x,y,Color(value,value,value))
        image.generate_mipmaps()
        weave = ImageTexture.create_from_image(image)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.albedo_texture = weave
    mat.uv1_scale = Vector3(10,16,1)
    mat.roughness = 0.98
    mat.metallic_specular = 0.08
    return mat

static func _cloth_point(u: float,v: float,width: float,length: float,variant: int) -> Vector3:
    var phase := float(variant)*1.73
    var edge := smoothstep(0.74,1.0,absf(u))
    var foot := smoothstep(0.77,1.0,v)
    var wrinkle := 0.004*sin(u*13.0+v*8.0+phase)+0.003*sin(u*24.0-v*17.0+phase)
    var channel := 0.0025*pow(absf(sin(v*PI*5.0)),12.0)
    return Vector3(u*width*0.5, -0.032*edge-0.019*foot+wrinkle-channel, (v-0.5)*length)

static func quilt(width: float,length: float,variant: int) -> ArrayMesh:
    var key := str(width)+":"+str(length)+":"+str(variant)
    if quilts.has(key):
        return quilts[key] as ArrayMesh
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for row in range(32):
        for col in range(24):
            var coords := [Vector2i(col,row),Vector2i(col+1,row),Vector2i(col,row+1),Vector2i(col+1,row+1)]
            # +Y-facing clockwise triangles. One surface, no coincident underside.
            for index in [0,1,2,1,3,2]:
                var uv := Vector2(coords[index])/Vector2(24,32)
                st.set_uv(uv)
                st.add_vertex(_cloth_point(uv.x*2.0-1.0,uv.y,width,length,variant))
    st.index()
    st.generate_normals()
    st.generate_tangents()
    var mesh := st.commit()
    quilts[key] = mesh
    return mesh

static func _piece(root: Node3D,label: String,at: Vector3,size: Vector3,material: Material,radius: float=0.004) -> MeshInstance3D:
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = GEOMETRY.bevelled_box(size,radius)
    visual.position = at
    visual.material_override = material
    root.add_child(visual)
    return visual

static func _line(root: Node3D,label: String,points: Array[Vector3],radius: float,mat: Material) -> void:
    var visual := MeshInstance3D.new()
    visual.name = label
    visual.mesh = GEOMETRY.tube(points,radius,8)
    visual.material_override = mat
    root.add_child(visual)

# The original legacy cover stays named and uses the existing material.
# Set its top slightly below the unchanged luggage placement.
static func finish_legacy(body: Node3D,variant: int) -> void:
    var cover := body.get_node("FoldedCover") as MeshInstance3D
    cover.mesh = quilt(0.95,1.30,variant)
    cover.position.y = 0.558
    var linen := (body.get_node("Mattress") as MeshInstance3D).material_override
    var detail := Node3D.new()
    detail.name = "BedroomFinish"
    body.add_child(detail)
    var wood := TIMBER.duplicate() as StandardMaterial3D
    wood.albedo_color = Color(0.48,0.40,0.31)
    for x in [-0.40,0.40]:
        _piece(detail,"HeadboardCap",Vector3(x,1.018,-0.95),Vector3(0.13,0.016,0.11),wood)
        for z in [-0.94,0.94]:
            _piece(detail,"RailJoineryPeg",Vector3(x,0.32,z+0.052),Vector3(0.024,0.024,0.008),IRON,0.002)
    for side in [-1.0,1.0]:
        var points: Array[Vector3] = []
        for j in range(25):
            var v := float(j)/24.0
            points.append(cover.position+_cloth_point(float(side),v,0.95,1.30,variant)+Vector3.UP*0.002)
        _line(detail,"BoundBlanketHem",points,0.0025,cover.material_override)
    for z in [-0.82,0.82]:
        _line(detail,"MattressEndPiping",[Vector3(-0.43,0.476,z),Vector3(0.43,0.476,z)],0.004,linen)
    GEOMETRY.merge_direct(detail,"BeddingDetails")
    body.set_meta("bedroom_finish_revision","woven_quilt_joinery_v1")

# V2 solid frame is a collision proxy only. New rails and posts remain
# within the original 1.05 x 2.00 m frame envelope.
static func finish_cottage(bedroom: Node3D) -> void:
    var frame := bedroom.get_node("BedFrame") as StaticBody3D
    frame.get_node("Surface").hide()
    var origin := Vector3(frame.position.x,0,frame.position.z)
    var detail := Node3D.new()
    detail.name = "BedroomFinish"
    detail.position = origin
    bedroom.add_child(detail)
    var wood := TIMBER.duplicate() as StandardMaterial3D
    wood.albedo_color = Color(0.57,0.48,0.36)
    var dark := TIMBER.duplicate() as StandardMaterial3D
    dark.albedo_color = Color(0.38,0.31,0.24)
    for x in [-0.46,0.46]:
        for z in [-0.93,0.93]:
            _piece(detail,"BedPost",Vector3(x,0.23,z),Vector3(0.09,0.46,0.09),dark)
        _piece(detail,"SideRail",Vector3(x,0.36,0),Vector3(0.09,0.17,1.93),wood)
    for z in [-0.93,0.93]:
        _piece(detail,"EndRail",Vector3(0,0.36,z),Vector3(0.94,0.17,0.09),wood)
    for j in range(9):
        _piece(detail,"MattressSlat",Vector3(0,0.475,-0.82+float(j)*0.205),Vector3(0.94,0.045,0.075),dark)
    # Low headboard fits within existing frame height, without a new blocker.
    _piece(detail,"HeadboardRail",Vector3(0,0.49,-0.94),Vector3(1.0,0.06,0.09),wood)
    var mattress := bedroom.get_node("Mattress") as MeshInstance3D
    var pillow := bedroom.get_node("Pillow") as MeshInstance3D
    mattress.material_override = textile(Color(0.54,0.51,0.44))
    pillow.material_override = textile(Color(0.64,0.61,0.53))
    var blanket := MeshInstance3D.new()
    blanket.name = "FoldedCover"
    blanket.mesh = quilt(0.98,1.25,1)
    blanket.material_override = textile(Color(0.32,0.36,0.31))
    # Existing travel-case rests at y=.655. Keep the upper fabric surface below it.
    blanket.position = Vector3(0,0.651,0.27)
    detail.add_child(blanket)
    for side in [-1.0,1.0]:
        var points: Array[Vector3] = []
        for j in range(25):
            var v := float(j)/24.0
            points.append(blanket.position+_cloth_point(float(side),v,0.98,1.25,1)+Vector3.UP*0.002)
        _line(detail,"BoundBlanketHem",points,0.0025,blanket.material_override)
    GEOMETRY.merge_direct(detail,"BeddingDetails")
    frame.set_meta("bedroom_finish_revision","woven_quilt_joinery_v1")
