extends RefCounted
## D11: opportunities, not orders. No threat, player, world or ledger reference.
## Existing D06 owns source selection, playback and per-source cooldown.
const CONTACT_QUIET := 45.0
const PAUSE_QUIET := 28.0
const ZONE_RADIUS := 26.0
const SAFETY = preload("res://scripts/levels/crossroads_safehouse_contrast.gd")
const PROTECTED_SOUTH := SAFETY.SOUTH_LIMIT
const UTILITY_APPROACH_Z := -83.0
const UTILITY_BUFFER := 26.0
const OPTIONAL_ZONES := [Vector2(-16,-163),Vector2(17,48)]
var rng := RandomNumberGenerator.new()
var remaining := 28.0
var opportunities := 0
var open_now := false

func begin(seed_value: int) -> void:
    rng.seed = seed_value
    remaining = rng.randf_range(18.0,34.0)
    opportunities = 0
    open_now = false

static func zone_allowed(at: Vector3) -> bool:
    if not at.is_finite() or at.z>=PROTECTED_SOUTH or absf(at.z-UTILITY_APPROACH_Z)<=UTILITY_BUFFER:
        return false
    var horizontal := Vector2(at.x,at.z)
    for center in OPTIONAL_ZONES:
        if horizontal.distance_squared_to(center)<=ZONE_RADIUS*ZONE_RADIUS:
            return true
    return false

func advance(delta: float,at: Vector3,field_control: bool,inside: bool,contact: bool) -> bool:
    open_now = false
    if not is_finite(delta) or delta<=0.0:
        return false
    if contact:
        remaining = maxf(remaining,CONTACT_QUIET)
        return false
    if not field_control or inside or not zone_allowed(at):
        remaining = maxf(remaining,PAUSE_QUIET)
        return false
    remaining = maxf(0.0,remaining-delta)
    open_now = remaining<=0.0
    return open_now

func note_cue() -> void:
    if not open_now:
        return
    opportunities += 1
    remaining = rng.randf_range(35.0,70.0)
    open_now = false
