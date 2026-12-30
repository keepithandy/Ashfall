extends RefCounted
## Bake one distant draw using the same board locations, roof losses and
## silhouette as the walkable model. No second set of collision or textures.
const TONES := {
    "wood":"746957", "oak":"807663", "walnut":"594f41", "teal":"596457",
    "blue":"434d49", "trim":"6f7562", "iron":"3d392f", "oil":"383732",
    "grit":"68645b", "brick":"97694e", "lime":"a49c89", "straw":"8c7f65",
    "earth":"432f22", "floor":"32271d", "concrete":"46433b",
    "roof":"645f58", "rust":"7d5340", "zinc":"736d61"
}
var surface := SurfaceTool.new()

func _init(timber:Texture2D, roof:Texture2D, dust:Texture2D) -> void:
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    var m := ShaderMaterial.new()
    m.resource_name = "Distant barn"
    m.shader = preload("res://scenes/buildings/barns/barn_distance.gdshader")
    m.set_shader_parameter(&"timber",timber)
    m.set_shader_parameter(&"covering",roof)
    m.set_shader_parameter(&"dust",dust)
    m.set_meta(&"barn_finish",true)
    surface.set_material(m)

func face(key:String, a:Vector3, b:Vector3, c:Vector3, d:Vector3, normal:Vector3, tint:Color) -> void:
    var shade := Color(TONES.get(key, "756856")) * tint
    match key:
        "roof","zinc","rust":shade.a = .75
        "straw":shade.a = .50
        "lime","grit","brick","concrete","earth","floor":shade.a = .25
        _:shade.a = 1.0
    surface.set_color(shade)
    surface.set_normal(normal.normalized())
    var points := [a,b,c,a,c,d] if (b-a).cross(d-a).dot(normal)<0.0 else [a,d,c,a,c,b]
    for p:Vector3 in points:
        surface.add_vertex(p)

func board(key:String, at:Vector3, size:Vector3, turn:Vector3, tint:Color) -> void:
    # Keep the broad face of each board. Cross two faces for timbers and
    # enclose thick wall returns so the reveals still read from the side.
    var frame := Basis.from_euler(turn)
    var thin := size.min_axis_index()
    for i in 3:
        var j := (i+1)%3
        var k := (i+2)%3
        if size[j]*size[k]<0.047: continue
        if i!=thin and size[thin]<0.084: continue
        var u := frame[j]*size[j]*0.5
        var v := frame[k]*size[k]*0.5
        var n := frame[i]
        if n.dot(at-Vector3.UP*1.7)<0.0: n = -n
        var p := at+n*size[i]*0.5
        face(key,p-u-v,p-u+v,p+u+v,p+u-v,n,tint)

func metal(key:String, a:Vector3, b:Vector3, c:Vector3, d:Vector3, tint:Color) -> void:
    var n := (b-a).cross(d-a).normalized()
    face(key,a,b,c,d,n if n.y>=0.0 else -n,tint)

func thatch(point:Callable) -> void:
    var ridge_a:Vector3 = point.call(1.,false,-1.,.0)
    var ridge_b:Vector3 = point.call(1.,false,1.,.0)
    board("straw",(ridge_a+ridge_b)*.5,Vector3(ridge_a.distance_to(ridge_b)+.25,.357,.41),Vector3.ZERO,Color(.84,.84,.84))
    for side:float in [-1.0,1.0]:
        for end:bool in [false,true]:
            var cols := 8 if end else 16
            var out := Vector3.RIGHT*side if end else Vector3.BACK*side
            for i in cols:
                var u := i*2.0/cols-1.0
                var v := (i+1)*2.0/cols-1.0
                for row in 4:
                    var a:Vector3 = point.call(side,end,u,row*0.25)
                    var b:Vector3 = point.call(side,end,v,row*0.25)
                    var c:Vector3 = point.call(side,end,v,(row+1)*0.25)
                    var d:Vector3 = point.call(side,end,u,(row+1)*0.25)
                    face("straw",a,b,c,d,out+Vector3.UP*1.24,Color.WHITE)
                    if row==3:
                        var down := Vector3.DOWN*(0.47+0.038*sin(2.1*i))
                        face("straw",d,c,c+down,d+down,out,Color(.74,.74,.74))

func attach(parent:Node3D) -> void:
    surface.index()
    var far := MeshInstance3D.new()
    far.name = "DistantShell"
    far.mesh = surface.commit()
    far.set_meta(&"barn_finish",true)
    far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    far.visibility_range_begin = 185.0
    far.visibility_range_begin_margin = 6.0
    far.visibility_range_end = 985.0
    far.visibility_range_end_margin = 10.0
    parent.add_child(far)
    for name:String in ["StructureMesh", "ThreshingFloor"]:
        var near_mesh := parent.get_node(NodePath(name)) as MeshInstance3D
        near_mesh.visibility_parent = near_mesh.get_path_to(far)
