extends Node3D
## R07.2.1: visual-only kitchen staging. No collision, interaction, stock,
## timers or profile writes. Only accepted kitchen jobs may show ingredients.
const CRAFT = preload("res://scripts/levels/crossroads_crafting_registry.gd")
const BEANS = preload("res://scenes/food/canned_beans.tscn")
const MEAT = preload("res://scenes/food/canned_meat.tscn")

var ingredients: Dictionary = {}
var recipe_id := ""
var steel: StandardMaterial3D
var grip: StandardMaterial3D

func _ready() -> void:
    steel = _material(Color(0.48,0.50,0.49),0.75,0.43)
    # Double-sided thin shells leave a genuine open interior.
    steel.cull_mode = BaseMaterial3D.CULL_DISABLED
    grip = _material(Color(0.09,0.085,0.075),0.0,0.83)
    _build_pan()
    _build_ingredients()
    set_recipe("")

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
    mesh.radial_segments = 32
    mesh.rings = 0
    mesh.cap_top = cap_top
    mesh.cap_bottom = cap_bottom
    return _mesh(parent,node_name,mesh,at,mat)

func _box(parent: Node3D,node_name: String,at: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    return _mesh(parent,node_name,mesh,at,mat)

func _build_pan() -> void:
    var pan := Node3D.new()
    pan.name = "Saucepan"
    # The existing burner top is y=.068 in hotplate space.
    pan.position = Vector3(0,0.068,-0.018)
    add_child(pan)
    _cylinder(pan,"Base",Vector3(0,0.004,0),0.081,0.081,0.008,steel)
    _cylinder(pan,"OuterWall",Vector3(0,0.049,0),0.091,0.081,0.090,steel,false,false)
    _cylinder(pan,"InnerWall",Vector3(0,0.050,0),0.088,0.078,0.086,steel,false,false)
    var rim := TorusMesh.new()
    rim.inner_radius = 0.088
    rim.outer_radius = 0.094
    rim.rings = 32
    rim.ring_segments = 8
    _mesh(pan,"RolledRim",rim,Vector3(0,0.094,0),steel)
    _box(pan,"HandleTang",Vector3(0,0.058,0.106),Vector3(0.023,0.014,0.050),steel)
    _box(pan,"InsulatedHandle",Vector3(0,0.060,0.168),Vector3(0.034,0.022,0.106),grip)
    for x in [-0.009,0.009]:
        _cylinder(pan,"HandleRivet",Vector3(x,0.067,0.093),0.004,0.004,0.004,steel)

func _build_ingredients() -> void:
    var rack := Node3D.new()
    rack.name = "Ingredients"
    add_child(rack)
    for id in ["canned_beans","canned_meat","canned_soup","instant_noodles","cereal","powdered_milk","water","potable_water","untreated_water"]:
        var prop := Node3D.new()
        prop.name = id
        rack.add_child(prop)
        ingredients[id] = prop
        if id=="canned_beans" or id=="canned_meat":
            var model := (BEANS if id=="canned_beans" else MEAT).instantiate() as Node3D
            model.position.y = 0.057 if id=="canned_beans" else 0.036
            prop.add_child(model)
        elif id=="canned_soup":
            # Unbranded tin until the separate soup art pass.
            _cylinder(prop,"Tin",Vector3(0,0.048,0),0.038,0.038,0.096,steel)
            _cylinder(prop,"PlainSleeve",Vector3(0,0.048,0),0.039,0.039,0.072,_material(Color(0.57,0.29,0.17),0.0,0.86),false,false)
        elif id in ["water","potable_water","untreated_water"]:
            var bottle := _material(Color(0.32,0.47,0.51),0.0,0.38)
            _cylinder(prop,"Bottle",Vector3(0,0.083,0),0.034,0.034,0.166,bottle)
            _cylinder(prop,"Shoulder",Vector3(0,0.175,0),0.014,0.034,0.018,bottle)
            var cap_color := Color(0.22,0.29,0.35) if id=="water" else (Color(0.24,0.42,0.32) if id=="potable_water" else Color(0.56,0.35,0.18))
            _cylinder(prop,"Cap",Vector3(0,0.192,0),0.015,0.015,0.016,_material(cap_color,0.0,0.75))
        else:
            var color := Color(0.63,0.48,0.27) if id=="instant_noodles" else (Color(0.53,0.40,0.26) if id=="cereal" else Color(0.64,0.64,0.52))
            var size := Vector3(0.088,0.034,0.105) if id=="instant_noodles" else Vector3(0.088,0.13,0.057)
            _box(prop,"Package",Vector3(0,size.y*0.5,0),size,_material(color,0.0,0.88))
            _box(prop,"Fold",Vector3(0,size.y+0.001,0),Vector3(size.x*0.91,0.002,size.z*0.85),_material(color.darkened(0.12),0.0,0.9))
        prop.hide()

func set_recipe(id: String) -> void:
    var spec := CRAFT.recipe(id)
    recipe_id = id if spec.get("station","")=="kitchen" else ""
    visible = not recipe_id.is_empty()
    for prop in ingredients.values():
        (prop as Node3D).hide()
    if not visible:
        return
    var ids: Array = spec["ingredients"].keys()
    ids.sort()
    for i in range(ids.size()):
        var prop := ingredients.get(ids[i]) as Node3D
        if prop==null:
            continue
        # Back edge of the existing counter, clear of the burner and microwave.
        # Countertop nominal surface y=.92, hotplate origin y=.99.
        prop.position = Vector3(-0.135+float(i)*0.135,-0.07,-0.26)
        prop.rotation.y = -0.22+float(i)*0.18
        prop.show()
