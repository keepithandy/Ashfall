extends SceneTree
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const TERRAIN = preload("res://scripts/terrain/crossroads_terrain.gd")
const COUNTRY = preload("res://scripts/terrain/crossroads_countryside.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func _require(ok: bool,message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _run() -> void:
    var land := PROFILE.new()
    var n: Array = land.field_axes("NorthernFields")
    var s: Array = land.field_axes("SouthernFields")
    var w: Array = land.field_axes("WesternFields")
    var e: Array = land.field_axes("EasternFields")
    var nx: PackedFloat32Array = n[0]
    var sx: PackedFloat32Array = s[0]
    var wx: PackedFloat32Array = w[0]
    var ex: PackedFloat32Array = e[0]
    _require(nx==sx,"North/south grid mismatch")
    _require(nx.slice(0,wx.size())==wx,"West corner mismatch")
    _require(nx.slice(nx.size()-ex.size())==ex,"East corner mismatch")
    for i in range(wx.size()-1):
        if wx[i+1]>-375.0:
            _require(wx[i+1]-wx[i]<=5.001,"West refinement missing")
    for i in range(ex.size()-1):
        if ex[i]<375.0:
            _require(ex[i+1]-ex[i]<=5.001,"East refinement missing")
    for field in [n,s]:
        var zs: PackedFloat32Array = field[1]
        for i in range(zs.size()-1):
            if zs[i]<500.0 and zs[i+1]>-500.0:
                _require(zs[i+1]-zs[i]<=5.001,"North/south refinement missing")
    for z in range(-210,211,2):
        for x in [-180.0,180.0]:
            _require(is_zero_approx(land.masterplan_relief(x,z)),"Core seam relief changed")
            _require(absf(land.outer_height_at(x,z)-land.height_at(x,z))<0.001,"Core seam mismatch")
    for x in range(-180,181,2):
        for z in [-210.0,210.0]:
            _require(absf(land.outer_height_at(x,z)-land.height_at(x,z))<0.001,"Core seam mismatch")
    for z in range(-500,501,10):
        _require(is_zero_approx(land.masterplan_relief(land.main_road_x(z),z)),"Main road relief changed")
    # Locked settlement and creek bed stay unchanged by the new enclosing
    # valley component. Ridge axes must remain continuous along the village.
    for z in range(-200,201,10):
        for x in [-145.0,-110.0,-66.0,0.0,66.0,110.0]:
            _require(is_zero_approx(land.valley_formation(x,z)),"Valley relief entered locked core/creek")
        _require(land.valley_formation(-247.0,z)>3.0,"West ridge disconnected")
        _require(land.valley_formation(232.0,z)>5.0,"East ridge disconnected")
        _require(absf(land.valley_formation(180.0,z)-land.valley_formation(181.0,z))<0.25,"Valley slope seam discontinuity")
    for z in range(-440,441,20):
        for west in [true,false]:
            var crest := land.valley_crest_x(z,west)
            var direction := -1.0 if west else 1.0
            var crest_h := land.valley_formation(crest,z)
            _require(crest_h>3.0,"Extended ridge missing")
            _require(land.valley_formation(crest+direction*45.0,z)<crest_h,"Ridge has a flat outer shelf")
        for x in range(-435,435,5):
            var a := land.valley_formation(x,z)
            var b := land.valley_formation(x+5.0,z)
            _require(absf(b-a)<2.0,"New valley grade too abrupt")
    # Three of the newly built east lots are on the existing valley
    # flank. Pin the surveyed relief as well as the flat valley anchors.
    var hillside := {"E01":.07680292,"E02":.89762852,"E04":.67290010}
    for site in PROFILE.HOMES:
        var relief := land.valley_formation(float(site["x"]),float(site["z"]))
        _require(absf(relief-float(hillside.get(site.name,0.0)))<.00001,"Home anchor altered "+site.name)
    _require(is_zero_approx(land.valley_formation(PROFILE.POLICE_STATION_CENTER.x,PROFILE.POLICE_STATION_CENTER.y)),"Police anchor altered")
    for spur in PROFILE.MASTERPLAN_SPURS:
        var shape: Vector4 = spur[0]
        _require(land.masterplan_relief(shape.x,shape.y)>2.0,"New spur not expressed")
    # Compare the same physical height formula with only MP-01.3 disabled.
    # Only the old graded terraces need coverage. Surveyed plot homes
    # carry their own landings in the scene and preserve the public terrain.
    var covered: Dictionary = {}
    for spec in PROFILE.RESIDENTIAL_TERRACES:
        _require(not covered.has(spec[0]),"Duplicate terrace index")
        covered[spec[0]] = true
    var expected := 0
    for index in PROFILE.HOMES.size():
        var site: Dictionary = PROFILE.HOMES[index]
        if site.has("plot_id"):
            _require(not covered.has(index) and site.has("floor_y") and PROFILE.plot_occupied(site.plot_id),
                "Surveyed home must own its foundation: "+site.name)
        elif index!=PROFILE.BLUE_SILL:
            expected += 1
            _require(covered.has(index),"Missing terrace: "+site.name)
    _require(covered.size()==expected and not covered.has(PROFILE.BLUE_SILL),"Residential coverage mismatch")
    var modified_samples := 0
    for spec in PROFILE.RESIDENTIAL_TERRACES:
        var index: int = spec[0]
        var site: Dictionary = PROFILE.HOMES[index]
        var x: float = site["x"]
        var z: float = site["z"]
        var side: float = site["side"]
        var gate: Vector2 = site.get("rear_gate",Vector2(x+side*(18.0+float(index%4)*0.8),z+2.8))
        var door := land.door_approach(site)
        for anchor in [Vector2(x,z),gate,door,land.approach_start(site)]:
            _require(absf(land.height_at(anchor.x,anchor.y)-land.height_at(anchor.x,anchor.y,false))<0.0001,"Residential anchor changed: "+str(site["name"]))
        var changed := 0
        for rear in range(0,23):
            for along in range(-15,16):
                var sample_x := x+side*float(rear)
                var sample_z := z+float(along)
                var delta := land.height_at(sample_x,sample_z)-land.height_at(sample_x,sample_z,false)
                if absf(delta)>0.001:
                    changed += 1
                    _require(absf(delta)<=0.851,"Residential terrace exceeded cut/fill limit")
                    _require(land.residential_terrace_weight(index,sample_x,sample_z)>0.0,"Terrace grading outside its mask")
                if absf(sample_z-gate.y)<=3.0:
                    _require(absf(delta)<0.0001,"Rear gate corridor changed")
        _require(changed>0,"Terrace absent: "+str(site["name"]))
        modified_samples += changed
    for site in PROFILE.HOMES:
        var at := Vector2(float(site["x"]),float(site["z"]))
        _require(absf(land.height_at(at.x,at.y)-land.height_at(at.x,at.y,false))<0.0001,"Existing foundation moved")
    for z in range(-200,201,5):
        for x in [land.main_road_x(z),land.creek_x(z),30.0]:
            _require(absf(land.height_at(x,z)-land.height_at(x,z,false))<0.0001,"Protected corridor changed")
    print("CROSSROADS_MP01_3: sampled altered points=",modified_samples)
    var terrain := TERRAIN.new()
    root.add_child(terrain)
    var country := COUNTRY.new()
    root.add_child(country)
    await physics_frame
    await physics_frame
    var samples: Array[Vector2] = [Vector2(-180,-210),Vector2(180,210),Vector2(-180,0),Vector2(0,-210),Vector2(-245,82),Vector2(225,-300),Vector2(350,480),Vector2(-374,-499),Vector2(12,181)]
    # Probe newly graded road cross-sections using physical ray hits.
    # Terrain-only here: this does not test the sidewalk/door colliders.
    for z in [-174.0,-106.0,-40.0,42.0,58.0,122.0,181.0]:
        var road_x: float = land.main_road_x(z)
        for offset in [-8.0,-4.65,-2.9,0.0,2.9,4.65,8.0]:
            samples.append(Vector2(road_x+float(offset),z))
    for spec in PROFILE.RESIDENTIAL_TERRACES:
        var site: Dictionary = PROFILE.HOMES[int(spec[0])]
        samples.append(Vector2(float(site["x"])+float(site["side"])*12.0,float(site["z"])-5.5))
    for at in samples:
        var h := land.surface_height_at(at.x,at.y)
        var hit := terrain.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,h+70,at.y),Vector3(at.x,h-70,at.y),1))
        if hit.is_empty():
            _require(false,"Missing physical terrain at "+str(at))
        else:
            var point: Vector3 = hit["position"]
            _require(absf(point.y-h)<0.05,"Physical terrain disagreement at "+str(at))
    print("CROSSROADS_MP01: failures=",failures," outer_vertices=",country.terrain_vertices," outer_triangles=",country.terrain_triangles)
    quit(0 if failures==0 else 1)
