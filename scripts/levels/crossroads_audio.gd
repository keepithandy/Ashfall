extends Node3D
## Recorded ambience and distance-based footsteps. Missing optional files remain silent.
const PROFILE = preload("res://scripts/terrain/crossroads_profile.gd")
const PREFIX := "res://assets/audio/recordings/"
var land = PROFILE.new()
var player: CharacterBody3D
var houses: Node
var forest: AudioStreamPlayer
var wind: AudioStreamPlayer
var room: AudioStreamPlayer
var foot: AudioStreamPlayer3D
var step_sets: Dictionary = {}
var rng := RandomNumberGenerator.new()
var last_position := Vector3.ZERO
var travel := 0.0
var current_surface := "soil"
var inside := false
var loaded_clips := 0
var last_step := -1

func _ready() -> void:
    player = get_node("../Player") as CharacterBody3D
    houses = get_node("../Houses")
    rng.seed = 120112
    forest = _bed("forest.ogg")
    wind = _bed("wind.ogg")
    room = _bed("indoor.ogg")
    foot = AudioStreamPlayer3D.new()
    foot.name = "PlayerFootsteps"
    foot.unit_size = 1.5
    foot.max_distance = 12.0
    foot.position = Vector3(0,-0.65,0)
    player.get_node("Head").add_child(foot)
    step_sets["soil"] = _steps(["SandL1.ogg","SandR1.ogg","SandL2.ogg","SandR2.ogg"])
    step_sets["stone"] = _steps(["StoneL1.ogg","StoneR1.ogg","StoneL2.ogg","StoneR2.ogg"])
    last_position = player.global_position

func _clip(file: String, loop: bool) -> AudioStreamOggVorbis:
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
    bed.name = file.get_basename()
    bed.stream = _clip(file,true)
    bed.volume_db = -55.0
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

func _location(p: Vector3) -> void:
    inside = false
    for site in PROFILE.HOMES:
        var home := houses.get_node_or_null(str(site["name"])) as Node3D
        if home == null:
            continue
        var local := home.to_local(p)
        var size: Vector2 = land.house_dimensions(str(site["kind"]))
        if absf(local.x)<size.x*0.5-0.23 and absf(local.z)<size.y*0.5-0.23 and local.y<3.0:
            inside = true
            break
    current_surface = "stone" if inside or absf(p.x-land.main_road_x(p.z))<PROFILE.MAIN_WIDTH*0.5 else "soil"

func _physics_process(delta: float) -> void:
    if player == null:
        return
    var p := player.global_position
    _location(p)
    var woodland := smoothstep(15.0,95.0,absf(p.x))
    forest.volume_db = move_toward(forest.volume_db,-47.0 if inside else lerpf(-30.0,-19.0,woodland),delta*18.0)
    wind.volume_db = move_toward(wind.volume_db,-43.0 if inside else lerpf(-21.0,-28.0,woodland),delta*18.0)
    room.volume_db = move_toward(room.volume_db,-31.0 if inside else -55.0,delta*18.0)
    var distance := Vector2(p.x-last_position.x,p.z-last_position.z).length()
    last_position = p
    if distance > 2.0:
        travel = 0.0
        return
    if not player.is_on_floor() or distance < 0.002:
        return
    travel += distance
    var crouched: bool = player.get("crouched")
    var sprinting: bool = player.get("sprinting")
    var stride := 0.64 if crouched else (1.22 if sprinting else 0.91)
    if travel < stride:
        return
    travel = fmod(travel,stride)
    var clips: Array = step_sets.get(current_surface,[])
    if clips.is_empty():
        return
    var index := rng.randi_range(0,clips.size()-1)
    if index==last_step and clips.size()>1:
        index=(index+1)%clips.size()
    last_step=index
    foot.stream=clips[index]
    foot.pitch_scale=rng.randf_range(0.94,1.06)
    foot.volume_db=(-15.0 if crouched else (-4.0 if sprinting else -8.0))+rng.randf_range(-2.0,0.0)
    foot.play()
