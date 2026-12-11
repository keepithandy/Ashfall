extends SceneTree
const ART = preload("res://scripts/environment/woodland/woodland_story_geometry.gd")
const STORY = preload("res://scripts/environment/woodland/woodland_story.gd")
const FLOOR = preload("res://scripts/environment/woodland/forest_floor.gd")
const SURFACE = preload("res://scripts/environment/grass/grass_surface.gd")
var failures: Array[String] = []

func _initialize() -> void:
    call_deferred("_run")

func require(condition: bool,label: String) -> void:
    if not condition:
        failures.append(label)
        push_error(label)

func _run() -> void:
    var receipt: Dictionary = {}
    for kind in range(ART.LABELS.size()):
        var landmark := ART.build_production(kind)
        var metrics: Dictionary = landmark.get_meta("production_stats")
        var body := landmark.get_node("LandmarkCollision") as StaticBody3D
        require(body.collision_layer==1 and body.collision_mask==0,"world collision contract")
        require(body.get_child_count()>0 and body.get_child_count()<=12,"bounded collision shapes")
        require(int(metrics["triangles"])==int(metrics["source_triangles"]),"preserve authored triangles")
        require(int(metrics["surfaces"])<=int(metrics["source_surfaces"]) and int(metrics["meshes"])<=int(metrics["source_meshes"]),"no extra draw surfaces")
        if kind<3:
            require(int(metrics["surfaces"])<int(metrics["source_surfaces"]),"rigid mesh batching reduces surfaces")
        for node in landmark.find_children("*","MeshInstance3D",true,false):
            var visual := node as MeshInstance3D
            for surface in range(visual.mesh.get_surface_count()):
                var arrays := visual.mesh.surface_get_arrays(surface)
                var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
                for vertex in vertices:
                    var point := visual.transform*vertex
                    require(point.is_finite() and Vector2(point.x,point.z).length()<=STORY.SITE_RADIUS+0.001,"merged visual footprint")
        for child in body.get_children():
            var hit := child as CollisionShape3D
            require(hit!=null and hit.shape!=null and not hit.disabled and hit.basis.is_equal_approx(hit.basis.orthonormalized()),"unscaled valid collision")
            require(Vector2(hit.position.x,hit.position.z).length()<STORY.SITE_RADIUS,"local collision footprint")
        receipt[ART.LABELS[kind]] = metrics
        landmark.free()
    print("ASHFALL_WOODLAND_PRODUCTION_ASSETS: ",JSON.stringify(receipt))
    if "--live" not in OS.get_cmdline_user_args():
        _finish()
        return
    # Exercise the actual production world rather than the reduced V6
    # survey. No owner save, threat or legacy residential test data.
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST","0")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    var started := Time.get_ticks_msec()
    var packed := load("res://scenes/levels/crossroads.tscn") as PackedScene
    var level := packed.instantiate() as Node3D
    root.add_child(level)
    current_scene = level
    var grass := level.get_node("AshfallGrassCoverage")
    # This CPU/physics gate does not stream renderer-dependent grass.
    # The accepted grass workflow and separate render gate cover rendering.
    grass.set_process(false)
    var field := level.get_node("FieldExpedition")
    var deadline := Time.get_ticks_msec()+60000
    while not bool(field.get("ready_for_play")) and Time.get_ticks_msec()<deadline:
        await process_frame
    require(bool(field.get("ready_for_play")),"actual field installation")
    await physics_frame
    await physics_frame
    var layer := level.get_node_or_null("WoodlandStories") as STORY
    var floor_layer := level.get_node_or_null("ForestFloor") as FLOOR
    var country := level.get_node("Countryside")
    var land := SURFACE.new()
    require(layer!=null and floor_layer!=null,"actual woodland layers")
    var result: Dictionary = {}
    if layer!=null and floor_layer!=null:
        require(layer.sites.size()==4 and layer.stats["missing"].is_empty(),"all four live sites fitted")
        require(int(floor_layer.stats["accepted"])<=FLOOR.MAX_TOTAL and floor_layer.protect_trunks,"live floor budget and trunk protection")
        var country_anchors: Array[Vector2] = country.call("forest_floor_anchors")
        var pines: Array[Vector3] = country.call("woodland_species_anchors","Pine")
        var deciduous: Array[Vector3] = country.call("woodland_species_anchors","Broadleaf")
        var counts: Dictionary = {}
        for at in country_anchors:
            counts[at] = int(counts.get(at,0))+1
            require(at.is_finite() and at!=Vector2.ZERO,"renderer-independent country anchor")
        require(country_anchors.size()==pines.size()+deciduous.size(),"living country canopy and species anchor accounting")
        for at in pines+deciduous:
            require(counts.has(Vector2(at.x,at.z)),"country species anchor preserved")
        var player := level.get_node("Player") as CharacterBody3D
        var state := level.get_world_3d().direct_space_state
        var checks := 0
        var approaches := 0
        for site in layer.sites:
            var landmark := layer.get_node(ART.LABELS[int(site["kind"])]) as Node3D
            var body := landmark.get_node("LandmarkCollision") as StaticBody3D
            require((player.collision_mask & body.collision_layer)!=0,"player can collide with landmark")
            var at: Vector2 = site["at"]
            require(not land.blocked(at,STORY.SITE_RADIUS+0.25),"live site infrastructure clearance")
            for hit in body.get_children():
                var collision := hit as CollisionShape3D
                var probe := SphereShape3D.new()
                probe.radius = 0.025
                var query := PhysicsShapeQueryParameters3D.new()
                query.shape = probe
                query.transform.origin = collision.global_position
                query.collision_mask = body.collision_layer
                var found := false
                for overlap in state.intersect_shape(query,32):
                    if overlap["collider"]==body:
                        found = true
                require(found,"registered landmark collision: "+str(landmark.name))
                checks += 1
            for point in site["trail"]:
                var p: Vector2 = point
                var height := land.sample_frame(p).x
                var capsule := CapsuleShape3D.new()
                capsule.radius = 0.30
                capsule.height = 1.70
                var query := PhysicsShapeQueryParameters3D.new()
                query.shape = capsule
                query.transform.origin = Vector3(p.x,height+1.10,p.y)
                query.collision_mask = player.collision_mask
                require(state.intersect_shape(query,8).is_empty(),"blocked approach: "+str(landmark.name))
                approaches += 1
        var audio := level.get_node("EnvironmentalAudio")
        require(audio.get("woodland_audio")!=null and audio.get("falling_leaves")!=null,"living atmosphere installed")
        result = {"sites":layer.stats,"floor":floor_layer.stats,"country_anchors":country_anchors.size(),"collision_probes":checks,"approach_probes":approaches,"startup_ms":Time.get_ticks_msec()-started}
    print("ASHFALL_WOODLAND_LIVE_RECEIPT: ",JSON.stringify(result))
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    current_scene = null
    level.queue_free()
    await process_frame
    await process_frame
    _finish()

func _finish() -> void:
    print("ASHFALL_WOODLAND_PRODUCTION_V7: ","PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)
