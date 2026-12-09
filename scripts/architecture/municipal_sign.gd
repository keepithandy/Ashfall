@tool
extends RefCounted
## Reusable, non-emissive, textured enamel panel with rolled edges and bolts.
const GEO = preload("res://scripts/architecture/production_geometry.gd")
const METAL = preload("res://assets/materials/shared/iron.tres")
const RUST = preload("res://assets/materials/shared/rust.tres")

func _piece(parent: Node3D,label: String,at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
    var mesh := MeshInstance3D.new()
    mesh.name = label
    mesh.mesh = GEO.bevelled_box(size,0.004)
    mesh.material_override = mat
    mesh.position = at
    parent.add_child(mesh)
    return mesh

func install(parent: Node3D,label: String,at: Vector3,size: Vector2,art: Texture2D) -> Node3D:
    var root := Node3D.new()
    root.name = label
    root.position = at
    parent.add_child(root)
    _piece(root,"RolledMetalBack",Vector3.ZERO,Vector3(size.x,size.y,0.024),METAL)
    var face := MeshInstance3D.new()
    face.name = "PrintedEnamelFace"
    var quad := QuadMesh.new()
    quad.size = size-Vector2(0.012,0.012)
    face.mesh = quad
    var enamel := StandardMaterial3D.new()
    enamel.albedo_texture = art
    enamel.roughness = 0.82
    enamel.metallic_specular = 0.22
    face.material_override = enamel
    face.position.z = 0.0128
    root.add_child(face)
    for x in [-1.0,1.0]:
        for y in [-1.0,1.0]:
            var at_bolt := Vector3(float(x)*(size.x*0.5-0.035),float(y)*(size.y*0.5-0.027),0.017)
            var bolt := MeshInstance3D.new()
            bolt.name = "WeatheredFastener"
            var head := CylinderMesh.new()
            head.top_radius = 0.009
            head.bottom_radius = 0.011
            head.height = 0.008
            head.radial_segments = 6
            bolt.mesh = head
            bolt.rotation.x = PI*0.5
            bolt.position = at_bolt
            bolt.material_override = RUST
            root.add_child(bolt)
    root.set_meta("sign_art",art.resource_path)
    return root
