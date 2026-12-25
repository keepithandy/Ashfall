@tool
extends Node3D
## One reusable rectangle. Runtime residency follows the camera, not map area.
## Local metres, world-aligned unit basis only; move the node to position it.
const GEOMETRY = preload("res://scripts/environment/grass/grass_geometry.gd")
const SAMPLER = preload("res://scripts/environment/grass/grass_surface.gd")
const DISTURBANCE = preload("res://scripts/environment/grass/grass_disturbance.gd")
const MAX_RESIDENT := 256
# Bound hidden chunks awaiting renderer-resource release. Streaming pauses
# rather than allowing a long movement path to accumulate retired meshes.
const MAX_RETIRED_CHUNKS := 8
const STREAM_BATCH_LARGE := 2048
const STREAM_BATCH_SMALL := 1024
const STREAM_SLOW_STREAK := 2
const STREAM_FAST_STREAK := 64
@export_enum("Flat local","Crossroads terrain") var terrain_mode: int = 1
@export_enum("Short","Meadow","Overgrown","Woodland") var style: int = 1
@export_range(4.0,1500.0,1.0) var width: float = 360.0
@export_range(4.0,1500.0,1.0) var depth: float = 420.0
@export_range(1,48,1) var density: int = 32
@export_range(8,32,8) var chunk_size: int = 16
@export_range(8.0,80.0,1.0) var near_distance: float = 25.0
@export_range(10.0,120.0,1.0) var mid_distance: float = 60.0
@export_range(16.0,250.0,1.0) var render_distance: float = 120.0
@export_range(0.04,0.6,0.01) var blade_height: float = 0.15
@export_range(0.0,1.0,0.05) var wind_strength: float = 0.4
@export_range(0.0,60.0,1.0) var max_slope_degrees: float = 40.0
@export var placement_seed: int = 870125
## 0 preserves uniform V1 density; 1 enables full meadow variation.
@export_range(0.0,1.0,0.05) var patch_variation: float = 0.65
## Habitat tuning applies only in Crossroads terrain mode.
@export_range(0.0,1.0,0.05) var habitat_strength: float = 0.0
@export_range(-180.0,180.0,1.0) var wind_direction_degrees: float = 35.0
## Botanical morphs replace existing roots, never add another scatter layer.
@export_range(0.0,1.0,0.05) var botanical_strength: float = 0.0
## 0 lush growth, 1 dormant/late-season straw. No calendar simulation.
@export_range(0.0,1.0,0.05) var seasonal_dryness: float = 0.25
## Ground integration: slope-aware roots, exposed earth and sparse near litter.
@export_range(0.0,1.0,0.05) var ground_integration: float = 0.0
## Soft CPU budget: always allows one chunk; not a hard frame-time ceiling.
@export_range(0.5,12.0,0.5) var build_budget_ms: float = 3.0
const MAX_LITTER_PER_CHUNK := 64
@export var avoid_infrastructure: bool = true
@export var exclusion_rects: Array[Rect2] = []
@export var viewer_path: NodePath
## V6 is opt-in; a CharacterBody3D source is read only.
@export var interaction_enabled: bool = false
@export var interaction_source_path: NodePath
@export_range(0.0,1.0,0.05) var interaction_strength: float = 0.85
@export var editor_preview: bool = true
@export_range(8.0,48.0,1.0) var preview_distance: float = 20.0
@export_range(1,4,1) var chunks_per_frame: int = 1

var _surface = SAMPLER.new()
var _patch_noise := FastNoiseLite.new()
var _meshes: Array[Mesh] = []
var _material: ShaderMaterial
var _handoff_material: ShaderMaterial
var _transition_meshes: Dictionary = {}
var _litter_material: ShaderMaterial
var _litter_mesh: ArrayMesh
var _build_samples: Array[float] = []
var _build_peak_ms := 0.0
var _build_total := 0
var _stream_frame := StreamFrame.new()
var _stream_generation := 0
var _stream_busy := false
var _stream_stage: Node3D
var _stream_finished_frame := -1
var _slice_peak_ms := 0.0
var _slice_count := 0
# CPU time spent in buffer assignment and scene attachment. GPU execution
# can occur later, so these are not GPU timings.
var _submission_call_peak_ms := 0.0
var _submission_count := 0
var _submission_deferred_count := 0
var _submission_max_bytes := 0
var _last_submission_frame := -1
var _stream_batch_capacity := STREAM_BATCH_LARGE
var _slow_submission_streak := 0
var _fast_submission_streak := 0
var _capacity_changes := 0
var _last_fade_focus := Vector2.INF
var _chunks: Dictionary = {}
# Keep at most one previously rendered tier for a quick boundary reversal.
var _cached_tier: Dictionary = {}
var _cached_reuses := 0
var _cached_ttl := 0.0
var _retired_chunks: Array[Node3D] = []
var _last_retired_frame := -1
var _pending: Array[Vector2i] = []
var _wanted: Dictionary = {}
var _clock := 0.0
var _signature := ""
var _valid := true
var _last_focus := Vector2.INF
var _plan_peak_ms := 0.0
var _rebuild_count := 0
var _eviction_count := 0
var _cap_limited := false
var _disturbance = DISTURBANCE.new()
var _interaction_clock := 0.0
var _interaction_elapsed := 0.0
var _interaction_uploads := 0
var _interaction_uploaded_count := 0
var _interaction_had_effect := false
var _uploaded_strength := -1.0
var _source_has_crouch := false
var _source_has_sprint := false
var _interaction_updates := 0
var _interaction_peak_ms := 0.0
var _interaction_live := false
var _source_instance_id := 0

# SceneTree outlives unloaded scenes. Only this grass node owns the relay,
# so freeing it cancels any pending continuation. A separate signal emitter
# also lets a caller free the node as soon as an awaited build completes.
class StreamFrame:
    signal tick

    func forward() -> void:
        tick.emit()

func _next_stream_frame() -> Signal:
    var frame := get_tree().process_frame
    if not frame.is_connected(_stream_frame.forward):
        frame.connect(_stream_frame.forward, CONNECT_ONE_SHOT)
    return _stream_frame.tick

func _ready() -> void:
    # Do not generate preview chunks during project import. The runtime
    # and normal graphical editor still stream the asset.
    set_process(not (Engine.is_editor_hint() and DisplayServer.get_name()=="headless"))

func _get_configuration_warnings() -> PackedStringArray:
    var warnings := PackedStringArray()
    if not global_transform.basis.is_equal_approx(Basis.IDENTITY):
        warnings.append("Grass coverage requires world-aligned unit scale. Change width/depth instead of scaling or rotating.")
    if interaction_enabled and not interaction_source_path.is_empty() and not (get_node_or_null(interaction_source_path) is CharacterBody3D):
        warnings.append("Grass interaction source must resolve to a CharacterBody3D, or leave the path empty for external samples.")
    if near_distance>mid_distance or mid_distance>render_distance:
        warnings.append("Distance tiers are clamped to ascending order.")
    return warnings

func _config_key() -> String:
    return str([global_transform,width,depth,density,chunk_size,near_distance,mid_distance,render_distance,blade_height,wind_strength,max_slope_degrees,placement_seed,patch_variation,habitat_strength,wind_direction_degrees,botanical_strength,seasonal_dryness,ground_integration,style,terrain_mode,avoid_infrastructure,exclusion_rects,viewer_path,editor_preview,preview_distance])

