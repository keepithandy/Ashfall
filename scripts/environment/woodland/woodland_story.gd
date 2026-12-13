@tool
extends Node3D
## Authored districts, deterministic local fit; no arbitrary world scatter.
const ART = preload("res://scripts/environment/woodland/woodland_story_geometry.gd")
const SURFACE = preload("res://scripts/environment/grass/grass_surface.gd")
const SEARCH := [Vector2(-120,-135),Vector2(128,-68),Vector2(125,117),Vector2(-153,55)]
const SEARCH_RADIUS := 23.0
const SITE_RADIUS := ART.RADIUS
const TRAIL_STEPS := 12
const TRAIL_STEP := 0.60
var sites: Array[Dictionary] = []
var stats: Dictionary = {}
var _surface = SURFACE.new()
var _obstacles: Dictionary = {}
const BIN := 8.0
@export var production_enabled := false

func _index(at: Vector2,radius: float,tree: bool) -> void:
    var key := Vector2i(floori(at.x/BIN),floori(at.y/BIN))
    if not _obstacles.has(key):
        _obstacles[key] = []
    _obstacles[key].append([at,radius,tree])

func _open(at: Vector2,radius: float) -> bool:
    if _surface.blocked(at,radius+0.25):
        return false
    var bin := Vector2i(floori(at.x/BIN),floori(at.y/BIN))
    for dz in range(-1,2):
        for dx in range(-1,2):
            for other in _obstacles.get(bin+Vector2i(dx,dz),[]):
                if at.distance_to(other[0])<radius+float(other[1]):
                    return false
    return true

func _wood_near(at: Vector2) -> bool:
    var bin := Vector2i(floori(at.x/BIN),floori(at.y/BIN))
    for dz in range(-3,4):
        for dx in range(-3,4):
            for other in _obstacles.get(bin+Vector2i(dx,dz),[]):
                if bool(other[2]) and at.distance_to(other[0])<21.0:
                    return true
    return false

func _site_pose(at: Vector2,yaw: float) -> Variant:
    if not _open(at,SITE_RADIUS) or not _wood_near(at):
        return null
    var frame: Vector4 = _surface.sample_frame(at)
    if not is_finite(frame.x) or frame.z<cos(deg_to_rad(16.0)):
        return null
    var n := Vector3(frame.y,frame.z,frame.w)
    for i in range(12):
        var a := float(i)*TAU/12.0
        var offset := Vector2(cos(a),sin(a))*SITE_RADIUS
        var sample: Vector4 = _surface.sample_frame(at+offset)
        if not is_finite(sample.x) or _surface.blocked(at+offset,0.25):
            return null
        var predicted := frame.x-(n.x*offset.x+n.z*offset.y)/n.y
        if absf(sample.x-predicted)>0.14:
            return null
    return Transform3D(Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,yaw),Vector3(at.x,frame.x,at.y))

# Fragmentary trace of prior foot traffic; it stops before reserved routes.
func _trail(at: Vector2,yaw: float) -> Array[Vector2]:
    var result: Array[Vector2] = []
    var direction := Vector2(cos(yaw),-sin(yaw))
    var across := Vector2(-direction.y,direction.x)
    for i in range(TRAIL_STEPS):
        var t := float(i)*TRAIL_STEP
        var point := at+direction*(SITE_RADIUS+t)+across*sin(t*0.44)*0.46
        if not _open(point,0.48):
            break
        if production_enabled and not result.is_empty() and not _open(result[-1].lerp(point,0.5),0.48):
            break
        var frame: Vector4 = _surface.sample_frame(point)
        if not is_finite(frame.x) or frame.z<0.88:
            break
        result.append(point)
    return result

