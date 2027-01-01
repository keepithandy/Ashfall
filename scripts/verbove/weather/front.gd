extends RefCounted
## All rates in real seconds. Weather uses its own RNG, independent of loot,
## threats, footsteps and the solar clock. Wet surfaces lag the passing front.
signal discharge(source:Vector3, metres:float)
enum Mode { DRY, RAIN, STORM, LIGHT, HEAVY }
const TARGETS := [Vector3.ZERO,Vector3(.71,.55,.36),Vector3.ONE,Vector3(.63,.16,.11),Vector3(.87,.94,.76)]
const SOUND_SPEED := 343.
const CLOUD_LEAD := .55
const MIN_DRY_SECONDS := 4. * 60.
const MEAN_EXTRA_DRY_SECONDS := 9. * 60.
const RAIN_DECK := .69
const MAX_SIGHT_LOSS := .40
# Effective light on a silhouette. The brief bright core is followed by a
# softer tail, ending when even a nearby strike stops casting shadows.
const LIGHTNING_CORE := .14
const LIGHTNING_END := .40
# Times in the original recordings. The far roll has a long, quiet lead-in.
# A pitch change stretches the window and the matching sound by the same amount.
class Roll:
    var clip: String
    var pitch: float
    var gain_db: float
    var start: float
    var peak: float
    var envelope: Vector4 # attack start, full cover, release start, end

    func _init(now:float,metres:float,rate:float) -> void:
        start=now
        pitch=rate
        gain_db=clampf(.6-8.5*log(metres/500.)/log(10.),-9.,.65)
        peak=lerpf(.80,.35,smoothstep(480.,2600.,metres))
        if metres<690.:
            clip="near"
            envelope=Vector4(.0,.09,2.10,3.05)
        elif metres<1660.:
            clip="ridge"
            envelope=Vector4(.04,.18,1.85,2.85)
        else:
            clip="far"
            envelope=Vector4(3.37,3.68,5.66,7.21)

    func masking(now:float) -> float:
        var t:=(now-start)*pitch
        return peak*smoothstep(envelope.x,envelope.y,t)*(1.-smoothstep(envelope.z,envelope.w,t))

var rolls:Array[Roll]=[]
var sight_loss:=0.
var footstep_mask:=0.
var rng:=RandomNumberGenerator.new()
var mode:=Mode.DRY
var automatic:=true
var state:=Vector3.ZERO
var film:=0.
var rain:=0.
var wind:=Vector2.ZERO
var gust:=0.
var phase:=Vector2.ZERO
var seconds:=0.
var flash:=0.
var lightning:=0. # Physical illumination, independent of the display preference.
var _peak_light:=0.
var channel:=0.
var bearing:=Vector3.FORWARD
var bolt_seed:=0.
var strike_at:=Vector3.ZERO
var thunder_due:=-1.
var strikes:=0
var _start:=Vector3.ZERO
var _age:=0.
var _duration:=0.
var _deck_ready:=true
var _hold:float
var _next_strike:=INF
var _flash_age:=10.
var _energy:=0.
var _bearing_angle:=0.
var _retreat:=false

func _init() -> void:
    rng.randomize()
    _hold=_dry_interval()

func _dry_interval() -> float:
    # Roll once per dry spell. After the quiet opening the chance of rain
    # stays constant per minute, even if a whole village day passes dry.
    return MIN_DRY_SECONDS-MEAN_EXTRA_DRY_SECONDS*log(maxf(rng.randf(),.000001))

func change(next:Mode, transition:=6., cycle:=false) -> void:
    automatic=cycle
    _start=state
    _age=0.
    # Even preview overrides must show the sky arriving before new precipitation.
    _duration=maxf(.0,transition) if next==Mode.DRY else maxf(1.,transition)
    _deck_ready=is_equal_approx(state.x,TARGETS[next].x)
    mode=next
    _hold=_dry_interval() if next==Mode.DRY else rng.randf_range(43.,94.)
    if next==Mode.STORM:
        _hold=rng.randf_range(75.,167.)
        _next_strike=seconds+_duration*.7+rng.randf_range(4.,8.)
    else:
        _next_strike=INF
    if _duration==0.:
        state=TARGETS[next]
        film=state.y
        _conditions(0.)

func _cycle() -> void:
    if mode==Mode.DRY:
        _retreat=false
        change(Mode.LIGHT if rng.randf()<.45 else Mode.RAIN,rng.randf_range(18.,54.),true)
    elif mode==Mode.LIGHT:
        change(Mode.DRY if _retreat or rng.randf()<.40 else Mode.RAIN,24.,true)
    elif mode==Mode.HEAVY:
        change(Mode.STORM,18.,true)
    elif mode==Mode.STORM:
        _retreat=true
        change(Mode.RAIN,32.,true)
    elif _retreat:
        change(Mode.LIGHT,16.,true)
    elif rng.randf()<.25:
        change(Mode.DRY,37.,true)
    else:
        change(Mode.HEAVY,19.,true)

func _conditions(dt:float) -> void:
    var buffeting:=.47+.24*sin(seconds*.71)+.18*sin(seconds*1.41+.3)+.11*cos(seconds*.127)
    gust=clampf(state.z*(.44+.64*buffeting),0.,1.)
    rain=clampf(state.y*(.79+.24*buffeting+.07*cos(seconds*.32)),0.,1.)
    # Follow the actual front through transitions, without flickering in and
    # out of pursuit on each gust. Damp ground and ordinary showers do not hide you.
    sight_loss=MAX_SIGHT_LOSS*smoothstep(.56,1.,state.y)
    var angle:=.46+.21*sin(.092*seconds)+.071*sin(.46*seconds)
    wind=Vector2.from_angle(angle)*(gust*4.36+state.y*.66)
    # The upper air moves before a gust reaches the player.
    phase+=(wind+Vector2(1.8,.8)*state.x)*dt*.016
    var target:=minf(1.,rain*1.38)
    film=move_toward(film,target,dt*(.044 if film<target else .009))

