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
