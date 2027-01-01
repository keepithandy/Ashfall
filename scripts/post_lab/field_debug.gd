extends Node
## Session-only tools. The expedition owns its own patrol and ledger.
const Patrol = preload("res://scripts/levels/crossroads_threat.gd")
const Specs = preload("res://scripts/firearms/specs.gd")
const Brain = preload("res://scripts/levels/crossroads_threat_brain.gd")
const DEFAULT_RANGE := 12.
const SPACING := 1.7
const SCENARIO_COUNTS := [0, 5, 10, 20, 40]
var _scenario_count := -1
var _scenario_placed := 0
var _scenario_held := false
var _scenario_previous_frozen := false
var _scenario_patrols: Array[Patrol] = []

var lab
var field
var world
var player: CharacterBody3D
var patrols: Array[Patrol] = []
var frozen := false
var contacts := 0
var selected: Patrol
var _serial := 0
var _original_hour := -1.
var _cycle: float
var speed := 1.
var hud: Label
var _refresh_in := 0.

func setup(owner_lab: CanvasLayer) -> void:
    lab = owner_lab
    field = lab.field
    world = lab.world
    player = field.player
    _cycle = world.sky_cycle_minutes
    process_mode = Node.PROCESS_MODE_PAUSABLE
    set_physics_process(false)
    set_process(false)
    player.noise_made.connect(_noise.bind("landing"))
    world.get_node("EnvironmentalAudio").field_noise.connect(_noise.bind("footstep"))
    field.weapons.discharged.connect(_shot)
    field.weapons.results.practice_hit.connect(_hit)
    player.arrival_reset.connect(clear_patrols)
    hud = Label.new()
    hud.name = "DebugReadout"
    hud.position = Vector2(16,16)
    hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_theme_font_size_override("font_size",15)
    hud.add_theme_color_override("font_color",Color("d3e9dc"))
    var box := StyleBoxFlat.new()
    box.bg_color = Color("111b20df")
    box.set_content_margin_all(10.)
    box.border_width_left = 2
    box.border_color = Color("e6bd82")
    hud.add_theme_stylebox_override("normal",box)
    hud.hide()
    field.ui.add_child(hud)

static func clock_text(hour: float) -> String:
    var t := floori(hour*60.+.0001)%1440
    return "%02d:%02d"%[t/60,t%60]

func set_clock(hour: float) -> String:
    if _original_hour<0.: _original_hour = world.sky_hour
    world.sky_hour = hour
    lab.set_hour(-1.)
    return "Game clock set to "+clock_text(world.sky_hour)

func set_speed(rate: float) -> String:
    speed = rate
    world.sky_cycle_minutes = _cycle/rate if rate>0. else 0.
    lab.panel.sync()
    return "Game clock frozen" if rate==0. else "Clock speed %s×"%str(rate)

func restore_clock() -> String:
    if _original_hour>=0.: world.sky_hour = _original_hour
    _original_hour = -1.
    set_speed(1.)
    lab.set_hour(-1.)
    return "Clock restored to "+clock_text(world.sky_hour)

func heal() -> String:
    # Keep elapsed time, inventory, assignment and spawn point intact.
    field.condition.health = 100.
    field.condition.energy = 100.
    field.condition.hydration = 100.
    player.stamina = 100.
    player.exhausted = false
    field._refresh_hud()
    lab.panel.sync()
    return "Health, energy, water and stamina restored."

func position_text() -> String:
    var p := player.global_position
    return "X %.1f    Y %.1f    Z %.1f    /    %03d°"%[p.x,p.y,p.z,posmod(roundi(-rad_to_deg(player.rotation.y)),360)]

func patrol_text() -> String:
    var active := 0
    var closest := INF
    var state := ""
    for unit in patrols:
        if not unit.active: continue
        active += 1
        var dist := player.global_position.distance_to(unit.global_position)
        if dist<closest:
            closest = dist
            state = Brain.Mode.keys()[unit.brain.mode].capitalize()
    var line := "%d active    %d down    %d hits"%[active,patrols.size()-active,contacts]
    if active>0: line += "    /    %.0f m  %s"%[closest,"Held" if frozen else state]
    return line

func status() -> String:
    return "%s   /   %d FPS   /   HP %d   STA %d\n%s\n%s"%[clock_text(world.sky_hour),Engine.get_frames_per_second(),field.condition.health,player.stamina,position_text(),patrol_text()]

