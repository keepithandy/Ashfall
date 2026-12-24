extends SceneTree
## ROUTES-01.4.8 — authored creek map and evidence-based defect register.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const OUT := "user://af04_creek_network"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
        quit(1)
        return
    var land = PROFILE.new()
    var creek: Array[Vector2] = []
    var reach := int(PROFILE.CREEK_REACH_FULL)
    for z in range(-reach,reach+1,5):
        creek.append(Vector2(land.creek_x(z),z))
    var layers := {"Creek":creek,"Bank trail":land.creek_bank_trail(),"Trail":PROFILE.CREEK_TRAIL,"Overlook":PROFILE.CREEK_OVERLOOK,"Farm approach":land.farm_crossing_path()}
    var min_x := INF
    var max_x := -INF
    var min_z := INF
    var max_z := -INF
    for path in layers.values():
        for point in path:
            min_x = minf(min_x,point.x)
            max_x = maxf(max_x,point.x)
            min_z = minf(min_z,point.y)
            max_z = maxf(max_z,point.y)
    min_x -= 30.0
    max_x += 30.0
    min_z -= 30.0
    max_z += 30.0
    var scale_px := 0.65
    var width := (max_x-min_x)*scale_px
    var height := (max_z-min_z)*scale_px
    var svg := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %.2f %.2f">' % [width,height]
    svg += '<rect width="100%" height="100%" fill="#eee9db"/>'
    for label in layers:
        var coords := PackedStringArray()
        for point in layers[label]:
            coords.append("%.2f,%.2f" % [(point.x-min_x)*scale_px,(point.y-min_z)*scale_px])
        var color := "#397da3" if label=="Creek" else "#a45e34"
        svg += '<polyline fill="none" stroke="%s" stroke-width="1.5" points="%s"/>' % [color," ".join(coords)]
    for z in [PROFILE.CREEK_BRIDGE_Z,PROFILE.FARM_CROSSING_Z]:
        svg += '<circle cx="%.2f" cy="%.2f" r="3" fill="#292929"/>' % [(land.creek_x(z)-min_x)*scale_px,(z-min_z)*scale_px]
    svg += '<text x="8" y="14" font-size="10">N - authored creek and paths</text>'
    svg += '<path d="M 8 %.2f h %.2f" stroke="#222" stroke-width="2"/>' % [height-12.0,100.0*scale_px]
    svg += '<text x="8" y="%.2f" font-size="9">100 m</text></svg>' % [height-16.0]
    var map := FileAccess.open(OUT+"/creek_network.svg",FileAccess.WRITE)
    var defects := FileAccess.open(OUT+"/defect_register.json",FileAccess.WRITE)
    if map == null or defects == null:
        quit(1)
        return
    map.store_string(svg)
    map.close()
    # Import measured findings only when the corresponding survey ran.
    var entries: Array = []
    var sources := {
        "pedestrian":"user://af04_bridge_inventory/bridge_summary.json",
        "agricultural":"user://af04_farm_crossing_inventory/crossing_summary.json",
        "bank_trail":"user://af04_bank_trail_inventory/trail_summary.json",
        "water":"user://af04_water_inventory/water_summary.json"
    }
    for label in sources:
        var file := FileAccess.open(sources[label],FileAccess.READ) if FileAccess.file_exists(sources[label]) else null
        if file == null:
            entries.append({"area":label,"status":"evidence_missing","source":sources[label]})
            continue
        var data: Variant = JSON.parse_string(file.get_as_text())
        file.close()
        if not data is Dictionary:
            entries.append({"area":label,"status":"invalid_evidence","source":sources[label]})
            continue
        for key in ["missing_or_occluded_deck_hits","height_mismatches","missing_collision_samples","missing_bed_hits","blocked_probe_samples"]:
            if int(data.get(key,0))>0:
                entries.append({"area":label,"status":"review","metric":key,"count":data[key],"source":sources[label]})
    defects.store_string(JSON.stringify({"schema":"af04-creek-network-v1","profile_sha256":FileAccess.get_sha256("res://scripts/terrain/crossroads_profile.gd"),"north":"negative Z","metres_per_pixel":1.0/scale_px,"bounds_xz":[min_x,min_z,max_x,max_z],"entries":entries,"status":"Authored map and available survey summaries only; verify matching revisions and controller traversal before acceptance."},"\t"))
    defects.close()
    print("AF04_CREEK_NETWORK: ",ProjectSettings.globalize_path(OUT))
    quit(0)