# Density and layer height in metres. Use the field's solar orbit so pausing
# or previewing another hour needs no second clock or extra weather rolls.
func ground_fog(hour:float,sun_y:float) -> Vector2:
    if hour>=10.5 and hour<=15.5:return Vector2.ZERO
    # One layer spans midnight. Low sun cools the ground in the evening.
    # The overnight bank thickens again just before dawn, then burns off.
    var sheltering:=clampf(.74*state.x+.42*film,0.,1.)
    const OVERNIGHT:=.66
    var layer:float
    if hour>15.5:
        var cooling:=1.-smoothstep(-.105,lerpf(.215,.255,sheltering),sun_y)
        layer=cooling*smoothstep(15.5,16.25,hour)*lerpf(.88,OVERNIGHT,smoothstep(19.5,24.,hour))
    else:
        var warming:=smoothstep(.018,lerpf(.355,.455,sheltering),sun_y)
        layer=lerpf(OVERNIGHT,1.,smoothstep(4.7,6.15,hour))*(1.-warming)*(1.-smoothstep(9.,10.5,hour))
    # Sustained wind disperses the layer without flicker on individual gusts.
    var calm:=(1.-smoothstep(.10,.76,state.z))*(1.-smoothstep(.16,.92,state.y))
    layer*=calm
    return Vector2(layer*(1.+.38*film),sqrt(layer)*(3.65+.72*film))

func lightning_cue() -> bool:
    # Hold the text a little longer than the light for readability.
    return thunder_due>=0. and _flash_age<.68

func can_test_strike() -> bool:
    return storm_ready() and thunder_due<0. and _flash_age>=4.

func storm_ready() -> bool:
    return mode==Mode.STORM and _deck_ready and state.x>=.999 and state.y>=.6

func _advance_front() -> void:
    var target:Vector3=TARGETS[mode]
    if _duration<=0.:
        state=target
        return
    var t:=clampf(_age/_duration,0.,1.)
    # Leave a rain ceiling in place until the last drops have stopped.
    var clearing:=mode==Mode.DRY and _start.y>0.
    var deck:=minf(_start.x,RAIN_DECK-.08) if clearing else target.x
    var end_rain:=.83 if clearing else 1.
    var cover:=lerpf(_start.x,deck,smoothstep(0.,CLOUD_LEAD,t))
    var effects:=smoothstep(CLOUD_LEAD,end_rain,t)
    if not _deck_ready:
        # Even a long frame must present the new sky before starting the rain.
        effects=0.
        _deck_ready=t>=CLOUD_LEAD or is_equal_approx(t,CLOUD_LEAD)
    state=_start.lerp(target,effects)
    state.x=lerpf(cover,0.,smoothstep(end_rain,1.,t)) if clearing and effects>=1. else cover
    if t>=1. and effects>=1.:
        state=target

func strike(eye:Vector3, direction:Vector3, metres:float, visible:bool) -> void:
    if not storm_ready() or thunder_due>=0. or not is_finite(metres) or metres<=0.:return
    bearing=Vector3(direction.x,.0,direction.z).normalized()
    if bearing.is_zero_approx():bearing=Vector3.FORWARD
    strike_at=eye+bearing*metres
    bearing=(bearing+Vector3.UP*.24).normalized()
    bolt_seed=rng.randf_range(1.,73.)
    _flash_age=0.
    var intensity:=clampf(550./metres,.26,.91)
    _peak_light=sqrt(intensity/.91)
    lightning=_peak_light
    _energy=intensity if visible else 0.
    channel=1. if visible and metres<1850. else 0.
    flash=_energy
    thunder_due=seconds+metres/SOUND_SPEED
    _next_strike=seconds+rng.randf_range(12.,28.)
    strikes+=1

func advance(dt:float,eye:Vector3,allow_flash:bool) -> void:
    seconds+=dt
    _age+=dt
    if automatic and _age>=_duration+_hold:_cycle()
    _advance_front()
    _conditions(dt)
    if not allow_flash:
        _energy=0.
        channel=0.
    _flash_age+=dt
    flash=_energy*exp(-_flash_age*9.) if _flash_age<.72 else 0.
    lightning=_peak_light*(1.-smoothstep(LIGHTNING_CORE,LIGHTNING_END,_flash_age)) if thunder_due>seconds else 0.
    if thunder_due>=0. and seconds>=thunder_due:
        thunder_due=-1.
        var distance:=maxf(1.,eye.distance_to(strike_at))
        # Reuse the strike's seed, independent of the mixer's random loop starts.
        rolls.append(Roll.new(seconds,distance,remap(bolt_seed,1.,73.,.91,1.075)))
        discharge.emit(strike_at,distance)
    # A new strike must not cancel a rumble already in progress. Never stack
    # multipliers or derive gameplay from the player's volume/accessibility settings.
    footstep_mask=0.
    for i in range(rolls.size()-1,-1,-1):
        var roll:=rolls[i]
        if (seconds-roll.start)*roll.pitch>=roll.envelope.w:
            rolls.remove_at(i)
        else:
            footstep_mask=maxf(footstep_mask,roll.masking(seconds))
    if seconds>=_next_strike and storm_ready():
        _bearing_angle+=rng.randf_range(-1.5,1.5)
        var axis:=Vector2.from_angle(_bearing_angle-.76)
        var distance:=rng.randf_range(360.,2900.)
        strike(eye,Vector3(axis.x,0.,axis.y),distance,allow_flash)
