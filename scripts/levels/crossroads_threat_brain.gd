extends RefCounted
## Deterministic single-agent perception and behavior. World queries live in
## the controller, so timing and transitions can be tested without a renderer.
enum Mode { PATROL, INVESTIGATE, PURSUE, SEARCH, RETURN }
const WALK_HEARING := 14.0
const SPRINT_HEARING := 32.0
const CROUCH_HEARING := 4.5
const CASE_HEARING := 11.0
const OCCLUDED_HEARING := 0.35
const SIGHT_STANDING := 24.0
const SIGHT_CROUCHED := 13.0
const CLOSE_SIGHT := 3.5
const VIEW_DOT := 0.61
const LOST_SECONDS := 2.2
const SEARCH_SECONDS := 8.0
const INVESTIGATE_SECONDS := 14.0
# Provisional evidence lifetimes derived from existing behavior windows.
const SEEN_MEMORY_SECONDS := LOST_SECONDS+SEARCH_SECONDS
const HEARD_MEMORY_SECONDS := INVESTIGATE_SECONDS+SEARCH_SECONDS
const ATTACK_DISTANCE := 1.65
const ATTACK_DAMAGE := 22.0
const ATTACK_COOLDOWN := 1.4
const ATTACK_WINDUP := 0.35
const MISSED_ATTACK_COOLDOWN := 0.50
var mode := Mode.PATROL
var target := Vector3.ZERO
var last_seen := Vector3.ZERO
var last_heard := Vector3.ZERO
var seen_valid := false
var heard_valid := false
var seen_age := -1.0
var heard_age := -1.0
var target_modality := "none"
var visual_exposure := 0.0
var lost_time := 0.0
var investigate_time := 0.0
var search_time := 0.0
var attack_wait := 0.0
var windup_remaining := 0.0
var attack_pending := false
var missed_attacks := 0
var transition_count := 0
var heard_count := 0
var sight_count := 0
var attack_count := 0

static func hearing_radius(crouched: bool,sprinting: bool,inside: bool) -> float:
    var radius := CROUCH_HEARING if crouched else (SPRINT_HEARING if sprinting else WALK_HEARING)
    return radius*0.82 if inside else radius

static func audible(distance: float,radius: float,occluded: bool) -> bool:
    return distance <= radius*(OCCLUDED_HEARING if occluded else 1.0)

# Provisional D08 gameplay exposure, independent of screen brightness.
const MIN_NIGHT_EXPOSURE := 0.65
const OPEN_NIGHT_EXPOSURE := 0.90

static func night_exposure(road_offset: float) -> float:
    if not is_finite(road_offset):
        return OPEN_NIGHT_EXPOSURE
    return lerpf(OPEN_NIGHT_EXPOSURE,MIN_NIGHT_EXPOSURE,smoothstep(5.0,24.0,absf(road_offset)))

static func sight_candidate(distance: float,forward_dot: float,crouched: bool,exposure: float=1.0,transmission: float=1.0) -> bool:
    if not is_finite(distance) or distance<0.0 or not is_finite(forward_dot) or not is_finite(exposure) or not is_finite(transmission):
        return false
    # Atmospheric loss is separate from the minimum night exposure. A torch
    # can reveal the player's silhouette but cannot remove rain between actors.
    var reach := (SIGHT_CROUCHED if crouched else SIGHT_STANDING)*clampf(exposure,MIN_NIGHT_EXPOSURE,1.0)
    reach *= clampf(transmission,0.0,1.0)
    return distance<=CLOSE_SIGHT or (distance<=reach and forward_dot>=VIEW_DOT)

func reset(at: Vector3) -> void:
    mode = Mode.PATROL
    target = at
    last_seen = at
    last_heard = Vector3.ZERO
    _clear_evidence()
    visual_exposure = 0.0
    lost_time = 0.0
    investigate_time = 0.0
    search_time = 0.0
    attack_wait = 0.0
    windup_remaining = 0.0
    attack_pending = false
    missed_attacks = 0
    transition_count = 0
    heard_count = 0
    sight_count = 0
    attack_count = 0

func _enter(next: Mode,at: Vector3) -> void:
    if mode!=next:
        transition_count += 1
    mode = next
    target = at
    if next==Mode.INVESTIGATE:
        investigate_time = 0.0
    elif next==Mode.SEARCH:
        search_time = 0.0
    elif next==Mode.PURSUE:
        lost_time = 0.0
    elif next==Mode.RETURN or next==Mode.PATROL:
        _clear_evidence()

func _clear_evidence() -> void:
    seen_valid = false
    heard_valid = false
    seen_age = -1.0
    heard_age = -1.0
    target_modality = "none"

