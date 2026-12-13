# MP-06 Woodland V4 — Living woodland atmosphere

Staged on PR #71. No merge authorization. V1–V3 passed the complete workflow at 85f759e (run 48866636319). V2 source survey accepted 942 floor objects; this is not a whole-level measured count.

## Motion and light
Dedicated tree-only foliage and textured bark shaders share a directional, height-weighted displacement function with world-root phase and the existing grass's 35-degree wind direction. Root and lower trunk remain stationary; foliage adds subtle near-camera tip flutter with distinct pine and deciduous amplitudes. Triplanar bark albedo, normal, roughness and AO use the existing repository textures. Shader changes preserve original lighting levels and cast-shadow settings, so animated local crowns can cast moving moonlit silhouettes; no added light, fog or darkness. Far vegetation remains non-shadow-casting. Normal deformation and branch/leaf flutter are approximate, not physical simulation; inspect visual attachment and bark appearance.

## Ambient sound and leaves
Collect accepted species anchors directly from background, local and countryside scatter (including infill once, not both LODs). Aggregate cells of 48m with at least three trees; use at most two nearby spatial wind voices with fade-out before reassignment, different original synthesized pine/deciduous loops, and one infrequent creak voice at 22–49s intervals when close outdoors. Replaces the four legacy localized forest-loop emitters, preserving existing forest/wind/room beds, footsteps, creek audio and master volume. No new field_noise emission or threat callbacks. Indoor attenuation follows existing indoor detection, not new occlusion geometry. Sounds are synthesized candidates, not field recordings; listening acceptance pending.

Pool of 12 original curved low-profile leaves, spawned sparsely from nearby broadleaf anchors only, with wind drift, tumble, short lifetime and terrain contact retirement. No collision, shadow, pickup, persistence or gameplay signal. This is a sparse visual effect, not seasonal accumulation. The pool and audio are runtime-only; the separate moonlight review scene exercises leaf motion without production terrain.

## Acceptance
Preserve V1–V3 tests and graphical preview. V4 adds tests for zone composition, PCM determinism, loop and creak bounds, fall trajectory, pool ownership, indoor suppression, resource cleanup, and coordinated wind material parameters. These tests are not a live audio audition, visual approval, or Windows benchmark. Shader compilation and all exact-head CI checks are required before any later integration approval.
