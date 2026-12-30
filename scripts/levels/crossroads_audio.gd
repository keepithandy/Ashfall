extends Node3D
const PRODUCTION_MIX = preload("res://scripts/levels/production_audio_mix.gd")
const ACOUSTICS = preload("res://scripts/levels/field_acoustics.gd")
var acoustic_blend := 0.0
const PLAYER_MIX = preload("res://scripts/levels/player_foley_mix.gd")
const PRESENCE = preload("res://scripts/levels/player_physical_foley.gd")
var presence: PRESENCE
## Shipped ambience and material contacts; optional review recordings take precedence.
signal field_noise(at: Vector3, radius: float)
const BASELINE = preload("res://scripts/levels/crossroads_baseline_audio.gd")
const THREAT_BRAIN = preload("res://scripts/levels/crossroads_threat_brain.gd")
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const C07_FOUNDATION = preload("res://scripts/levels/c07/foundation.gd")
const C07_INTERIOR := Rect2(0.0,0.0,7.0,8.15)
const C07_KITCHEN := Rect2(4.12,0.0,2.88,3.01)
const C07_WASH := Rect2(5.49,3.13,1.51,2.65)
const C07_FRONT_SILL := Rect2(5.03,8.15,1.76,0.25)
const C07_REAR_SILL := Rect2(4.28,-0.25,1.76,0.25)
const PREFIX := "res://assets/audio/recordings/"
const SHIPPED_BEDS := {
    "forest.ogg": preload("res://assets/audio/station/forest_air.ogg"),
    "wind.ogg": preload("res://assets/audio/field_foley/wind_bed.ogg"),
    "indoor.ogg": preload("res://assets/audio/field_foley/room_bed.ogg")
}

# Shipping recordings are explicit dependencies, independent of the optional pack.
const FIELD_FOLEY := {
    "grass": [preload("res://assets/audio/field_foley/grass_1.ogg"), preload("res://assets/audio/field_foley/grass_2.ogg"), preload("res://assets/audio/field_foley/grass_3.ogg"), preload("res://assets/audio/field_foley/grass_4.ogg")],
    "gravel": [preload("res://assets/audio/field_foley/gravel_1.ogg"), preload("res://assets/audio/field_foley/gravel_2.ogg"), preload("res://assets/audio/field_foley/gravel_3.ogg"), preload("res://assets/audio/field_foley/gravel_4.ogg")],
    "wood": [preload("res://assets/audio/field_foley/wood_1.ogg"), preload("res://assets/audio/field_foley/wood_2.ogg"), preload("res://assets/audio/field_foley/wood_3.ogg"), preload("res://assets/audio/field_foley/wood_4.ogg")],
    "metal": [preload("res://assets/audio/field_foley/metal_1.ogg"), preload("res://assets/audio/field_foley/metal_2.ogg"), preload("res://assets/audio/field_foley/metal_3.ogg"), preload("res://assets/audio/field_foley/metal_4.ogg")],
    "concrete": [preload("res://assets/audio/field_foley/concrete_1.ogg"), preload("res://assets/audio/field_foley/concrete_2.ogg"), preload("res://assets/audio/field_foley/concrete_3.ogg"), preload("res://assets/audio/field_foley/concrete_4.ogg")],
    "shallow_water": [preload("res://assets/audio/field_foley/shallow_water_1.ogg"), preload("res://assets/audio/field_foley/shallow_water_2.ogg"), preload("res://assets/audio/field_foley/shallow_water_3.ogg"), preload("res://assets/audio/field_foley/shallow_water_4.ogg")]
}
const NIGHT_AUDIO = preload("res://scripts/levels/crossroads_night_audio.gd")
const SAFETY = preload("res://scripts/levels/crossroads_safehouse_contrast.gd")
const CREEK_AUDIO = preload("res://scripts/levels/crossroads_creek_audio.gd")
var land = PROFILE.new()
var verbove := false
var player: CharacterBody3D
var houses: Node
var forest: AudioStreamPlayer
var wind: AudioStreamPlayer
var room: AudioStreamPlayer
var foot: AudioStreamPlayer3D
var step_sets: Dictionary = {}
# Keep the source banks intact. Only the local player's boot playback uses
# the rounded concrete attack, never another emitter borrowing a recording.
var _softened: Dictionary[AudioStream,AudioStream] = {}
var rng := RandomNumberGenerator.new()
var last_position := Vector3.ZERO
var travel := 0.0
var _last_contact := 0
var _landing_quiet := 0.0
var current_surface := "soil"
var recorded_surface := ""
var surface_counts: Dictionary = {}
var inside := false
var loaded_clips := 0
var next_foot := 0
var last_step_by_group: Dictionary = {}
var played_steps := 0
var indoor_transitions := 0
const WOODLAND = preload("res://scripts/environment/woodland/woodland_audio.gd")
const FALLING_LEAVES = preload("res://scripts/environment/woodland/falling_leaves.gd")
var woodland_audio: WOODLAND
var falling_leaves: FALLING_LEAVES
var night_audio: NIGHT_AUDIO
var creek_audio: CREEK_AUDIO

