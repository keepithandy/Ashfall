extends SceneTree
const A = preload("res://scripts/levels/field_acoustics.gd")
const MIX = preload("res://scripts/levels/player_foley_mix.gd")
const PRODUCTION = preload("res://scripts/levels/production_audio_mix.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("_run")

func check(condition: bool,message: String) -> void:
    if not condition:
        failures += 1
        push_error(message)

func _run() -> void:
    var fixture := Node3D.new()
    root.add_child(fixture)
    var wall := StaticBody3D.new()
    wall.collision_layer = 1
    wall.collision_mask = 0
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(0.20,3.0,2.0)
    shape.shape = box
    wall.add_child(shape)
    fixture.add_child(wall)
    await physics_frame
    await physics_frame
    var state := fixture.get_world_3d().direct_space_state
    var ear := Vector3(-3,1.2,0)
    var source := Vector3(3,1.2,0)
    var excluded: Array[RID] = []
    check(is_equal_approx(A.obstruction(state,ear,source,excluded),1.0),"Closed barrier not detected")
    check(is_zero_approx(A.obstruction(state,ear,source,[wall.get_rid()])),"Excluded emitter collision counted")
    wall.position.z = 1.0
    await physics_frame
    await physics_frame
    var edge := A.obstruction(state,ear,source,excluded)
    check(edge>0.0 and edge<1.0,"Doorway edge did not produce partial obstruction")
    wall.position.z = 4.0
    await physics_frame
    await physics_frame
    check(is_zero_approx(A.obstruction(state,ear,source,excluded)),"Open path still blocked")
    check(is_zero_approx(A.obstruction(state,ear,ear+Vector3.RIGHT*0.5,excluded)),"Self contact obstructed")
    check(is_zero_approx(A.obstruction(state,ear,ear+Vector3.RIGHT*40.0,excluded)),"Out of range sampled")
    var name := A.install_obstruction_bus(A.THREAT_BUS)
    var bus := AudioServer.get_bus_index(name)
    var filter := AudioServer.get_bus_effect(bus,0) as AudioEffectLowPassFilter
    A.apply_obstruction(name,1.0)
    check(is_equal_approx(filter.cutoff_hz,A.BLOCKED_HZ) and is_equal_approx(AudioServer.get_bus_volume_db(bus),A.BLOCKED_DB),"Closed barrier filter/gain not applied")
    A.apply_obstruction(name,0.0)
    check(is_equal_approx(filter.cutoff_hz,A.CLEAR_HZ) and is_zero_approx(AudioServer.get_bus_volume_db(bus)),"Clear path did not restore sound")
    var halfway := A.blend(0.0,1.0,0.1)
    check(halfway>0.0 and halfway<1.0 and A.blend(1.0,0.0,0.1)>0.0,"Transition snaps")
    check(is_zero_approx(A.blend(0.0,1.0,-1.0)),"Negative delta changed blend")
    MIX.install_bus()
    MIX.set_indoor(1.0)
    var reverb := AudioServer.get_bus_effect(AudioServer.get_bus_index(MIX.BUS),2) as AudioEffectReverb
    check(reverb!=null and is_equal_approx(reverb.wet,A.ROOM_WET) and reverb.dry==1.0,"Indoor room effect incorrect")
    MIX.set_indoor(0.0)
    check(is_zero_approx(reverb.wet),"Outdoor wet signal remained")
    check(A.critical_cue("warning") and A.critical_cue("injury") and not A.critical_cue("door"),"Critical cue bypass wrong")
    # Installation must not overwrite settings or accumulate effects.
    var previous_db := AudioServer.get_bus_volume_db(0)
    var previous_mute := AudioServer.is_bus_mute(0)
    AudioServer.set_bus_volume_db(0,-9.0)
    AudioServer.set_bus_mute(0,true)
    PRODUCTION.install()
    var count := AudioServer.get_bus_count()
    var effects := AudioServer.get_bus_effect_count(0)
    PRODUCTION.install()
    check(AudioServer.get_bus_count()==count and AudioServer.get_bus_effect_count(0)==effects,"Repeated production mix installation duplicated buses or effects")
    check(is_equal_approx(AudioServer.get_bus_volume_db(0),-9.0) and AudioServer.is_bus_mute(0),"Production mix overwrote owner master settings")
    AudioServer.set_bus_volume_db(0,previous_db)
    AudioServer.set_bus_mute(0,previous_mute)
    fixture.queue_free()
    await process_frame
    await physics_frame
    print("E03_4_ACOUSTICS: ","PASS" if failures==0 else "FAIL")
    quit(0 if failures==0 else 1)
