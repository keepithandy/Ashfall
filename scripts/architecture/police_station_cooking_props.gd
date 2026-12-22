extends Node3D
## R07.2.1–2: visual-only kitchen staging and deterministic cooking poses.
## No collision, interaction, independent job timers, stock or profile writes.
## Only accepted kitchen jobs may show ingredients and advance presentation.
const CRAFT = preload("res://scripts/levels/crossroads_crafting_registry.gd")
const BEANS = preload("res://scenes/food/canned_beans.tscn")
const MEAT = preload("res://scenes/food/canned_meat.tscn")
const HEAT = preload("res://scripts/architecture/police_station_cooking_heat.gd")

var ingredients: Dictionary = {}
var recipe_id := ""
var steel: StandardMaterial3D
var grip: StandardMaterial3D
var saucepan: Node3D
var spoon: Node3D
var contents: MeshInstance3D
var contents_material: StandardMaterial3D
var meal_detail: Node3D
const MEAL = preload("res://scripts/prototypes/prepared_meal_visual.gd")
var duration_ms := 0.0
var progress := 0.0
var pose_phase := "idle"
var water_only := false
var heat_effects: Node3D
var reduced_motion := false
const PAN_REST := Vector3(0,0.068,-0.018)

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
    pan.position = PAN_REST
    add_child(pan)
    saucepan = pan
    # Keep the original burner contact, interior envelope and animation anchors.
    var exterior := _material(Color(0.43,0.45,0.44),0.78,0.46)
    exterior.cull_mode = BaseMaterial3D.CULL_DISABLED
    var interior := _material(Color(0.53,0.54,0.52),0.72,0.34)
    interior.cull_mode = BaseMaterial3D.CULL_DISABLED
    var heat_stain := _material(Color(0.29,0.27,0.23),0.65,0.67)
    var base_mesh := _cylinder(pan,"Base",Vector3(0,0.004,0),0.081,0.081,0.008,heat_stain)
    (base_mesh.mesh as CylinderMesh).radial_segments = 48
    var outer := _cylinder(pan,"OuterWall",Vector3(0,0.049,0),0.091,0.081,0.090,exterior,false,false)
    (outer.mesh as CylinderMesh).radial_segments = 48
    var inner := _cylinder(pan,"InnerWall",Vector3(0,0.050,0),0.088,0.078,0.086,interior,false,false)
    (inner.mesh as CylinderMesh).radial_segments = 48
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
    _build_contents(pan)
    _build_spoon(pan)
    heat_effects = HEAT.new()
    heat_effects.name = "CookingHeat"
    pan.add_child(heat_effects)

func _build_contents(pan: Node3D) -> void:
    contents_material = _material(Color(0.38,0.20,0.10),0.0,0.48)
    contents = _cylinder(pan,"Contents",Vector3(0,0.025,0),0.077,0.077,0.025,contents_material)
    meal_detail = MEAL.new()
    meal_detail.name = "MealDetail"
    contents.add_child(meal_detail)
    meal_detail.position.y = 0.0125
    contents.hide()

func _build_spoon(pan: Node3D) -> void:
    var wood := _material(Color(0.41,0.28,0.15),0.0,0.88)
    spoon = Node3D.new()
    spoon.name = "StirringSpoon"
    pan.add_child(spoon)
    var oval := SphereMesh.new()
    oval.radius = 0.013
    oval.height = 0.026
    oval.radial_segments = 16
    oval.rings = 8
    var bowl := _mesh(spoon,"Bowl",oval,Vector3(0.034,0.047,0),wood)
    bowl.scale = Vector3(1.05,0.32,1.6)
    var handle := _box(spoon,"Handle",Vector3(0.052,0.102,0),Vector3(0.010,0.118,0.009),wood)
    handle.rotation.z = -0.30
    spoon.hide()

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
            var bottle := preload("res://scenes/prototypes/water_bottle.tscn").instantiate() as Node3D
            bottle.position.y = 0.065
            prop.add_child(bottle)
            bottle.call("set_item_id", id)
        else:
            var color := Color(0.63,0.48,0.27) if id=="instant_noodles" else (Color(0.53,0.40,0.26) if id=="cereal" else Color(0.64,0.64,0.52))
            var size := Vector3(0.088,0.034,0.105) if id=="instant_noodles" else Vector3(0.088,0.13,0.057)
            _box(prop,"Package",Vector3(0,size.y*0.5,0),size,_material(color,0.0,0.88))
            _box(prop,"Fold",Vector3(0,size.y+0.001,0),Vector3(size.x*0.91,0.002,size.z*0.85),_material(color.darkened(0.12),0.0,0.9))
        prop.hide()