func _ready() -> void:
    verbove=get_parent().has_method("verbove_arrival")
    if verbove: land=get_parent().land
    player = get_node("../Player") as CharacterBody3D
    houses = get_node("../Houses")
    rng.seed = 120112
    forest = _bed("forest.ogg")
    wind = _bed("wind.ogg")
    room = _bed("indoor.ogg")
    night_audio = NIGHT_AUDIO.new()
    night_audio.name = "NightWorldSounds"
    add_child(night_audio)
    creek_audio = CREEK_AUDIO.new()
    if verbove: creek_audio.land=land
    creek_audio.name = "WesternCreekAmbience"
    add_child(creek_audio)
    creek_audio.install()
    foot = AudioStreamPlayer3D.new()
    foot.name = "PlayerFootsteps"
    foot.unit_size = 1.5
    foot.max_distance = 12.0
    foot.position = Vector3(0,0.12,0)
    foot.bus = PLAYER_MIX.install_bus()
    player.add_child(foot)
    presence = PRESENCE.new()
    presence.name = "PlayerPhysicalFoley"
    add_child(presence)
    player.connect("landed",_on_player_landed)
    player.connect("arrival_reset",_reset_player_presence)
    step_sets["soil_L"] = _steps(["SandL1.ogg","SandL2.ogg"])
    step_sets["soil_R"] = _steps(["SandR1.ogg","SandR2.ogg"])
    step_sets["stone_L"] = _steps(["StoneL1.ogg","StoneL2.ogg"])
    step_sets["stone_R"] = _steps(["StoneR1.ogg","StoneR2.ogg"])
    # Optional real recordings may be installed independently of the review pack.
    for surface in ["grass","gravel","asphalt","wood","concrete","metal","wet_soil","shallow_water"]:
        for side in ["L","R"]:
            var group := str(surface)+"_"+str(side)
            step_sets[group] = _steps([group+"1.ogg",group+"2.ogg"])
    # Optional named recordings can override shipped recordings; generic
    # optional contacts never override a more specific shipped material.
    for surface in FIELD_FOLEY:
        var bank: Array = FIELD_FOLEY[surface]
        for side in ["L","R"]:
            var group := str(surface)+"_"+str(side)
            if step_sets[group].is_empty():
                var offset := 0 if side=="L" else 2
                step_sets[group] = [bank[offset],bank[offset+1]]
                if surface=="concrete":
                    for clip: AudioStream in step_sets[group]:
                        _softened[clip] = preload("res://scripts/levels/stride_feedback.gd").soften_boot(clip)
    # Fill remaining missing materials with original contact when needed.
    for surface in BASELINE.SURFACES:
        for side in ["L","R"]:
            var group := str(surface)+"_"+str(side)
            var generic := ("soil" if surface in ["grass","wet_soil","shallow_water"] else "stone")+"_"+str(side)
            if step_sets[group].is_empty() and step_sets[generic].is_empty():
                var variant := 0 if side=="L" else 2
                step_sets[group] = [BASELINE.make_surface_step(surface,variant),BASELINE.make_surface_step(surface,variant+1)]
    for material in ["soil","stone"]:
        for side in ["L","R"]:
            var key := str(material)+"_"+str(side)
            if step_sets[key].is_empty():
                step_sets[key] = [BASELINE.make_step(material=="stone",0),BASELINE.make_step(material=="stone",1)]
    last_position = player.global_position

