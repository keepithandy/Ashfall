extends SceneTree
## Run with godot --headless --path . --script res://tools/verbove/bake_yards.gd
## This offline layer shares the street pass's vertex-colour material. It has no
## gameplay script, interaction group, light, trigger or per-frame placement.
const Land = preload("res://scripts/verbove/land.gd")
const MeshKit = preload("res://tools/verbove/traffic_mesh.gd")
const Sites = preload("res://tools/verbove/yard_sites.gd")
const DESTINATION := "res://scenes/levels/verbove_yards.scn"
const COVER := "res://scenes/terrain/verbove_yard_cover.res"
const PARTS := ["Porcelain", "Trim", "Highlight", "Inset"]
const VERTICAL := ["post_mounted_washstand", "stork_nest_on_a_wagon_wheel",
    "starling_box", "street_water_standpipe", "pole_mounted_horn_speaker", "field_scarecrow"]
const DETAIL := ["rooftop_tv_aerial", "horse_collar_on_a_peg", "market_weighing_scale",
    "river_level_gauge", "wicker_fish_trap"]

var land := Land.new()
var library := {}

func _initialize() -> void:
    var layer := Node3D.new()
    layer.name = "OutdoorYards"
    var clutter := preload("res://scenes/levels/verbove_clutter.scn").instantiate()
    var mask: Image = clutter.footprint.duplicate()
    clutter.free()
    # Trampled grass at the playground and between the goal mouths.
    _press(mask, Vector2(-3., -44.7), 0., Vector2(4.5, 4.1), 2.4, .69)
    _press(mask, Vector2(-53., -73.), 0., Vector2(14.6, 7.6), 2.6, .61)
    # School Lane. Keep both flights of steps and the worn concrete walk
    # clear of stems without clearing the field beside the building.
    _press(mask, Vector2(6., -2.), 0., Vector2(6.2, 13.2), .6, 1.)
    _press(mask, Vector2(13.73, -2.), 0., Vector2(1.83, 2.55), .5, 1.)
    _press(mask, Vector2(-2., -4.5), 0., Vector2(2.35, 1.6), .55, 1.)
    _press(mask, Vector2(17.60, -2.64), atan2(1.28, 4.8), Vector2(2.74, 1.22), .43, 1.)
    _press(mask, Vector2(22.58, -3.28), 0., Vector2(2.95, 1.24), .42, 1.)
    for id: String in Sites.OUTDOORS:
        var entry: Dictionary = Sites.OUTDOORS[id]
        var template := _template(id, entry.coats)
        var mesh: Mesh = template.get_node("Form").mesh
        var feet := PackedVector3Array()
        for vertex: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
            if vertex.y < .0005:
                feet.append(vertex)
        assert(not feet.is_empty(), id)
        var index := 0
        for site: Array in entry.sites:
            index += 1
            var node := template.duplicate() as Node3D
            node.name = "%s%02d" % [id.to_pascal_case(), index]
            node.set_meta("place", site[0])
            node.set_meta("mount", site[4] if site.size() > 4 else "ground")
            var base := Vector3(site[1], 0, site[2])
            var rot := Basis(Vector3.UP, deg_to_rad(site[3]))
            if site.size() == 4:
                node.transform = _footing(base, rot, mesh.get_aabb(), feet, id in VERTICAL)
            else:
                base.y = site[5]
                node.transform = Transform3D(rot, base)
            _press_model(mask, node, mesh.get_aabb(), id)
            layer.add_child(node)
            _assign_owner(node, layer)
        template.free()
    var packed := PackedScene.new()
    var result := packed.pack(layer)
    if result == OK:
        result = ResourceSaver.save(packed, DESTINATION, ResourceSaver.FLAG_COMPRESS)
    if result == OK:
        result = ResourceSaver.save(mask, COVER, ResourceSaver.FLAG_COMPRESS)
    if result == OK:
        print("Baked ", layer.get_child_count(), " outdoor placements from ", Sites.OUTDOORS.size(), " designs.")
    else:
        push_error("Could not bake exterior props: " + error_string(result))
    layer.free()
    quit(result)

