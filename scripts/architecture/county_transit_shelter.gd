@tool
extends Node3D
## County transit shelter, metre scale. Positive Z is the roadside entrance.
const GEO = preload("res://scripts/architecture/production_geometry.gd")
const METADATA = preload("res://scripts/levels/crossroads_metadata.gd")
const SIGN = preload("res://scripts/architecture/municipal_sign.gd")
const TIMBER = preload("res://assets/materials/architecture/timber.tres")
const CONCRETE = preload("res://assets/materials/shared/concrete.tres")
const SHEET = preload("res://assets/materials/architecture/painted_sheet.tres")
const ROOF = preload("res://assets/materials/crossroads/corrugated_roof.tres")
const RUST = preload("res://assets/materials/shared/rust.tres")
const IRON = preload("res://assets/materials/shared/iron.tres")
const SIGN_ART = preload("res://assets/textures/signs/county_transit_stop_042.svg")
const NOTE_ART = preload("res://assets/textures/signs/service_suspended_notice.svg")
const NOTE_TITLE := "County Transit / Service suspended"
const NOTE_TEXT := "SOUTH ROAD SERVICE — STOP 042\n\nSouth Road service is suspended until further notice. The Briar Creek washout and county evacuation order have closed this route. No replacement buses will be dispatched. Residents requiring transport should report to the South Road recovery station before dusk.\n\nA handwritten line beneath the printed notice reads: Do not wait here after dark. The last driver never came back."
var rng := RandomNumberGenerator.new()

func _ready() -> void:
    if has_node("ShelterStructure"):
        return
    rng.seed = 42042
    _build()

func _tinted(source: StandardMaterial3D,tint: Color) -> StandardMaterial3D:
    var mat := source.duplicate() as StandardMaterial3D
    mat.albedo_color = tint
    return mat

func _box(parent: Node3D,label: String,at: Vector3,size: Vector3,mat: Material,bevel: float=0.004) -> MeshInstance3D:
    var v := MeshInstance3D.new()
    v.name = label
    v.mesh = GEO.bevelled_box(size,bevel)
    v.position = at
    v.material_override = mat
    parent.add_child(v)
    return v