func _clip(file: String, loop: bool) -> AudioStreamOggVorbis:
    if OS.get_environment("ASHFALL_AUDIO_NO_PACK")=="1":
        return null
    var path := PREFIX + file
    if not ResourceLoader.exists(path):
        return null
    var stream := ResourceLoader.load(path) as AudioStreamOggVorbis
    if stream == null:
        push_error("Invalid audio stream: "+file)
        return null
    stream = stream.duplicate() as AudioStreamOggVorbis
    stream.loop = loop
    loaded_clips += 1
    return stream

func _bed(file: String) -> AudioStreamPlayer:
    var bed := AudioStreamPlayer.new()
    bed.bus = PRODUCTION_MIX.route(PRODUCTION_MIX.WORLD)
    bed.name = file.get_basename()
    # The optional forest recording also contains the bells. Use the split
    # ambience for both installs and play the ringing only at the station.
    if file!="forest.ogg":
        bed.stream = _clip(file,true)
    if bed.stream==null:
        var shipped := SHIPPED_BEDS.get(file) as AudioStreamOggVorbis
        if shipped!=null:
            var loop := shipped.duplicate() as AudioStreamOggVorbis
            loop.loop = true
            bed.stream = loop
    bed.volume_db = -60.0
    add_child(bed)
    if bed.stream != null:
        bed.play()
    return bed

func _steps(files: Array) -> Array:
    var result: Array = []
    for file in files:
        var stream := _clip(str(file),false)
        if stream != null:
            result.append(stream)
    return result

# C07's origin is the rear-left inside corner at finished floor height.
# Keep material changes separate from crossing the room boundary.
static func _c07_floor(at: Vector3) -> String:
    var point := Vector2(at.x,at.z)
    if at.y < -0.20 or at.y >= 2.60 or not C07_INTERIOR.has_point(point):
        return ""
    # The hard contact bank covers linoleum and ceramic tile.
    return "concrete" if C07_KITCHEN.has_point(point) or C07_WASH.has_point(point) else "wood"

static func _c07_exterior(at: Vector3) -> String:
    # Both timber sills, the two landings and all four risers are outdoors.
    if at.y < -0.55 or at.y > 0.60 or at.z < -4.32 or at.z > 13.40:
        return ""
    var point := Vector2(at.x,at.z)
    if C07_FRONT_SILL.has_point(point) or C07_REAR_SILL.has_point(point):
        return "wood"
    for pad: Rect2 in C07_FOUNDATION.PAVING:
        if pad.has_point(point):
            return "concrete"
    # The two gravel joins narrow to the 1.32 m walk at the terrain end.
    if at.z>=12.50 and absf(at.x-3.50)<=0.66+0.49*(13.40-at.z)/0.90:
        return "gravel"
    if at.z<=-3.66 and absf(at.x-2.87)<=0.66+0.09*(at.z+4.32)/0.66:
        return "gravel"
    return ""

# Actor contacts must not change the player's indoor state, reverb or counters.
func surface_at(p: Vector3) -> String:
    if is_instance_valid(houses):
        var pilot := houses.get_node_or_null("C07") as Node3D
        if pilot != null:
            var local := pilot.to_local(p)
            var surface := _c07_floor(local)
            if surface.is_empty():
                surface = _c07_exterior(local)
            if not surface.is_empty():
                return surface
        for home: Node3D in houses.get_children():
            if home.is_in_group(&"af06_ruin"):
                var contact: String = home.surface_at(home.to_local(p))
                if not contact.is_empty():
                    return contact
    var surface_name := _outbuilding_surface(p)
    return surface_name if not surface_name.is_empty() else outdoor_surface(Vector2(p.x,p.z))

func _outbuilding_surface(p: Vector3) -> String:
    for path in ["../VillageDestinations","../FieldBuildings"]:
        var group := get_node_or_null(path)
        if group == null: continue
        for child in group.get_children():
            var building := child as Node3D
            if building == null or building.global_position.distance_squared_to(p)>484.0 or not building.has_meta("interior_size"):
                continue
            var extent: Vector2 = building.get_meta("interior_size")*0.5
            var point := building.to_local(p)
            if absf(point.x)<extent.x-0.23 and absf(point.z)<extent.y-0.23 and point.y>=-0.15 and point.y<3.2:
                return str(building.get_meta("floor_sound","concrete"))
    return ""

