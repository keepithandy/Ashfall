extends SceneTree
## Static 100 m chunks. A single winding rule drives graphics and physics,
## including at the edges of neighbouring sectors and beneath bridge decks.
const Land = preload("res://scripts/verbove/land.gd")
const Roads = Land.Roads
const Grid = Land.Terrain
const Habitat = preload("res://scripts/verbove/habitat.gd")
const Earth = preload("res://assets/shaders/verbove_earth.gdshader")
const DEST := "res://scenes/terrain/verbove_ground.scn"
const W := 701
const N := 50
const STRIDE := N+1
var terrain := Node3D.new()
var mat := ShaderMaterial.new()
var habitat := Habitat.new()
var indices := PackedInt32Array()
var tangents := PackedFloat32Array()
var colors := PackedColorArray()
var normals := PackedVector3Array()
var coords := PackedVector2Array()
var along := PackedVector2Array()
var positions := PackedVector3Array()

func _initialize() -> void:
    terrain.name="Terrain"
    Grid.prepare()
    Roads.initialize()
    mat.shader=Earth
    for key: String in ["turf","tar","grit","leaf"]:
        var path: String = {"turf":"production/leafy_grass","tar":"production/clean_asphalt",
            "grit":"routes/gravel_ground_01","leaf":"forest_ground_05"}[key]
        mat.set_shader_parameter(key,load("res://assets/materials/"+path+"/albedo.jpg"))
        mat.set_shader_parameter(key+"_n",load("res://assets/materials/"+path+"/normal.jpg"))
    for prefix:String in ["farm_soil","farm_furrows"]:
        for slot:String in ["Diffuse","nor_gl","Rough"]:
            var texture:Texture2D=load("res://assets/materials/verbove/"+prefix+"/"+slot+".jpg")
            mat.set_shader_parameter(prefix+"_"+slot.to_lower(),texture)
    var field: Image = load("res://scenes/terrain/verbove_streets.res")
    mat.set_shader_parameter("street_field",ImageTexture.create_from_image(field))
    for j in N:
        for i in N:
            var a:=j*STRIDE+i
            indices.append_array(PackedInt32Array([a,a+1,a+STRIDE,a+STRIDE+1,a+STRIDE,a+1]))
    var n:=STRIDE*STRIDE
    tangents.resize(n*4)
    colors.resize(n)
    normals.resize(n)
    coords.resize(n)
    along.resize(n)
    positions.resize(n)
    for j in 15:
        for i in 14:
            sector(i*N,j*N)
    # Keep the same 2 m seam on each edge. The outer hill is visual only.
    for i in range(-700,700,100):
        _horizon(Vector2(i,-750),Vector2.RIGHT,Vector2.UP)
        _horizon(Vector2(i,750),Vector2.RIGHT,Vector2.DOWN)
    for j in range(-1050,1050,100):
        _horizon(Vector2(-700,j),Vector2.DOWN,Vector2.LEFT)
        _horizon(Vector2(700,j),Vector2.DOWN,Vector2.RIGHT)
    var scene:=PackedScene.new()
    if scene.pack(terrain)!=OK or ResourceSaver.save(scene,DEST,ResourceSaver.FLAG_COMPRESS)!=OK:
        quit(1)
        return
    print("VERBOVE TERRAIN 210 sectors, 1050000 triangles plus matching walk surfaces")
    terrain.free()
    quit()

func _field_verge(p:Vector2) -> float:
    # Only sampled while baking. Follow the actual hedgelines rather
    # than a radius around town. The road shader reads the result in A.
    if not Roads.reserved(p,3.24):return 0.
    var gap:=32.
    for farm:Dictionary in Roads.Fields.farms:
        var rect:Rect2=farm.bounds
        if not rect.grow(gap).has_point(p):continue
        gap=minf(gap,Roads.Fields.distance_to_edge(farm,p,gap))
        if gap<=6.4:return 1.
    return 1.-smoothstep(6.4,32.,gap)