func _template(id: String, coats: Array) -> Node3D:
    var colors := {}
    for i in coats.size():
        colors[PARTS[i]] = Color(coats[i])
    var model := Node3D.new()
    var kit := MeshKit.new(library)
    kit.prop(id, colors, id not in DETAIL)
    kit.finish(model)
    var form: MeshInstance3D = model.get_node("Metalwork")
    form.name = "Form"
    form.visibility_range_end = clampf(form.mesh.get_aabb().size.length() * 34., 54., 182.)
    if model.has_node("Structure"):
        model.get_node("Structure").input_ray_pickable = false
    if id == "riverside_washing_platform":
        # Only the pile toes are below the braces. Extend them into the sloping
        # riverbed without moving the deck, its walkable surface or the Studio mesh.
        var arrays := form.mesh.surface_get_arrays(0)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        for i in vertices.size():
            if vertices[i].y < .04:
                vertices[i].y -= .4
        arrays[Mesh.ARRAY_VERTEX] = vertices
        form.mesh = ArrayMesh.new()
        form.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
        form.mesh.surface_set_material(0, library.finish)
    return model

func _footing(at: Vector3, rot: Basis, box: AABB, feet: PackedVector3Array, upright: bool) -> Transform3D:
    if not upright:
        var centre := at + rot * box.get_center()
        var right := rot.x * maxf(.21, box.size.x * .5)
        var back := rot.z * maxf(.21, box.size.z * .5)
        right.y = (_height(centre + right) - _height(centre - right)) * .5
        back.y = (_height(centre + back) - _height(centre - back)) * .5
        var normal := back.cross(right).normalized()
        rot = Basis(Quaternion(Vector3.UP, normal)) * rot
    # Seat every contact on the collision triangles, including the away-facing
    # feet of the longer machinery, rather than using the centre of the AABB.
    var bottom := INF
    for foot in feet:
        var offset := rot * foot
        bottom = minf(bottom, _height(at + offset) - offset.y)
    at.y = bottom - .008
    return Transform3D(rot, at)

func _height(at: Vector3) -> float:
    return land.ground(at.x, at.z)

func _assign_owner(node: Node, layer: Node) -> void:
    node.owner = layer
    for child in node.get_children():
        _assign_owner(child, layer)

func _press_model(mask: Image, node: Node3D, box: AABB, id: String) -> void:
    if node.get_meta("mount") not in ["ground", "beach", "riverbed", "pile"]:
        return
    var centre := node.transform * box.get_center()
    var span := Vector2(box.size.x, box.size.z) * .5
    var extra := .15
    var amount := .97
    if id in VERTICAL:
        centre = node.position
        span = Vector2(.18, .18)
    match id:
        "field_scarecrow", "starling_box", "stork_nest_on_a_wagon_wheel":
            return
        "woven_willow_fence", "sagging_clothesline", "grape_arbor":
            amount = .62
        "bare_football_goal":
            centre += node.basis.z * .95
            span += Vector2(.15, 1.2)
        "tubular_swing_set", "playground_roundabout", "sheet_metal_slide", "timber_seesaw":
            extra = .48
        "flax_sheaves_set_to_dry":
            extra = .56
        "river_level_gauge":
            extra = .78
    _press(mask, Vector2(centre.x, centre.z), node.rotation.y, span + Vector2.ONE * extra, .72, amount)

# Use the same half-metre pixel centres as the small clutter pass. Compose
# against its original image every time so removed props leave no stale gaps.
func _press(mask: Image, point: Vector2, yaw: float, span: Vector2, fringe: float, amount: float) -> void:
    var origin := Vector2(700, 750)
    var middle := Vector2i(((point + origin) * 2.).floor())
    var radius := ceili((span.length() + fringe) * 2.) + 1
    for z in range(middle.y - radius, middle.y + radius + 1):
        for x in range(middle.x - radius, middle.x + radius + 1):
            var local := (Vector2(x + .5, z + .5) * .5 - origin - point).rotated(yaw)
            var edge := (local.abs() - span).max(Vector2.ZERO).length()
            if edge >= fringe:
                continue
            var pressed := amount * (1. - smoothstep(0., fringe, edge))
            if pressed > mask.get_pixel(x, z).r:
                mask.set_pixel(x, z, Color(pressed, 0., 0.))
