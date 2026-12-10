extends RefCounted
## One rendered structural mesh per wall. Rebuild only the visual BoxMesh
## faces with metre-scaled UVs and room-specific materials; preserve each
## original collider and the exterior material. No wall overlays.
const ROOM_SHADER = preload("res://assets/shaders/residential_room_finish.gdshader")
const PLASTER = preload("res://assets/materials/crossroads/grey_plaster.tres")
const ALBEDO = preload("res://assets/materials/architecture/painted_plaster_wall/albedo.jpg")
const NORMAL_MAP = preload("res://assets/materials/architecture/painted_plaster_wall/normal.jpg")
const ROUGHNESS = preload("res://assets/materials/architecture/painted_plaster_wall/roughness.jpg")
const AO = preload("res://assets/materials/architecture/painted_plaster_wall/ao.jpg")
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const TIMBER = preload("res://assets/materials/architecture/timber.tres")
var palette: Dictionary = {}
var face_counts: Dictionary = {}

func _finish_material(upper: Color,lower: Color,style: int) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = ROOM_SHADER
    mat.set_shader_parameter("plaster_albedo",ALBEDO)
    mat.set_shader_parameter("plaster_normal",NORMAL_MAP)
    mat.set_shader_parameter("plaster_roughness",ROUGHNESS)
    mat.set_shader_parameter("plaster_ao",AO)
    mat.set_shader_parameter("upper_color",upper)
    mat.set_shader_parameter("lower_color",lower)
    mat.set_shader_parameter("finish_style",style)
    return mat

func _room(point: Vector3) -> String:
    if absf(point.x)<0.93:
        return "hall"
    if point.x<0.0:
        return "kitchen" if point.z>0.0 else "bedroom"
    return "living" if point.z>0.0 else "bathroom"

func _surface(tools: Dictionary,label: String,material: Material) -> SurfaceTool:
    if not tools.has(label):
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        st.set_material(material)
        tools[label] = st
    return tools[label] as SurfaceTool

func _face(st: SurfaceTool,normal: Vector3,center: Vector3,u: Vector3,v: Vector3,offset: Vector3) -> void:
    var points: Array[Vector3] = [center-u-v,center+u-v,center-u+v,center+u+v]
    var order := [0,1,2,1,3,2]
    if (points[1]-points[0]).cross(points[2]-points[0]).dot(normal)>0.0:
        order = [0,2,1,1,2,3]
    for j in order:
        var p := points[j]
        var at := offset+p
        var uv := Vector2(at.z if absf(normal.x)>0.5 else at.x,at.y)
        if absf(normal.y)>0.5:
            uv = Vector2(at.x,at.z)
        st.set_uv(uv)
        st.set_normal(normal)
        st.add_vertex(p)

func _wall(visual: MeshInstance3D,offset: Vector3,half: Vector2,height: float) -> void:
    var dims := (visual.mesh as BoxMesh).size
    var h := dims*0.5
    var tools: Dictionary = {}
    for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]:
        var n: Vector3 = axis
        var center := n*h
        var at := offset+center
        # Sample just inside the room beyond the face, not the wall centre.
        var sample := at+n*0.12
        var label := "original"
        if absf(n.y)<0.5 and absf(sample.x)<half.x-0.11 and absf(sample.z)<half.y-0.11 and sample.y>0.05 and sample.y<height:
            label = _room(sample)
            # Narrow masonry reveals retain their plaster instead of stretching
            # patterns around window/door jambs.
            if minf(dims.x,dims.z)<0.30 and ((absf(n.x)>0.5 and dims.x>dims.z) or (absf(n.z)>0.5 and dims.z>dims.x)):
                label = "original"
        var mat: Material = PLASTER if label=="original" else palette[label]
        var u := Vector3.RIGHT*h.x if absf(n.x)<0.5 else Vector3.BACK*h.z
        var v := Vector3.UP*h.y if absf(n.y)<0.5 else Vector3.BACK*h.z
        _face(_surface(tools,label,mat),n,center,u,v,offset)
        if label!="original":
            face_counts[label] = int(face_counts.get(label,0))+1
    var mesh := ArrayMesh.new()
    for key in tools:
        var st: SurfaceTool = tools[key]
        st.generate_tangents()
        st.commit(mesh)
    visual.mesh = mesh
    visual.material_override = null
    visual.set_meta("room_surface_finish",true)

func finish_cottage(root: Node3D,half: Vector2,height: float) -> void:
    palette = {
        "hall":_finish_material(Color(0.77,0.75,0.66),Color(0.49,0.48,0.39),1),
        "kitchen":_finish_material(Color(0.78,0.76,0.67),Color(0.46,0.52,0.43),4),
        "living":_finish_material(Color(0.76,0.70,0.58),Color(0.39,0.32,0.23),2),
        "bedroom":_finish_material(Color(0.65,0.70,0.64),Color(0.34,0.43,0.37),3),
        "bathroom":_finish_material(Color(0.74,0.77,0.72),Color(0.60,0.65,0.61),0)
    }
    face_counts.clear()
    var candidates: Array[Node] = root.get_children()
    candidates.append_array(root.get_node("Hall").get_children())
    var walls := 0
    for child in candidates:
        var body := child as StaticBody3D
        if body==null:
            continue
        var visual := body.get_node_or_null("Surface") as MeshInstance3D
        if visual==null or not visual.mesh is BoxMesh or visual.material_override!=PLASTER:
            continue
        var size := (visual.mesh as BoxMesh).size
        if size.y<0.40 or minf(size.x,size.z)>0.30:
            continue
        var offset := root.to_local(visual.global_position)
        _wall(visual,offset,half,height)
        walls += 1
    root.set_meta("room_finish_revision","five_room_surfaces_v1")
    root.set_meta("room_finish_walls",walls)
    root.set_meta("room_finish_faces",face_counts.duplicate())

# Original white/green/ochre prefabs have measured box partitions. Fit short
# timber skirting to their actual vertical spans rather than guessing openings.
# Modular shells use different geometry and are not included in this pass.
func finish_legacy(home: Node3D,interior: Node3D,floor_y: float) -> void:
    var group := Node3D.new()
    group.name = "PartitionJoinery"
    interior.add_child(group)
    var timber := TIMBER.duplicate() as StandardMaterial3D
    timber.albedo_color = Color(0.51,0.45,0.36)
    var parts := 0
    for child in home.get_children():
        var body := child as StaticBody3D
        if body==null or not is_equal_approx(absf(body.position.x),1.4):
            continue
        var wall := body.get_node_or_null("Surface") as MeshInstance3D
        if wall==null or not wall.mesh is BoxMesh:
            continue
        var size := (wall.mesh as BoxMesh).size
        if size.x>0.16 or size.z<0.55 or body.position.y-size.y*0.5>floor_y+0.05:
            continue
        for side in [-1.0,1.0]:
            var trim := MeshInstance3D.new()
            trim.name = "PartitionBaseboard"
            trim.mesh = GEOMETRY.bevelled_box(Vector3(0.024,0.105,size.z-0.03),0.003)
            trim.position = Vector3(body.position.x+float(side)*(size.x*0.5+0.013),floor_y+0.0525,body.position.z)
            trim.material_override = timber
            group.add_child(trim)
            parts += 1
    GEOMETRY.merge_direct(group,"PartitionTrimSurfaces")
    group.set_meta("pieces",parts)