func set_reduced_motion(value: bool) -> void:
    reduced_motion = value
    if is_instance_valid(heat_effects):
        heat_effects.set("reduced_motion",value)
    if visible:
        set_job_progress(recipe_id,duration_ms*(1.0-progress))

func set_recipe(id: String) -> void:
    var spec := CRAFT.recipe(id)
    recipe_id = id if spec.get("station","")=="kitchen" else ""
    duration_ms = float(spec.get("duration_ms",0)) if not recipe_id.is_empty() else 0.0
    water_only = recipe_id=="boil_water_bottle"
    visible = not recipe_id.is_empty()
    _reset_pose()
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
    meal_detail.call("set_recipe", recipe_id)
    contents_material.albedo_color = _contents_color()
    contents_material.roughness = 0.19 if water_only else 0.48
    heat_effects.call("begin_job",water_only)
    set_job_progress(recipe_id,duration_ms)

func _contents_color() -> Color:
    if water_only:
        return Color(0.38,0.49,0.51)
    if recipe_id=="cook_beans" or recipe_id=="cook_stew":
        return Color(0.39,0.16,0.075)
    if recipe_id=="cook_soup":
        return Color(0.57,0.36,0.16)
    if recipe_id.begins_with("cook_milk_cereal"):
        return Color(0.72,0.65,0.48)
    return Color(0.57,0.43,0.23)

func _reset_pose() -> void:
    progress = 0.0
    pose_phase = "idle"
    saucepan.position = PAN_REST
    saucepan.rotation = Vector3.ZERO
    contents.position.y = 0.025
    contents.scale = Vector3.ONE
    contents.hide()
    spoon.rotation = Vector3.ZERO
    spoon.position = Vector3.ZERO
    spoon.hide()
    if is_instance_valid(heat_effects):
        heat_effects.call("stop_job")

# Sample bounded poses from the authoritative remaining time rather than running
# an independent tween or AnimationPlayer clock. A cancellation can reset every
# transform immediately; there is no completion callback and no inventory access.
func set_job_progress(id: String,remaining_ms: float) -> void:
    if not visible or id!=recipe_id or duration_ms<=0.0:
        return
    progress = clampf(1.0-remaining_ms/duration_ms,0.0,1.0)
    var elapsed := progress*duration_ms/1000.0
    var left := clampf(remaining_ms,0.0,duration_ms)/1000.0
    var placed := 1.0 if reduced_motion else smoothstep(0.0,0.85,elapsed)
    saucepan.position = PAN_REST+Vector3(-0.035*(1.0-placed),0.045*(1.0-placed),0)
    saucepan.rotation.y = -0.20*(1.0-placed)
    var filled := (1.0 if elapsed>=2.2 else 0.0) if reduced_motion else smoothstep(0.85,2.2,elapsed)
    contents.visible = filled>0.001
    contents.position.y = lerpf(0.014,0.049,filled)
    contents.scale = Vector3(1.0,lerpf(0.08,1.0,filled),1.0)
    var stirring := smoothstep(2.2,3.0,elapsed)*smoothstep(0.25,1.3,left)
    # The bowl traces the interior; the handle stays above the rolled rim.
    # Water treatment uses the heating/settling poses, not a stirring utensil.
    spoon.visible = not reduced_motion and not water_only and elapsed>=2.2 and left>0.18
    spoon.rotation.y = 0.0 if reduced_motion else elapsed*2.0
    spoon.position.y = 0.002*sin(elapsed*5.0)*stirring
    if elapsed<0.85:
        pose_phase = "placing"
    elif elapsed<2.2:
        pose_phase = "preparing"
    elif left<=1.3:
        pose_phase = "settling"
    else:
        pose_phase = "heating" if water_only else "stirring"
    heat_effects.call("sample_heat",elapsed,left,contents.position.y+0.0125*contents.scale.y)

func play_completion_cue() -> void:
    if is_instance_valid(heat_effects):
        heat_effects.call("complete_job")
