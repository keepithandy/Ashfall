extends "res://tools/verbove/field_building.gd"
## Author the four reusable buildings with metre coordinates. Only this
## generator uses the house joinery library. Packed barns are standalone.
const DIRECTORY:="res://scenes/buildings/barns/"
const ROOT_SCRIPT=preload("res://scenes/buildings/barns/barn.gd")
const SKIN=preload("res://scenes/buildings/barns/barn_finish.gdshader")
# Names in id are stable timber / joinery seeds. They are never embedded
# in the neutral barn names or used for world placement.
const MODELS:={
    "timber":{"name":"ThreshingBarn","id":"LongStubble","kind":"timber",
        "span":Vector2(15.8,9.4),"opening":3.76,"phase":9.},
    "byre":{"name":"CattleByre","id":"SledWay","kind":"byre",
        "span":Vector2(18.3,8.4),"opening":3.24,"phase":13.},
    "thatch":{"name":"ThatchedBarn","id":"HighRidge","kind":"thatch",
        "span":Vector2(13.2,8.2),"opening":3.32,"phase":17.},
    "hay":{"name":"HayBarn","id":"Barley","kind":"hay",
        "span":Vector2(16.4,10.0),"opening":4.05,"phase":35.}}
const Distance=preload("res://tools/verbove/barn_distance.gd")
var distant:Distance
var yard_state:int
var leaves:Array[Dictionary]=[]

static func path(key:String) -> String:
    return DIRECTORY+str(MODELS[key].name).to_snake_case()+".scn"

# The map owns slopes, lane clearance, fence runs, salvage and terrain.
func grade(_x:float,_z:float) -> float:
    return -.03

func _threshold(_sound:String) -> void:
    pass

static func finishes(source:Dictionary) -> Dictionary:
    var library:=source.duplicate()
    # Keep the shed palette and its cache completely separate.
    var cache:={}
    var tones:={
        "wood":[0,"968977"],"oak":[0,"ab9c81"],"walnut":[0,"746353"],
        "trim":[1,"90977b"],"teal":[1,"516d67"],"blue":[1,"415f64"],
        "roof":[2,"74776f"],"zinc":[2,"8c897b"],"rust":[3,"826959"],
        "iron":[4,"514736"],"chaff":[5,"ab905c"],"reed":[6,"8c7f65"],
        "linen":[7,"a59472"]}
    for key:String in tones:
        var item:Array=tones[key]
        var coat:int=item[0]
        var texture_key:String="wood" if coat<=1 else key
        if coat>=5:texture_key="straw"
        if coat==4:texture_key="rust"
        var original:StandardMaterial3D=source[texture_key]
        library[key]=original
        var m:=ShaderMaterial.new()
        m.resource_name="Barn / "+key
        m.shader=SKIN
        m.set_shader_parameter(&"coating",coat)
        m.set_shader_parameter(&"scan",original.albedo_texture)
        m.set_shader_parameter(&"relief",original.normal_texture)
        m.set_shader_parameter(&"dust",source.grit.albedo_texture)
        m.set_shader_parameter(&"pigment",Color(item[1]))
        m.set_meta(&"barn_finish",true)
        cache[key]=m
    library["_weathered"]=cache
    var fibre:=StandardMaterial3D.new()
    fibre.albedo_color=Color("897452")
    fibre.vertex_color_use_as_albedo=true
    fibre.vertex_color_is_srgb=true
    fibre.roughness=.991
    fibre.metallic_specular=.09
    fibre.cull_mode=BaseMaterial3D.CULL_DISABLED
    library["fibre"]=fibre
    for pair in [["husk","a79160"],["seed","8c6335"],["hide","493e2d"]]:
        var colour:=fibre.duplicate() as StandardMaterial3D
        colour.albedo_color=Color(pair[1])
        library[pair[0]]=colour
    return library

func _attach(mesh:ArrayMesh,transparent:bool,label:String) -> void:
    # The general kit assigns the standard house patina to known surfaces.
    # Give barn-only materials the same cache semantics for all four assets.
    var custom:=false
    for i in mesh.get_surface_count():
        var key:=mesh.surface_get_name(i)
        if key=="straw":key="reed" if kind=="thatch" and label=="StructureMesh" else "chaff"
        var skin=patina.cache.get(key)
        if skin is ShaderMaterial and skin.shader==SKIN:
            mesh.surface_set_material(i,skin)
            custom=true
    super(mesh,transparent,label)
    if custom:root.get_node(NodePath(label)).set_meta(&"barn_finish",true)

func walls() -> void:
    distant=Distance.new(mat("wood").albedo_texture,mat("straw" if kind=="thatch" else "roof").albedo_texture,mat("grit").albedo_texture)
    roof_outline=distant.metal
    var floor_key:="concrete" if masonry else ("floor" if kind=="hay" else "earth")
    distant.face(floor_key,Vector3(-w,0.,-d),Vector3(-w,0.,d),Vector3(w,0.,d),Vector3(w,0.,-d),Vector3.UP,Color.WHITE)
    super()

func box(key:String,center:Vector3,size:Vector3,rotation:=Vector3.ZERO) -> void:
    if distant:distant.board(key,center,size,rotation,pigment)
    super(key,center,size,rotation)

func fittings() -> void:
    if kind=="thatch":distant.thatch(_hip_point)
    distant.attach(root)
    roof_outline=Callable()
    distant=null
    super()

func _door_leaf(side:float,angle:float,length:float,height:float,sliding:bool) -> void:
    leaves.append({"side":side,"angle":angle,"length":length,"height":height,"slide":sliding})
    super(side,angle,length,height,sliding)

func _socket(label:String,at:Vector3) -> void:
    var sock:=Marker3D.new()
    sock.name=label
    sock.position=at
    sock.gizmo_extents=.33
    root.add_child(sock)

func author(spec:Dictionary) -> void:
    rng.seed=hash(str(spec.id)+"/1979")
    root.set_script(ROOT_SCRIPT)
    root.set_meta(&"construction",spec.kind)
    _building(spec)
    yard_state=rng.state
    rng.seed=hash("windfall/"+kind)
    _collapse(false)
    _tangle()
    rng.seed=hash("old fixings/"+kind)
    details()
    _socket("Doorway",Vector3(0.,0.,d))
    _socket("Approach",Vector3(0.,0.,d+2.68))
    _socket("Inside",Vector3(0.,0.,d-1.65))
    for child in root.find_children("*","",true,false):
        child.owner=root

func details() -> void:
    pass