func _location(p: Vector3) -> void:
    var was_inside := inside
    inside = false
    var interior_surface := "wood"
    var exterior_surface := ""
    for site in (land.HOMES if verbove else PROFILE.HOMES):
        var home := houses.get_node_or_null(str(site["name"])) as Node3D
        if home == null:
            continue
        var local := home.to_local(p)
        if site.get("plot_id","")=="C07":
            var pilot_floor := _c07_floor(local)
            if not pilot_floor.is_empty():
                inside = true
                interior_surface = pilot_floor
                break
            exterior_surface = _c07_exterior(local)
            continue
        if home.is_in_group(&"af06_ruin"):
            var contact: String = home.surface_at(local)
            if not contact.is_empty():
                inside = home.has_roof(local)
                interior_surface = contact
                exterior_surface = contact
                break
            continue
        # Metadata is authoritative; evaluate profile fallbacks only when absent.
        var size: Vector2
        if home.has_meta("interior_size"):
            size = home.get_meta("interior_size")
        else:
            size = land.house_dimensions(str(site["kind"]))
        var floor_y: float
        if home.has_meta("interior_floor_y"):
            floor_y = float(home.get_meta("interior_floor_y"))
        else:
            var kind := str(site["kind"])
            floor_y = 0.01 if kind=="blue_sill" or kind=="lane_brick" else 0.16
        if absf(local.x)<size.x*0.5-0.23 and absf(local.z)<size.y*0.5-0.23 and local.y>=floor_y-0.20 and local.y<3.0:
            inside = true
            # The benchmark has a dedicated tiled bathroom.
            if str(site["name"])=="SouthWhiteYard" and local.x>2.78 and local.x<4.32 and local.z>-3.0 and local.z< -1.10:
                interior_surface = "concrete"
            elif home.has_meta("tiled_room_rect"):
                var tile: Rect2 = home.get_meta("tiled_room_rect")
                if tile.has_point(Vector2(local.x,local.z)):
                    interior_surface = "concrete"
            break
    if not inside:
        var surface_name := _outbuilding_surface(p)
        if not surface_name.is_empty():
            inside = true
            interior_surface = surface_name
    if not inside:
        var sheds := get_node_or_null("../EverydayWorld")
        if sheds!=null:
            for child in sheds.get_children():
                var building := child as Node3D
                if building==null or not building.has_meta("interior_size"):
                    continue
                var point := building.to_local(p)
                var size: Vector2 = building.get_meta("interior_size")
                if absf(point.x)<size.x*0.5-0.15 and absf(point.z)<size.y*0.5-0.15 and point.y>=-0.12 and point.y<2.1:
                    inside = true
                    break
    if not inside:
        var safehouse := get_node_or_null("../FieldExpedition/ExpeditionProps/SouthRoadSafehouse") as Node3D
        if safehouse!=null:
            var local := safehouse.to_local(p)
            var size: Vector2 = safehouse.get_meta("interior_size")
            inside = absf(local.x)<size.x*0.5-0.15 and absf(local.z)<size.y*0.5-0.15 and local.y>=-0.12 and local.y<2.5
            if inside:
                interior_surface = "concrete"
    if inside != was_inside:
        indoor_transitions += 1
    current_surface = interior_surface if inside else exterior_surface
    if current_surface.is_empty():
        current_surface = outdoor_surface(Vector2(p.x,p.z))

# Logical route classification. Road shoulders, property paths and ground
# are estimates until physical material tags are authored across the map.
func outdoor_surface(point: Vector2) -> String:
    if verbove: return land.outdoor_surface(point)
    if land.creek_bridge(point):
        return "wood"
    if land.farm_crossing_deck(point):
        return "concrete"
    if land.creek_walk(point) or land.terrace_access_reserved(point):
        return "gravel"
    var road_distance: float = land.distance_to_line(point,PROFILE.MAIN_ROAD)
    if point.x>=2.8 and point.x<=7.15 and absf(point.y-PROFILE.POLICE_STATION_CENTER.y)<1.10:
        return "concrete"
    if road_distance<PROFILE.MAIN_WIDTH*0.5:
        return "asphalt"
    if land.junction_crossing_weight(point)>0.5 or land.district_lane_reserved(point) or land.district_walk_reserved(point):
        return "gravel"
    if land.paved_frontage(point):
        return "concrete"
    if land.gravel_frontage(point) or land.residential_approach_reserved(point) or land.plot_reserved(point):
        return "gravel"
    if point.y>=-185.0 and point.y<=195.0 and absf(road_distance-4.65)<0.5:
        return "concrete"
    if road_distance<PROFILE.MAIN_WIDTH*0.5+1.15 or land.distance_to_line(point,PROFILE.WEST_CART_TRACK)<PROFILE.TRACK_WIDTH*0.5 or land.distance_to_line(point,PROFILE.EAST_FARM_LANE)<PROFILE.TRACK_WIDTH*0.5:
        return "gravel"
    if land.farm_access_reserved(point) or land.farm_service_reserved(point) or land.farm_turnout_reserved(point):
        return "gravel"
    var creek_kind: String = land.creek_surface_kind(point)
    if not creek_kind.is_empty():
        return creek_kind
    if land.cultivated_soil(point):
        return "soil"
    return "grass"