func _reset() -> void:
    # Invalidate any suspended runtime build before replacing its resources.
    _stream_generation += 1
    _stream_busy = false
    _discard_stream_stage(_stream_stage)
    _slice_peak_ms = 0.0
    _slice_count = 0
    _submission_call_peak_ms = 0.0
    _submission_count = 0
    _submission_deferred_count = 0
    _submission_max_bytes = 0
    _last_submission_frame = -1
    _stream_batch_capacity = STREAM_BATCH_LARGE
    _slow_submission_streak = 0
    _fast_submission_streak = 0
    _capacity_changes = 0
    _cached_reuses = 0
    _discard_cached_tier()
    for key in _chunks.keys():
        _drop(key)
    _wanted.clear()
    _pending.clear()
    _meshes.clear()
    _transition_meshes.clear()
    _handoff_material = null
    _last_focus = Vector2.INF
    _last_fade_focus = Vector2.INF
    _build_samples.clear()
    _build_peak_ms = 0.0
    _build_total = 0
    _plan_peak_ms = 0.0
    _rebuild_count = 0
    _eviction_count = 0
    _cap_limited = false
    _valid = global_transform.basis.is_equal_approx(Basis.IDENTITY)
    if not _valid:
        return
    _patch_noise.seed = placement_seed
    _patch_noise.frequency = 0.075
    _patch_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
    _patch_noise.fractal_octaves = 3
    _material = ShaderMaterial.new()
    _material.shader = GEOMETRY.SHADER
    _material.set_shader_parameter("wind_strength",wind_strength)
    _material.set_shader_parameter("ground_integration",ground_integration)
    _litter_material = ShaderMaterial.new()
    _litter_material.shader = GEOMETRY.SHADER
    _litter_material.set_shader_parameter("ground_litter",true)
    _litter_material.set_shader_parameter("wind_strength",0.0)
    _litter_mesh = GEOMETRY.build_litter(_litter_material)
    var angle := deg_to_rad(wind_direction_degrees)
    _material.set_shader_parameter("wind_direction",Vector2(cos(angle),sin(angle)))
    _update_fade(_focus())
    if not Engine.is_editor_hint():
        _upload_disturbance(true)
    for tier in range(3):
        for morph in range(GEOMETRY.MORPH_COUNT):
            # Far tier shares a single mesh and one draw batch.
            if tier==2 and morph>0:
                _meshes.append(_meshes[tier*GEOMETRY.MORPH_COUNT])
            elif morph>0 and botanical_strength<=0.0:
                _meshes.append(_meshes[tier*GEOMETRY.MORPH_COUNT])
            else:
                _meshes.append(GEOMETRY.build(tier,clampi(style,0,3),_material,morph))

func set_woodland_mask(mask: Image, rect: Rect2) -> void:
    _surface.set_woodland_mask(mask,rect)
    _signature = ""

func set_country_woodland_mask(mask: Image) -> void:
    _surface.set_country_mask(mask)
    _signature = ""

## Public reusable sample contract for future actors. External callers
## use this only when interaction_source_path is empty (single source).
func submit_vegetation_sample(sample_position: Vector3, velocity: Vector3, gait: int, grounded: bool, elapsed: float) -> void:
    if interaction_enabled and interaction_source_path.is_empty() and not Engine.is_editor_hint():
        _disturbance.observe(sample_position,velocity,gait,grounded,elapsed)

func _upload_disturbance(force: bool = false) -> void:
    if _material==null or _litter_material==null:
        return
    var strength := clampf(interaction_strength,0.0,1.0) if interaction_enabled else 0.0
    var effect: bool = strength>0.0 and _disturbance.has_effect()
    if not force and not effect and not _interaction_had_effect and is_equal_approx(_uploaded_strength,strength):
        _interaction_live = interaction_enabled
        return
    var focus := _focus()
    var world := to_global(Vector3(focus.x,0.0,focus.y))
    var data: Dictionary = _disturbance.payload(Vector2(world.x,world.z),32.0)
    for material in [_material,_litter_material,_handoff_material]:
        if material==null:
            continue
        material.set_shader_parameter("interaction_strength",strength if effect else 0.0)
        material.set_shader_parameter("active_source",data["active"])
        material.set_shader_parameter("source_motion",data["motion"])
        material.set_shader_parameter("trail_count",data["count"])
        material.set_shader_parameter("trail_start",data["starts"])
        material.set_shader_parameter("trail_end",data["ends"])
        material.set_shader_parameter("trail_weight",data["weights"])
        material.set_shader_parameter("trail_bounds",data["bounds"])
    _interaction_live = interaction_enabled
    _interaction_had_effect = effect
    _uploaded_strength = strength
    _interaction_uploaded_count = int(data["count"]) if effect else 0
    _interaction_uploads += 1

func _update_interaction(delta: float) -> void:
    if Engine.is_editor_hint():
        return
    if not interaction_enabled:
        if _interaction_live or _disturbance.has_effect():
            _disturbance.clear()
            _upload_disturbance(true)
        _interaction_clock = 0.0
        _interaction_elapsed = 0.0
        _source_instance_id = 0
        return
    _interaction_clock += delta
    _interaction_elapsed += delta
    if _interaction_clock+0.000001<DISTURBANCE.UPDATE_INTERVAL:
        return
    var started := Time.get_ticks_usec()
    var elapsed := _interaction_elapsed
    # Carry scheduling phase, not elapsed sample time. Never perform catch-up
    # uploads after a slow frame; age history by actual elapsed time.
    _interaction_clock = maxf(0.0,_interaction_clock-DISTURBANCE.UPDATE_INTERVAL)
    if _interaction_clock>=DISTURBANCE.UPDATE_INTERVAL:
        _interaction_clock = fposmod(_interaction_clock,DISTURBANCE.UPDATE_INTERVAL)
    _interaction_elapsed = 0.0
    if not interaction_source_path.is_empty():
        var actor := get_node_or_null(interaction_source_path) as CharacterBody3D
        var actor_id := actor.get_instance_id() if actor!=null else 0
        if actor_id!=_source_instance_id:
            _disturbance.clear()
            _source_instance_id = actor_id
            _source_has_crouch = false
            _source_has_sprint = false
            if actor!=null:
                for property in actor.get_property_list():
                    _source_has_crouch = _source_has_crouch or property["name"]=="crouched"
                    _source_has_sprint = _source_has_sprint or property["name"]=="sprinting"
        if actor!=null:
            var gait: int = DISTURBANCE.Gait.WALK
            if _source_has_crouch and actor.get("crouched")==true:
                gait = DISTURBANCE.Gait.CROUCH
            elif _source_has_sprint and actor.get("sprinting")==true:
                gait = DISTURBANCE.Gait.SPRINT
            _disturbance.observe(actor.global_position,actor.get_real_velocity(),gait,actor.is_on_floor(),elapsed)
        else:
            _disturbance.observe(Vector3.INF,Vector3.ZERO,DISTURBANCE.Gait.WALK,false,elapsed)
    elif _source_instance_id!=0:
        _disturbance.clear()
        _source_instance_id = 0
    # External source is responsible for advancing its sample clock,
    # including idle/invalid samples. No double aging here.
    _upload_disturbance()
    _interaction_updates += 1
    _interaction_peak_ms = maxf(_interaction_peak_ms,float(Time.get_ticks_usec()-started)/1000.0)