func toggle_hud() -> String:
    set_process(not is_processing())
    _refresh_in = 0.
    hud.visible = is_processing()
    if hud.visible: hud.text = status()
    return "Field readout on" if is_processing() else "Field readout off"

func _process(delta: float) -> void:
    hud.visible = field.open_view.is_empty()
    _refresh_in -= delta
    if hud.visible and _refresh_in<=0.:
        hud.text = status()
        _refresh_in = .2

# Use physical ground and a standing capsule. Ignore the other test actors
# for sight lines only, so several rows can be arranged while paused.
func _spot(at: Vector3, space: PhysicsDirectSpaceState3D, sight: PhysicsRayQueryParameters3D, body: PhysicsShapeQueryParameters3D) -> Vector3:
    if not field.threat._in_bounds(at): return Vector3.INF
    at.y = world.land.surface_height_at(at.x,at.z)
    var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*1.1,at-Vector3.UP*1.1,1))
    if floor_hit.is_empty() or floor_hit.normal.y<.8: return Vector3.INF
    var point: Vector3 = floor_hit.position+Vector3.UP*.07
    if absf(point.y-at.y)>.7: return Vector3.INF
    for unit in patrols:
        if unit.global_position.distance_squared_to(point)<1.44: return Vector3.INF
    body.transform = Transform3D(Basis.IDENTITY,point+Vector3.UP*.97)
    if not space.intersect_shape(body,1).is_empty(): return Vector3.INF
    sight.to = point+Vector3.UP*1.25
    if not space.intersect_ray(sight).is_empty(): return Vector3.INF
    return point

func spawn(count: int, distance := DEFAULT_RANGE) -> String:
    if not field.threat._in_bounds(player.global_position):
        return "Leave the protected area and face an open street."
    var forward: Vector3 = -field.camera.global_basis.z
    forward.y = 0.
    forward = forward.normalized()
    var right := forward.cross(Vector3.UP)
    var space := player.get_world_3d().direct_space_state
    var capsule := CapsuleShape3D.new()
    capsule.radius = .35
    capsule.height = 1.94
    var body := PhysicsShapeQueryParameters3D.new()
    body.shape = capsule
    body.collision_mask = 3
    var skip: Array[RID] = [player.get_rid()]
    for unit in patrols: skip.append(unit.get_rid())
    var sight := PhysicsRayQueryParameters3D.create(field.camera.global_position,player.global_position,1,skip)
    var placed := 0
    # Fill the view from the center out. Work scales with the available
    # ground, even when a command asks for more than can fit in this view.
    for row in 15:
        var depth := distance+ceilf(row*.5)*SPACING*(1. if row%2 else -1.)
        if depth<4.: continue
        var width := floori(depth*.52/SPACING)
        for col in 2*width+1:
            var side := ceilf(col*.5)*SPACING*(1. if col%2 else -1.)
            var spot := _spot(player.global_position+forward*depth+right*side,space,sight,body)
            if not spot.is_finite(): continue
            var unit: Patrol = field.threat.get_script().new()
            unit.land = field.threat.land
            # Verbove routes use the same read-only street graph for all actors.
            if field.verbove and not patrols.is_empty(): unit.graph = patrols.front().graph
            _serial += 1
            unit.name = "TestPatrol_%03d"%_serial
            unit.add_to_group(&"debug_patrol")
            field.add_child(unit)
            unit.start_patrol(_serial)
            unit.global_position = spot
            unit.rotation.y = atan2(spot.x-player.global_position.x,spot.z-player.global_position.z)
            unit.brain.reset(spot)
            unit._nearest_patrol()
            patrols.append(unit)
            skip.append(unit.get_rid())
            sight.exclude = skip
            placed += 1
            if placed>=count: break
        if placed>=count: break
    if placed==0: return "No clear ground ahead. Turn or move into the open."
    set_physics_process(true)
    lab.shot(0)
    var result := "Spawned %d    /    %d test patrols"%[placed,patrols.size()]
    if placed<count: result += "    /    Move for more room."
    return result

## Configure a practice setup at the player's current position and heading.
func prepare_scenario(count: int, held: bool, distance: float) -> String:
    if count not in SCENARIO_COUNTS or distance not in [8.0, 12.0, 20.0]:
        return "Unknown scenario preset."
    if _scenario_count >= 0:
        return "Clear the current scenario before staging another."
    if not patrols.is_empty():
        return "Clear existing practice patrols before staging a scenario."
    if count > 0 and not field.threat._in_bounds(player.global_position):
        return "Leave the protected area and face open ground."
    var placement := spawn(count, distance) if count > 0 else "Baseline staged."
    if count > 0 and patrols.is_empty():
        return placement
    _scenario_count = count
    _scenario_placed = patrols.size()
    _scenario_held = held
    _scenario_previous_frozen = frozen
    _scenario_patrols.assign(patrols)
    if count > 0 and frozen != held:
        freeze_patrols()
    return placement

