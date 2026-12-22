extends Node3D
## Shared visual-only saucepan; origin is burner contact.
func _ready() -> void:
    var pan := self
    var steel := _material(Color(0.48,0.50,0.49),0.75,0.43)
    var grip := _material(Color(0.09,0.085,0.075),0.0,0.83)
    # Keep the original burner contact, interior envelope and animation anchors.
    var exterior := _material(Color(0.43,0.45,0.44),0.78,0.46)
    exterior.cull_mode = BaseMaterial3D.CULL_DISABLED
    var interior := _material(Color(0.53,0.54,0.52),0.72,0.34)
    interior.cull_mode = BaseMaterial3D.CULL_DISABLED
    var heat_stain := _material(Color(0.29,0.27,0.23),0.65,0.67)
    var base_mesh := _cylinder(pan,"Base",Vector3(0,0.004,0),0.081,0.081,0.008,heat_stain)
    var outer := _cylinder(pan,"OuterWall",Vector3(0,0.049,0),0.091,0.081,0.090,exterior,false,false)
    var inner := _cylinder(pan,"InnerWall",Vector3(0,0.050,0),0.088,0.078,0.086,interior,false,false)
    _cylinder(pan,"InteriorFloor",Vector3(0,0.0085,0),0.079,0.079,0.001,interior)
    _cylinder(pan,"BaseBand",Vector3(0,0.010,0),0.082,0.081,0.004,exterior,false,false)
    var rim := TorusMesh.new()
    rim.inner_radius = 0.088
    rim.outer_radius = 0.094
    rim.rings = 48
    rim.ring_segments = 8
    _mesh(pan,"RolledRim",rim,Vector3(0,0.094,0),steel)
    _box(pan,"HandleTang",Vector3(0,0.058,0.106),Vector3(0.023,0.014,0.050),steel)
    var handle_mesh := CapsuleMesh.new()
    handle_mesh.radius = 0.017
    handle_mesh.height = 0.106
    handle_mesh.radial_segments = 16
    handle_mesh.rings = 6
    var handle := _mesh(pan,"InsulatedHandle",handle_mesh,Vector3(0,0.060,0.168),grip)
    handle.rotation.x = PI * 0.5
    handle.scale.z = 0.65
    for x in [-0.009,0.009]:
        var rivet := _cylinder(pan,"HandleRivet",Vector3(x,0.067,0.086),0.004,0.004,0.004,steel)
        rivet.rotation.x = PI * 0.5

func _material(color: Color,metallic: float,roughness: float) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = metallic
    mat.roughness = roughness
    return mat

func _mesh(parent: Node3D,node_name: String,mesh: Mesh,at: Vector3,mat: Material) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.name = node_name
    instance.mesh = mesh
    instance.material_override = mat
    instance.position = at
    parent.add_child(instance)
    return instance

func _cylinder(parent: Node3D,node_name: String,at: Vector3,top: float,bottom: float,height: float,mat: Material,cap_top: bool=true,cap_bottom: bool=true) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = top
    mesh.bottom_radius = bottom
    mesh.height = height
    mesh.radial_segments = 48
    mesh.rings = 0
    mesh.cap_top = cap_top
    mesh.cap_bottom = cap_bottom
    return _mesh(parent,node_name,mesh,at,mat)

func _box(parent: Node3D,node_name: String,at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    return _mesh(parent,node_name,mesh,at,mat)

