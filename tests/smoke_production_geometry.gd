extends SceneTree
## Geometry contracts: outward front faces, finite normals, bounds and
## transform-preserving merging. Independent of decorative part counters.
const WEATHERING = preload("res://scripts/levels/crossroads_realism_finish.gd")
const GEOMETRY = preload("res://scripts/architecture/production_geometry.gd")
const TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const VEHICLES = preload("res://scripts/architecture/production_vehicle_geometry.gd")
const ROAD_BODY = preload("res://scripts/architecture/production_road_body.gd")
const UNDERSTORY = preload("res://scripts/environment/crossroads_understory_geometry.gd")
const FIXTURES = preload("res://scripts/architecture/production_household_fixtures.gd")
var failures: Array[String] = []
var triangles := 0

func _initialize() -> void:
    call_deferred("_run")

func require(value: bool,message: String) -> void:
    if not value:
        failures.append(message)

func _winding(mesh: Mesh,surface: int,label: String) -> void:
    var data := mesh.surface_get_arrays(surface)
    var positions: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
    var indices := PackedInt32Array()
    if data[Mesh.ARRAY_INDEX]!=null:
        indices = data[Mesh.ARRAY_INDEX]
    var count := positions.size() if indices.is_empty() else indices.size()
    var bad := 0
    for i in range(0,count,3):
        var a := i if indices.is_empty() else indices[i]
        var b := i+1 if indices.is_empty() else indices[i+1]
        var c := i+2 if indices.is_empty() else indices[i+2]
        var cross := (positions[b]-positions[a]).cross(positions[c]-positions[a])
        var normal := (normals[a]+normals[b]+normals[c]).normalized()
        if not normal.is_finite() or not positions[a].is_finite() or cross.dot(normal)>0.00000001:
            if bad==0:
                print("Invalid face ",label," ",positions[a]," ",positions[b]," ",positions[c])
            bad += 1
        triangles += 1
    require(bad==0,"Inward or invalid front faces in "+label+": "+str(bad))

func _check_scene_offsets() -> void:
    var country := preload("res://scenes/terrain/crossroads_countryside.tscn").instantiate()
    require(not country.has_node("Flashlight") and not country.has_node("BareTree"),
        "Unexpected loose props in the northern countryside")
    country.free()
    var item := preload("res://scenes/food/buckwheat_pouch.tscn").instantiate() as Node3D
    var mesh := item.get_node("Pouch") as MeshInstance3D
    # Current storage fits stock to the shelf at runtime. Use a separate
    # instance for the grip so shelf scaling cannot affect the hand pose.
    var storage := preload("res://scripts/levels/reclamation/container.gd").new()
    var props := preload("res://scripts/levels/crossroads_expedition_props.gd").new()
    var shelf := Node3D.new()
    shelf.name = "Shelf"
    storage.add_child(shelf)
    root.add_child(storage)
    storage.space = Vector3(0.2,0.12,0.2)
    storage.stock_model = props.stock_model
    storage.opened = true
    storage.display_stock({"buckwheat":1})
    var sample := storage.sample
    require(sample!=null and sample.get_parent()==shelf and sample.has_node("Pouch"),
        "Buckwheat must use its own shelf model")
    if sample!=null and sample.has_node("Pouch"):
        var pouch := sample.get_node("Pouch") as MeshInstance3D
        var box := sample.transform*pouch.transform*pouch.get_aabb()
        require(absf(box.position.y)<0.001 and box.size.y<=storage.space.y+0.001,
            "Buckwheat pouch must rest on the shelf and fit the opening")
    storage.free()
    props.free()
    require(mesh.transform.is_equal_approx(Transform3D.IDENTITY),"Unexpected pouch mesh offset")
    preload("res://scripts/player/field_food_grip.gd").fit("buckwheat",item)
    require((item.transform*mesh.transform).origin.is_equal_approx(Vector3(0.016,0,0)),
        "Buckwheat pouch must follow the food grip")
    item.free()

