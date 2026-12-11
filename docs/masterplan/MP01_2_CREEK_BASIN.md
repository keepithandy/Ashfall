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
