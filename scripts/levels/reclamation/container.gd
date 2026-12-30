extends StaticBody3D
## Physical room furniture. SUPPLIES provides local flavor for occupied slots.
## Only the expedition ledger owns stock.
const Meta = preload("res://scripts/levels/crossroads_metadata.gd")
const OPEN_TIME := .29
const Catalog = preload("res://scripts/levels/reclamation/storage_catalog.gd")
const Visuals = preload("res://scripts/items/field_item_visuals.gd")
const SUPPLIES = Catalog.SUPPLIES
@export_storage var home: String
@export_storage var role: String
@export_storage var instance_id: String
@export_storage var source_scene: String
@export_storage var key: String
@export_storage var label: String
@export_storage var travel: Vector3
@export_storage var space: Vector3
@export_storage var models: Dictionary
@export_storage var follows_drawer: bool
var motion: Tween
var sample: Node3D
var stock_model: Callable
var opened := false

## Move the original Slide to its own collision body. The authoring bake
## merges only Frame into its room. A directly placed instance keeps Frame.
func mount(shape: Node3D,pose: Transform3D,s: Vector3,plot: String,slot: String,instance := "") -> bool:
    if not Catalog.ROLES.has(slot) or plot.is_empty() or not s.is_finite() or s[s.min_axis_index()]<=0:
        return false
    if shape.scene_file_path!=Catalog.model_path(slot) or not shape.has_node("Slide") or has_node("Slide"):
        return false
    source_scene = shape.scene_file_path
    var id: String = Catalog.ROLES[slot].asset
    home = plot.to_lower()
    role = slot
    instance_id = instance.to_lower()
    key = Catalog.target_id(home,role,instance_id)
    var entry := Catalog.supply(home,role)
    label = entry.label
    Meta.set_target(self,key)
    collision_layer = 1
    collision_mask = 0
    var span: Vector3 = shape.get_meta("footprint")*s
    var center: Vector3 = shape.get_meta("pull")*s
    var w := span.x-.072
    var h := .381*s.y
    if id=="washbasin":
        w = .331*s.x
        h = .692*s.y
    else:
        center.z = span.z*.5
        center.x = .0
        if id=="dresser":
            h = 1.14*s.y
            center.y = 1.173*s.y
        elif id=="wardrobe":
            h = 1.69*s.y
            center.y = .992*s.y
        elif id=="chest":
            h = span.y*.867
            center.y = span.y*.527
        elif id=="boot_bench":
            h = .352*s.y
            w = .669*s.x
            center.y = .213*s.y
        elif id=="shelf_drawer":
            h = .417*s.y
    transform = pose.translated_local(center)
    var face := CollisionShape3D.new()
    face.name = "SearchFace"
    var shape_box := BoxShape3D.new()
    shape_box.size = Vector3(w,h,.038)
    face.shape = shape_box
    add_child(face)
    travel = shape.get_meta("travel")*s
    space = shape.get_meta("clearance")*s
    follows_drawer = shape.get_meta("drawer")
    # Only one moving assembly, including the original pulls and their shadow.
    var slider := Node3D.new()
    slider.name = "Slide"
    add_child(slider)
    var front := shape.get_node("Slide") as Node3D
    for n: Node in front.find_children("*","",true,false):
        n.owner = null
    front.owner = null
    shape.remove_child(front)
    front.name = "Hardware"
    slider.add_child(front)
    front.transform = Transform3D(Basis.from_scale(s),-center)
    var seat := Node3D.new()
    seat.name = "Shelf"
    seat.position = shape.get_meta("seat")*s-center
    var support: Node3D = slider if follows_drawer else self
    support.add_child(seat)
    for item: String in entry.choices:
        var path := Visuals.scene_path(item)
        if path.is_empty() and Catalog.WRAPPED.has(item):
            path = Catalog.DIR+str(Catalog.WRAPPED[item])+".scn"
        if not path.is_empty():
            models[item] = load(path)
    return true

func loot_site() -> Dictionary:
    return {"home":home,"slot":role,"choices":Catalog.supply(home,role).choices}

func valid_for(plot: String) -> bool:
    return home==plot.to_lower() and Catalog.ROLES.has(role) and source_scene==Catalog.model_path(role) \
        and key==Catalog.target_id(home,role,instance_id) and Meta.target(self)==key \
        and has_node("SearchFace") and has_node("Slide/Hardware") and has_node("Slide/Shelf" if follows_drawer else "Shelf")

func _slide(to: Vector3,instant: bool) -> void:
    if motion!=null and motion.is_valid():
        motion.kill()
    if instant:
        $Slide.position = to
    else:
        motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
        motion.tween_property($Slide,"position",to,OPEN_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func unseal(stock: Dictionary,instant := false) -> void:
    opened = true
    display_stock(stock)
    _slide(travel,instant)

func shut(instant := false) -> void:
    opened = false
    _slide(Vector3.ZERO,instant)
    if instant:
        _clear_sample()
    else:
        motion.tween_callback(_clear_sample)

func _clear_sample() -> void:
    if is_instance_valid(sample):
        sample.get_parent().remove_child(sample)
        sample.queue_free()
    sample = null

func display_stock(stock: Dictionary) -> void:
    _clear_sample()
    if not opened or stock.is_empty():
        return
    var ids := stock.keys()
    if stock.has("service_records"):
        ids.erase("service_records")
        ids.push_front("service_records")
    var id := ""
    for candidate: String in ids:
        if int(stock[candidate])<=0:
            continue
        if models.has(candidate):
            sample = (models[candidate] as PackedScene).instantiate() as Node3D
        elif stock_model.is_valid():
            sample = stock_model.call(candidate) as Node3D
        if sample!=null:
            id = candidate
            break
    if sample==null and stock_model.is_valid():
        # The common paper-wrapped parcel represents small supplies without
        # their own 3D mesh. Keep the inventory and display ID on the item.
        id = str(ids.front())
        sample = stock_model.call("spare_parts") as Node3D
    if sample==null:
        return
    var shelf: Node3D = $Slide/Shelf if follows_drawer else $Shelf
    sample.set_meta(Meta.ITEM_ID,id)
    shelf.add_child(sample)
    # Fit the original inventory model inside the shelf. Source assets
    # use both centre and base pivots. Evaluate the actual assembled bounds.
    var bounds := AABB()
    for part: MeshInstance3D in sample.find_children("*","MeshInstance3D",true,false):
        var local := shelf.global_transform.affine_inverse()*part.global_transform
        var box := local*part.get_aabb()
        bounds = box if bounds.size.is_zero_approx() else bounds.merge(box)
    var size := bounds.size
    if size.x>0 and size.y>0 and size.z>0:
        var ratio := minf(1.0,minf(space.x/size.x,minf(space.y/size.y,space.z/size.z)))
        sample.scale *= ratio
        var center := bounds.get_center()
        sample.position = -Vector3(center.x,bounds.position.y,center.z)*ratio
