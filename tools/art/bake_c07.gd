extends SceneTree
## Offline, deterministic bake for the AF05.2 pilot. Run from an imported
## checkout with Godot --headless --path . --script tools/art/bake_c07.gd
## and reimport the resulting single-channel contact atlas. With unchanged
## geometry, append -- --mesh-only to repack without recalculating the atlas.
const PILOT = preload("res://scripts/levels/c07/pilot.gd")
const PARTS := [
    preload("res://scripts/levels/c07/foundation.gd"),
    preload("res://scripts/levels/c07/shell.gd"),
    preload("res://scripts/levels/c07/roof.gd"),
    preload("res://scripts/levels/c07/finishes.gd"),
    preload("res://scripts/levels/c07/windows.gd"),
    preload("res://scripts/levels/c07/yard.gd"),
]
const INSIDE := [
    preload("res://scripts/levels/c07/kitchen.gd"),
    preload("res://scripts/levels/c07/living.gd"),
    preload("res://scripts/levels/c07/bedroom.gd"),
    preload("res://scripts/levels/c07/wash.gd"),
    preload("res://scripts/levels/c07/still_life.gd"),
    preload("res://scripts/levels/c07/keepsakes.gd"),
]
const SCENE := "res://scenes/levels/c07_dawn_kitchen.scn"
const MAP = preload("res://scripts/levels/c07/occlusion.gd")
const DEST := "res://assets/materials/architecture/c07_contact.png"
const RAYS := 72
const REACH := 1.65
const ROWS := 10

var geometry := TriangleMesh.new()
var queue := []
var result := []
var clock := 0

func _initialize() -> void:
    call_deferred("_start")

func _start() -> void:
    clock = Time.get_ticks_msec()
    var house := Node3D.new()
    house.name = "C07"
    var kit := PILOT.KIT.new(house,PILOT.WINDOWS)
    for part in PARTS:
        part.build(kit)
    kit.finish()
    for part in INSIDE:
        part.build(kit)
    _lighting_fixtures(kit)
    kit.finish("Furnishings")
    preload("res://tools/art/c07_distance.gd").build(house,kit)
    for child in house.find_children("*","",true,false):
        child.owner = house
    var shell := house.get_node("Joinery") as MeshInstance3D
    var furniture := house.get_node("Furnishings") as MeshInstance3D
    var faces := shell.mesh.get_faces()
    faces.append_array(furniture.mesh.get_faces())
    if not geometry.create_from_faces(faces):
        push_error("C07 static mesh was empty.")
        house.free()
        quit(1)
        return
    # The furnishings are hidden by the building at village distances.
    for name in ["Furnishings","FurnishingsGlass","FurnishingsShadow"]:
        var item := house.get_node_or_null(name) as MeshInstance3D
        if item:
            item.visibility_range_end = 62.0
            item.visibility_range_end_margin = 5.0
    _shade(furniture)
    house.set_script(PILOT)
    house.add_to_group("af05_c07",true)
    var packed := PackedScene.new()
    var status := packed.pack(house)
    house.free()
    if status == OK:
        status = ResourceSaver.save(packed,SCENE,ResourceSaver.FLAG_COMPRESS)
    print("C07 PACK ",error_string(status)," ms=",Time.get_ticks_msec()-clock," vertices=",faces.size())
    if status != OK or "--mesh-only" in OS.get_cmdline_user_args():
        quit(status)
        return
    quit(_bake_contact())

func _bake_contact() -> int:
    for chart: MAP.Chart in MAP.charts().values():
        var rays := PackedVector3Array()
        var distance := REACH if chart.density == 64 else 0.43
        # Cosine-weighted Fibonacci hemisphere. A fixed pattern keeps broad
        # faces smooth without a random grain or a screen-space blur.
        for i in RAYS:
            var r := sqrt((i + 0.5) / RAYS)
            var angle := i * 2.399963229728653
            var tangent := chart.u * cos(angle) + chart.v * sin(angle)
            rays.append(distance * (tangent * r + chart.normal * sqrt(1.0 - r*r)))
        for row in range(0,chart.rect.size.y,ROWS):
            queue.append([chart, row, rays, distance])
    result.resize(queue.size())
    print("C07 BAKE rows=",queue.size()," samples=",RAYS)
    var job := WorkerThreadPool.add_group_task(_render,queue.size(),mini(12,OS.get_processor_count()))
    WorkerThreadPool.wait_for_group_task_completion(job)
    var atlas := Image.create(MAP.SIZE,MAP.SIZE,false,Image.FORMAT_L8)
    atlas.fill(Color.WHITE)
    for i in queue.size():
        var chart: MAP.Chart = queue[i][0]
        var tile: Image = result[i]
        atlas.blit_rect(tile,Rect2i(Vector2i.ZERO,tile.get_size()),chart.rect.position+Vector2i(0,queue[i][1]))
    var status := atlas.save_png(DEST)
    print("C07 BAKE ",error_string(status)," ms=",Time.get_ticks_msec()-clock)
    return status

