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
