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
    var construction_deadline := Time.get_ticks_msec()+60000
    while not bool(level.get_meta("construction_ready",false)) and Time.get_ticks_msec()<construction_deadline:
        await process_frame
    require(bool(level.get_meta("construction_ready",false)),"actual Crossroads construction")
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
        require(int(floor_layer.stats["accepted"])<=FLOOR.MAX_TOTAL and int(floor_layer.stats["kinds"][5])==0,"live floor budget and no saplings")
        var country_anchors: Array[Vector2] = country.call("forest_floor_anchors")
        var pines: Array[Vector3] = country.call("woodland_species_anchors","Pine")
        var deciduous: Array[Vector3] = country.call("woodland_species_anchors","Broadleaf")
        var counts: Dictionary = {}
        for at in country_anchors:
            counts[at] = int(counts.get(at,0))+1
            require(at.is_finite() and at!=Vector2.ZERO,"renderer-independent country anchor")
        require(country_anchors.is_empty() and pines.is_empty() and deciduous.is_empty(),"no country tree anchors")
        for at in pines+deciduous:
            require(counts.has(Vector2(at.x,at.z)),"country species anchor preserved")
        var local_roots: Array[Vector2] = []
        var living_local: Array[Vector2] = []
        for tree in level.get_node("LocalNature/TreeStands").get_children():
            var node := tree as Node3D
            if node==null:
                continue
            var at := Vector2(node.position.x,node.position.z)
            local_roots.append(at)
            if node.has_node("LivingCrown"):
                living_local.append(at)
        var distant_roots: Array[Vector2] = level.get_node("DistantLandscape").call("forest_floor_anchors")
        require(local_roots.is_empty() and distant_roots.is_empty(),"no local or distant trees")
        var root_audit := audit_roots([local_roots,country_anchors,distant_roots])
        require(int(root_audit["local_local"])==0,"local physical trunks separated by at least 1.8 m")
        var floor_bins: Dictionary = {}
        for at in living_local+country_anchors+distant_roots:
            var bin := Vector2i(floori(at.x/3.0),floori(at.y/3.0))
            if not floor_bins.has(bin):
                floor_bins[bin] = []
            floor_bins[bin].append(at)
        var floor_checked := 0
        for key in floor_layer.placements:
            var kind := int(str(key).get_slice("|",0))
            for value in floor_layer.placements[key]:
                var pose: Transform3D = value
                var at := Vector2(pose.origin.x,pose.origin.z)
                var radius := FLOOR.footprint(kind,pose.basis.get_scale().x)
                var bin := Vector2i(floori(at.x/3.0),floori(at.y/3.0))
                for dz in range(-1,2):
                    for dx in range(-1,2):
                        for tree in floor_bins.get(bin+Vector2i(dx,dz),[]):
                            require(at.distance_to(tree)+0.001>=radius+0.65,"floor overlaps living trunk")
                floor_checked += 1
        require(floor_checked==int(floor_layer.stats["accepted"]),"all accepted floor objects audited")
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
        result = {"sites":layer.stats,"floor":floor_layer.stats,"country_anchors":country_anchors.size(),"root_overlap_audit":root_audit,"floor_trunk_checks":floor_checked,"collision_probes":checks,"approach_probes":approaches,"startup_ms":Time.get_ticks_msec()-started}
    print("ASHFALL_WOODLAND_LIVE_RECEIPT: ",JSON.stringify(result))
    # Match the proven E01 audio lifecycle: freeze producers, release every
    # active stream, then allow real mixer time before and after scene removal.
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    if is_instance_valid(field.get("cues")):
        field.get("cues").call("shutdown")
    if is_instance_valid(field.get("threat")):
        field.get("threat").call("silence_audio")
        field.get("threat").step_clips.clear()
    var interface_voice := field.get("interface_player") as AudioStreamPlayer
    if is_instance_valid(interface_voice):
        interface_voice.stop()
        interface_voice.stream = null
    for i in range(30):
        await process_frame
        OS.delay_msec(25)
    current_scene = null
    level.queue_free()
    await process_frame
    await physics_frame
    for i in range(30):
        await process_frame
        OS.delay_msec(25)
    require(not is_instance_valid(level),"live woodland scene released")
    require(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))==0,"no orphan nodes after woodland teardown")
    call_deferred("_finish")

func _finish() -> void:
    print("ASHFALL_WOODLAND_PRODUCTION_V7: ","PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)

# Pair accounting across the three generated root layers. A pair closer
# than 1.8 m is a review candidate, not proof of canopy collision.
# Local-local is a hard physical gate; distant cross-layer pairs are
# recorded for visual review rather than silently deleting forest.
func audit_roots(layers: Array) -> Dictionary:
    var result := {"local_local":0,"local_country":0,"local_background":0,"country_country":0,"country_background":0,"background_background":0}
    var names := ["local","country","background"]
    var bins: Dictionary = {}
    for layer in range(layers.size()):
        for point in layers[layer]:
            var at: Vector2 = point
            var bin := Vector2i(floori(at.x/3.0),floori(at.y/3.0))
            for dz in range(-1,2):
                for dx in range(-1,2):
                    for other in bins.get(bin+Vector2i(dx,dz),[]):
                        if at.distance_to(other[0])<1.799:
                            var key := str(names[int(other[1])])+"_"+str(names[layer])
                            result[key] += 1
            if not bins.has(bin):
                bins[bin] = []
            bins[bin].append([at,layer])
    return result