func _solid(parent: Node3D,label: String,at: Vector3,size: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = label
    body.position = at
    body.collision_layer = 1
    body.collision_mask = 0
    var hit := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    hit.shape = shape
    body.add_child(hit)
    parent.add_child(body)
    return body

func _group(parent: Node3D,label: String) -> Node3D:
    var group := Node3D.new()
    group.name = label
    parent.add_child(group)
    return group

func _bolt(parent: Node3D,at: Vector3,horizontal: bool=false) -> void:
    var bolt := MeshInstance3D.new()
    bolt.name = "AnchorBolt"
    var head := CylinderMesh.new()
    head.top_radius = 0.012
    head.bottom_radius = 0.014
    head.height = 0.014
    head.radial_segments = 6
    bolt.mesh = head
    bolt.material_override = RUST
    bolt.position = at
    if not horizontal:
        bolt.rotation.x = PI*0.5
    parent.add_child(bolt)

func _build() -> void:
    var structure := _group(self,"ShelterStructure")
    var steel := _tinted(SHEET,Color(0.34,0.43,0.38))
    steel.uv1_triplanar = true
    steel.uv1_scale = Vector3(1.7,1.7,1.7)
    var frame_edge := _tinted(SHEET,Color(0.45,0.49,0.42))
    frame_edge.uv1_triplanar = true
    var slab := _tinted(CONCRETE,Color(0.68,0.65,0.58))
    var boards: Array[StandardMaterial3D] = []
    for i in range(5):
        var shade := 0.58+float(i)*0.045
        boards.append(_tinted(TIMBER,Color(shade,shade*0.92,shade*0.77)))
    var seat := _tinted(TIMBER,Color(0.43,0.54,0.42))
    var exposed := _tinted(TIMBER,Color(0.65,0.56,0.43))
    _box(structure,"RaisedSlab",Vector3(0,0.075,0),Vector3(3.16,0.15,1.65),slab,0.022)
    _solid(self,"SlabCollision",Vector3(0,0.075,0),Vector3(3.16,0.15,1.65))
    for x in [-1.40,1.40]:
        for z in [-0.67,0.67]:
            var h := 2.35 if z<0.0 else 2.48
            _box(structure,"SquareSteelPost",Vector3(x,h*0.5+0.10,z),Vector3(0.075,h,0.075),steel,0.003)
            _solid(self,"ShelterPostCollision",Vector3(x,h*0.5+0.10,z),Vector3(0.09,h,0.09))
            _box(structure,"BasePlate",Vector3(x,0.165,z),Vector3(0.15,0.028,0.15),frame_edge)
            for dx in [-0.053,0.053]:
                for dz in [-0.053,0.053]:
                    _bolt(structure,Vector3(x+dx,0.186,z+dz),true)
            # Oxidized weld collars and paint loss are local to exposed joints.
            _box(structure,"OxidizedFoot",Vector3(x,0.25,z),Vector3(0.078,0.13,0.078),RUST,0.002)
            for j in range(3):
                _box(structure,"RustStreak",Vector3(x+rng.randf_range(-0.025,0.025),rng.randf_range(0.36,1.85),z+0.039),Vector3(rng.randf_range(0.008,0.019),rng.randf_range(0.035,0.16),0.002),RUST,0.0003)
    for z in [-0.67,0.67]:
        _box(structure,"RoofSupport",Vector3(0,2.58+z*0.075-0.065,z),Vector3(3.0,0.12,0.075),steel)
    for x in [-1.4,0.0,1.4]:
        var rafter := _box(structure,"RoofRafter",Vector3(x,2.50,0),Vector3(0.085,0.09,1.72),frame_edge)
        rafter.rotation.x = -atan(0.075)
    for i in range(13):
        var x := -1.29+float(i)*0.215
        _box(structure,"RearTimberBoard",Vector3(x,1.24,-0.70),Vector3(0.205,1.83,0.045),boards[i%boards.size()],0.003)
        for y in [0.45,1.99]:
            _bolt(structure,Vector3(x,y,-0.675))
    for y in [0.64,1.25,1.88]:
        _box(structure,"BackFrame",Vector3(0,y,-0.66),Vector3(2.88,0.055,0.055),steel)
    _solid(self,"RearWall",Vector3(0,1.24,-0.70),Vector3(2.82,1.83,0.065))
    var roof := SurfaceTool.new()
    roof.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in range(240):
        for index in [Vector2i(i,0),Vector2i(i+1,0),Vector2i(i,1),Vector2i(i+1,0),Vector2i(i+1,1),Vector2i(i,1)]:
            var x := -1.60+float(index.x)*3.20/240.0
            var z := -0.91+float(index.y)*1.82
            roof.set_uv(Vector2(x*1.25,z*1.25))
            roof.add_vertex(Vector3(x,2.58+z*0.075+0.020*cos(x*TAU/0.107),z))
    roof.generate_normals()
    roof.generate_tangents()
    var sheet := MeshInstance3D.new()
    sheet.name = "RolledCorrugatedRoof"
    sheet.mesh = roof.commit()
    sheet.material_override = ROOF
    add_child(sheet)
    for z in [-0.91,0.91]:
        _box(structure,"RoofEdgeTrim",Vector3(0,2.58+z*0.075,z),Vector3(3.22,0.055,0.036),RUST)
    # Recessed roof underlining, individual boards and their exposed grain.
    for i in range(10):
        var underside := _box(structure,"RoofUnderlining",Vector3(-1.39+float(i)*0.309,2.51,0),Vector3(0.30,0.027,1.72),boards[i%boards.size()])
        underside.rotation.x = -atan(0.075)
    var bench := _group(self,"ShelterSeating")
    for x in [-0.67,0.67]:
        for z in [-0.18,0.16]:
            _box(bench,"SteelBenchLeg",Vector3(x,0.35,z-0.35),Vector3(0.07,0.40,0.07),steel)
            _box(bench,"BenchBasePlate",Vector3(x,0.164,z-0.35),Vector3(0.12,0.025,0.11),RUST)
        _box(bench,"SeatBearer",Vector3(x,0.56,-0.35),Vector3(0.085,0.075,0.49),steel)
        _box(bench,"BackStay",Vector3(x,0.79,-0.59),Vector3(0.045,0.61,0.05),steel)
    for z in [-0.16,0.0,0.16]:
        _box(bench,"SeatSlat",Vector3(0,0.625,z-0.35),Vector3(1.68,0.065,0.145),seat,0.009)
        for x in [-0.67,0.67]:
            _bolt(bench,Vector3(x,0.662,z-0.35),true)
    for y in [0.83,0.98]:
        _box(bench,"BackSlat",Vector3(0,y,-0.58),Vector3(1.68,0.115,0.045),seat,0.005)
        for x in [-0.67,0.67]:
            _bolt(bench,Vector3(x,y,-0.553))
        for j in range(7):
            _box(bench,"WornPaintEdge",Vector3(rng.randf_range(-0.73,0.73),y-0.051,-0.555),Vector3(rng.randf_range(0.025,0.12),0.008,0.002),exposed,0.0003)
    _solid(bench,"BenchCollision",Vector3(0,0.61,-0.37),Vector3(1.69,0.92,0.53))
    SIGN.new().install(self,"StopNameplate",Vector3(0,2.25,0.70),Vector2(1.93,0.36),SIGN_ART)
    var story := _group(self,"MissedEvacuation")
    story.set_meta("story","Missed evacuation")
    var case := _group(story,"AbandonedSuitcase")
    case.position = Vector3(-1.10,0.15,-0.43)
    case.rotation.y = 0.08
    var leather := _tinted(TIMBER,Color(0.32,0.30,0.25))
    _box(case,"LeatherBody",Vector3(0,0.23,0),Vector3(0.42,0.44,0.27),leather,0.035)
    _box(case,"LidSeam",Vector3(0,0.24,0.137),Vector3(0.40,0.009,0.009),IRON)
    for x in [-0.13,0.13]:
        _box(case,"MetalLatch",Vector3(x,0.30,0.143),Vector3(0.04,0.042,0.016),RUST)
    _box(case,"CarryHandle",Vector3(0,0.475,0),Vector3(0.16,0.025,0.04),leather,0.006)
    _notice(story)
    GEO.merge_direct(structure,"BatchedStructure")
    GEO.merge_direct(bench,"BatchedBench")
    set_meta("asset_revision","county_transit_shelter_v2")

func _notice(parent: Node3D) -> void:
    # A thin physical target is ahead of the rear-wall collision and rails.
    _box(parent,"NoticeMountingBoard",Vector3(0.75,1.53,-0.638),Vector3(0.57,0.66,0.062),TIMBER,0.004)
    var note := _solid(parent,"EvacuationNotice",Vector3(0.75,1.53,-0.600),Vector3(0.53,0.62,0.012))
    # Temporary asset review: no invisible note interactions.
    note.hide()
    note.collision_layer = 0
    METADATA.set_target(note,"clue_bus_suspension")
    note.set_meta(METADATA.CLUE_TITLE,NOTE_TITLE)
    note.set_meta(METADATA.CLUE_TEXT,NOTE_TEXT)
    var paper := MeshInstance3D.new()
    paper.name = "PrintedWeatheredNotice"
    var quad := QuadMesh.new()
    quad.size = Vector2(0.53,0.62)
    paper.mesh = quad
    var material := StandardMaterial3D.new()
    material.albedo_texture = NOTE_ART
    material.roughness = 0.97
    material.metallic_specular = 0.1
    paper.material_override = material
    paper.position.z = 0.007
    note.add_child(paper)
    for x in [-0.235,0.235]:
        for y in [-0.28,0.28]:
            _bolt(note,Vector3(x,y,0.012))