func _age_evidence(delta: float) -> void:
    if seen_valid:
        seen_age += delta
        if seen_age>=SEEN_MEMORY_SECONDS:
            seen_valid = false
            seen_age = -1.0
    if heard_valid:
        heard_age += delta
        if heard_age>=HEARD_MEMORY_SECONDS:
            heard_valid = false
            heard_age = -1.0

func _choose_evidence() -> bool:
    # Most recent eligible evidence wins; a tie favors visual evidence.
    if heard_valid and (not seen_valid or heard_age<seen_age):
        target = last_heard
        target_modality = "auditory"
        return true
    if seen_valid:
        target = last_seen
        target_modality = "visual"
        return true
    target_modality = "none"
    return false

func hear(at: Vector3) -> bool:
    if not at.is_finite():
        return false
    heard_count += 1
    last_heard = at
    heard_valid = true
    heard_age = 0.0
    if mode==Mode.PURSUE:
        # Sound never rewrites visual memory or resets visual contact loss.
        if lost_time>0.0:
            _choose_evidence()
        return true
    # A distinct sound may refine the investigation, but cannot indefinitely
    # extend the current investigation's original time budget.
    if mode!=Mode.INVESTIGATE:
        _enter(Mode.INVESTIGATE,at)
    target = at
    target_modality = "auditory"
    return true

func tick(delta: float,visible: bool,player_at: Vector3,crouched: bool,at_target: bool,silhouette_light: float=0.0) -> void:
    if not is_finite(delta) or delta<=0.0:
        return
    _age_evidence(delta)
    attack_wait = maxf(0.0,attack_wait-delta)
    if visible and player_at.is_finite():
        # A bright silhouette is quicker to recognize. Only recognition
        # accelerates. Pursuit, memory and attacks still use real field time.
        var contrast := clampf(silhouette_light,0.0,1.0) if is_finite(silhouette_light) else 0.0
        visual_exposure = minf(1.0,visual_exposure+delta*(1.0+2.5*contrast))
        if mode==Mode.PURSUE or visual_exposure>=(0.65 if crouched else 0.35):
            if mode!=Mode.PURSUE:
                sight_count += 1
                _enter(Mode.PURSUE,player_at)
            last_seen = player_at
            seen_valid = true
            seen_age = 0.0
            target = player_at
            target_modality = "visual"
            lost_time = 0.0
    else:
        visual_exposure = maxf(0.0,visual_exposure-delta*2.0)
        if mode==Mode.PURSUE:
            lost_time += delta
            if not _choose_evidence():
                _enter(Mode.RETURN,target)
            elif lost_time>=LOST_SECONDS:
                _enter(Mode.SEARCH,target)
    match mode:
        Mode.INVESTIGATE:
            investigate_time += delta
            if not _choose_evidence():
                _enter(Mode.RETURN,target)
            elif at_target or investigate_time>=INVESTIGATE_SECONDS:
                _enter(Mode.SEARCH,target)
        Mode.SEARCH:
            search_time += delta
            if search_time>=SEARCH_SECONDS or not _choose_evidence():
                _enter(Mode.RETURN,target)

# Called only after the controller exhausts a non-visible evidence route.
# This is a navigation failure, not a fabricated observation.
func abandon_unreachable_target() -> bool:
    if mode!=Mode.INVESTIGATE and mode!=Mode.SEARCH and not (mode==Mode.PURSUE and lost_time>0.0):
        return false
    _enter(Mode.RETURN,target)
    return true

func arrived_at_patrol() -> void:
    if mode==Mode.RETURN:
        _enter(Mode.PATROL,target)

func advance_attack(delta: float,distance: float,visible: bool) -> float:
    if not is_finite(delta) or delta<=0.0:
        return 0.0
    var eligible := mode==Mode.PURSUE and visible and is_finite(distance) and distance>=0.0 and distance<=ATTACK_DISTANCE
    if attack_pending:
        if not eligible:
            windup_remaining = 0.0
            attack_pending = false
            attack_wait = MISSED_ATTACK_COOLDOWN
            missed_attacks += 1
            return 0.0
        windup_remaining = maxf(0.0,windup_remaining-delta)
        if windup_remaining>0.0:
            return 0.0
        attack_pending = false
        attack_wait = ATTACK_COOLDOWN
        attack_count += 1
        return ATTACK_DAMAGE
    if eligible and attack_wait<=0.0:
        # No instantaneous hit when the player first enters attack range.
        attack_pending = true
        windup_remaining = ATTACK_WINDUP
    return 0.0
