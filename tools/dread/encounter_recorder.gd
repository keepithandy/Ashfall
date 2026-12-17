extends Node3D
## Editor-only tool, loaded dynamically after the explicit developer opt-in.
## This file lives under tools/ and is excluded from the normal export.
const SCHEMA := 2
const CAP := 4096
const POSITION_TOLERANCE := 0.15
var lines: MeshInstance3D
var line_mesh: ImmediateMesh
var line_material: StandardMaterial3D

static func permitted() -> bool:
    return OS.is_debug_build() and OS.has_feature("editor") and OS.get_environment("ASHFALL_DREAD_DIAGNOSTICS")=="1"

static func summarize(records: Array) -> Dictionary:
    var times: Array[int] = []
    var rays := 0
    var shapes := 0
    var peak_rays := 0
    var peak_shapes := 0
    for record in records:
        if record.get("kind")!="tick":
            continue
        times.append(int(record.get("elapsed_us",0)))
        var r := int(record.get("controller_rays",0))
        var s := int(record.get("step_shape_queries",0))
        rays += r
        shapes += s
        peak_rays = maxi(peak_rays,r)
        peak_shapes = maxi(peak_shapes,s)
    times.sort()
    var n := times.size()
    if n==0:
        return {}
    return {"samples":n,"p50_us":times[ceili(n*0.50)-1],"p95_us":times[ceili(n*0.95)-1],"p99_us":times[ceili(n*0.99)-1],"worst_us":times[-1],"controller_rays":rays,"step_shape_queries":shapes,"peak_rays":peak_rays,"peak_shapes":peak_shapes,"scope":"instrumented controller only","budget_accepted":false}

static func capture(enemy: Node,scenario: String,revision: String) -> Dictionary:
    var records: Array = enemy.diagnostic_records.duplicate(true)
    return {"schema":SCHEMA,"scenario":scenario,"revision":revision,"run":enemy.diagnostic_run,"engine":Engine.get_version_info()["string"],"hardware":OS.get_processor_name(),"count":records.size(),"dropped":enemy.diagnostic_dropped,"ticks":enemy.diagnostic_tick,"records":records,"cost":summarize(records)}

static func valid_point(value: Variant) -> bool:
    if not value is Array or value.size()!=3:
        return false
    for coordinate in value:
        if not (coordinate is float or coordinate is int) or not is_finite(float(coordinate)):
            return false
    return true

static func complete(receipt: Dictionary) -> bool:
    var records: Variant = receipt.get("records")
    if receipt.get("schema")!=SCHEMA or not records is Array or records.is_empty() or records.size()>CAP or int(receipt.get("count",-1))!=records.size() or int(receipt.get("dropped",-1))!=0:
        return false
    var ticks := 0
    for i in range(records.size()):
        var record: Variant = records[i]
        if not record is Dictionary or int(record.get("sequence",-1))!=i+1:
            return false
        if record.get("kind")=="tick":
            ticks += 1
            if int(record.get("tick",-1))!=ticks:
                return false
            for key in ["player_position","enemy_position","route_position","target_position"]:
                if not valid_point(record.get(key)):
                    return false
            for key in ["visible","crouched","portal","blocked"]:
                if not record.get(key) is bool:
                    return false
        elif record.get("kind")!="hearing":
            return false
    return ticks>0 and ticks==int(receipt.get("ticks",-1))

static func point(value: Array) -> Vector3:
    return Vector3(float(value[0]),float(value[1]),float(value[2]))

static func compare(first: Dictionary,second: Dictionary) -> bool:
    if not complete(first) or not complete(second) or first["count"]!=second["count"] or first.get("run")!=second.get("run") or first.get("scenario")!=second.get("scenario") or first.get("revision")!=second.get("revision"):
        return false
    for i in range(int(first["count"])):
        var a: Dictionary = first["records"][i]
        var b: Dictionary = second["records"][i]
        for key in ["kind","tick","mode","modality"]:
            if a.get(key)!=b.get(key):
                return false
        if a["kind"]=="hearing":
            for key in ["source_kind","source_id","event","accepted","reason","occluded"]:
                if a.get(key)!=b.get(key):
                    return false
            continue
        for key in ["visible","crouched","damage","portal","blocked"]:
            if a.get(key)!=b.get(key):
                return false
        for key in ["player_position","enemy_position","route_position","target_position"]:
            if point(a[key]).distance_to(point(b[key]))>POSITION_TOLERANCE:
                return false
    return true

func save_receipt(enemy: Node) -> String:
    if not permitted():
        return "Developer recording disabled."
    var receipt := capture(enemy,"live_crossroads",OS.get_environment("ASHFALL_DREAD_REVISION"))
    if not complete(receipt):
        return "Trace incomplete or capped; restart a recorded run."
    var path := "user://dread-run-%d-%d.json" % [int(receipt["run"]),Time.get_ticks_msec()]
    var file := FileAccess.open(path,FileAccess.WRITE)
    if file==null:
        return "Trace write failed."
    file.store_string(JSON.stringify(receipt,"  "))
    file.close()
    return "Saved "+path

func refresh(enemy: Node,show_lines: bool) -> String:
    if not permitted() or not enemy.diagnostics_enabled:
        return ""
    if lines==null:
        lines = MeshInstance3D.new()
        line_mesh = ImmediateMesh.new()
        line_material = StandardMaterial3D.new()
        line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        line_material.vertex_color_use_as_albedo = true
        line_material.no_depth_test = true
        lines.mesh = line_mesh
        lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(lines)
        lines.top_level = true
        lines.global_transform = Transform3D.IDENTITY
    lines.visible = show_lines and enemy.active
    line_mesh.clear_surfaces()
    var last: Dictionary = {}
    for i in range(enemy.diagnostic_records.size()-1,-1,-1):
        if enemy.diagnostic_records[i]["kind"]=="tick":
            last = enemy.diagnostic_records[i]
            break
    if last.is_empty():
        return "DREAD DEV / awaiting recorded expedition"
    if lines.visible:
        var origin := point(last["enemy_position"])+Vector3.UP
        line_mesh.surface_begin(Mesh.PRIMITIVE_LINES,line_material)
        line_mesh.surface_set_color(Color(0.2,0.85,0.9))
        line_mesh.surface_add_vertex(origin)
        line_mesh.surface_add_vertex(point(last["route_position"])+Vector3.UP)
        if bool(last["visible"]):
            line_mesh.surface_set_color(Color(1.0,0.48,0.22))
            line_mesh.surface_add_vertex(origin)
            line_mesh.surface_add_vertex(point(last["player_position"])+Vector3.UP)
        line_mesh.surface_end()
    return "DREAD DEV / F9 save trace\nRun %d | tick %d | records %d/%d | dropped %d\nMode %s / %s | sight %s\nRoute %s\nRays %d / shapes %d / %d us" % [enemy.diagnostic_run,enemy.diagnostic_tick,enemy.diagnostic_records.size(),CAP,enemy.diagnostic_dropped,str(last["mode"]),last["modality"],str(last["visible"]),str(last["route_position"]),int(last["controller_rays"]),int(last["step_shape_queries"]),int(last["elapsed_us"])]
