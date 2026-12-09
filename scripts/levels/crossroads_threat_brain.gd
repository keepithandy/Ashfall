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
const ATTACK_DISTANCE := 1.65
const ATTACK_DAMAGE := 22.0
const ATTACK_COOLDOWN := 1.4
const ATTACK_WINDUP := 0.35
const MISSED_ATTACK_COOLDOWN := 0.50
var mode := Mode.PATROL
var target := Vector3.ZERO
var last_seen := Vector3.ZERO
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

static func sight_candidate(distance: float,forward_dot: float,crouched: bool) -> bool:
    return distance<=CLOSE_SIGHT or (distance<=(SIGHT_CROUCHED if crouched else SIGHT_STANDING) and forward_dot>=VIEW_DOT)

func reset(at: Vector3) -> void:
    mode = Mode.PATROL
    target = at
    last_seen = at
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

func hear(at: Vector3) -> void:
    heard_count += 1
    if mode==Mode.PURSUE:
        # During pursuit, a noise may update the last-known location but
        # cannot turn an audible event into line-of-sight contact.
        if lost_time>0.0:
            last_seen = at
            target = at
        return
    # Repeated nearby footsteps refine the target without perpetually
    # resetting the investigation timeout.
    if mode==Mode.INVESTIGATE and target.distance_to(at)<2.0:
        target = at
        return
    _enter(Mode.INVESTIGATE,at)

func tick(delta: float,visible: bool,player_at: Vector3,crouched: bool,at_target: bool) -> void:
    attack_wait = maxf(0.0,attack_wait-delta)
    if visible:
        visual_exposure = minf(1.0,visual_exposure+delta)
        if mode==Mode.PURSUE or visual_exposure>=(0.65 if crouched else 0.35):
            if mode!=Mode.PURSUE:
                sight_count += 1
                _enter(Mode.PURSUE,player_at)
            last_seen = player_at
            target = player_at
            lost_time = 0.0
    else:
        visual_exposure = maxf(0.0,visual_exposure-delta*2.0)
        if mode==Mode.PURSUE:
            lost_time += delta
            target = last_seen
            if lost_time>=LOST_SECONDS:
                _enter(Mode.SEARCH,last_seen)
    match mode:
        Mode.INVESTIGATE:
            investigate_time += delta
            if at_target or investigate_time>=14.0:
                _enter(Mode.SEARCH,target)
        Mode.SEARCH:
            search_time += delta
            if search_time>=SEARCH_SECONDS:
                _enter(Mode.RETURN,target)

func arrived_at_patrol() -> void:
    if mode==Mode.RETURN:
        _enter(Mode.PATROL,target)

func advance_attack(delta: float,distance: float,visible: bool) -> float:
    if delta<=0.0:
        return 0.0
    var eligible := mode==Mode.PURSUE and visible and distance>=0.0 and distance<=ATTACK_DISTANCE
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
