extends Node3D
## Visual-only carry. No player, inventory, combat or pickup dependencies.
const Grips = preload("res://scripts/equipment/rifle_grips.gd")
const Transfer = preload("res://dev/labs/threat/patrol_transfer.gd")
const Rifle = preload("res://assets/models/firearms/rifle.glb")
const Finish = preload("res://scripts/firearms/finish.gdshader")
const Timber = preload("res://assets/materials/architecture/wood_table_001/albedo.jpg")
const BACK_STUD := Vector3(0,-0.090,0.236)
const FRONT_STUD := Vector3(0,-0.048,-0.358)
const HIP := Vector3(0,0.9475,0.02)
var rifle: Node3D
var motion := Transfer.new()
var grips := Grips.new()
var wrists: Array[Transform3D] = [Transform3D.IDENTITY,Transform3D.IDENTITY]
var webbing := ImmediateMesh.new()
var strap := StandardMaterial3D.new()
var buckle: MeshInstance3D

func build() -> void:
    name = "PatrolCarry"
    rifle = Rifle.instantiate()
    add_child(rifle)
    for mesh: MeshInstance3D in rifle.find_children("*","MeshInstance3D",true,false):
        for i in mesh.mesh.get_surface_count():
            var original := mesh.mesh.surface_get_material(i) as StandardMaterial3D
            var finish := ShaderMaterial.new()
            finish.shader = Finish
            finish.set_shader_parameter("tint",original.albedo_color)
            finish.set_shader_parameter("timber",Timber)
            finish.set_shader_parameter("wood",original.resource_name in ["Walnut","Grip","Check"])
            finish.set_shader_parameter("paint",original.resource_name in ["Black","Shell","Canvas","Wire","Bakelite"])
            finish.set_shader_parameter("wrap",original.resource_name=="Canvas")
            mesh.set_surface_override_material(i,finish)
    var sling := MeshInstance3D.new()
    sling.name = "Webbing"
    sling.mesh = webbing
    strap.albedo_color = Color("#3b3a2c")
    strap.cull_mode = BaseMaterial3D.CULL_DISABLED
    strap.roughness = 0.94
    add_child(sling)
    var black := StandardMaterial3D.new()
    black.albedo_color = Color("#302e2a")
    black.roughness = 0.68
    black.metallic = 0.55
    for stud: Vector3 in [BACK_STUD,FRONT_STUD]:
        var eye := MeshInstance3D.new()
        var loop := TorusMesh.new()
        loop.inner_radius = 0.010
        loop.outer_radius = 0.016
        loop.rings = 16
        loop.ring_segments = 6
        eye.mesh = loop
        eye.material_override = black
        eye.position = stud
        eye.rotation.x = PI*0.5
        eye.scale.x = 1.28
        rifle.add_child(eye)
    buckle = MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(0.039,0.027,0.011)
    buckle.mesh = box
    buckle.material_override = black
    add_child(buckle)

func pose(pelvis: Vector3,chest: Basis,phase: float,weight: float,run: float,turn: float,breath: float) -> void:
    var gait := sin(phase-0.48)*weight
    var impact := cos(2.0*phase-1.6)*weight
    var lag := sin(2.0*phase-0.66)*weight
    var carry := Transform3D(chest,pelvis-chest*HIP)
    var axis := Vector3(0.507+0.021*gait-0.018*turn,0.87,-0.019+0.007*lag)
    var here := Vector3(-0.119+0.006*gait,1.176+lag*(0.004+0.007*run),0.165+0.004*run+0.004*impact)
    var back := Transform3D(Basis.looking_at(axis,Vector3(-0.87,0.485,0)),here)
    axis = Vector3(-0.753-0.041*run+0.011*gait,-0.39+0.078*run+0.017*lag,-0.54-0.009*turn)
    here = Vector3(-0.081+0.005*gait,1.235+0.003*breath+0.043*run+0.009*impact,-0.401+0.006*lag)
    var low := Transform3D(Basis.looking_at(axis)*Basis(Vector3.BACK,-0.14),here)
    var prop := motion.sample(back,low,grips)
    rifle.transform = carry*prop
    for i in 2:
        wrists[i] = carry*motion.wrists[i]
    _strap(carry,prop,lag)