func survey(tree_anchors: Array[Vector2],floor_obstacles: Array[Vector3]) -> void:
    sites.clear()
    _surface.clear()
    _obstacles.clear()
    stats = {"requested":SEARCH.size(),"accepted":0,"rejected_candidates":0,"trail_samples":0,"missing":[]}
    for at in tree_anchors:
        if at.is_finite():
            _index(at,0.95,true)
    for item in floor_obstacles:
        if item.is_finite() and item.z>=0.0:
            _index(Vector2(item.x,item.y),clampf(item.z,0.0,4.0),false)
    var rng := RandomNumberGenerator.new()
    for kind in range(SEARCH.size()):
        rng.seed = 631019+kind*537
        var found := false
        for attempt in range(180):
            var angle := rng.randf_range(0.0,TAU)
            var at: Vector2 = SEARCH[kind]+Vector2(cos(angle),sin(angle))*sqrt(rng.randf())*SEARCH_RADIUS
            # Face the worn approach generally toward the village.
            var yaw := rng.randf_range(-0.65,0.65)+(PI if at.x>0.0 else 0.0)
            var pose: Variant = _site_pose(at,yaw)
            if pose==null:
                stats["rejected_candidates"] += 1
                continue
            var trail := _trail(at,yaw)
            if trail.size()<5:
                stats["rejected_candidates"] += 1
                continue
            sites.append({"kind":kind,"at":at,"pose":pose,"trail":trail})
            _index(at,SITE_RADIUS,false)
            if production_enabled:
                for point in trail:
                    _index(point,0.48,false)
            stats["accepted"] += 1
            stats["trail_samples"] += trail.size()
            found = true
            break
        if not found:
            stats["missing"].append(ART.LABELS[kind])
    if production_enabled:
        stats["tree_inputs"] = tree_anchors.size()
        stats["obstacle_inputs"] = floor_obstacles.size()
        var locations: Array[Dictionary] = []
        for site in sites:
            var at: Vector2 = site["at"]
            locations.append({"name":ART.LABELS[int(site["kind"])],"x":at.x,"z":at.y,"trail_m":float(site["trail"].size()-1)*TRAIL_STEP})
        stats["locations"] = locations
    _obstacles.clear()
    _surface.clear()

func _build_trail(parent: Node3D,points: Array[Vector2]) -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var mat := ART.material("soil").duplicate() as StandardMaterial3D
    mat.vertex_color_use_as_albedo = true
    st.set_material(mat)
    var origin := Vector3(points[0].x,0.0,points[0].y)
    # Broken, irregular leaf-strewn patches rather than an invented road.
    for i in range(points.size()):
        if i%5==4:
            continue
        var at := points[i]
        var center_frame: Vector4 = _surface.sample_frame(at)
        var center := Vector3(at.x,center_frame.x+0.036,at.y)
        for j in range(7):
            var a := TAU*float(j)/7.0
            var b := TAU*float(j+1)/7.0
            var p := at+Vector2(cos(a),sin(a))*(0.25+0.05*sin(float(i+j)*2.3))
            var q := at+Vector2(cos(b),sin(b))*(0.25+0.05*sin(float(i+j+1)*2.3))
            var ph: Vector4 = _surface.sample_frame(p)
            var qh: Vector4 = _surface.sample_frame(q)
            for vertex in [center,Vector3(p.x,ph.x+0.036,p.y),Vector3(q.x,qh.x+0.036,q.y)]:
                st.set_normal(Vector3.UP)
                st.set_color(Color(0.78,0.72,0.63).lerp(Color.WHITE,0.5+0.5*sin(float(i+j))))
                st.add_vertex(vertex-origin)
    var trace := MeshInstance3D.new()
    trace.name = "FadedFootTrail"
    trace.mesh = st.commit()
    trace.position = origin
    trace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    trace.visibility_range_end = 65.0
    parent.add_child(trace)

func rebuild(tree_anchors: Array[Vector2],floor_obstacles: Array[Vector3]) -> void:
    for child in get_children():
        remove_child(child)
        child.queue_free()
    survey(tree_anchors,floor_obstacles)
    var meshes := 0
    var surfaces := 0
    var shapes := 0
    var triangles := 0
    for site in sites:
        var vignette := ART.build_production(int(site["kind"])) if production_enabled else ART.build(int(site["kind"]))
        vignette.transform = site["pose"]
        add_child(vignette)
        _build_trail(self,site["trail"])
        if production_enabled:
            var metrics: Dictionary = vignette.get_meta("production_stats")
            meshes += int(metrics["meshes"])
            surfaces += int(metrics["surfaces"])
            shapes += int(metrics["collision_shapes"])
            triangles += int(metrics["triangles"])
    if production_enabled:
        stats["prop_meshes"] = meshes
        stats["prop_surfaces"] = surfaces
        stats["prop_triangles"] = triangles
        stats["collision_shapes"] = shapes
    _surface.clear()
    print("ASHFALL_WOODLAND_STORIES: ",JSON.stringify(stats))
