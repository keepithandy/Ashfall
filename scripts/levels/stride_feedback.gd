extends RefCounted
## Shared presentation constants. No world contacts or sound events.
const VIEW_SCALE := 0.48
const RAISE_SPEED := 4.5
# Both items rise from the same resting pose, then follow the beam's stride and look lag.
static func carry_pose(beam: Transform3D, raised: float) -> Transform3D:
    var lowered := Transform3D(Basis.from_euler(Vector3(-0.50, 0.23, -0.12)), Vector3(0.274, -0.48, -0.24))
    var lit := beam.translated_local(Vector3.FORWARD * 0.23)
    return lowered.interpolate_with(lit, smoothstep(0.0, 1.0, raised))

# Shape just the four concrete recordings once. The hard click is in the
# first 15 ms. Let the body of each take come through after the heel strike.
static func soften_boot(source: AudioStream) -> AudioStreamWAV:
    var rate := AudioServer.get_mix_rate()
    var reader := source.instantiate_playback()
    reader.start()
    var frames := reader.mix_audio(1.0, ceili(source.get_length() * rate))
    reader.stop()
    var pcm := PackedByteArray()
    pcm.resize(frames.size() * 4)
    var filtered := Vector2.ZERO
    var low_pass := 1.0 - exp(-TAU * 2450.0 / rate)
    for i in frames.size():
        var time := float(i) / rate
        var attack := lerpf(0.23, 1.0, minf(1.0, time / 0.023)) * minf(1.0, time / 0.0015)
        filtered = filtered.lerp(frames[i], low_pass)
        var sample := (filtered * attack).clampf(-1.0, 1.0) * 32767.0
        pcm.encode_s16(i * 4, roundi(sample.x))
        pcm.encode_s16(i * 4 + 2, roundi(sample.y))
    var clip := AudioStreamWAV.new()
    clip.format = AudioStreamWAV.FORMAT_16_BITS
    clip.mix_rate = roundi(rate)
    clip.stereo = true
    clip.data = pcm
    return clip