func scenario_status() -> String:
    if _scenario_count < 0:
        return "No scenario staged"
    if _scenario_count == 0:
        return "Baseline · %d practice patrols present" % patrols.size()
    var state := "Held" if frozen else "Active"
    var changed := " · Mode changed" if frozen != _scenario_held else ""
    return "%d requested · %d placed · %d remaining · %s%s" % [
        _scenario_count, _scenario_placed, _scenario_patrols.size(), state, changed]

func clear_scenario() -> String:
    if _scenario_count < 0:
        return "No scenario staged."
    for unit in _scenario_patrols.duplicate():
        remove(unit)
    var restore_mode := _scenario_placed > 0 and patrols.is_empty() and frozen != _scenario_previous_frozen
    _reset_scenario()
    if restore_mode:
        freeze_patrols()
    return "Scenario cleared."

func _reset_scenario() -> void:
    _scenario_count = -1
    _scenario_placed = 0
    _scenario_patrols.clear()

func freeze_patrols() -> String:
    frozen = not frozen
    if frozen:
        for unit in patrols: unit.silence_audio()
    lab.panel.sync()
    return "Test AI frozen" if frozen else "Test AI running"

func _physics_process(delta: float) -> void:
    if not field.field_time_active(): return
    for unit in patrols:
        if unit.downed:
            unit.advance_fall(delta)
        elif not frozen and unit.tick(delta,player)>0.:
            # Count practice contacts without putting expedition supplies at risk.
            contacts += 1

func _noise(at: Vector3, radius: float, kind: String) -> void:
    if frozen or patrols.is_empty() or not field.field_time_active(): return
    var reach: float = field._dread_noise_radius(radius,kind)
    for unit in patrols:
        if unit.active: unit.hear(at,reach,player,kind,unit.last_noise_event+1,"player")

func _shot(slot: int, _impacts: int) -> void:
    _noise(player.global_position,Specs.REPORT_RADII[slot],"gunshot")

func _hit(target: CharacterBody3D, slot: int, impacts: int) -> void:
    if target in patrols:
        target.receive_hit(impacts*Specs.HIT_POINTS[slot])
        field.weapons.hud.hit(target.downed)

func pick(at: Vector2) -> String:
    var camera: Camera3D = lab.preview.camera
    var start := camera.project_ray_origin(at)
    var ray := PhysicsRayQueryParameters3D.create(start,start+camera.project_ray_normal(at)*180.,1,[player.get_rid()])
    var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
    var direct := hit.get("collider") as Patrol
    selected = direct if direct!=null and direct in patrols else null
    # Physics remains paused while commands run. A new capsule can be
    # visible before the first physics tick registers it for ray queries.
    var end: Vector3 = hit.get("position",ray.to)
    var nearest := start.distance_squared_to(end)
    for unit in patrols:
        if not unit.active or unit==selected: continue
        var base := unit.global_position
        var pair := Geometry3D.get_closest_points_between_segments(start,end,base+Vector3.UP*.29,base+Vector3.UP*1.65)
        var dist := start.distance_squared_to(pair[0])
        if dist<nearest and pair[0].distance_squared_to(pair[1])<=.35*.35:
            selected = unit
            nearest = dist
    return selection()

func selection() -> String:
    if selected==null: return ""
    var mode: String = "Down" if selected.downed else Brain.Mode.keys()[selected.brain.mode].capitalize()
    return "%s    /    %s    /    %d HP    /    %.1f m"%[selected.name,mode,selected.health,player.global_position.distance_to(selected.global_position)]

func remove(unit: Patrol) -> void:
    if selected==unit: selected = null
    patrols.erase(unit)
    _scenario_patrols.erase(unit)
    unit.stop_patrol()
    unit.queue_free()
    set_physics_process(not patrols.is_empty())

func clear_patrols() -> String:
    _reset_scenario()
    for unit in patrols.duplicate(): remove(unit)
    contacts = 0
    frozen = false
    return "Test patrols cleared."

func reset() -> String:
    clear_patrols()
    if is_processing(): toggle_hud()
    restore_clock()
    return "Clock, field readout and test patrols reset."
