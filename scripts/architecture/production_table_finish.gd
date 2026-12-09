extends RefCounted
## Existing photographic timber maps; model geometry stays inside the
## authored table collision and preserves its top height and story dressing.
const TIMBER = preload("res://assets/materials/architecture/timber.tres")
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const IRON = preload("res://assets/materials/shared/iron.tres")

func _piece(parent: Node3D,label: String,at: Vector3,size: Vector3,mat: Material,radius: float=0.006) -> void:
    var mesh := MeshInstance3D.new()
    mesh.name = label
    mesh.mesh = GEOMETRY.bevelled_box(size,radius)
    mesh.material_override = mat
    mesh.position = at
    parent.add_child(mesh)

func build(body: Node3D,width: float,depth: float,height: float) -> void:
    var top := TIMBER.duplicate() as StandardMaterial3D
    top.albedo_color = Color(0.76,0.67,0.56)
    top.roughness = 0.92
    top.normal_scale = 0.23
    var frame := TIMBER.duplicate() as StandardMaterial3D
    frame.albedo_color = Color(0.51,0.43,0.34)
    var patch := TIMBER.duplicate() as StandardMaterial3D
    patch.albedo_color = Color(0.64,0.55,0.43)
    # Four separate boards with fine seams, rounded exposed edges and
    # proper aprons, pegged joinery and lower stretchers.
    var plank := depth/4.0
    for j in range(4):
        var at := -depth*0.5+plank*(float(j)+0.5)
        _piece(body,"TopPlank",Vector3(0,height-0.035,at),Vector3(width,0.07,plank-0.002),patch if j==2 else top,0.004)
    var x := width*0.5-0.11
    var z := depth*0.5-0.11
    for sign_x in [-1.0,1.0]:
        var px := float(sign_x)*x
        for sign_z in [-1.0,1.0]:
            var pz := float(sign_z)*z
            _piece(body,"UpperLeg",Vector3(px,(height+0.055)*0.5,pz),Vector3(0.087,height-0.165,0.087),frame)
            _piece(body,"LegFoot",Vector3(px,0.063,pz),Vector3(0.074,0.126,0.074),frame)
            _piece(body,"JointPeg",Vector3(px,height-0.003,pz),Vector3(0.018,0.006,0.018),frame,0.002)
            _piece(body,"ApronPeg",Vector3(px,height-0.15,pz+float(sign_z)*0.045),Vector3(0.015,0.015,0.007),top,0.002)
        _piece(body,"EndApron",Vector3(px,height-0.135,0),Vector3(0.065,0.125,2*z),frame)
        _piece(body,"EndStretcher",Vector3(px,0.235,0),Vector3(0.042,0.045,2*z),frame)
    for sign_z in [-1.0,1.0]:
        _piece(body,"SideApron",Vector3(0,height-0.135,float(sign_z)*z),Vector3(2*x,0.125,0.065),frame)
    _piece(body,"CentralStretcher",Vector3(0,0.235,0),Vector3(2*x,0.045,0.048),frame)
    # Small flush fasteners and repair plate on underside; non-interactive.
    _piece(body,"RepairPlate",Vector3(-x*0.35,height-0.194,z-0.015),Vector3(0.18,0.014,0.045),IRON,0.002)
    body.set_meta("table_finish","photographic_timber_joinery_v2")
    body.set_meta("table_top_y",height)
    GEOMETRY.merge_direct(body,"TableJoinerySurfaces")