func _update_fade(focus: Vector2) -> void:
    if _material==null:
        return
    var radius := preview_distance if Engine.is_editor_hint() else render_distance
    var near := minf(near_distance,radius)
    var mid := clampf(mid_distance,near,radius)
    var world := to_global(Vector3(focus.x,0.0,focus.y))
    if _last_fade_focus.is_finite() and focus.distance_squared_to(_last_fade_focus)<0.0025:
        return
    _last_fade_focus = focus
    var distances := Vector3(maxf(1.0,near-3.0) if near<radius else radius,
        maxf(1.0,mid-3.0) if mid<radius else radius,radius)
    for material in [_material,_litter_material,_handoff_material]:
        if material==null:
            continue
        material.set_shader_parameter("viewer_xz",Vector2(world.x,world.z))
        material.set_shader_parameter("fade_distances",distances)

func _process(delta: float) -> void:
    if not _cached_tier.is_empty():
        _cached_ttl -= delta
        if _cached_ttl<=0.0:
            _discard_cached_tier()
    _drain_retired_chunk()
    _clock += delta
    if _clock>=0.2 or _signature.is_empty():
        _clock = 0.0
        var key := _config_key()
        if key!=_signature:
            _signature = key
            _reset()
        if not _valid:
            return
        if Engine.is_editor_hint() and not editor_preview:
            return
        var focus := _focus()
        if not _last_focus.is_finite() or focus.distance_to(_last_focus)>=1.0:
            _plan(focus)
            _last_focus = focus
    if not _valid or (Engine.is_editor_hint() and not editor_preview):
        return
    _update_fade(_focus())
    _update_interaction(delta)
    # Runtime sampling is cooperative: at most one in-flight chunk. Editor
    # previews and direct correctness/CPU benchmark calls remain synchronous.
    if not Engine.is_editor_hint():
        if _stream_busy or _retired_chunks.size()>=MAX_RETIRED_CHUNKS or _stream_finished_frame==Engine.get_process_frames():
            return
        if not _pending.is_empty():
            var next_id: Vector2i = _pending.pop_front()
            if _wanted.has(next_id) and (not _chunks.has(next_id) or int(_chunks[next_id]["tier"])!=int(_wanted[next_id])):
                _build_chunk(next_id,int(_wanted[next_id]),true)
        return
    var started := Time.get_ticks_usec()
    for i in range(clampi(chunks_per_frame,1,4)):
        if _pending.is_empty() or (i>0 and float(Time.get_ticks_usec()-started)>=build_budget_ms*1000.0):
            break
        var id: Vector2i = _pending.pop_front()
        if _wanted.has(id):
            _build_chunk(id,int(_wanted[id]))

func _focus() -> Vector2:
    if Engine.is_editor_hint():
        return Vector2.ZERO
    var viewer: Node3D = null
    if not viewer_path.is_empty():
        viewer = get_node_or_null(viewer_path) as Node3D
    if viewer==null:
        viewer = get_viewport().get_camera_3d()
    if viewer==null:
        return Vector2.ZERO
    var pos := to_local(viewer.global_position)
    return Vector2(pos.x,pos.z)

func _bounds(id: Vector2i) -> Rect2:
    var size := float(clampi(chunk_size,8,32))
    var area := Rect2(-width*0.5,-depth*0.5,width,depth)
    return area.intersection(Rect2(Vector2(id)*size,Vector2.ONE*size))

func _distance(rect: Rect2,focus: Vector2) -> float:
    return focus.distance_to(focus.clamp(rect.position,rect.end))

func _plan(focus: Vector2) -> void:
    var started := Time.get_ticks_usec()
    var radius := preview_distance if Engine.is_editor_hint() else render_distance
    var near := minf(near_distance,radius)
    var mid := clampf(mid_distance,near,radius)
    var size := float(clampi(chunk_size,8,32))
    var lo := Vector2i(floori(maxf(-width*0.5,focus.x-radius)/size),floori(maxf(-depth*0.5,focus.y-radius)/size))
    var hi := Vector2i(floori(minf(width*0.5,focus.x+radius)/size),floori(minf(depth*0.5,focus.y+radius)/size))
    var options: Array[Dictionary] = []
    for z in range(lo.y,hi.y+1):
        for x in range(lo.x,hi.x+1):
            var id := Vector2i(x,z)
            var rect := _bounds(id)
            if not rect.has_area():
                continue
            var distance := _distance(rect,focus)
            if distance>radius:
                continue
            var tier := 0 if distance<near else (1 if distance<mid else 2)
            # Small hysteresis around the tier boundary.
            if _chunks.has(id):
                var old := int(_chunks[id]["tier"])
                if old==0 and distance<near+3.0:
                    tier=0
                elif old==1 and distance>near-3.0 and distance<mid+3.0:
                    tier=1
                elif old==2 and distance>mid-3.0:
                    tier=2
            options.append({"id":id,"tier":tier,"distance":distance})
    options.sort_custom(func(a: Dictionary,b: Dictionary) -> bool:
        var da := float(a["distance"])
        var db := float(b["distance"])
        if da!=db:
            return da<db
        var ia: Vector2i = a["id"]
        var ib: Vector2i = b["id"]
        return ia.y<ib.y if ia.y!=ib.y else ia.x<ib.x)
    _cap_limited = options.size()>MAX_RESIDENT
    _wanted.clear()
    _pending.clear()
    for i in range(mini(options.size(),MAX_RESIDENT)):
        var item := options[i]
        _wanted[item["id"]] = item["tier"]
        if not _chunks.has(item["id"]) or int(_chunks[item["id"]]["tier"])!=int(item["tier"]):
            _pending.append(item["id"])
    for id in _chunks.keys():
        if not _wanted.has(id):
            _eviction_count += 1
            _drop(id)
    _plan_peak_ms = maxf(_plan_peak_ms,float(Time.get_ticks_usec()-started)/1000.0)

func _drop(id: Vector2i) -> void:
    if not _cached_tier.is_empty() and _cached_tier["id"]==id:
        _discard_cached_tier()
    if not _chunks.has(id):
        return
    var node: Node3D = _chunks[id]["node"]
    if is_instance_valid(node):
        remove_child(node)
        node.queue_free()
    _chunks.erase(id)

# Only one hidden predecessor is retained. Its buffers are released using the
# same paced retirement as any replaced chunk when it is no longer reusable.
func _discard_cached_tier() -> void:
    if not _cached_tier.is_empty():
        var old: Node3D = _cached_tier["node"]
        _cached_tier.clear()
        _cached_ttl = 0.0
        _retire_chunk(old)

# A replaced chunk is hidden immediately, then one child is released per
# frame. The old root is released last. Scene removal can trigger renderer
# cleanup, so avoid releasing an entire multi-batch chunk in one frame.
func _retire_chunk(node: Node3D) -> void:
    if not is_instance_valid(node):
        return
    node.visible = false
    _retired_chunks.append(node)
    _last_retired_frame = Engine.get_process_frames()

func _drain_retired_chunk() -> void:
    if _retired_chunks.is_empty() or _last_retired_frame==Engine.get_process_frames():
        return
    var node: Node3D = _retired_chunks[0]
    if not is_instance_valid(node):
        _retired_chunks.pop_front()
        return
    if node.get_child_count()>0:
        # Release one leaf at a time, including batches nested in sections.
        var child := node.get_child(0)
        while child.get_child_count()>0:
            child = child.get_child(0)
        child.get_parent().remove_child(child)
        child.queue_free()
    else:
        _retired_chunks.pop_front()
        if node.get_parent()!=null:
            node.get_parent().remove_child(node)
        node.queue_free()