func _recording_group(surface: String,side: String) -> String:
    var primary := surface+"_"+side
    if not (step_sets.get(primary,[]) as Array).is_empty():
        return primary
    # Retain generic recorded fallback where the optional pack supplies it.
    # Original no-pack material contacts are selected by the primary group.
    var fallback := "soil" if surface in ["grass","soil","wet_soil","shallow_water"] else "stone"
    return fallback+"_"+side

func begin_dread_run(seed_value: int) -> void:
    if is_instance_valid(night_audio):
        night_audio.begin_run(seed_value)

func _advance_night_audio(delta: float,listener: Vector3) -> void:
    # Resolve surviving props only after deferred construction. The expedition
    # owns phase eligibility; normal ambient beds and player foley are unchanged.
    var level := get_parent()
    if not night_audio.installed and bool(level.get_meta("construction_ready",false)):
        night_audio.install(level.get_node_or_null("EverydayWorld"))
    var field := level.get_node_or_null("FieldExpedition")
    var field_control := is_instance_valid(field) and field.has_method("dread_ambience_active") and bool(field.call("dread_ambience_active"))
    # Observe only actual D06 playback, never count a denied opportunity.
    var before := night_audio.events_played
    var opportunity := false
    if is_instance_valid(field) and field.has_method("dread_opportunity"):
        opportunity = bool(field.call("dread_opportunity",delta,listener,inside))
    var sustaining := is_instance_valid(field) and field.has_method("dread_cue_can_finish") and bool(field.call("dread_cue_can_finish",listener,inside)) and is_instance_valid(night_audio.active_voice)
    night_audio.advance(delta,listener,inside,field_control and (opportunity or sustaining))
    if night_audio.events_played>before:
        field.call("dread_cue_played")

