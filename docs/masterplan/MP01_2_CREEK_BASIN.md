# MP-01.2 — Creek basin, floodplain and erosion

Reference: [approved V3 masterplan](../../concept-art/01-crossroads/crossroads-village-masterplan-v3.png). Its western corridor shows a creek with alternating rocky bends, irregular low ground and wooded buffers, not a uniform trench. This candidate develops the original ~400 m central reach; it does not yet build the second crossing or extended watercourse.

## Changes
- Variable left/right bank widths (nominal 4.5–7.5 m from center) and wider irregular flood terrace transitions, varying along the channel. Broad bed fits the existing 2 m physical triangle grid. Bend-dependent shallow gravel shelves and pool depth modulate the bed; the water grade remains unchanged.
- Original bridge reach is unchanged within 8 m of its station, with a 20 m blending zone. All new grading fades before the western track and at the original core boundaries. No mission anchors, road centerlines or property sites are relocated.
- Shoreline mesh now brackets the first dry bank rather than assuming a distant fixed point is dry. Bank vegetation uses the same shared width functions, with water and path clearance. Existing ordinary vegetation exclusion follows the new bank.
- Earth shader follows the same bend, bank and flood-width formulas for mottled wet ground, gravel shelves and erosion-related stone. No external assets.
- Survey exporter adds cross sections at 20 m longitudinal intervals, sampled on the physical heightfield. Focused smoke asserts channel depth, variable width, bank height, planting exclusion and protected bridge grade.

## Review
Compare actual aerial and eye-height captures against V3; inspect bridge, low terraces, meadow transitions and each bend. Execute the existing creek and masterplan smoke tests and the survey exporter. Source and math review only; no engine execution, collision/traversal or rendered acceptance. This is a staged candidate on PR #63, not approval or a merge. MP-01.1 visual acceptance remains open. MP-02 retains full creek continuation, second crossing, water detail/audio and hydrology/traversal gates.

## Second realism pass — rocky shallows and depth-aware water

- Added localized riffle shallows within the same monotone water grade; bridge exclusion remains. Low dry terrace lips are bounded above ordinary water level, reducing isolated wet pockets immediately outside the channel.
- Water geometry now has eight transverse cells per longitudinal station. Actual sampled bed depth, riffle weight and shore proximity are encoded in vertex colors. The opaque Compatibility shader uses these to distinguish shallow gravel-colored water, darker pools, subdued broken riffle highlights and shore ripples. No simulated fluid, transparency or real foam claimed.
- The first shoreline intersection must be bracketed by a dry point. Unbracketed rows are counted and omitted instead of spanning an invented bank; inspect any resulting gaps. Existing terrain-matched crossing remains untouched.
- Reuse existing mossy granite and stone scatter meshes in deterministic groups on depositional shelves and bank edges. Small decorative rocks only, spatially batched and excluded from the bridge approaches and travel routes. Actual accepted counts printed at runtime, no new collision hazards.
- Expanded creek smoke checks for physical shoreline intersections, mesh vertex-color channel coverage, riffle and depth range, stone batches and bridge exclusion. These assertions are authored, not executed; rendered quality, collision and continuity remain pending.

This pass deliberately leaves full creek extension, second crossing and environmental water audio to MP-02. MP-01.2 remains open for owner review against the approved artwork.

## Third pass — real-render review preparation

The approved image shows broken rocky runs, dark pools, woodland-enclosed banks, a timber bridge and uneven floodplain margins. Direct inspection of that image informed the review camera selection. Fix source-level water flow phase instability (blend constant-speed waves rather than multiply elapsed time by a varying spatial rate) and detect every missing shoreline row in the central 360 m reach. The focused creek smoke now fails if any central row is missing.

Run `powershell -ExecutionPolicy Bypass -File .\\tools\\Review-CrossroadsCreek.ps1` from a clean checkout of this PR. The script imports the project, runs creek and masterplan smokes, then captures 16 real Godot views using the actual full Crossroads scene and an ephemeral profile. Controlled day and moon lighting are labeled separately from production night with review flashlight. Capture both bridge views, north bend and south flood terrace in all three modes, plus oblique and north-up aerial in day/moon. Output is outside the repo by default, in LocalAppData/Ashfall/MasterplanReview, with revision, renderer, positions, geometry counters and logs. No save or main changes. The capture harness is not a walkthrough or performance benchmark.

**Verification status:** Godot is unavailable in the current session; the harness and smoke changes have not been run. No actual renders, test passes or visual acceptance are claimed. Use the resulting PNGs to compare against V3 before progressing. Do not add synthetic illustrations as evidence.