# A partially visible initial chunk must disappear immediately on reset.
func _discard_stream_stage(node: Node3D) -> void:
    if is_instance_valid(node):
        if _stream_stage==node:
            _stream_stage = null
        node.free()
    else:
        _stream_stage = null

func _excluded(at: Vector2) -> bool:
    for rectangle in exclusion_rects:
        if rectangle.abs().has_point(at):
            return true
    return false

## Sample continuous world-space patches, independent of chunk and LOD.
func _patch_at(world_at: Vector2) -> Vector2:
    var growth := clampf(_patch_noise.get_noise_2d(world_at.x,world_at.y)*0.5+0.5,0.0,1.0)
    var dry := clampf(_patch_noise.get_noise_2d(world_at.x+411.0,world_at.y-287.0)*0.5+0.5,0.0,1.0)
    return Vector2(growth,dry)

# Deterministic selection using existing RNG outputs: no extra RNG draws.
# Maintained verges strongly suppress flowering stems; woodland favours fine
# foliage and basal herbs. The four morph weights stay below one.
## Habitat-specific probabilities, with a continuous colony field. All
## choices replace existing roots, and weights remain normalized.
static func botanical_weights(habitat: Vector4, colony: float, strength: float) -> Vector4:
    var h := habitat.clamp(Vector4.ZERO,Vector4.ONE)
    var amount := clampf(strength,0.0,1.0)
    var cluster := clampf(colony,0.0,1.0)
    var flowering := lerpf(0.07,0.25,maxf(h.y,h.z))*(1.0-0.97*h.x)*(1.0-0.76*h.w)*lerpf(0.45,1.35,cluster)
    var herb := lerpf(0.035,0.25,h.w)*(1.0-0.72*h.x)*lerpf(0.50,1.35,1.0-cluster)
    var fine := lerpf(0.20,0.42,maxf(h.x,maxf(h.z,h.w)))*lerpf(0.82,1.12,cluster)
    var total := maxf(1.0,flowering+herb+fine)
    flowering *= amount/total
    herb *= amount/total
    fine *= amount/total
    return Vector4(1.0-flowering-herb-fine,fine,flowering,herb)

func _morph_at(choice: float, habitat: Vector4, colony: float = 0.5) -> int:
    var weights := botanical_weights(habitat,colony,botanical_strength)
    var flowering := weights.z
    var herb := weights.w
    var fine := weights.y
    if choice<flowering:
        return 2
    if choice<flowering+herb:
        return 3
    if choice<flowering+herb+fine:
        return 1
    return 0

## Tilt around the sampled normal without changing the root coordinates.
static func contact_basis(yaw: float, sx: float, sy: float, normal: Vector3, strength: float) -> Basis:
    var tilt := Vector3.UP.lerp(normal,clampf(strength,0.0,1.0)).normalized()
    return Basis(Quaternion(Vector3.UP,tilt))*Basis(Vector3.UP,yaw).scaled(Vector3(sx,sy,sx))

# Compatibility in Godot 4.7.2 leaves the color slot uninitialized on bulk
# uploads with custom data but no instance colors. Supply neutral white so
# the ashfall shader receives the authored mesh colors without a color cast.
const GRASS_INSTANCE_FLOATS := 20
static func _write_grass_instance(buffer: PackedFloat32Array,index: int,transform: Transform3D,tint: Color) -> void:
    var start := index*GRASS_INSTANCE_FLOATS
    buffer[start] = transform.basis.x.x
    buffer[start+1] = transform.basis.y.x
    buffer[start+2] = transform.basis.z.x
    buffer[start+3] = transform.origin.x
    buffer[start+4] = transform.basis.x.y
    buffer[start+5] = transform.basis.y.y
    buffer[start+6] = transform.basis.z.y
    buffer[start+7] = transform.origin.y
    buffer[start+8] = transform.basis.x.z
    buffer[start+9] = transform.basis.y.z
    buffer[start+10] = transform.basis.z.z
    buffer[start+11] = transform.origin.z
    buffer[start+12] = 1.0
    buffer[start+13] = 1.0
    buffer[start+14] = 1.0
    buffer[start+15] = 1.0
    buffer[start+16] = tint.r
    buffer[start+17] = tint.g
    buffer[start+18] = tint.b
    buffer[start+19] = tint.a

# Adapt only to repeated expensive CPU calls. Deferred GPU time is not
# observable here. Hysteresis avoids changing the limit after one outlier.
func _record_stream_submission(elapsed_ms: float,instance_count: int) -> void:
    var budget := maxf(build_budget_ms,0.5)
    if elapsed_ms>budget:
        # Splitting cannot reduce an already small submission. Avoid
        # increasing draw calls when an unrelated small call is slow.
        if _stream_batch_capacity==STREAM_BATCH_LARGE and instance_count>STREAM_BATCH_SMALL:
            _slow_submission_streak += 1
        else:
            _slow_submission_streak = 0
        _fast_submission_streak = 0
        if _slow_submission_streak>=STREAM_SLOW_STREAK:
            _slow_submission_streak = 0
            if _stream_batch_capacity!=STREAM_BATCH_SMALL:
                _stream_batch_capacity = STREAM_BATCH_SMALL
                _capacity_changes += 1
    elif elapsed_ms<budget*0.25:
        _slow_submission_streak = 0
        if _stream_batch_capacity==STREAM_BATCH_SMALL:
            _fast_submission_streak += 1
            if _fast_submission_streak>=STREAM_FAST_STREAK:
                _stream_batch_capacity = STREAM_BATCH_LARGE
                _capacity_changes += 1
                _fast_submission_streak = 0
    else:
        _slow_submission_streak = 0
        _fast_submission_streak = 0

# Change the visible prefix of each batch while retaining every root needed
# by the target tier. Batches are ordered by LOD class then stable rank.
func _set_handoff_density(chunk: Node3D,target_tier: int,fraction: float) -> void:
    var class_count := 3-clampi(target_tier,0,2)
    for section in chunk.get_children():
        for batch in section.get_children():
            if not (batch is MultiMeshInstance3D) or not batch.has_meta("handoff_prefix"):
                continue
            var mm: MultiMesh = batch.multimesh
            var prefix: PackedInt32Array = batch.get_meta("handoff_prefix")
            var offset: int = batch.get_meta("handoff_offset")
            var keep := int(prefix[class_count])
            var total := int(prefix[3])
            var selected := keep+roundi(float(total-keep)*clampf(fraction,0.0,1.0))
            var visible := clampi(selected-offset,0,mm.instance_count)
            mm.visible_instance_count = -1 if visible==mm.instance_count else visible