# The webbing feeds around the right shoulder. The guide near each stud
# follows the stud, so the loose portion has a little drag during a swing.
func _strap(carry: Transform3D,prop: Transform3D,lag: float) -> void:
    var rear := prop*BACK_STUD
    var fore := prop*FRONT_STUD
    var t := motion.time
    var pull := smoothstep(.755,1.09,t)
    var forward := smoothstep(.72,1.065,t)
    var across := smoothstep(1.206,1.575,t)
    var settle := smoothstep(1.56,2.216,t)
    var swing := sin(PI*pull)
    var lip := Vector3(.143,1.33,-.174)
    var outer := Vector3(.012,-.012,-.029)*smoothstep(1.06,1.409,t)*(1.0-settle)
    # Let the tail slide over the raised pouch faces as the stock drops.
    # Keep the shoulder wrap in place while the webbing runs through it.
    var line: Array[Vector3] = [rear]
    var bottom := rear.lerp(lip,.32)+Vector3(.0,-.048,-.099)*(1.0-settle)
    var top := rear.lerp(lip,.74)+outer
    line.append(Vector3(-.21,1.049,.002).lerp(bottom,pull)+Vector3(-.02,.09,-.21)*swing)
    line.append(Vector3(-.197,1.076,-.138).lerp(top,pull)+Vector3(.0,.011,-.15)*swing)
    line.append(Vector3(-.137,1.119,-.23).lerp(lip+outer,pull)+Vector3(.0,.0,-.061)*swing)
    line.append(Vector3(-.016,1.238,-.238).lerp(Vector3(.145,1.395,-.143),pull))
    line.append(Vector3(.053,1.309,-.17).lerp(Vector3(.141,1.456,-.111),pull))
    line.append(Vector3(.114,1.416,-.14).lerp(Vector3(.14,1.491,-.084),pull))
    line.append(Vector3(.144,1.512,-.062))
    line.append(Vector3(.137,1.528,.009))
    line.append(Vector3(.13,1.507,.075))
    # The long leg follows the flank before hanging below the fore-end.
    # Wrap around the back between sides instead of crossing the spine.
    var sweep := sin(PI*across)
    var flank := Vector3(.25,1.258,.098).lerp(Vector3(-.213,1.125,.061),across)
    flank.z += .097*sweep
    var spine := Vector3(.094,1.426,.132)
    line.append(Vector3(.125,1.495,.104).lerp(Vector3(.169,1.42,.118).lerp(spine,across),forward))
    line.append(Vector3(.119,1.487,.121).lerp(Vector3(.208,1.335,.118).lerp(Vector3(-.076,1.286,.151),across),forward))
    line.append(Vector3(.115,1.478,.135).lerp(flank,forward))
    var under := Vector3(.261,1.199,.005).lerp(Vector3(-.218,1.108,-.062),across)
    under.z += .196*sweep
    line.append(Vector3(.112,1.471,.144).lerp(under,forward))
    var turn := smoothstep(1.273,1.643,t)
    var guide := Vector3(.24,1.158,-.153).lerp(Vector3(-.221,1.089,-.136),turn)
    guide.z -= .135*sin(PI*turn)
    line.append(line[-1].lerp(fore,.33).lerp(guide,forward))
    var slack := Vector3(-.235,.992+.008*lag,-.343)
    line.append(fore.lerp(line[-1],.44).lerp(slack,settle))
    line.append(fore)
    for i in line.size():
        line[i] = carry*line[i]
    var width := Vector3(0.0,.93,-.37).lerp(Vector3.RIGHT,pull)
    _ribbon(line,carry.basis*width,carry.affine_inverse())


# Transport a ribbon along the vest and around the shoulder. One mesh and
# the same buckle are reused as the free section moves with each step.
func _ribbon(guide: Array[Vector3],width: Vector3,transform_to_chest: Transform3D) -> void:
    var line := PackedVector3Array()
    for i in guide.size()-1:
        for j in 4:
            line.append(guide[i].cubic_interpolate(guide[i+1],guide[maxi(i-1,0)],
                guide[mini(i+2,guide.size()-1)],j/4.0))
    line.append(guide[-1])
    webbing.clear_surfaces()
    webbing.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,strap)
    var buckle_at := 20
    for j in line.size():
        var along := (line[mini(j+1,line.size()-1)]-line[maxi(0,j-1)]).normalized()
        width = width.slide(along).normalized()
        var local := transform_to_chest*line[j]
        var outer := transform_to_chest.basis.transposed()*Vector3(local.x*0.52,maxf(0.0,local.y-1.405)*1.5,local.z)
        var tangent := along.cross(outer).normalized()
        if tangent.dot(width)<0.0:
            tangent = -tangent
        width = width.lerp(tangent,0.45).normalized()
        var normal := width.cross(along)
        webbing.surface_set_normal(normal)
        webbing.surface_add_vertex(line[j]-width*0.016)
        webbing.surface_set_normal(normal)
        webbing.surface_add_vertex(line[j]+width*0.016)
        if j==buckle_at:
            # The two edges of a strip are interchangeable, but the
            # buckle has a face. Its front always points off the vest.
            var facing := outer.slide(along).normalized()
            if facing.length_squared()>.5:
                buckle.transform = Transform3D(Basis(along.cross(facing),along,facing),line[j])
    webbing.surface_end()