func _render(id: int) -> void:
    var chart: MAP.Chart = queue[id][0]
    var row: int = queue[id][1]
    var rays: PackedVector3Array = queue[id][2]
    var reach: float = queue[id][3]
    var width := chart.rect.size.x
    var height := mini(ROWS,chart.rect.size.y-row)
    var data := PackedByteArray()
    data.resize(width*height)
    var bias := 0.008 if chart.normal == Vector3.UP and chart.corner.y == 0.0 else 0.001
    var origin := chart.corner + chart.normal * bias
    for y in height:
        var base := origin + chart.v * ((row+y+0.5)/chart.density)
        for x in width:
            var start := base + chart.u * ((x+0.5)/chart.density)
            var blocked := 0.0
            for step in rays:
                var hit := geometry.intersect_segment(start,start+step)
                if hit.is_empty():
                    continue
                var weight := 1.0 - start.distance_to(hit.position) / reach
                blocked += weight * weight
            data[y*width+x] = clampi(roundi(255.0 - 224.0 * blocked / RAYS),30,255)
    result[id] = Image.create_from_data(width,height,false,Image.FORMAT_L8,data)

# One monochrome value per furniture vertex, computed offline. This gives
# curved objects sky-facing tops and shaded undersides in Compatibility.
# Large flat receivers already get per-pixel contact from the second UV.
func _shade(item: MeshInstance3D) -> void:
    var original := item.mesh as ArrayMesh
    var mesh := ArrayMesh.new()
    var samples := PackedVector3Array()
    for i in 24:
        var r := sqrt((i+0.5) / 24.0)
        var angle := i * 2.399963229728653
        samples.append(Vector3(r*cos(angle),r*sin(angle),sqrt(1.0-r*r))*0.54)
    for surface in original.get_surface_count():
        var arrays := original.surface_get_arrays(surface)
        var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        var colors := PackedColorArray()
        var mat := original.surface_get_material(surface).duplicate() as StandardMaterial3D
        mat.vertex_color_use_as_albedo = true
        colors.resize(points.size())
        for i in points.size():
            var p := points[i]
            var n := normals[i]
            var q := p + n * 0.001
            var weight := 0.0
            var mapped: bool = mat.ao_on_uv2 and arrays[Mesh.ARRAY_TEX_UV2][i].distance_to(MAP.CLEAR) > 0.001
            if not mapped:
                var u := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
                var axes := Basis(u,n.cross(u),n)
                for sample in samples:
                    var hit := geometry.intersect_segment(q,q+axes*sample)
                    if not hit.is_empty():
                        var fade := 1.0 - q.distance_to(hit.position)/0.54
                        weight += fade * fade
            var shade := (0.94 + 0.12*n.y) * (1.0 - 0.57*weight/samples.size())
            colors[i] = Color(shade,shade,shade)
        arrays[Mesh.ARRAY_COLOR] = colors
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        mesh.surface_set_name(surface,original.surface_get_name(surface))
        mesh.surface_set_material(surface,mat)
    item.mesh = mesh

func _lighting_fixtures(kit) -> void:
    # Unpowered enamel pendants. Actual illumination comes from openings and
    # the player's torch, as in the rest of the village.
    for point in [Vector3(1.3,2.13,4.82),Vector3(5.53,2.31,1.5),Vector3(2.25,2.32,1.6),Vector3(5.64,2.36,6.61)]:
        var cap := Vector3(point.x,2.582,point.z)
        kit.cylinder("porcelain",cap,0.065,0.036)
        kit.rod("black",point,cap,0.007)
        kit.cylinder("brass",point+Vector3.UP*0.055,0.035,0.07)
        kit.ellipsoid("cream",point-Vector3.UP*0.032,Vector3(0.046,0.065,0.046))
        for i in 20:
            var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/20)
            var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/20)
            var n := (a+b)*0.5+Vector3.UP*1.35
            var top: Vector3 = point+Vector3.UP*0.045
            var rim: Vector3 = point-Vector3.UP*0.04
            kit.quad("teal",top+a*0.044,top+b*0.044,rim+b*0.159,rim+a*0.159,n)
            kit.quad("porcelain",top+a*0.044,top+b*0.044,rim+b*0.159,rim+a*0.159,-n)