func _run() -> void:
    _check_scene_offsets()
    for wheel in [[0.35,0.20,false],[0.74,0.43,true],[0.39,0.25,true]]:
        var tyre := VEHICLES.tyre(wheel[0],wheel[1],wheel[2])
        _winding(tyre,0,"production tyre "+str(wheel))
        var bounds := tyre.get_aabb()
        require(bounds.size.x<=wheel[1]+0.0001,"Tyre grew outside its authored width")
        require(absf(bounds.size.y-wheel[0]*2)<0.005,"Tyre lost its authored rolling radius")
        _winding(VEHICLES.steel_rim(wheel[0],wheel[2]),0,"pressed wheel "+str(wheel[0]))
    _winding(VEHICLES.rounded_shell([[-2.225,0.71,0.765,0.93,0.025],[-2.045,0.84,0.755,1.03,0.025],[-1.15,0.84,0.755,1.03,0.025]]),0,"rolled body shell")
    _check_road_bodies()
    _check_runoff_mask()
    for fender in [[0.776,0.445,1.06,0.74],[0.414,0.263,1.08,0.38],[0.414,0.263,0.83,0.38]]:
        var guard := VEHICLES.wheel_fender(fender[0],fender[1],fender[2])
        _winding(guard,0,"rolled mudguard "+str(fender))
        var points: PackedVector3Array = guard.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        var minimum := INF
        for p in points:
            minimum = minf(minimum,Vector2(p.y,p.z).length())
        require(minimum>=fender[3]+0.03,"Mudguard enters the rolling tyre envelope")
    for size in [Vector3(1.3,0.07,0.178),Vector3(0.09,0.76,0.09),Vector3(0.91,0.37,0.045)]:
        var mesh := GEOMETRY.bevelled_box(size,0.007)
        require(mesh.get_aabb().size.is_equal_approx(size),"Bevel changed the collision envelope: "+str(size))
        _winding(mesh,0,"joinery "+str(size))
    var path: Array[Vector3] = [Vector3(-0.075,0,0.247),Vector3(-0.075,0,0.258),Vector3(-0.069,0,0.265),Vector3(0.069,0,0.265),Vector3(0.075,0,0.258),Vector3(0.075,0,0.247)]
    var pull := GEOMETRY.tube(path,0.006)
    _winding(pull,0,"drawer pull")
    _winding(GEOMETRY.rainwater_channel(3.4),0,"open rainwater channel")
    _check_wash_fixtures()
    _check_optional_household_details()
    require(pull.get_aabb().end.z<=0.275,"Drawer pull exceeds the original grip envelope")
    for kind in ["pine","broadleaf","shrub"]:
        for far in [false,true]:
            var tree := TREES.crown(kind,far)
            require(tree.get_surface_count()==2,"Missing separate bark and leaf surfaces")
            _winding(tree,1,kind+" bark "+str(far))
    for variant in [0,1]:
        var fern := UNDERSTORY.fern(variant)
        var sedge := UNDERSTORY.sedge(variant)
        _winding(fern,0,"wood fern "+str(variant))
        _winding(sedge,0,"ditch sedge "+str(variant))
        require(fern.get_aabb().position.y<0.0 and fern.get_aabb().end.y<0.57,"Fern root or frond height is uneven")
        require(sedge.get_aabb().position.y<0.0 and sedge.get_aabb().end.y<1.32,"Sedge root or seed head exceeds its planting profile")
        require(fern==UNDERSTORY.fern(variant) and sedge==UNDERSTORY.sedge(variant),"Understory geometry must be shared across batches")
    var drawer := Node3D.new()
    root.add_child(drawer)
    var material := StandardMaterial3D.new()
    var expected := AABB()
    var expected_triangles := 0
    for i in range(2):
        var source := MeshInstance3D.new()
        if i==0:
            var primitive := BoxMesh.new()
            primitive.size = Vector3(0.4,0.2,0.1)
            source.mesh = primitive
        else:
            source.mesh = GEOMETRY.bevelled_box(Vector3(0.4,0.2,0.1))
        expected_triangles += source.mesh.get_faces().size()/3
        source.material_override = material
        source.position.x = float(i)*0.5
        drawer.add_child(source)
        var bounds := source.transform*source.mesh.get_aabb()
        expected = bounds if i==0 else expected.merge(bounds)
    require(GEOMETRY.merge_direct(drawer,"Merged")==1,"Compatible visual parts did not merge")
    var merged := drawer.get_child(2) as MeshInstance3D
    require(merged!=null and merged.mesh.get_aabb().is_equal_approx(expected),"Merging changed visible bounds")
    require(merged.visibility_range_end==0.0,"Merging introduced a furniture visibility cutoff")
    require(merged.mesh.get_faces().size()/3==expected_triangles,"Merging lost indexed or non-indexed source triangles")
    var before := merged.global_position
    drawer.position.z += 0.23
    require((merged.global_position-before).is_equal_approx(Vector3(0,0,0.23)),"Merged drawer geometry did not follow its operable parent")
    drawer.free()
    require(triangles>1000,"Winding checks did not inspect generated triangles")
    if failures.is_empty():
        print("ASHFALL_PRODUCTION_GEOMETRY: PASS triangles=",triangles)
        quit(0)
    else:
        for failure in failures:
            push_error(failure)
        quit(1)

