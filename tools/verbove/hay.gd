extends RefCounted
## Thatch over irregular, wind-slumped layers. A few meadow entrances still
## have pole stacks from the last cut. No collision on the loose straw skirt.
const Fields=preload("res://scripts/terrain/verbove_cropland.gd")
const Roads=preload("res://scripts/terrain/verbove_streets.gd")
const AREAS:={"West hay":4,"Barn slope":3,"Cattle fold":3,"Threshing meadow":2,
    "Behind the barn":3,"Hay fork":2,"Bee pasture":2}
const SKIRT:=[[-.18,1.024],[.036,1.033],[.255,.981],[.431,.843],
    [.584,.719],[.71,.49],[.869,.294],[.972,.131],[1.028,.004]]
const N:=31
const ROOT:="res://assets/materials/verbove/thatch_roof_angled/"
var rng:=RandomNumberGenerator.new()
var thatch:=StandardMaterial3D.new()
var wood:=StandardMaterial3D.new()
var count:=0
var locations:=PackedVector2Array()

func _init() -> void:
    thatch.albedo_texture=load(ROOT+"Diffuse.jpg")
    thatch.normal_enabled=true
    thatch.normal_texture=load(ROOT+"nor_gl.jpg")
    thatch.normal_scale=.698
    thatch.albedo_color=Color(1.368,1.229,1.018)
    thatch.roughness_texture=load(ROOT+"Rough.jpg")
    thatch.roughness=.988
    thatch.metallic_specular=.147
    thatch.cull_mode=BaseMaterial3D.CULL_DISABLED
    thatch.vertex_color_use_as_albedo=true
    wood.vertex_color_use_as_albedo=true
    wood.metallic_specular=.053
    wood.cull_mode=BaseMaterial3D.CULL_DISABLED

func add_to(grove:Node3D,land,free_space:Callable) -> int:
    for farm:Dictionary in Fields.farms:
        if farm.crop!=1 or not AREAS.has(farm.name):continue
        rng.seed=hash("hay/"+farm.name)
        var start:Vector2=farm.gate
        var inward:=start.direction_to(farm.origin)
        for j in int(AREAS[farm.name]):
            for attempt in 14:
                var d:=rng.randf_range(12.,17.)+j*7.87+attempt*1.268
                var spread:=rng.randf_range(1.36,6.1)*(-1. if j%2 else 1.)
                var p:=start+inward*d+inward.orthogonal()*spread
                if Fields.owner_at(p,-3.1).get("name","")!=farm.name:continue
                if Fields.access_reserved(p,1.96):continue
                if Roads.reserved(p,3.41) or not free_space.call(p,4.6):continue
                var r:=rng.randf_range(1.2,1.96)
                var h:=r*rng.randf_range(.962,1.348)
                if j==2:h*=.56
                var body:=StaticBody3D.new()
                body.name="Stack_%02d"%count
                body.collision_mask=0
                body.position=land.here(p,-.021)
                body.rotation.y=rng.randf_range(0.,TAU)
                var mesh:=MeshInstance3D.new()
                mesh.mesh=_stack(r,h)
                mesh.visibility_range_end=354.
                mesh.name="Hay"
                body.add_child(mesh)
                var hit:=CollisionShape3D.new()
                var core:=CylinderShape3D.new()
                core.height=h*.709
                core.radius=r*.712
                hit.shape=core
                hit.position.y=core.height*.451
                body.add_child(hit)
                grove.add_child(body)
                count+=1
                locations.append(p)
                break
    grove.set_meta("stack_locations",locations)
    return count

func _stack(r:float,h:float) -> ArrayMesh:
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(thatch)
    var drift:=Vector3(rng.randf_range(.101,.367),0,rng.randf_range(-.25,.25))
    var phase:=rng.randf_range(0.,TAU)
    var loops:=roundf(r*TAU/1.94)
    var points:=PackedVector3Array()
    var tones:=PackedColorArray()
    var width:=rng.randf_range(.862,1.091)
    for j in SKIRT.size():
        var t:float=SKIRT[j][0]
        for i in range(N+1):
            var ang:=TAU*i/N
            var ray:=Vector3(cos(ang),0,sin(ang))
            var warp:=.067*sin(3.*ang+phase+t)+.034*sin(7.*ang+t*2.1)
            var size:float=r*SKIRT[j][1]*(1.+warp+rng.randf_range(-.051,.051))
            ray.z*=width
            var level:=h*(t+(.011+.017*sin(ang*3.+t))*sin(phase+ang*4.5))
            var pos:=ray*size+Vector3.UP*level+drift*t
            var normal:=(ray*(1.-t*.683)+Vector3.UP*(t+.071)).normalized()
            var tint:=Color(.966,.895,.803)*(.808+.226*t+rng.randf_range(-.07,.054))
            if i==N:
                pos=points[points.size()-N]
                tint=tones[tones.size()-N]
            points.append(pos)
            tones.append(tint)
            st.set_color(tint)
            st.set_normal(normal)
            st.set_uv(Vector2(loops*i/N,(1.-t)*h*.64-.031*warp))
            st.add_vertex(pos)
            if j>0 and i>0:
                var a:=points.size()-N-3
                for k:int in [0,1,N+1,1,N+2,N+1]:st.add_index(a+k)
    # Thin, frayed wads hang past the outline. Vary the length, direction
    # and texture pickup of each lock to break up the rings at eye level.
    var index:=points.size()
    for j in 1463:
        var row:=rng.randi_range(1,6)
        var i:=row*(N+1)+rng.randi_range(0,N-1)
        var u:=rng.randf()
        var p:=points[i].lerp(points[i+1],u)
        var bottom:=points[i-N-1].lerp(points[i-N],u)
        var ray:=(p-drift*float(SKIRT[row][0]))*Vector3(1.,0.,1.)
        ray=ray.normalized()
        var tangent:=ray.cross(Vector3.UP)
        p=p.lerp(bottom,rng.randf())+ray*.012
        var tail:=p+p.direction_to(bottom)*rng.randf_range(.131,.326)+ray*rng.randf_range(.012,.153)+tangent*rng.randf_range(-.132,.092)
        var spread:=tangent*rng.randf_range(.002,.026)
        var tex:=Vector2(rng.randf(),rng.randf())
        st.set_color(tones[i]*rng.randf_range(.83,1.24))
        st.set_normal((ray+Vector3.UP*.328).normalized())
        st.set_uv(tex)
        st.add_vertex(p+spread)
        st.set_uv(tex+Vector2(spread.length(),0.))
        st.add_vertex(p-spread)
        st.set_uv(tex+Vector2(0.,.18))
        st.add_vertex(tail)
        for k in 3:st.add_index(index+k)
        index+=3
    st.generate_tangents()
    var mesh:=st.commit()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_material(wood)
    var stick:=drift+Vector3.UP*h
    var end:=(stick+Vector3.UP*rng.randf_range(.427,1.37))+Vector3.RIGHT*rng.randf_range(-.244,.224)
    for j in 3:
        var root:=stick-Vector3.UP*.24
        var centre:=root.lerp(end,j*.5)
        if j==1:centre.x+=.023
        for i in 8:
            var ray:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8.)
            st.set_normal(ray)
            st.set_color(Color(.189,.138,.079)*rng.randf_range(.514,1.174))
            st.add_vertex(centre+ray*(.046-j*.007)+Vector3.UP*(.024*ray.x))
            if j>0:
                var a:=(j-1)*8
                var b:=(i+1)%8
                for k:int in [i,i+8,b,i+8,b+8,b]:st.add_index(a+k)
    return st.commit(mesh)