func _physics_process(delta: float) -> void:
    if player == null:
        return
    var p := player.global_position
    _location(p)
    acoustic_blend = ACOUSTICS.blend(acoustic_blend,1.0 if inside else 0.0,delta)
    PLAYER_MIX.set_indoor(acoustic_blend)
    _advance_night_audio(delta,p)
    creek_audio.advance(delta,p,inside)
    var woodland := smoothstep(15.0,95.0,absf(p.x))
    # Conservative candidate levels leave room for directional footsteps.
    # Forest density and exposure determine the balance, not threat state.
    forest.volume_db = move_toward(forest.volume_db,-60.0 if inside else lerpf(-44.0,-29.0,woodland),delta*12.0)
    var calm: bool = (inside and land.refuge(p)) if verbove else SAFETY.calm_room(p,inside)
    wind.volume_db = move_toward(wind.volume_db,-60.0 if calm else (-53.0 if inside else lerpf(-29.0,-38.0,woodland)),delta*12.0)
    room.volume_db = move_toward(room.volume_db,-40.0 if calm else (-35.0 if inside else -60.0),delta*12.0)
    if is_instance_valid(woodland_audio):
        woodland_audio.advance(delta,p,inside)
    if is_instance_valid(falling_leaves):
        falling_leaves.advance(delta,p,inside)
    var distance := Vector2(p.x-last_position.x,p.z-last_position.z).length()
    var vertical := absf(p.y-last_position.y)
    last_position = p
    var enabled := bool(player.call("field_input_active"))
    var contact := floori(float(player.get("gait_phase"))) if "gait_phase" in player else -1
    var stepped := contact > _last_contact
    _last_contact = contact
    _landing_quiet = maxf(0.0,_landing_quiet-delta)
    if distance > 2.0 or vertical > 1.0:
        presence.reset()
        travel = 0.0
        foot.stop()
        next_foot = 0
        return
    presence.advance(delta,p,float(player.get("stamina")),player.is_on_floor() and distance>=0.002,enabled)
    if not player.is_on_floor() or distance < 0.002:
        return
    travel += distance
    var crouched: bool = player.get("crouched")
    var sprinting: bool = player.get("sprinting")
    var stride := 0.64 if crouched else (1.22 if sprinting else 0.91)
    # Hearing remains distance-based even if sound is muted. Audible boots
    # follow the interpolated gait, without playing a second set of lab steps.
    var stimulus := travel >= stride
    if stimulus:
        travel = fmod(travel,stride)
        field_noise.emit(p,THREAT_BRAIN.hearing_radius(crouched,sprinting,inside))
    if not (stepped if contact>=0 else stimulus) or _landing_quiet>0.0:
        return
    var group := _recording_group(current_surface,"L" if next_foot==0 else "R")
    var clips: Array = step_sets.get(group,[])
    if clips.is_empty():
        group = _recording_group(current_surface,"R" if next_foot==0 else "L")
        clips = step_sets.get(group,[])
    if clips.is_empty():
        return
    var index := rng.randi_range(0,clips.size()-1)
    if index==int(last_step_by_group.get(group,-1)) and clips.size()>1:
        index=(index+1)%clips.size()
    last_step_by_group[group]=index
    next_foot=1-next_foot
    foot.stream = _softened.get(clips[index],clips[index])
    recorded_surface = group.get_slice("_",0)
    surface_counts[current_surface] = int(surface_counts.get(current_surface,0))+1
    foot.pitch_scale = PLAYER_MIX.step_pitch(crouched,sprinting,rng.randf_range(0.98,1.02))
    foot.volume_db = PLAYER_MIX.step_db(recorded_surface,crouched,sprinting,rng.randf_range(-1.0,0.0))
    if contact>=0:
        foot.volume_db -= 5.5
    foot.play()
    played_steps += 1
    if enabled:
        presence.on_step(p,crouched,sprinting,float(player.call("_burden")))

func _reset_player_presence() -> void:
    _last_contact = 0
    _landing_quiet = 0.0
    travel = 0.0
    if is_instance_valid(presence):
        presence.reset()

func _on_player_landed(impact: float) -> void:
    if not is_instance_valid(presence) or not bool(player.call("field_input_active")):
        return
    _landing_quiet = 0.12
    _location(player.global_position)
    var group := _recording_group(current_surface,"L" if next_foot==0 else "R")
    var contacts: Array = step_sets.get(group,[])
    if not contacts.is_empty():
        presence.on_land(player.global_position,impact,bool(player.get("crouched")),_softened.get(contacts[0],contacts[0]) as AudioStream,true)

func install_woodland(pines: Array[Vector3],broadleaf: Array[Vector3]) -> void:
    if is_instance_valid(woodland_audio):
        return
    woodland_audio = WOODLAND.new()
    woodland_audio.name = "LivingWoodlandAudio"
    add_child(woodland_audio)
    woodland_audio.install(pines,broadleaf)
    falling_leaves = FALLING_LEAVES.new()
    falling_leaves.name = "FallingLeaves"
    add_child(falling_leaves)
    falling_leaves.install(broadleaf)

func shutdown_audio() -> void:
    # Stop actual Ogg playbacks and drop stream references before tree teardown.
    # Called explicitly by quit/acceptance while audio server is still alive.
    set_physics_process(false)
    acoustic_blend = 0.0
    PLAYER_MIX.set_indoor(0.0)
    for bed in [forest,wind,room]:
        if is_instance_valid(bed):
            bed.stop()
            bed.stream = null
    if is_instance_valid(foot):
        foot.stop()
        foot.stream = null
    if is_instance_valid(woodland_audio):
        woodland_audio.shutdown()
    if is_instance_valid(night_audio):
        night_audio.shutdown()
    if is_instance_valid(creek_audio):
        creek_audio.shutdown()
    if is_instance_valid(presence):
        presence.shutdown()
    step_sets.clear()
    _softened.clear()
    last_step_by_group.clear()