func _check_road_bodies() -> void:
    for spec in [["saloon",2.225,0.84,1.48],["hatch",1.925,0.84,1.48],["van",2.35,0.93,2.13]]:
        var body := ROAD_BODY.new(spec[0],spec[1],spec[2],spec[3],spec[1]-0.75)
        var shapes := body.meshes()
        for label in shapes:
            var mesh: Mesh = shapes[label]
            _winding(mesh,0,body.kind+" "+label)
            require(mesh.get_aabb().end.y<=body.roof+0.001,"Body panel exceeds its authored roof height")
        for name in ["CutWheelArchPanels","WheelHousingReturns"]:
            var panel: Mesh = shapes[name]
            var points: PackedVector3Array = panel.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
            var gap := INF
            for p in points:
                gap = minf(gap,Vector2(p.y-0.35,absf(p.z)-body.axle).length()-0.35)
            require(gap>=0.05,body.kind+" "+name+" is too close to the tyre tread: "+str(gap))
        var deck: Mesh = shapes["CrownedDecks"]
        var points: PackedVector3Array = deck.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        var has_cross_cabin_cap := false
        for p in points:
            if absf(p.x)<0.42 and p.z>body.rear_base+0.025 and p.z<body.front_base-0.025:
                has_cross_cabin_cap = true
                break
        require(not has_cross_cabin_cap,body.kind+" has an opaque deck spanning the cabin")

# Exercise the dresser with furniture anchors only, outside the live map.
func _check_optional_household_details() -> void:
    var dresser = preload("res://scripts/levels/crossroads_household_details.gd").new()
    for id in ["UnknownFixture", "BlueSillSouth"]:
        var room := Node3D.new()
        root.add_child(room)
        for label in ["WorkTable", "StorageCabinet", "TimberBed"]:
            var anchor := Node3D.new()
            anchor.name = label
            room.add_child(anchor)
        var result: Dictionary = dresser.dress(room,room,"white",Vector2(9,10),0.0,{"name":id,"garden":"vegetable"})
        var details := room.get_node("HouseholdDetails")
        require(result.get("curtains")==2 and details.has_node("DomesticTrace"),"Incomplete household dressing: "+id)
        var letter := details.get_node_or_null("AbandonedFoldedLetter")
        var trace := details.get_node_or_null("EvacuationTrace")
        if id=="UnknownFixture":
            require(letter==null and trace==null and not details.has_meta("story_note"),"Unauthored household inherited a story")
        else:
            require(letter!=null and not letter.visible and letter.has_node("LetterTarget") and
                details.get_meta("story_note","")==dresser.HOUSE_NOTES[id],"Lost authored household note")
            require(trace!=null and trace.get_meta("scene","")=="packed_luggage" and
                trace.get_meta("source_story","")==id,"Lost authored evacuation scene")
        room.free()