# Transition-only meshes contain the larger tier's triangles and target
# positions for the coarser mesh. No second root tier is submitted.
func _begin_mesh_morph(chunk: Node3D,fine_tier: int,coarse_tier: int) -> ShaderMaterial:
    # Build all required assets before touching the active batches. A future
    # out-of-range mesh safely falls back to the existing density handoff.
    var batches: Array[MultiMeshInstance3D] = []
    for section in chunk.get_children():
        for child in section.get_children():
            if not (child is MultiMeshInstance3D) or not child.has_meta("grass_morph"):
                continue
            var batch := child as MultiMeshInstance3D
            var morph: int = batch.get_meta("grass_morph")
            var key := Vector3i(fine_tier,coarse_tier,morph)
            if not _transition_meshes.has(key):
                var fine: ArrayMesh = _meshes[fine_tier*GEOMETRY.MORPH_COUNT+morph]
                var coarse_morph := 0 if coarse_tier==2 else morph
                var coarse: ArrayMesh = _meshes[coarse_tier*GEOMETRY.MORPH_COUNT+coarse_morph]
                var transition := GEOMETRY.transition_mesh(fine,coarse,_material)
                if transition==null:
                    return null
                _transition_meshes[key] = transition
            batches.append(batch)
    if batches.is_empty():
        return null
    _handoff_material = _material.duplicate()
    _handoff_material.set_shader_parameter("detail_active",true)
    _handoff_material.set_shader_parameter("detail_blend",0.0)
    for batch in batches:
        var morph: int = batch.get_meta("grass_morph")
        var key := Vector3i(fine_tier,coarse_tier,morph)
        batch.set_meta("normal_mesh",batch.multimesh.mesh)
        batch.multimesh.mesh = _transition_meshes[key]
        batch.material_override = _handoff_material
    return _handoff_material

func _end_mesh_morph(chunk,material: ShaderMaterial) -> void:
    if is_instance_valid(chunk):
        for section in chunk.get_children():
            for batch in section.get_children():
                if batch is MultiMeshInstance3D and batch.has_meta("normal_mesh"):
                    batch.multimesh.mesh = batch.get_meta("normal_mesh")
                    batch.remove_meta("normal_mesh")
                    batch.material_override = null
    if _handoff_material==material:
        _handoff_material = null

# Publish a built or reused tier through the same cancellation-safe handoff.
func _publish_streamed_tier(id: Vector2i,tier: int,node: Node3D,sections: Array[Node3D],generation: int,slice_started: int,active_usec: int) -> Dictionary:
    var section_count := sections.size()
    var previous: Node3D = _chunks[id]["node"] if _chunks.has(id) else null
    var previous_tier := int(_chunks[id]["tier"]) if _chunks.has(id) else -1
    var partitioned := is_instance_valid(previous) and previous.has_meta("grass_sections") and previous.get_child_count()==section_count and previous.has_meta("handoff_prefixes")
    if previous==null:
        node.visible = true
        for section in sections:
            section.visible = true
    elif partitioned and previous_tier!=tier:
        var upgrading := tier<previous_tier
        var rendered := node if upgrading else previous
        var target_tier := previous_tier if upgrading else tier
        var morph_material := _begin_mesh_morph(rendered,mini(previous_tier,tier),maxi(previous_tier,tier))
        if upgrading:
            if morph_material!=null:
                morph_material.set_shader_parameter("detail_blend",1.0)
            _set_handoff_density(node,target_tier,0.0)
            for section in sections:
                section.visible = true
            # Common roots remain visible as the sole active tier changes.
            previous.visible = false
            node.visible = true
        for handoff_step in range(1,9):
            var fraction := float(handoff_step)/8.0 if upgrading else 1.0-float(handoff_step)/8.0
            _set_handoff_density(rendered,target_tier,fraction)
            if morph_material!=null:
                morph_material.set_shader_parameter("detail_blend",1.0-fraction)
            var slice_usec := Time.get_ticks_usec()-slice_started
            active_usec += slice_usec
            _slice_peak_ms = maxf(_slice_peak_ms,float(slice_usec)/1000.0)
            _slice_count += 1
            await _next_stream_frame()
            if generation!=_stream_generation or not is_inside_tree() or not _wanted.has(id) or int(_wanted[id])!=tier or not _chunks.has(id) or _chunks[id]["node"]!=previous:
                _end_mesh_morph(rendered,morph_material)
                if is_instance_valid(previous) and not previous.is_queued_for_deletion():
                    _set_handoff_density(previous,previous_tier,1.0)
                    previous.visible = true
                if is_instance_valid(node):
                    _discard_stream_stage(node)
                if generation==_stream_generation and is_inside_tree():
                    _stream_busy = false
                    _stream_finished_frame = Engine.get_process_frames()
                return {}
            slice_started = Time.get_ticks_usec()
        _end_mesh_morph(rendered,morph_material)
        if not upgrading:
            previous.visible = false
            for section in sections:
                section.visible = true
            node.visible = true
    else:
        # Same-tier rebuilds and unpartitioned predecessors swap atomically.
        if is_instance_valid(previous):
            previous.visible = false
        for section in sections:
            section.visible = true
        node.visible = true
    node.set_meta("grass_sections",true)
    node.set_meta("handoff_prefixes",true)
    if _chunks.has(id):
        _rebuild_count += 1
        var old_node: Node3D = _chunks[id]["node"]
        var old_entry: Dictionary = _chunks[id]
        _chunks.erase(id)
        _discard_cached_tier()
        if previous_tier!=tier and old_node.has_meta("grass_sections") and old_node.has_meta("handoff_prefixes"):
            _set_handoff_density(old_node,int(old_entry["tier"]),1.0)
            old_node.visible = false
            _cached_tier = old_entry.duplicate()
            _cached_tier["id"] = id
            _cached_ttl = 3.0
        else:
            _retire_chunk(old_node)
    return {"slice_started":slice_started,"active_usec":active_usec}

