extends RefCounted
## Original synthesized contact sound, authored for Ashfall. No sampled material.
const RATE := 22050
static func make_step(hard: bool, variant: int) -> AudioStreamWAV:
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    var count := 5292
    var data := PackedByteArray()
    data.resize(count*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 31973+variant
    var filtered := 0.0
    for i in range(count):
        var t := float(i)/RATE
        var noise := rng.randf_range(-1.0,1.0)
        filtered = lerpf(filtered,noise,0.18 if hard else 0.045)
        var strike := sin(TAU*(110.0 if hard else 73.0)*t)*exp(-t*45.0)
        var texture := (noise*0.08 if hard else filtered*0.6)*exp(-t*24.0)
        var value := (strike*0.24+texture)*minf(1.0,t*500.0)*minf(1.0,(0.24-t)*100.0)
        data.encode_s16(i*2,roundi(clampf(value,-1.0,1.0)*32767.0))
    stream.data = data
    return stream

## Distinct original material contacts for a clean export. The existing
## soil/stone generator remains available for legacy and recorded-pack routing.
const SURFACES := ["grass","gravel","asphalt","wood","concrete","metal","wet_soil","shallow_water"]
static func make_surface_step(surface: String, variant: int) -> AudioStreamWAV:
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    var seconds := 0.24
    var count := ceili(seconds*RATE)
    var data := PackedByteArray()
    data.resize(count*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 72221+surface.hash()+variant*313
    var low := 0.0
    for i in range(count):
        var t := float(i)/RATE
        var raw := rng.randf_range(-1.0,1.0)
        low = lerpf(low,raw,0.12)
        var high := raw-low
        var heel := exp(-t*38.0)
        var scuff := sin(PI*t/seconds)*exp(-t*10.0)
        var value := 0.0
        match surface:
            "grass":
                value = 0.24*low*heel+0.11*high*scuff
            "gravel":
                var crunch := 0.35+0.65*pow(absf(sin(TAU*31.0*t)),3.0)
                value = 0.24*high*heel*crunch+0.22*low*scuff
            "asphalt":
                value = (0.16*high+0.14*low+0.12*sin(TAU*95.0*t))*heel
            "wood":
                value = (0.12*low+0.21*sin(TAU*(120.0+variant*4.0)*t)+0.07*sin(TAU*242.0*t))*exp(-t*25.0)
            "concrete":
                value = (0.13*high+0.19*sin(TAU*145.0*t))*heel
            "metal":
                value = 0.11*high*heel+(0.13*sin(TAU*310.0*t)+0.07*sin(TAU*487.0*t))*exp(-t*20.0)
            "wet_soil":
                value = 0.30*low*heel+0.13*low*scuff
            "shallow_water":
                value = 0.18*high*scuff+0.19*low*exp(-t*14.0)
        var envelope := minf(1.0,t*350.0)*minf(1.0,(seconds-t)*120.0)
        data.encode_s16(i*2,roundi(clampf(value*envelope,-1.0,1.0)*32767.0))
    stream.data = data
    return stream

## Give a no-pack threat a lower double impact, not the player's hard contact.
## Its existing positional emitter, cadence, gain and hearing rules are unchanged.
static func make_threat_step(variant: int) -> AudioStreamWAV:
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = RATE
    var seconds := 0.32
    var count := ceili(seconds*RATE)
    var data := PackedByteArray()
    data.resize(count*2)
    var rng := RandomNumberGenerator.new()
    rng.seed = 91831+variant*127
    var low := 0.0
    for i in range(count):
        var t := float(i)/RATE
        var raw := rng.randf_range(-1.0,1.0)
        low = lerpf(low,raw,0.08)
        var value := (0.35*sin(TAU*(63.0+variant*3.0)*t)+0.40*low)*exp(-t*21.0)
        if t>0.075:
            var tail := t-0.075
            value += (0.13*raw+0.17*sin(TAU*91.0*tail))*exp(-tail*37.0)*minf(1.0,tail*240.0)
        var envelope := minf(1.0,t*300.0)*minf(1.0,(seconds-t)*120.0)
        data.encode_s16(i*2,roundi(clampf(value*envelope,-1.0,1.0)*32767.0))
    stream.data = data
    return stream