func _check_wash_fixtures() -> void:
    var fixtures = FIXTURES.new()
    var house := Node3D.new()
    var bath := Node3D.new()
    var wc := Node3D.new()
    var basin := Node3D.new()
    root.add_child(house)
    house.add_child(bath)
    house.add_child(wc)
    house.add_child(basin)
    fixtures.kitchen_sink(house,Vector3.ZERO,0.57,"white")
    fixtures.toilet(wc)
    fixtures.basin(basin)
    fixtures.washroom_surfaces(bath)
    var sink := house.get_node("KitchenSinkCabinet") as Node3D
    for row in [
        [sink,"RecessedSteelBowl"],[wc,"CeramicPan"],[wc,"SeatRing"],[basin,"CeramicBasin"],
        [bath,"CeramicFloor/CeramicTileFaces"],[bath,"BasinSplashback/CeramicTileFaces"]
    ]:
        var part := (row[0] as Node3D).get_node(row[1]) as MeshInstance3D
        _winding(part.mesh,0,str(row[1]))
    var sink_surface := _surface_y(sink,Vector3(-0.135,1.01,-0.085))
    var drainer := _surface_y(sink,Vector3(0.21,1.01,-0.085))
    var toilet_surface := _surface_y(wc,Vector3(0.03,0.70,0.11))
    var basin_surface := _surface_y(basin,Vector3(0,0.99,0.093))
    require(sink_surface>0.69 and sink_surface<0.78 and drainer>0.865,
        "Sink recess or draining board blocked: "+str([sink_surface,drainer]))
    require(toilet_surface>0.25 and toilet_surface<0.38,"Toilet opening blocked")
    require(basin_surface>0.76 and basin_surface<0.835,"Basin opening blocked")
    print("ASHFALL_FIXTURE_GEOMETRY: sink_y=",sink_surface," drainer_y=",drainer,
        " toilet_y=",toilet_surface," basin_y=",basin_surface)
    house.free()

func _surface_y(parent: Node3D,origin: Vector3) -> float:
    var highest := -INF
    var start := parent.to_global(origin)
    var down := parent.global_basis*Vector3.DOWN
    for child in parent.find_children("*","MeshInstance3D",true,false):
        var visual := child as MeshInstance3D
        if not visual.is_visible_in_tree():
            continue
        var from := visual.to_local(start)
        var direction := visual.global_basis.inverse()*down
        var faces := visual.mesh.get_faces()
        for j in range(0,faces.size(),3):
            var found = Geometry3D.ray_intersects_triangle(from,direction,faces[j],faces[j+1],faces[j+2])
            if found is Vector3:
                highest = maxf(highest,parent.to_local(visual.to_global(found)).y)
    return highest

func _check_runoff_mask() -> void:
    var sources: Array[Dictionary] = [
        {"at":Vector3(0.5,1.3,0.2),"normal":Vector3.BACK},
        {"at":Vector3(-0.6,1.3,-0.2),"normal":Vector3.FORWARD},
    ]
    var mask := WEATHERING.runoff_mask(Vector3(0,0.7,0),Vector3.RIGHT,Vector3.UP*0.5,Vector3.BACK,sources)
    require(absf(mask.x-0.75)<0.001 and absf(mask.y-1.3)<0.001 and mask.z>0.0,"Sill runoff failed projected corner")
    var rear := WEATHERING.runoff_mask(Vector3(0,0.7,0),Vector3.RIGHT,Vector3.UP*0.5,Vector3.FORWARD,sources)
    require(absf(rear.x-0.2)<0.001,"Sill runoff crossed wall orientations")
    var distant := WEATHERING.runoff_mask(Vector3(0,0.7,2),Vector3.RIGHT,Vector3.UP*0.5,Vector3.BACK,sources)
    require(distant==Vector3.ZERO,"Sill runoff leaked onto distant wall")
    var high := WEATHERING.runoff_mask(Vector3(0,3.0,0),Vector3.RIGHT,Vector3.UP*0.5,Vector3.BACK,sources)
    require(high==Vector3.ZERO,"Sill runoff reached wall above sill")
    var weathering = WEATHERING.new()
    weathering._drip_sources.assign(sources)
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    weathering._face(st,Transform3D.IDENTITY,Vector3(0,0.7,0),Vector3.RIGHT,Vector3.UP*0.5,Vector3.BACK)
    var mesh: ArrayMesh = st.commit()
    var data := mesh.surface_get_arrays(0)
    var uvs: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
    var colors: PackedColorArray = data[Mesh.ARRAY_COLOR]
    require(uvs.size()==6 and colors.size()==6,"Sill runoff mask attributes missing")
    for i in range(uvs.size()):
        require(absf(uvs[i].x-mask.x)<0.001 and absf(uvs[i].y-mask.y)<0.001,"Sill runoff attributes differ across face")
        require(colors[i].r>0.0,"Sill runoff face lost width")