func _build_chunk(id: Vector2i,tier: int,streaming: bool = false) -> void:
    var started := Time.get_ticks_usec()
    var slice_started := started
    var active_usec := 0
    var generation := _stream_generation
    if tier<0 or tier>2 or _meshes.size()!=3*GEOMETRY.MORPH_COUNT:
        return
    var rect := _bounds(id)
    if not rect.has_area():
        return
    if streaming:
        _stream_busy = true
    if streaming and not _cached_tier.is_empty() and _cached_tier["id"]==id and int(_cached_tier["tier"])==tier and _chunks.has(id):
        var entry := _cached_tier
        _cached_tier = {}
        var cached_node: Node3D = entry["node"]
        _stream_stage = cached_node
        var cached_sections: Array[Node3D] = []
        for child in cached_node.get_children():
            cached_sections.append(child)
        var handoff := await _publish_streamed_tier(id,tier,cached_node,cached_sections,generation,slice_started,active_usec)
        if handoff.is_empty():
            return
        _stream_stage = null
        entry.erase("id")
        _chunks[id] = entry
        _cached_reuses += 1
        _pending.erase(id)
        _stream_busy = false
        _stream_finished_frame = Engine.get_process_frames()
        return
    var chunk_origin := Vector3(rect.position.x,0.0,rect.position.y)
    var slope_cutoff := cos(deg_to_rad(max_slope_degrees))
    var litter_points: Array[Transform3D] = []
    var integration := clampf(ground_integration,0.0,1.0)
    var habitat_mix := clampf(habitat_strength,0.0,1.0)
    var buckets: Array[Dictionary] = []
    var section_count := 2 if streaming else 1
    var bins_per_group := 24 if streaming else 1
    for section in range(section_count):
        for morph in range(GEOMETRY.MORPH_COUNT):
            for bin_index in range(bins_per_group):
                buckets.append({"points":[],"tints":[]})
    var total := 0
    var botanical := clampf(botanical_strength,0.0,1.0)
    var season := clampf(seasonal_dryness,0.0,1.0)
    var rng := RandomNumberGenerator.new()
    var full := clampi(density,1,48)
    var divisor: float = [1.0,4.0,12.0][tier]
    var variation := clampf(patch_variation,0.0,1.0)
    # 8x6 stratified micro-grid, permuted per cell; reduced tiers retain a
    # deterministic subset of the same roots rather than moving the grass.
    _surface.clear()
    for z in range(floori(rect.position.y),ceili(rect.end.y)):
        for x in range(floori(rect.position.x),ceili(rect.end.x)):
            # Yield between complete cells, preserving each deterministic RNG
            # sequence and the previous visible LOD. A single cell or the
            # final renderer upload can still exceed this soft budget.
            if streaming and float(Time.get_ticks_usec()-slice_started)>=build_budget_ms*1000.0:
                var slice_usec := Time.get_ticks_usec()-slice_started
                active_usec += slice_usec
                _slice_peak_ms = maxf(_slice_peak_ms,float(slice_usec)/1000.0)
                _slice_count += 1
                await _next_stream_frame()
                if generation!=_stream_generation or not is_inside_tree():
                    return
                if not _wanted.has(id) or int(_wanted[id])!=tier:
                    _surface.clear()
                    _stream_busy = false
                    _stream_finished_frame = Engine.get_process_frames()
                    return
                slice_started = Time.get_ticks_usec()
            var cell := Vector2(float(x),float(z))
            var center := cell+Vector2(0.5,0.5)
            var world_center := to_global(Vector3(center.x,0,center.y))
            var world_at := Vector2(world_center.x,world_center.z)
            if terrain_mode==1 and avoid_infrastructure and _surface.blocked(world_at,0.9):
                continue
            # Only incur per-root margin checks close to infrastructure.
            var edge_check := terrain_mode==1 and avoid_infrastructure and _surface.blocked(world_at,1.6)
            var patch := _patch_at(world_at)
            # Offset a separate world-space noise sample so neighbouring
            # clumps form colonies without repeating the dry-patch pattern.
            var colony := 0.5
            if botanical>0.0:
                colony = smoothstep(0.25,0.75,clampf(_patch_noise.get_noise_2d(world_at.x*0.72+917.0,world_at.y*0.72-463.0)*0.5+0.5,0.0,1.0))
            var habitat := Vector4.ZERO
            if terrain_mode==1 and habitat_strength>0.0:
                habitat = _surface.habitat(world_at)*habitat_mix
            # Maintained verges take priority over taller neighbouring growth.
            var height_factor := lerpf(1.0,1.72,habitat.y)
            height_factor = lerpf(height_factor,1.48,habitat.z)
            height_factor = lerpf(height_factor,0.74,habitat.w)
            height_factor = lerpf(height_factor,0.50,habitat.x)
            var density_factor := lerpf(1.0,0.62,habitat.w)
            density_factor = lerpf(density_factor,0.85,habitat.x)
            # Patchy low-density margins ease the boundary into bare terrain.
            # Existing hard infrastructure masks still decide where no roots grow.
            density_factor *= lerpf(1.0,lerpf(1.0,0.67,habitat.x),botanical)
            var mat := smoothstep(0.43,0.72,patch.y)*(1.0-smoothstep(0.28,0.65,patch.x))*botanical*(0.45+0.55*season)*(1.0-habitat.z)
            var exposed := SAMPLER.exposed_weight(world_at)*integration
            density_factor *= 1.0-0.94*exposed
            # Allow a few truly bare cells in strong patches; zero integration
            # retains the earlier nonzero per-cell guarantee.
            var cell_density := maxi(0 if integration>0.0 else 1,roundi(float(full)*lerpf(1.0,lerpf(0.45,1.0,patch.x),variation)*density_factor))
            if tier==0 and integration>0.0 and litter_points.size()<MAX_LITTER_PER_CHUNK:
                var chance := integration*(0.015+0.22*habitat.w+0.10*mat+0.09*exposed)
                var pick := fposmod(sin(float(x)*127.1+float(z)*311.7+float(placement_seed))*43758.5453,1.0)
                if pick<chance and rect.has_point(center) and not _excluded(center):
                    # Stable sub-cell scatter, independent of grass root RNG.
                    var jitter := Vector2(fposmod(pick*53.0,1.0)-0.5,fposmod(pick*79.0,1.0)-0.5)*0.70
                    var leaf_at := center+jitter
                    var leaf := Vector3(leaf_at.x,0.008,leaf_at.y)
                    var leaf_world := to_global(leaf)
                    var leaf_world_xz := Vector2(leaf_world.x,leaf_world.z)
                    var leaf_normal := Vector3.UP
                    var leaf_ok := rect.has_point(leaf_at) and not _excluded(leaf_at)
                    if terrain_mode==1:
                        var face: Vector4 = _surface.sample_frame(leaf_world_xz)
                        leaf_ok = leaf_ok and is_finite(face.x) and face.z>0.82 and (not edge_check or not _surface.blocked(leaf_world_xz,0.15))
                        if leaf_ok:
                            leaf.y = face.x-global_position.y+0.008
                            leaf_normal = Vector3(face.y,face.z,face.w)
                    if leaf_ok:
                        var leaf_scale := lerpf(0.55,1.25,fposmod(pick*31.0,1.0))
                        litter_points.append(Transform3D(contact_basis(pick*TAU*19.0,leaf_scale,leaf_scale,leaf_normal,1.0),leaf-chunk_origin))
            var limit := ceili(float(cell_density)/divisor)
            var middle_limit := ceili(float(cell_density)/4.0)
            var far_limit := ceili(float(cell_density)/12.0)
            var patch_height := lerpf(1.0,lerpf(0.65,1.30,patch.x),variation)*height_factor
            var weights := botanical_weights(habitat,colony,botanical_strength)
            var seasonal := season*botanical*(1.0-0.65*habitat.z)
            rng.seed = placement_seed+int(x)*73856093+int(z)*19349663
            var shift := rng.randi_range(0,47)
            for i in range(limit):
                var slot := (i*17+shift)%48
                var at := cell+Vector2((float(slot%8)+rng.randf_range(0.12,0.88))/8.0,(float(floori(float(slot)/8.0))+rng.randf_range(0.12,0.88))/6.0)
                var yaw := rng.randf_range(0.0,TAU)
                var sx := rng.randf_range(0.8,1.25)
                var sy := rng.randf_range(0.7,1.35)*blade_height/0.15*patch_height
                # Derive tint without consuming RNG draws: V1 root sequence stays intact.
                var dry := clampf((patch.y-0.35)*1.5+(sx-1.025)*0.53,0.0,1.0)*variation
                dry = clampf(dry+0.22*habitat.y-0.30*habitat.z-0.12*habitat.x,0.0,1.0)
                # Use the same morph, flattening and tint at every distance tier.
                var choice := fposmod(yaw/TAU+float(shift)*0.61803399,1.0)
                var morph := 2 if choice<weights.z else (3 if choice<weights.z+weights.w else (1 if choice<weights.z+weights.w+weights.y else 0))
                dry = clampf(dry+0.46*seasonal+0.65*mat,0.0,1.0)
                sy *= lerpf(1.0,0.30,mat)
                sx *= lerpf(1.0,1.30,mat)
                # Independent root-scale variation breaks repeated silhouettes
                # without changing the random sequence or root identity.
                sx *= lerpf(1.0,lerpf(0.82,1.18,fposmod(yaw*1.61803399,1.0)),integration)
                sy *= lerpf(1.0,lerpf(0.78,1.18,fposmod(yaw*2.41421356,1.0)),integration)
                if morph==1:
                    sx *= lerpf(0.85,1.02,habitat.z)
                    sy *= lerpf(0.90,1.16,habitat.z)
                elif morph==2:
                    sy *= lerpf(1.05,1.20,maxf(habitat.y,habitat.z))
                    dry = clampf(dry+0.09*(1.0-habitat.z),0.0,1.0)
                elif morph==3:
                    sy *= 0.72
                    sx *= lerpf(1.0,1.14,habitat.w)
                    dry *= 1.0-0.35*habitat.w
                var lod_class := 0.0 if i<far_limit else (0.5 if i<middle_limit else 1.0)
                if not rect.has_point(at) or _excluded(at):
                    continue
                var origin := Vector3(at.x,-0.012,at.y)
                var normal := Vector3.UP
                if terrain_mode==1:
                    var world := to_global(origin)
                    var frame: Vector4 = _surface.sample_frame(Vector2(world.x,world.z))
                    if not is_finite(frame.x) or frame.z<slope_cutoff:
                        continue
                    if edge_check and _surface.blocked(Vector2(world.x,world.z),0.28):
                        continue
                    normal = Vector3(frame.y,frame.z,frame.w)
                    # Partial face alignment keeps most blades upright while
                    # the extra slope-dependent embed reduces floating bases.
                    origin.y = frame.x-global_position.y-0.012-integration*(1.0-normal.y)*0.055
                var blade_basis := contact_basis(yaw,sx,sy,normal,integration*0.72)

                var section := int(at.x>=rect.position.x+rect.size.x*0.5) if streaming else 0
                var group := section*GEOMETRY.MORPH_COUNT+(0 if tier==2 else morph)
                # Stable distributed order inside each LOD class. Matching
                # roots retain the same bin in every tier.
                var rank := posmod(x*17+z*31+slot*13,8) if streaming else 0
                var class_index := roundi(lod_class*2.0) if streaming else 0
                var bucket := group*bins_per_group+class_index*8+rank if streaming else group
                buckets[bucket]["points"].append(Transform3D(blade_basis,origin-chunk_origin))
                buckets[bucket]["tints"].append(Color(dry,habitat.w,lod_class,(1.0-0.65*habitat.w)*(1.0-0.75*mat)))
                total += 1
    _surface.clear()
    # Keep the old tier visible until the replacement is built.
    var node := MultiMeshInstance3D.new()
    node.position = chunk_origin
    node.name = "GrassChunk_%d_%d" % [id.x,id.y]
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Stage each completed batch in the scene while the old tier remains visible.
    if streaming:
        node.visible = false
        add_child(node)
        _stream_stage = node
    var sections: Array[Node3D] = []
    if streaming:
        for section in range(section_count):
            var section_node := Node3D.new()
            section_node.name = "Section%d" % section
            section_node.visible = false
            node.add_child(section_node)
            sections.append(section_node)
    var batch_count := 0
    var litter_batch_count := 0
    var triangles := 0
    for group in range(section_count*GEOMETRY.MORPH_COUNT):
        var section := floori(float(group)/GEOMETRY.MORPH_COUNT)
        var morph := group%GEOMETRY.MORPH_COUNT
        # Build each batch under the staged section. Existing tiers remain
        # visible while their replacements are prepared.
        if streaming and float(Time.get_ticks_usec()-slice_started)>=build_budget_ms*1000.0:
            var slice_usec := Time.get_ticks_usec()-slice_started
            active_usec += slice_usec
            _slice_peak_ms = maxf(_slice_peak_ms,float(slice_usec)/1000.0)
            _slice_count += 1
            await _next_stream_frame()
            if generation!=_stream_generation or not is_inside_tree():
                if is_instance_valid(node):
                    _discard_stream_stage(node)
                return
            if not _wanted.has(id) or int(_wanted[id])!=tier:
                _discard_stream_stage(node)
                _stream_busy = false
                _stream_finished_frame = Engine.get_process_frames()
                return
            slice_started = Time.get_ticks_usec()
        var points: Array = []
        var tints: Array = []
        var prefix := PackedInt32Array([0,0,0,0])
        if streaming:
            for class_index in range(3):
                for rank in range(8):
                    if float(Time.get_ticks_usec()-slice_started)>=build_budget_ms*1000.0:
                        var slice_usec := Time.get_ticks_usec()-slice_started
                        active_usec += slice_usec
                        _slice_peak_ms = maxf(_slice_peak_ms,float(slice_usec)/1000.0)
                        _slice_count += 1
                        await _next_stream_frame()
                        if generation!=_stream_generation or not is_inside_tree():
                            if is_instance_valid(node):
                                _discard_stream_stage(node)
                            return
                        if not _wanted.has(id) or int(_wanted[id])!=tier:
                            _discard_stream_stage(node)
                            _stream_busy = false
                            _stream_finished_frame = Engine.get_process_frames()
                            return
                        slice_started = Time.get_ticks_usec()
                    var bin: Dictionary = buckets[group*bins_per_group+class_index*8+rank]
                    points.append_array(bin["points"])
                    tints.append_array(bin["tints"])
                prefix[class_index+1] = points.size()
        else:
            points = buckets[group]["points"]
            tints = buckets[group]["tints"]
        if points.is_empty():
            # The last morph can be empty. Publish a new chunk's completed
            # section without waiting for other sections in that case too.
            if streaming and morph==GEOMETRY.MORPH_COUNT-1 and not _chunks.has(id):
                node.visible = true
                sections[section].visible = true
            continue
        # Bound each runtime allocation. Editor and direct diagnostic builds
        # keep their original single MultiMesh per morph.
        var offset := 0
        while offset<points.size():
            var batch := node if not streaming and morph==0 and offset==0 else MultiMeshInstance3D.new()
            if batch!=node:
                batch.name = "BotanicalMorph%dPart%d" % [morph,offset]
                if streaming:
                    sections[section].add_child(batch)
                else:
                    node.add_child(batch)
            var mm := MultiMesh.new()
            mm.transform_format = MultiMesh.TRANSFORM_3D
            var mesh := _meshes[tier*GEOMETRY.MORPH_COUNT+morph] as ArrayMesh
            mm.mesh = mesh
            mm.use_colors = true
            mm.use_custom_data = true
            var capacity := _stream_batch_capacity if streaming else points.size()
            var part_count := mini(capacity,points.size()-offset)
            mm.instance_count = part_count
            var packed := PackedFloat32Array()
            packed.resize(part_count*GRASS_INSTANCE_FLOATS)
            for i in range(part_count):
                if streaming and i>0 and i%64==0 and float(Time.get_ticks_usec()-slice_started)>=build_budget_ms*1000.0:
                    var slice_usec := Time.get_ticks_usec()-slice_started
                    active_usec += slice_usec
                    _slice_peak_ms = maxf(_slice_peak_ms,float(slice_usec)/1000.0)
                    _slice_count += 1
                    await _next_stream_frame()
                    if generation!=_stream_generation or not is_inside_tree():
                        if is_instance_valid(node):
                            _discard_stream_stage(node)
                        return
                    if not _wanted.has(id) or int(_wanted[id])!=tier:
                        _discard_stream_stage(node)
                        _stream_busy = false
                        _stream_finished_frame = Engine.get_process_frames()
                        return
                    slice_started = Time.get_ticks_usec()
                _write_grass_instance(packed,i,points[offset+i],tints[offset+i])
            # Do not add a renderer submission to a slice that already used
            # its CPU budget, or submit two streamed batches in one frame.
            var submit_frame := Engine.get_process_frames()
            if streaming and (_last_submission_frame==submit_frame or float(Time.get_ticks_usec()-slice_started)>=build_budget_ms*1000.0):
                var slice_usec := Time.get_ticks_usec()-slice_started
                active_usec += slice_usec
                _slice_peak_ms = maxf(_slice_peak_ms,float(slice_usec)/1000.0)
                _slice_count += 1
                _submission_deferred_count += 1
                while Engine.get_process_frames()==submit_frame:
                    await _next_stream_frame()
                    if generation!=_stream_generation or not is_inside_tree():
                        if is_instance_valid(node):
                            _discard_stream_stage(node)
                        return
                    if not _wanted.has(id) or int(_wanted[id])!=tier:
                        _discard_stream_stage(node)
                        _stream_busy = false
                        _stream_finished_frame = Engine.get_process_frames()
                        return
                slice_started = Time.get_ticks_usec()
            var submit_started := Time.get_ticks_usec()
            mm.buffer = packed
            batch.multimesh = mm
            if streaming:
                batch.set_meta("handoff_prefix",prefix)
                batch.set_meta("handoff_offset",offset)
                batch.set_meta("grass_morph",morph)
            var submission_ms := float(Time.get_ticks_usec()-submit_started)/1000.0
            _submission_call_peak_ms = maxf(_submission_call_peak_ms,submission_ms)
            if streaming:
                _record_stream_submission(submission_ms,part_count)
            _submission_count += 1
            _submission_max_bytes = maxi(_submission_max_bytes,packed.size()*4)
            _last_submission_frame = Engine.get_process_frames()
            batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            batch.extra_cull_margin = 0.5
            batch_count += 1
            triangles += part_count*floori(float(mesh.surface_get_array_index_len(0))/3.0)
            offset += part_count
            if streaming:
                var slice_usec := Time.get_ticks_usec()-slice_started
                active_usec += slice_usec
                _slice_peak_ms = maxf(_slice_peak_ms,float(slice_usec)/1000.0)
                _slice_count += 1
                await _next_stream_frame()
                if generation!=_stream_generation or not is_inside_tree():
                    if is_instance_valid(node):
                        _discard_stream_stage(node)
                    return
                if not _wanted.has(id) or int(_wanted[id])!=tier:
                    _discard_stream_stage(node)
                    _stream_busy = false
                    _stream_finished_frame = Engine.get_process_frames()
                    return
                slice_started = Time.get_ticks_usec()
        if streaming and morph==GEOMETRY.MORPH_COUNT-1 and not _chunks.has(id):
            node.visible = true
            sections[section].visible = true
    if not litter_points.is_empty():
        var litter_groups: Array = []
        for section in range(section_count):
            litter_groups.append([])
        for point in litter_points:
            var section := int(point.origin.x>=rect.size.x*0.5) if streaming else 0
            litter_groups[section].append(point)
        for section in range(section_count):
            var group: Array = litter_groups[section]
            if group.is_empty():
                continue
            var litter := MultiMeshInstance3D.new()
            litter.name = "GroundLitter"
            litter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            if streaming:
                sections[section].add_child(litter)
            else:
                node.add_child(litter)
            var mm := MultiMesh.new()
            mm.transform_format = MultiMesh.TRANSFORM_3D
            mm.mesh = _litter_mesh
            mm.use_custom_data = true
            mm.instance_count = group.size()
            for i in range(group.size()):
                mm.set_instance_transform(i,group[i])
                mm.set_instance_custom_data(i,Color(0.0,0.0,1.0,0.0))
            litter.multimesh = mm
            litter.extra_cull_margin = 0.05
            litter_batch_count += 1
    if streaming:
        var handoff := await _publish_streamed_tier(id,tier,node,sections,generation,slice_started,active_usec)
        if handoff.is_empty():
            return
        slice_started = int(handoff["slice_started"])
        active_usec = int(handoff["active_usec"])
    else:
        if _chunks.has(id):
            _rebuild_count += 1
        _drop(id)
        add_child(node)
    if streaming:
        _stream_stage = null
    _chunks[id] = {"node":node,"tier":tier,"count":total,"batches":batch_count,"triangles":triangles,"litter":litter_points.size(),"litter_batches":litter_batch_count}
    var final_usec := Time.get_ticks_usec()-slice_started
    var elapsed := float(active_usec+final_usec)/1000.0
    if streaming:
        # A replan during sampling may have queued this same ID again.
        _pending.erase(id)
        _slice_peak_ms = maxf(_slice_peak_ms,float(final_usec)/1000.0)
        _slice_count += 1
        _stream_busy = false
        _stream_finished_frame = Engine.get_process_frames()
    _build_total += 1
    _build_peak_ms = maxf(_build_peak_ms,elapsed)
    _build_samples.append(elapsed)
    if _build_samples.size()>120:
        _build_samples.pop_front()

