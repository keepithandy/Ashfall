extends SceneTree
const AUDIO = preload("res://scripts/environment/woodland/woodland_audio.gd")
const LEAVES = preload("res://scripts/environment/woodland/falling_leaves.gd")
const TREES = preload("res://scripts/levels/crossroads_living_trees.gd")
const TRUNK = preload("res://scripts/environment/woodland/mature_tree_geometry.gd")

func _initialize() -> void:
    call_deferred("_check")

func _check() -> void:
    var pines: Array[Vector3] = [Vector3(2,0,2),Vector3(4,0,4),Vector3(7,0,5),Vector3(49,0,2),Vector3(200,0,200)]
    var broadleaf: Array[Vector3] = [Vector3(52,0,4),Vector3(55,0,7),Vector3(58,0,4),Vector3(3,0,6)]
    var zones := AUDIO.build_zones(pines,broadleaf)
    var ok := _expect(zones.size()==2,"sparse tree cells excluded")
    ok = _expect(float(zones[0]["pine"])==0.75 and float(zones[1]["pine"])==0.25,"species-weighted audio zones") and ok
    for pine in [false,true]:
        for one_shot in [false,true]:
            var clip := AUDIO.make_sound(pine,one_shot)
            var expected := AUDIO.RATE*(2 if one_shot else AUDIO.SECONDS)
            ok = _expect(clip.mix_rate==AUDIO.RATE and clip.data.size()==expected*2 and not clip.stereo,"bounded mono PCM") and ok
            ok = _expect(clip.loop_mode==(AudioStreamWAV.LOOP_DISABLED if one_shot else AudioStreamWAV.LOOP_FORWARD),"loop and creak distinction") and ok
            var peak := 0
            var sum_sq := 0.0
            for i in range(expected):
                var value := clip.data.decode_s16(i*2)
                peak = maxi(peak,absi(value))
                sum_sq += float(value)*float(value)
            ok = _expect(peak>100 and peak<=26214 and sqrt(sum_sq/expected)>50.0,"non-silent bounded PCM") and ok
            if one_shot:
                ok = _expect(absi(clip.data.decode_s16(0))<=1 and absi(clip.data.decode_s16((expected-1)*2))<20,"creak edge envelope") and ok
            else:
                ok = _expect(clip.loop_end==expected and absi(clip.data.decode_s16(0)-clip.data.decode_s16((expected-1)*2))<9000,"loop end discontinuity bound") and ok
            ok = _expect(clip.data==AUDIO.make_sound(pine,one_shot).data,"repeatable original audio") and ok
    ok = _expect(AUDIO.make_sound(true).data!=AUDIO.make_sound(false).data,"distinct pine/deciduous audio") and ok
    ok = _expect(AUDIO.target_db(5,false)>AUDIO.target_db(35,false) and AUDIO.target_db(5,true)==-60.0 and AUDIO.target_db(50,false)==-60.0,"distance and indoor suppression") and ok
    var audio = AUDIO.new()
    root.add_child(audio)
    audio.install(pines,broadleaf)
    ok = _expect(audio.voices.size()==AUDIO.MAX_VOICES and audio.nearest(Vector3(4,0,4)).size()==1 and audio.nearest(Vector3(-300,0,-300)).is_empty(),"bounded spatial selection") and ok
    # No playback in headless acceptance. Exercise ownership and teardown.
    audio.shutdown()
    ok = _expect(audio.loops.is_empty() and audio.creak.stream==null,"audio cleanup") and ok
    audio.free()
    var leaf_fall = LEAVES.new()
    leaf_fall.terrain_check = false
    root.add_child(leaf_fall)
    leaf_fall.install(broadleaf)
    var origin := Vector3(0,5,0)
    ok = _expect(LEAVES.trajectory(origin,0.0,1.0)==origin and LEAVES.trajectory(origin,4.0,1.0).y<origin.y,"fall and drift") and ok
    for i in range(300):
        leaf_fall.advance(0.04,Vector3(4,0,4),false)
    var visible := 0
    for leaf in leaf_fall.pool:
        visible += int(leaf.visible)
    ok = _expect(visible>0 and visible<=LEAVES.MAX_LEAVES and leaf_fall.pool.size()==LEAVES.MAX_LEAVES,"fixed leaf pool") and ok
    leaf_fall.advance(0.04,Vector3(4,0,4),true)
    for leaf in leaf_fall.pool:
        ok = _expect(not leaf.visible,"no indoor falling leaves") and ok
    leaf_fall.free()
    for species in ["pine","broadleaf"]:
        var mesh := TREES.crown(species,true,true,0)
        var leaf_mat := mesh.surface_get_material(0) as ShaderMaterial
        var bark_mat := mesh.surface_get_material(1) as ShaderMaterial
        ok = _expect(leaf_mat!=null and bark_mat!=null and is_equal_approx(float(leaf_mat.get_shader_parameter("wind_strength")),float(bark_mat.get_shader_parameter("wind_strength"))),"matched canopy/branch wind strength") and ok
        ok = _expect(bark_mat==TRUNK.BARK,"shared bark material") and ok
    print("ASHFALL_WOODLAND_ATMOSPHERE_V4: ","PASS" if ok else "FAIL")
    quit(0 if ok else 1)

func _expect(condition: bool,label: String) -> bool:
    if not condition:
        push_error(label)
    return condition