func sector(first_x:int,first_z:int) -> void:
    var body := StaticBody3D.new()
    body.name="Sector_%03d_%03d"%[first_x,first_z]
    terrain.add_child(body)
    body.owner=terrain
    var faces := PackedVector3Array()
    for j in STRIDE:
        var row := first_z+j
        var z:=Grid.southings[row]
        for i in STRIDE:
            var col := first_x+i
            var index:=row*W+col
            var x:=Grid.eastings[col]
            var pos:=Vector2(x,z)
            var height:=Grid.heights[index]
            var left:=Grid.heights[index-1] if col else height
            var right:=Grid.heights[index+1] if col<W-1 else height
            var top:=Grid.heights[index-W] if row else height
            var bottom:=Grid.heights[index+W] if row<750 else height
            var nx:=left-right
            var nz:=top-bottom
            var normal:=Vector3(nx,4,nz).normalized()
            var tangent:=Vector3(4,-nx,0).normalized()
            var q:=j*STRIDE+i
            positions[q]=Vector3(x,height,z)
            normals[q]=normal
            tangents[q*4]=tangent.x
            tangents[q*4+1]=tangent.y
            tangents[q*4+2]=tangent.z
            tangents[q*4+3]=-1.
            var cover:=habitat.canopy(pos)
            var shelter:=clampf((left+right+bottom+top-4.*height)*.45,0,.24)
            var usage:=Roads.lot_at(pos,-.2)
            if usage>=0 or Roads.reserved(pos,.35):
                cover*=.18
            var shade:=.80 if usage==0 else (.89 if usage==1 else 1.)
            var entrance:=Roads.Fields.entrance_cover(pos)
            colors[q]=Color(cover,shade*(1.-shelter-cover*.16),1.-entrance.x,1.-_field_verge(pos))
            var flow:=Roads.Fields.chart(pos)
            coords[q]=Vector2(flow.x,flow.y)
            along[q]=Vector2(flow.z,flow.w)
    var arrays: Array
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=positions
    arrays[Mesh.ARRAY_NORMAL]=normals
    arrays[Mesh.ARRAY_TANGENT]=tangents
    arrays[Mesh.ARRAY_COLOR]=colors
    arrays[Mesh.ARRAY_TEX_UV2]=coords
    arrays[Mesh.ARRAY_TEX_UV]=along
    arrays[Mesh.ARRAY_INDEX]=indices
    var mesh:=ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    mesh.surface_set_material(0,mat)
    var visual:=MeshInstance3D.new()
    visual.name="Soil"
    visual.mesh=mesh
    visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    body.add_child(visual)
    visual.owner=terrain
    var collision:=CollisionShape3D.new()
    collision.name="Walkable"
    collision.shape=mesh.create_trimesh_shape()
    body.add_child(collision)
    collision.owner=terrain


func _horizon(origin:Vector2,along:Vector2,outward:Vector2) -> void:
    var mesh:=SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    mesh.set_material(mat)
    var flip:=along.cross(outward)<0.
    var order: Array=[0,51,1,52,1,51] if flip else [0,1,51,52,51,1]
    for row in 31:
        for i in 51:
            var p:=origin+2.*along*i+10.*outward*row
            var y:=Grid.at(p.x,p.y)+Land.fringe(p)
            mesh.set_normal(Vector3.UP)
            mesh.set_tangent(Plane(Vector3.RIGHT,-1.))
            mesh.set_color(Color(.86,.789,1.))
            mesh.set_uv2(Vector2.RIGHT)
            mesh.add_vertex(Vector3(p.x,y,p.y))
            if row<30 and i<50:
                for q: int in order: mesh.add_index(row*51+i+q)
    var visual:=MeshInstance3D.new()
    visual.name="Horizon_%d"%terrain.get_child_count()
    visual.mesh=mesh.commit()
    visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    terrain.add_child(visual)
    visual.owner=terrain