func stats() -> Dictionary:
    var instances := 0
    var tiers := [0,0,0]
    var batches := 0
    var triangles := 0
    var litter := 0
    var litter_batches := 0
    for item in _chunks.values():
        instances += int(item["count"])
        tiers[int(item["tier"])] += 1
        batches += int(item["batches"])
        triangles += int(item["triangles"])
        litter += int(item["litter"])
        litter_batches += int(item.get("litter_batches",1 if int(item["litter"])>0 else 0))
    var sorted := _build_samples.duplicate()
    sorted.sort()
    var p95 := 0.0 if sorted.is_empty() else float(sorted[ceili(sorted.size()*0.95)-1])
    return {"resident":_chunks.size(),"pending":_pending.size(),"retired_chunks":_retired_chunks.size(),"stream_busy":_stream_busy,"slice_peak_ms":_slice_peak_ms,"slice_count":_slice_count,"instances":instances,"tiers":tiers,
        "batches":batches+litter_batches,"triangles":triangles+litter*4,"litter":litter,
        "grass_batches":batches,"grass_triangles":triangles,"build_total":_build_total,
        "submission_count":_submission_count,"submission_deferred_count":_submission_deferred_count,"cached_tier_reuses":_cached_reuses,"cached_tiers":int(not _cached_tier.is_empty()),
        "submission_call_peak_ms":_submission_call_peak_ms,"submission_max_bytes":_submission_max_bytes,
        "stream_batch_capacity":_stream_batch_capacity,"capacity_changes":_capacity_changes,
        "build_peak_ms":_build_peak_ms,"build_p95_ms":p95,"build_sample_count":sorted.size(),
        "plan_peak_ms":_plan_peak_ms,"rebuild_count":_rebuild_count,"eviction_count":_eviction_count,"cap_limited":_cap_limited,
        "interaction":_disturbance.stats(),"interaction_updates":_interaction_updates,"interaction_peak_ms":_interaction_peak_ms,
        "interaction_uploads":_interaction_uploads,"interaction_uploaded_segments":_interaction_uploaded_count}





