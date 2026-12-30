# PLAYER-02 — Physical Embodiment

Status: proposed; implementation and acceptance pending. Independent workstream; do not displace AF04 ROUTES or bypass existing acceptance gates.

## Design contract
First-person exploration is primary. A grounded Eastern European civilian survivor, worn jacket, trousers, boots, optional gloves and modular backpack. Prioritize hands, sleeves, watch, torso and boots over facial detail. Reference Arma Reforger for body awareness, not asset copying. Concept imagery is an artistic target, not verified engine output. No third-person gameplay requirement.

## Work packages
| Keyword | Deliverable and exit evidence |
|---|---|
| PLAYER-02.0 | Audit PLAYER-01, current V2 controller, camera, rigs, grips, scenes, input bindings, renderer, licenses and performance. Pin main SHA; inventory reusable assets and regressions. |
| PLAYER-02.1 | Blender game-ready humanoid, correct proportions, neutral pose, articulated fingers, UVs, skin weights, source and GLB; inspect deformation and scale. |
| PLAYER-02.2 | Modular civilian clothing, boots, gloves, backpack and PBR maps; bake high-poly detail, document licenses, LODs and material slots. |
| PLAYER-02.3 | Anatomical eye-height camera with independent stabilized pivot, configurable FOV, near-plane and visibility controls; avoid head mesh clipping, exaggerated bob and permanent raised hands. |
| PLAYER-02.4 | Independent free look with configurable yaw/pitch limits, re-centering, remappable input, mouse sensitivity and body-relative movement preserved while looking away; verify interaction ray behavior. |
| PLAYER-02.5 | Align torso, hips, knees and boots with controller; feet underneath body, slope/stair contact, crouch and turn transitions; no forward-projecting feet, skating or camera penetration. |
| PLAYER-02.6 | Finger articulation, wristwatch inspection, physical flashlight and item grips, IK targets and attachment sockets; preserve charge and item state; test left/right hand coordination and clipping. |
| PLAYER-02.7 | Idle, walk, sprint, strafe, backward, crouch, transitions and landing; match V2 speed and stamina, use in-place animation unless controller contract explicitly supports otherwise. |
| PLAYER-02.8 | Pickup, inspect, use, eat/drink and contextual interactions; interrupt safely; gameplay transactions remain authoritative and exactly once. |
| PLAYER-02.9 | Isolated workshop with external orbit inspection, first-person/free-look modes, pose/grip previews, stairs/slopes, lighting and performance instrumentation. Capture screenshots and timings; exclude debug tooling from public exports. |
| PLAYER-02.10 | Integrate behind reversible visual selection; test safehouse and Crossroads, save compatibility, input, inventory, survival, extraction, threat, collision and Windows export. Owner acceptance before merge. |

## Architecture and asset budget
Preserve V2 movement, collision, stamina and gameplay authority; separate presentation from controller. One coherent skeleton preferred, with selective first-person mesh visibility and shadow handling; alternate presentation only if measured clipping requires it. Camera must not inherit uncontrolled head-bone motion. Free look must not alter movement heading until normal body-turn behavior resumes. Define interaction direction explicitly and test focus/selection while free looking. Keep existing model as fallback until acceptance.
Provisional budgets: 40–70k triangles for complete LOD0 character including hands; 2–4K texture sets, prioritize hands and sleeves, reduce where measured cost warrants. PBR albedo/normal/roughness; no mandatory renderer migration. Benchmark current Compatibility renderer first; Forward+ comparison only in workshop. Document draw calls, VRAM, CPU/GPU frame times and LOD costs; use project performance standards rather than claiming these budgets are validated. Blender source, GLB, texture sources and import settings must be reproducible.

## Acceptance matrix
- [ ] Neutral first-person view unobstructed; look down reveals anatomically aligned torso/legs/boots.
- [ ] Free look left/right/up/down, release/recenter, move and strafe without unwanted heading changes; test crouch and sprint transitions.
- [ ] No visible head interior, near-plane clipping, floating feet, excessive bob or grip penetration in normal use.
- [ ] Flashlight, watch, pickups and survival interactions retain gameplay state and cancellation behavior.
- [ ] External workshop inspection demonstrates coherent model and deformation; capture front/side/back and first-person screenshots.
- [ ] Matched baseline/candidate Windows runs on same hardware/settings/route record median and tail frame times, stutter, memory and draw calls; investigate regressions against existing PERF gates.
- [ ] Exact-revision parser/import/smoke/CI evidence, clean Windows export and human playtest; no fabricated passes.
- [ ] Source assets, licenses, import settings, controls, test instructions and rollback documented; owner approval recorded.

## Scope boundaries
Do not change world geometry, UI style, survival balance, extraction logic or saves except for demonstrated integration fixes. No unrelated PR merges. No cinematic face fidelity requirement. No unlicensed reference assets. Concept images must be added separately if binary upload is available; this text does not imply they are committed.
