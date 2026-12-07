# Environmental Realism 01 — integration candidate

ER-01, ER-02 and ER-03 are combined for one production acceptance pass. Original PRs #30, #31 and #32 remain available for history. This integration commit preserves all three parent histories and resolves shared test and workflow edits.

## Included
- Five vegetation stamps and fourteen ground/debris presets.
- Twenty candidate dressing locations with production clearance checks.
- Fitted wall weathering, roof variation and individual fence-board colors.
- All 45 reusable scenes and both renderer review gates (14 vegetation and 28 ground-detail views).
- Existing production physics, startup, geometry, sky, threat, audio and persistence gates.

## Correctness repair
An earlier ER-02 library run reported a runtime typed-array assignment failure for debris kinds. Build the typed list explicitly instead of assigning the result of an untyped conditional expression. The combined library test still exercises every preset, repeatability and all five mixed material groups.

## Acceptance
The integrated candidate needs its own complete acceptance run; inspect screenshots and perform a target-PC walkthrough separately. Graphical import excludes only the exact previously observed Linux desktop appearance probe, preserving the original log and all unrelated failures. No merge to main until accepted. No monsters or gameplay rules are changed.

ER-03 follow-up: fitted sill runoff now uses per-face mesh attributes; no additional wall draw calls. Geometry acceptance tests exercise projection and orientation. An opt-in real-level architectural capture mode is included. The screenshot inspection remains pending.

## Production vegetation pilot

Ten candidates now attempt actual Crossroads placement using the reusable ER-01 stamp scene with restrained density. Existing level clearance checks and overlap checks against ER-02 ground stamps reject unsuitable sites. Existing vegetation is unchanged; this is additive and limited, not a full replacement. The actual accepted count can be lower. Batches have a 65 m visibility cutoff with a 6 m margin; no new collision or changes to the layout RNG. The production smoke checks count, clearance, road exclusions, nonempty batches and range. Actual overlap with pre-existing vegetation remains a visual review item.

The real-level asset review supports `ASHFALL_REVIEW_STAMPS=1` to inspect accepted vegetation and ground stamps at their actual coordinates. Use the existing capture script with `ASHFALL_SCREENSHOT_DIR` set; optional `ASHFALL_REVIEW_DAY=1` for inspection lighting. Real-level captures and target-PC performance remain pending.
