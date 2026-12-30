extends SceneTree
## E01 uses independent fresh profiles. Only the desk run enters through F5.
## Controlled walk through one of four homes with authored room paths.
## The other registry entries are checked for exclusion, not traversed here.
const BOOT = preload("res://scenes/levels/ashfall_startup.tscn")
const LEVEL_PATH := "res://scenes/levels/crossroads.tscn"
const STATE = preload("res://scripts/levels/crossroads_expedition_state.gd")
const SITES = preload("res://scripts/levels/crossroads_expedition_sites.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const ECONOMY = preload("res://scripts/levels/crossroads_economy.gd")

const HOUSES = preload("res://tests/smoke_household_storage.gd")
var terrain = PROFILE.new()
var route := "desk"
var failures: Array[String] = []
var field
var player: CharacterBody3D
var previous: Vector3
var distance := 0.0
var max_step := 0.0
var resets := 0
var checkpoints := 0
var settlement := {}
var route_scope := {}

func _initialize() -> void:
    call_deferred("_run")

func _check(value: bool, message: String) -> bool:
    if not value:
        failures.append(message)
        push_error(message)
    return value

func _settle(frames: int) -> void:
    for i in range(frames):
        await physics_frame

func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if "board" in args:
        route = "board"
    if not _check(route in ["desk","board"],"Expected desk or board"):
        quit(1)
        return
    OS.set_environment("ASHFALL_AUDIO_NO_PACK","1")
    OS.set_environment("ASHFALL_EPHEMERAL_PROFILE","1")
    OS.set_environment("ASHFALL_DISABLE_THREAT","1")
    OS.set_environment("ASHFALL_HEADLESS_ACCEPTANCE","1")
    OS.set_environment("ASHFALL_LEGACY_RESIDENTIAL_TEST","0")
    if not await _start():
        quit(1)
        return
    var environment = current_scene.get_node("EnvironmentalAudio")
    _check(environment.loaded_clips==0,"Expected no optional audio")
    _check(not field.threat.step_clips.is_empty(),"Missing threat footfalls")
    _check_no_pack_contacts(environment)
    _check_recorded_interactions()
    _check_shipped_ambience(environment)
    _check_player_mix(environment)
    _check_production_mix(environment)
    _check_physical_presence(environment)
    _check_threat_audio()
    previous = player.global_position
    player.connect("arrival_reset",func(): resets += 1)
    physics_frame.connect(_track)
    print("E01_START ",route," ",previous)
    await _expedition()
    physics_frame.disconnect(_track)
    _check(resets==0,"Unexpected arrival reset")
    _check(max_step<0.5,"Discontinuous movement: %s m in one physics tick" % max_step)
    _check(not settlement.is_empty(),"Missing extraction receipt")
    _check(environment.played_steps>100,"No scheduled footfalls on the continuous route")
    print("E03_AUDIO steps=",environment.played_steps," surfaces=",environment.surface_counts," threat_clips=",field.threat.step_clips.size())
    await _shutdown()

# Exercise the actual installed streams and routing, not just the generator.
# Dummy audio can prove availability, never perceived audibility.
func _check_no_pack_contacts(environment: Node) -> void:
    var signatures: Dictionary = {}
    for surface in ["grass","gravel","asphalt","wood","concrete","metal","wet_soil","shallow_water","soil","stone"]:
        for side in ["L","R"]:
            var group := str(surface)+"_"+str(side)
            _check(environment.call("_recording_group",surface,side)==group,"Missing no-pack route: "+group)
            var streams: Array = environment.get("step_sets").get(group,[])
            _check(streams.size()==2,"Expected two contacts: "+group)
            for index in range(streams.size()):
                if surface in ["grass","gravel","wood","metal","concrete","shallow_water"]:
                    var recorded := streams[index] as AudioStreamOggVorbis
                    if not _check(recorded!=null,"Missing shipped recorded contact: "+group):
                        continue
                    var number := index+1 if side=="L" else index+3
                    var expected := "res://assets/audio/field_foley/" + "%s_%d.ogg" % [surface,number]
                    _check(recorded.resource_path==expected and recorded.get_length()>0.03 and recorded.get_length()<2.0 and not recorded.loop,"Invalid shipped contact: "+group)
                    _check(not signatures.has(expected),"Duplicate recorded contact: "+group)
                    signatures[expected] = group
                    continue
                var clip := streams[index] as AudioStreamWAV
                if not _check(clip!=null,"Expected original WAV: "+group):
                    continue
                _check(clip.mix_rate==22050 and clip.data.size()>0 and clip.get_length()>0.0,"Invalid contact: "+group)
                var bytes := clip.data
                var digest := bytes.hex_encode().sha256_text()
                # Generic soil/stone intentionally reuse left/right variants.
                if surface not in ["soil","stone"]:
                    _check(not signatures.has(digest),"Duplicate surface contact: "+group)
                    signatures[digest] = group
                var peak := 0
                for i in range(0,bytes.size(),2):
                    peak = maxi(peak,absi(bytes.decode_s16(i)))
                _check(peak>100 and peak<32767,"Silent or clipped contact: "+group)
    var threat_streams: Array = field.threat.step_clips
    _check(threat_streams.size()==2,"Expected two threat contacts")
    for stream in threat_streams:
        var clip := stream as AudioStreamWAV
        if not _check(clip!=null,"Expected original threat WAV"):
            continue
        _check(clip.get_length()>0.30 and clip.data.size()>0,"Invalid threat contact")
        var digest := clip.data.hex_encode().sha256_text()
        _check(not signatures.has(digest),"Threat duplicates a field contact")
        signatures[digest] = "threat"
    print("E03_CONTACTS distinct_material_and_threat=",signatures.size())

func _check_threat_audio() -> void:
    const THREAT_AUDIO = preload("res://scripts/levels/crossroads_threat_audio.gd")
    var audio = field.threat.threat_audio
    if not _check(is_instance_valid(audio),"Missing threat physical audio"):
        return
    _check(audio.get_parent()==field.threat and audio.contact.position.y<0.2 and audio.vocal.position.y>1.0,"Threat audio not attached to creature")
    _check(audio.contact.bus==&"ThreatObstruction" and audio.vocal.bus==audio.contact.bus and field.threat.foot.bus==audio.contact.bus,"Threat obstruction routing missing")
    _check(THREAT_AUDIO.CONTACTS.size()==4 and THREAT_AUDIO.BREATH.size()==2 and THREAT_AUDIO.GRUNTS.size()==2,"Missing threat recordings")
    for clip in THREAT_AUDIO.CONTACTS+THREAT_AUDIO.BREATH+THREAT_AUDIO.GRUNTS:
        _check(clip is AudioStreamOggVorbis and clip.get_length()>0.02 and not clip.loop,"Invalid creature recording")
    _check(THREAT_AUDIO.contact_gain(true)>THREAT_AUDIO.contact_gain(false),"Threat pursuit contact policy wrong")
    _check(not THREAT_AUDIO.voice_allowed(20.0,false,true) and not THREAT_AUDIO.voice_allowed(4.0,true,true) and not THREAT_AUDIO.voice_allowed(4.0,false,false),"Threat voice restrictions missing")
    _check(THREAT_AUDIO.voice_interval(false,0)>=12.0 and THREAT_AUDIO.voice_interval(true,0)>=6.0,"Creature vocal cadence too frequent")
    audio.reset()
    audio.advance(1.0,4.0,true,false,true)
    _check(audio.vocal_events==0,"Creature announced immediate pursuit")
    audio.silence()
    _check(audio.contact.stream==null and audio.vocal.stream==null,"Threat audio retained streams")
    print("E03_3_THREAT_AUDIO: verified bank and restraint policy")

func _check_physical_presence(environment: Node) -> void:
    const PRESENCE = preload("res://scripts/levels/player_physical_foley.gd")
    var f = environment.get("presence")
    if not _check(is_instance_valid(f),"Missing player physical foley"):
        return
    for voice in [f.cloth,f.gear,f.breath,f.landing]:
        _check(voice.bus==&"PlayerFoley","Physical foley escaped player bus")
    _check(PRESENCE.CLOTH.size()==3 and PRESENCE.GEAR.size()==2,"Missing physical recordings")
    for clip in PRESENCE.CLOTH+PRESENCE.GEAR:
        _check(clip is AudioStreamOggVorbis and clip.get_length()>0.02 and not clip.loop,"Invalid physical contact")
    _check(PRESENCE.cloth_interval(true,false)>PRESENCE.cloth_interval(false,true),"Crouch cloth cadence wrong")
    _check(PRESENCE.gear_interval(true,true,1.0)==0 and PRESENCE.gear_interval(false,false,0.0)==0,"Unnecessary gear noise")
    _check(PRESENCE.gear_interval(false,false,0.8)>0,"Loaded gear layer missing")
    _check(PRESENCE.breath_intensity(100.0)==0.0 and PRESENCE.breath_intensity(10.0)>0.0,"Exertion threshold wrong")
    _check(PRESENCE.landing_gain(11.0,false)>PRESENCE.landing_gain(3.0,false),"Landing intensity wrong")
    f.reset()
    var before: int = f.breath_events
    f.advance(1.0,player.global_position,100.0,false,true)
    _check(f.breath_events==before,"Healthy idle breath triggered")
    f.advance(0.1,player.global_position,10.0,true,true)
    _check(f.breath_events==before+1,"Winded movement failed to trigger breath")
    f.advance(6.0,player.global_position,10.0,false,true)
    _check(f.recovery_left==0.0 and not f.breath.playing,"Breathing outlived recovery")
    f.reset()
    _check(f.cloth.stream==null and f.gear.stream==null and f.breath.stream==null and f.landing.stream==null,"Physical foley reset retained streams")
    print("E03_2B_PRESENCE: checked recording bank, movement policy and bounded recovery")

func _check_production_mix(environment: Node) -> void:
    const MIX = preload("res://scripts/levels/production_audio_mix.gd")
    for bus_name in MIX.TRIMS:
        var index := AudioServer.get_bus_index(bus_name)
        if _check(index>0,"Production mix bus missing: "+str(bus_name)):
            _check(AudioServer.get_bus_send(index)==&"Master" and is_equal_approx(AudioServer.get_bus_volume_db(index),float(MIX.TRIMS[bus_name])),"Production category trim wrong: "+str(bus_name))
    for bed in [environment.get("forest"),environment.get("wind"),environment.get("room")]:
        _check(bed.bus==MIX.WORLD,"Ambient bed bypasses world mix")
    for reach in environment.get("creek_audio").voices:
        _check(reach.bus==MIX.WORLD,"Creek bypasses world mix")
    var threat_bus := AudioServer.get_bus_index(&"ThreatObstruction")
    var room_bus := AudioServer.get_bus_index(&"FieldCueRoom")
    _check(threat_bus>0 and AudioServer.get_bus_send(threat_bus)==MIX.THREAT,"Threat obstruction parent wrong")
    _check(room_bus>0 and AudioServer.get_bus_send(room_bus)==MIX.INTERACTIONS,"Interaction room parent wrong")
    _check(field.interface_player.bus==MIX.UI,"Interface bypasses mix")
    var limiters := 0
    for i in range(AudioServer.get_bus_effect_count(0)):
        var effect := AudioServer.get_bus_effect(0,i) as AudioEffectHardLimiter
        if effect!=null:
            limiters += 1
            _check(is_equal_approx(effect.ceiling_db,MIX.LIMIT_DB),"Master limiter ceiling wrong")
    _check(limiters==1,"Missing or duplicated output limiter")
    print("E03_5_PRODUCTION_MIX: checked category routing and output protection")

func _check_player_mix(environment: Node) -> void:
    var mix = preload("res://scripts/levels/player_foley_mix.gd")
    var voice := environment.get("foot") as AudioStreamPlayer3D
    _check(voice.get_parent()==player and is_equal_approx(voice.position.y,0.12),"Player steps must originate near feet")
    var bus := AudioServer.get_bus_index(voice.bus)
    _check(voice.bus==mix.BUS and bus>0,"Missing dedicated player bus")
    if bus>0:
        _check(AudioServer.get_bus_send(bus)==&"Master" and AudioServer.get_bus_effect_count(bus)==3,"Player-only EQ and indoor reverb chain missing")
    if bus>0:
        var effect := AudioServer.get_bus_effect(bus,2) as AudioEffectReverb
        _check(effect!=null and effect.dry==1.0 and effect.wet<=0.13,"Player indoor reverb out of bounds")
    for surface in mix.MATERIAL_DB:
        var walk: float = mix.step_db(surface,false,false)
        var crouch: float = mix.step_db(surface,true,false)
        var sprint: float = mix.step_db(surface,false,true)
        _check(walk<=-22.0 and crouch<=walk-5.0 and sprint<=-18.0 and sprint>walk,"Invalid player gain: "+surface)
        _check(mix.step_pitch(false,false,2.0)<=1.02,"Excessive pitch variation")
    print("E03_2A_PLAYER_MIX: PASS candidate gain and perspective")

func _check_shipped_ambience(environment: Node) -> void:
    # The no-pack switch excludes the review pack, not shipped sound assets.
    for key in ["forest","wind","room"]:
        var bed := environment.get(key) as AudioStreamPlayer
        if not _check(is_instance_valid(bed),"Missing ambience bed: "+key):
            continue
        var clip := bed.stream as AudioStreamOggVorbis
        if not _check(clip!=null,"Missing shipped ambience: "+key):
            continue
        _check(clip.loop and clip.get_length()>8.0,"Invalid ambience loop: "+key)
    var creek = environment.get("creek_audio")
    _check(creek.stream is AudioStreamOggVorbis and creek.stream.loop and creek.stream.get_length()>8.0,"Invalid river recording")
    _check(creek.voices.size()==13,"Unexpected creek emitter count")
    for voice in creek.voices:
        _check(voice.stream==creek.stream,"Creek emitter missing river loop")
    print("E03_2_AMBIENCE beds=3 river_reaches=",creek.voices.size())

func _check_recorded_interactions() -> void:
    var bank: Dictionary = field.cues.RECORDED
    var count := 0
    var paths: Dictionary = {}
    for kind in ["door","door_close","drawer","case","pickup","switch","blocked"]:
        var choices: Array = bank.get(kind,[])
        _check(not choices.is_empty(),"Missing recorded interaction: "+kind)
        for choice in choices:
            var clip := choice as AudioStreamOggVorbis
            if not _check(clip!=null,"Invalid recorded interaction: "+kind):
                continue
            _check(clip.get_length()>0.02 and clip.get_length()<5.0 and not clip.loop,"Invalid interaction duration/loop: "+kind)
            _check(not paths.has(clip.resource_path),"Duplicate interaction recording: "+kind)
            paths[clip.resource_path] = true
            count += 1
        # Validate actual routing without changing the live expedition state.
        if not choices.is_empty():
            var voice_index: int = field.cues.next_voice
            field.cues.play_at(kind,player.global_position,-30.0)
            _check(field.cues.voices[voice_index].stream==choices[0],"Wrong recorded cue routed: "+kind)
            _check(field.cues.voices[voice_index].bus==field.cues.obstruction_buses[voice_index],"Cue obstruction routing missing: "+kind)
            field.cues.silence()
    _check(count==10,"Expected ten recorded interaction variants")
    print("E03_1_INTERACTIONS count=",count)

func _start() -> bool:
    var deadline := Time.get_ticks_msec()+180000
    if route=="desk":
        if not _check(ProjectSettings.get_setting("application/run/main_scene")==BOOT.resource_path,"Unexpected F5 scene"):
            return false
        var boot := BOOT.instantiate()
        boot.start_in_verbove=false
        root.add_child(boot)
        current_scene = boot
        var enter := boot.get_node_or_null("Layout/Actions/Enter") as Button
        if not _check(enter!=null and enter.is_visible_in_tree() and enter.disabled,"Expected New Game to be visible and disabled during startup"):
            return false
        while enter.disabled and Time.get_ticks_msec()<deadline:
            await process_frame
            if OS.get_environment("ASHFALL_E02_CAPTURE")!="":
                RenderingServer.force_draw()
        if not _check(current_scene==boot and not enter.disabled,"Startup did not wait for New Game or preparation timed out"):
            return false
        enter.pressed.emit()
        if not _check(enter.disabled and has_meta("ashfall_profile_path"),"New Game did not initiate a profile handoff"):
            return false
        while (current_scene==null or current_scene.scene_file_path!=LEVEL_PATH) and Time.get_ticks_msec()<deadline:
            await process_frame
            if OS.get_environment("ASHFALL_E02_CAPTURE")!="":
                RenderingServer.force_draw()
        if not _check(current_scene!=null and current_scene.scene_file_path==LEVEL_PATH,"Startup transition timed out"):
            return false
    else:
        var direct := (load(LEVEL_PATH) as PackedScene).instantiate()
        root.add_child(direct)
        current_scene = direct
    current_scene.get_node("AshfallGrassCoverage").set_process(false)
    field = current_scene.get_node("FieldExpedition")
    # This route explicitly exercises the optional prompts and extraction meter.
    field.show_field_hud = true
    while not field.ready_for_play and not field.installation_failed and Time.get_ticks_msec()<deadline:
        await process_frame
    if not _check(field.ready_for_play and field.profile.ephemeral,"Isolated field startup failed"):
        return false
    while not bool(current_scene.get_meta("construction_ready",false)) and Time.get_ticks_msec()<deadline:
        await process_frame
    if not _check(bool(current_scene.get_meta("construction_ready",false)),"Full Crossroads construction before route"):
        return false
    player = current_scene.get_node("Player") as CharacterBody3D
    await _settle(20)
    if field.profile.desk_playtest():
        return _check(field.focus=="loan_1911","Unexpected playtest arrival")
    return _check(absf(player.global_position.z-(450.0 if route=="desk" else 174.0))<.75,"Unexpected regular arrival")

func _track() -> void:
    var step := previous.distance_to(player.global_position)
    distance += step
    max_step = maxf(max_step,step)
    previous = player.global_position

func _walk_to(point: Vector3, label: String) -> bool:
    var target := Vector2(point.x,point.z)
    var start := player.global_position
    Input.action_press("ashfall_forward")
    var reached := false
    for i in range(550):
        var offset := target-Vector2(player.global_position.x,player.global_position.z)
        # Allow for braking without cutting the inside corner of the open door.
        if offset.length()<0.23:
            reached = true
            break
        player.rotation.y = atan2(-offset.x,-offset.y)
        await physics_frame
    Input.action_release("ashfall_forward")
    if not reached:
        for j in range(player.get_slide_collision_count()):
            var contact := player.get_slide_collision(j)
            print("E01_CONTACT ",contact.get_collider().get_path()," normal=",contact.get_normal())
    await _settle(14)
    checkpoints += 1
    print("E01_TRACE ",JSON.stringify({"label":label,"from":str(start),"to":str(player.global_position),"target":str(target),"reached":reached}))
    return _check(reached,"Walk blocked at %s near %s" % [label,player.global_position])

func _road_walk(from_z: float, to_z: float) -> bool:
    var count := maxi(1,ceili(absf(to_z-from_z)/12.0))
    for i in range(count+1):
        var z := lerpf(from_z,to_z,float(i)/float(count))
        if not await _walk_to(Vector3(terrain.main_road_x(z),0,z),"South Road"):
            return false
    return true

func _interact(point: Vector3, target: String, hint: String) -> bool:
    var head := player.get_node("Head") as Node3D
    var camera := head.get_node("Camera3D") as Camera3D
    var direction := (point-camera.global_position).normalized()
    player.rotation.y = atan2(-direction.x,-direction.z)
    head.rotation.x = clampf(asin(direction.y),-1.42,1.42)
    player.set("pitch",head.rotation.x)
    await _settle(8)
    print("E01_INTERACT ",JSON.stringify({"position":str(player.global_position),"focus":field.focus,"prompt":field.prompt.text}))
    if not _check(field.focus==target and field.prompt.is_visible_in_tree() and hint in field.prompt.text,"Expected %s prompt for %s" % [hint,target]):
        return false
    # Headless has no captured mouse. Queue the E request for the controller's
    # next physics ray, which can still reject it if focus has changed.
    var before: int = field.interaction_checks
    field.requested = true
    await _settle(2)
    return _check(field.interaction_checks==before+1,"Controller did not process "+target)

func _press(action: String, item: String="") -> bool:
    var scope: Node = field.rows
    if not item.is_empty():
        var card: Node = null
        for child in field.rows.get_children():
            if child.get_meta("item_id","")==item:
                card = child
                break
        if not _check(card!=null,"Missing item card: "+item):
            return false
        scope = card
    for button in scope.find_children("*","Button",true,false):
        if button.text not in [action,"[ "+action+" ]"] or not button.is_visible_in_tree() or button.disabled:
            continue
        print("E01_BUTTON ",field.open_view," / ",action," ",item)
        button.pressed.emit()
        return true
    return _check(false,"Missing enabled action: "+action+" "+item)

func _can_walk_to(sites: Dictionary, plan: Dictionary) -> bool:
    var key: String = plan.get("records","")
    if not sites.has(key) or sites[key].home!=plan.get("home",""):
        return false
    var plot: String = sites[key].home.to_upper()
    var slot: String = sites[key].slot
    if plot=="C07":
        return slot in ["pantry","wardrobe"]
    return HOUSES.ROUTES.has(plot) and slot in HOUSES.ROUTES[plot]

func _accept_walkable_assignment() -> bool:
    var all_sites: Dictionary = field.furniture
    var sites := HOUSES.original_sites(all_sites)
    if not _check(sites.size()==17 and all_sites.size()==186,"Expected 17 mapped sites in 186 registered sites"):
        return false
    # Reject unknown homes before calling room_path(), which indexes plans by plot.
    for key: String in all_sites:
        var candidate := {"home":all_sites[key].home,"records":key}
        if not _check(_can_walk_to(all_sites,candidate)==sites.has(key),"Wrong walk coverage for "+key):
            return false
    if not _check(not _can_walk_to(sites,{"home":"s04","records":"missing"}) and
            not _can_walk_to(sites,{"home":"c05","records":"store_ruin_s04_entry"}),"Unmapped or mismatched target accepted"):
        return false
    route_scope = {"homes":["S04","C05","N04","C07"],"eligible_sites":sites.size(),
        "registered":all_sites.size(),"excluded":all_sites.size()-sites.size()}
    print("E01_ROUTE_SCOPE ",JSON.stringify(route_scope))
    # Accept synchronously in the same four-home fixture as smoke_household_storage.
    # Restore the full registry even when the UI action fails.
    field.furniture = sites
    var accepted := _press("Accept")
    field.furniture = all_sites
    if not accepted or not _check(field.ledger.phase==STATE.Phase.ACTIVE and field.profile.data["active"],"Briefing did not start an expedition"):
        return false
    var plan: Dictionary = field.profile.data.get("field_history",{}).get(LEVEL_PATH,{})
    if not _check(_can_walk_to(sites,plan) and field.ledger.remaining.size()==sites.size() and
            field.ledger.remaining.has_all(sites.keys()),"Assignment escaped the walk fixture"):
        return false
    route_scope["target"] = plan.records
    return true

func _expedition() -> void:
    var hub = field.props.safehouse
    var target := "safehouse_desk" if route=="desk" else "field_board"
    var start := player.global_position
    var aim: Vector3
    var path: Array[Vector3] = []
    if route=="desk":
        var desk := hub.station.get_node("Interiors/PublicLobby/ReceptionCounter") as StaticBody3D
        aim = desk.to_global(Vector3(0,0.55,0.40))
        # Cross the aisle, turn around the east door leaf, then exit on center.
        for point in [Vector3(1.65,0,4),Vector3(1.65,0,3.2),Vector3(0,0,3.2),Vector3(0,0,6.15),Vector3(0,0,8.6)]:
            path.append(hub.to_global(point))
        if field.profile.desk_playtest():
            if not await _interact(field.weapons.station.focus_point(0),"loan_1911","1911"):
                return
            await _settle(48)
            _check(field.weapons.slot==0 and field.weapons.ammo[0]==7,"No 1911")
            if not await _interact(field.weapons.station.batteries.global_position,"reception_batteries","Take spare batteries"):
                return
            _check(field.selected_loadout=={"batteries":1} and field.profile.reception_packs_left()==2,"No sealed pack before departure")
        else:
            if not await _road_walk(player.global_position.z,path.back().z):
                return
            for i in range(path.size()-1,-1,-1):
                if not await _walk_to(path[i],"Enter police station"):
                    return
        start = hub.arrival_position()
        if not await _walk_to(start,"Reception approach"):
            return
    else:
        var board := field.props.board as StaticBody3D
        start = board.to_global(Vector3(0,0,1.65))
        aim = board.to_global(Vector3(0,1.46,0))
        if not await _road_walk(player.global_position.z,SITES.BOARD_Z) or not await _walk_to(start,"Board approach"):
            return
    if not await _interact(aim,target,"Safehouse" if route=="desk" else "Field briefing"):
        return
    if route=="desk" and not _press("Briefing"):
        return
    if not _accept_walkable_assignment():
        return
    await _settle(8)
    print("E01_GUIDANCE ",field.status.text)
    _check("Search homes" in field.status.text and "3.00 kg" in field.status.text,"Missing destination or supply target")
    if not await _interact(aim,target,"Review assignment"):
        return
    await _settle(8)
    _check(not field.extracting and field.recovery_commits==0 and field.open_view=="briefing","Missing records allowed filing")
    field.return_to_field.pressed.emit()
    var road_z: float = path.back().z if route=="desk" else SITES.BOARD_Z
    for point in path:
        if not await _walk_to(point,"Exit police station"):
            return
    var plan: Dictionary = field.profile.data.field_history[LEVEL_PATH]
    var plot: String = plan.home.to_upper()
    var street := HOUSES.street_path(terrain,plot)
    var room := HOUSES.room_path(plot,field.furniture[plan.records].slot)
    var home_node := current_scene.get_node("Houses/"+plot) as Node3D
    print("E01_DESTINATION ",plot," ",plan.records)
    if not await _road_walk(road_z,street.front().y):
        return
    if not await HOUSES.walk_path(self,player,null,street) or not await HOUSES.walk_path(self,player,home_node,room):
        return
    if not await _recover(plan.records):
        return
    if not await HOUSES.walk_path(self,player,home_node,room,true) or not await HOUSES.walk_path(self,player,null,street,true):
        return
    if not await _road_walk(street.front().y,road_z):
        return
    path.reverse()
    path.append(start)
    for point in path:
        if not await _walk_to(point,"Return to "+target):
            return
    if not await _interact(aim,target,"Review assignment"):
        return
    _check(not field.extracting and field.open_view=="briefing","Remote filing from "+target)
    field.return_to_field.pressed.emit()
    if route=="board":
        var entrance: Vector3 = hub.to_global(Vector3(0,0,8.6))
        if not await _road_walk(SITES.BOARD_Z,entrance.z):
            return
        for point in [entrance,hub.to_global(Vector3(0,0,6.15))]:
            if not await _walk_to(point,"Station entrance"):
                return
    else:
        for spot in [Vector3(1.65,0,4),Vector3(1.65,0,3.2)]:
            if not await _walk_to(hub.to_global(spot),"From reception"):
                return
    for spot in [Vector3(0,0,3.2),Vector3(0,0,.05),Vector3(-3,0,.05)]:
        if not await _walk_to(hub.to_global(spot),"Evidence room"):
            return
    target = "safehouse_storage"
    aim = hub.storage_desk.to_global(Vector3(0,.45,-.24))
    if not await _interact(aim,target,"File records") or not _press("File & store"):
        return
    if not _check(field.extracting,"Filing did not start"):
        return
    if not await _interact(aim,target,"Filing records"):
        return
    await _settle(8)
    _check(not field.extracting and field.extract_elapsed==0 and field.recovery_commits==0,"Manual cancellation failed")
    _check(field.notice_label.is_visible_in_tree() and "canceled" in field.notice_label.text,"Missing manual cancellation notice")
    if not await _interact(aim,target,"File records") or not _press("File & store"):
        return
    if OS.get_environment("ASHFALL_E02_CAPTURE")!="":
        physics_frame.connect(_capture)
    var before: Dictionary = field.profile.data.duplicate(true)
    var cargo: Dictionary = field.ledger.pack.duplicate(true)
    await _settle(roundi(2.9*Engine.physics_ticks_per_second)-2)
    print("E02_BEFORE ",target," elapsed=",field.extract_elapsed," profile=",JSON.stringify(before)," pack=",cargo)
    _check(field.extracting and absf(field.extract_elapsed-2.9)<0.05,"Expected late extraction")
    player.rotation.y += PI
    await _settle(60)
    print("E02_AFTER ",target," elapsed=",field.extract_elapsed," profile=",JSON.stringify(field.profile.data)," pack=",field.ledger.pack," notice=",field.notice_label.text," visible=",field.notice_label.visible)
    _check(not field.extracting and field.extract_elapsed==0 and field.recovery_commits==0,"Lost focus did not cancel extraction")
    _check(field.profile.data==before and field.ledger.pack==cargo,"Cancellation changed profile or pack")
    _check(field.notice_label.is_visible_in_tree() and "storage desk" in field.notice_label.text and "retry" in field.notice_label.text,"Missing focus loss guidance")
    if not await _interact(aim,target,"File records") or not _press("File & store"):
        return
    if not _check(field.extracting and field.extract_elapsed<0.1,"Retry did not start fresh"):
        return
    _check(not field.notice_label.visible,"Stale interruption notice during retry")
    print("E01_HOLD ",field.prompt.text)
    await _settle(3)
    var location := "storage desk"
    _check(location in field.prompt.text and field.progress.is_visible_in_tree(),"Missing extraction guidance")
    await _settle(ceili(SITES.EXTRACT_SECONDS*Engine.physics_ticks_per_second)-6)
    _check(field.extracting and field.recovery_commits==0 and field.profile.data.credits==0,"Premature settlement")
    await _settle(16)
    if physics_frame.is_connected(_capture):
        await _settle(40)
        physics_frame.disconnect(_capture)
    var data: Dictionary = field.profile.data
    settlement = {"exit":target,"started":data.started,"completed":data.completed,"abandoned":data.abandoned,
        "credits":data.credits,"reward":data.last_reward,"report":data.last_report,"commits":field.recovery_commits}
    _check(field.ledger.phase==STATE.Phase.EXTRACTED and field.open_view=="pack","Recovery report did not open")
    _check(data.started==1 and data.completed==1 and data.abandoned==0 and not data.active,"Incorrect run counters")
    _check(field.recovery_commits==1 and field.successful_extractions==1,"Expected one settlement")
    _check(data.last_reward==ECONOMY.REWARD and data.credits==ECONOMY.REWARD,"Incorrect payout")
    _check(data.last_report.get(STATE.OBJECTIVE,0)==1 and not data.stash.has(STATE.OBJECTIVE),"Incorrect records delivery")

    var expected := cargo.duplicate()
    expected.erase(STATE.OBJECTIVE)
    _check(data.stash==expected and hub.archived_files[0].visible,"Delivered supplies or file missing")
    if route=="desk" and field.profile.desk_playtest():
        _check(field.profile.reception_packs_left()==2 and not field.weapons.station.packs[2].visible,"Desk refilled")
        _check(field.weapons.ammo[0]==7,"Pistol changed at filing")

func _recover(key: String) -> bool:
    var body := HOUSES.records_body(field,key)
    if not await _interact(body.global_position,key,"Search"):
        return false
    await _settle(34)
    # Isolate an overweight pickup without creating persistent inventory.
    var original: Dictionary = field.ledger.pack
    field.ledger.pack = {"tool_kit":2,"spare_parts":2,"wire_coil":1,"food_tin":3}
    _check(field.ledger.weight_g()==STATE.CAPACITY_G,"Expected a full pack")
    field._render_panel()
    await _settle(2)
    var blocked := false
    var explained := false
    for card in field.rows.get_children():
        if card.get_meta("item_id","")==STATE.OBJECTIVE:
            for button in card.find_children("*","Button",true,false):
                if button.text=="[ Take 1 ]" and button.is_visible_in_tree():
                    blocked = button.disabled
    for label in field.rows.find_children("*","Label",true,false):
        if "free" in label.text and "0.90 kg" in label.text:
            explained = true
            print("E02_SPACE ",label.text)
    _check(blocked and explained and not field.ledger.objective_carried(),"Missing pack space feedback")
    field.ledger.pack = original
    field._render_panel()
    await _settle(2)
    if not _press("Take 1",STATE.OBJECTIVE):
        return false
    if not _check(field.ledger.objective_carried() and field.ledger.remaining[key].get(STATE.OBJECTIVE,0)==0,"Records were not transferred"):
        return false
    if not _press("Take fitting"):
        return false
    if not _check(field.return_to_field.is_visible_in_tree() and not field.return_to_field.disabled,"Cannot close the drawer"):
        return false
    field.return_to_field.pressed.emit()
    await _settle(8)
    print("E01_GUIDANCE ",field.status.text)
    _check("Records & Evidence" in field.status.text,"Missing return destination")
    return true

func _shutdown() -> void:
    var level := current_scene
    level.process_mode = Node.PROCESS_MODE_DISABLED
    level.get_node("EnvironmentalAudio").call("shutdown_audio")
    if field.cues!=null:
        field.cues.shutdown()
    if is_instance_valid(field.threat) and is_instance_valid(field.threat.foot):
        field.threat.foot.stop()
        field.threat.foot.stream = null
        field.threat.step_clips.clear()
    if is_instance_valid(field.interface_player):
        field.interface_player.stop()
        field.interface_player.stream = null
    # Fixed FPS advances simulated time faster than the audio mixer.
    # Advance the main thread and the real-time audio mixer together; a
    # simulation timer alone can expire before Dummy audio releases playbacks.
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
    call_deferred("_finish")

func _finish() -> void:
    _check(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))==0,"Orphan nodes at teardown")
    print("E01_RESULT ",JSON.stringify({"route":route,"scope":route_scope,"passed":failures.is_empty(),"failures":failures,
        "checkpoints":checkpoints,"meters":distance,"max_step":max_step,"resets":resets,"settlement":settlement}))
    print("AF01_E01_",route.to_upper(),": ","PASS" if failures.is_empty() else "FAIL")
    quit(0 if failures.is_empty() else 1)

# Optional rendered receipt. Run with --disable-render-loop and fixed 60 Hz.
var capture_tick := 0
func _capture() -> void:
    capture_tick += 1
    if capture_tick%12!=0:
        return
    RenderingServer.force_draw()
    var path := OS.get_environment("ASHFALL_E02_CAPTURE").path_join("%s-%03d.png" % [route,capture_tick])
    _check(root.get_texture().get_image().save_png(path)==OK,"Could not capture "+path)
