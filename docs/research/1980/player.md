# Movement, hands and character

[Back to the plan](README.md) · [Measured results](measurements.md)

<a id="study-01"></a>

## 01 · First-person movement and stopping accuracy

**First milestone.** Keep the Crossroads controller. Test whether players can approach a shelf, stop within reach and inspect an item at a believable walking pace. Preserve the current outdoor travel speed until route time, stamina and detection have been checked together.

### Who moves the player

In `scenes/levels/crossroads.tscn`, the `Player` CharacterBody3D runs `scripts/levels/exploration_player.gd`. The script drives the capsule and handles contact. `Head` carries the camera, beam, arms and watch. The full body in `dev/labs/character/character.gd` receives simulated velocities and a constant grounded flag for pose review. Its gait preview cannot demonstrate actual braking or foot contact on a route.

Keep one physics update in charge of translation. After `move_and_slide()`, expose actual horizontal travel, grounded state, stance and landing impact to presentation. Godot integrates velocity over the physics step and can change it during collisions. Sample `get_real_velocity()` after the slide to measure achieved speed, especially on grades. The Movement lab currently displays `player.velocity` every 0.1 seconds, too coarsely for a braking test. [Godot 4.7 CharacterBody3D](https://docs.godotengine.org/en/4.7/classes/class_characterbody3d.html)

### What the current numbers imply

These are calculations from the checkout on level ground at 60 physics ticks per second, with no collision losses or harness discount. The [fixed-rate trials](measurements.md) verify the steady speeds and stopping distances on Windows Godot 4.7.2. Time to full speed and time to 95% are different measures. The project leaves the engine tick rate at its default. [Godot 4.7 Engine](https://docs.godotengine.org/en/4.7/classes/class_engine.html)

- Empty-pack walking, sprinting and crouching target 3.40, 5.60 and 1.65 m/s. Ground acceleration is 18 m/s², sprint acceleration 14, release braking 22, reversal braking 28 and gait deceleration 16. Sprint requires forward input, ground contact and more than 0.5 m/s of actual travel. In air the controller carries takeoff speed forward, steering at 3 m/s² or coasting down at 0.6 m/s².
- At 8 kg, `scripts/levels/crossroads_run_rules.gd` scales speed to 82% and the controller scales ground acceleration and braking to 65%. Applying the velocity change before each movement step predicts 12 ticks to reach walk speed empty and 15 full. After release, sum each remaining speed divided by 60 until stopped. From steady walking, the empty and full packs coast 0.235 and 0.249 m respectively. From sprint they coast 0.667 and 0.699 m. [Godot 4.7 Vector3.move_toward](https://docs.godotengine.org/en/4.7/classes/class_vector3.html)
- Sprint drain rises from 18 to 24.3 points/s. Exhaustion limits speed to 92% until 25 stamina. Recovery waits 0.8 seconds, then restores 12 points/s while moving or 18 at rest or crouched. In `scripts/levels/crossroads_expedition.gd`, `_apply_encumbrance()` multiplies stamina costs by 0.85 with a working upgraded harness. Energy, hydration and health scale recovery separately from 70% to 100%.

### One controlled trial

At unloaded walk speed the 0.91 m footfall spacing in `scripts/levels/crossroads_audio.gd` implies 224 steps/min. Sprint gives 275 at 1.22 m. For perspective, 16 experienced runners on a treadmill preferred about 113 steps/min walking at 1.45 m/s and 162 running at 2.91 m/s. This modern sample offers a pacing reference only. [Nijs and colleagues, cadence study](https://pmc.ncbi.nlm.nih.gov/articles/PMC7288070/)

In `dev/labs/movement/movement.tscn`, compare the default against a lab-only 1.80 m/s standing walk cap applied before mass scaling during the approach. Apply it to the non-sprint standing target speed only. Leave sprint, crouch, braking and step distance unchanged. A controlled analog input produced 119 camera phase steps/min and 0.059 m braking travel unloaded. Whether the slower approach helps people stop where they intend remains open. Avoid using `mobility_scale` to simulate slow walking because it also alters jump height.

Use **P** for 0, 4 and 8 kg. At each weight alternate settings for ten approaches each to the same grid line 5 m ahead. Use **R** between attempts. Log release tick, achieved speed, position at first stop and corrective taps. Compare the first stop to the line before any correction. Require at least 25% lower median absolute stopping error at every weight. Reject if a stationary player drains sprint stamina against a wall, a pack interaction releases a buffered jump, or `tests/smoke_player_movement.gd` fails. Before adoption, repeat the approach at the outdoor store cases in Crossroads and check interaction focus. Compare detection along the same patrol route. Fewer steps per second change the timing of threat stimuli.

### Input checks

Retain `Input.get_vector()` for capped diagonals and keep the modal input lock. Global input polling still sees keys consumed by the UI. [Godot 4.7 Input](https://docs.godotengine.org/en/4.7/classes/class_input.html) Test equal mouse travel at 720p and 1440p separately. The controller reads scaled `event.relative`. Compare captured `screen_relative` if measured yaw differs with window scaling. [Godot 4.7 mouse motion](https://docs.godotengine.org/en/4.7/classes/class_inputeventmousemotion.html)

<a id="study-02"></a>

## 02 · Steps, slopes and headroom in Crossroads

**Keep the existing capsule and test one step in both directions first.** Add optional fixtures under `Obstacles` in `dev/labs/movement/movement.tscn`, leaving the flat approach clear. Use the same dimensions in `tests/smoke_player_movement.gd`. Its isolated curbs already cover 14, 20, 28 and 35 cm. Repeated stairs, descents and low lintels above a step need separate tests.

### What the checkout establishes

`scenes/levels/crossroads.tscn` and `dev/shared/player.tscn` give `Player` a 32 cm radius, layer 2, default mask 1, 0.9 radian floor limit and 40 cm floor snap. In `scripts/levels/exploration_player.gd`, `_try_step()` tests a 29 cm lift and looks ahead at least 36 cm. At 60 Hz walking advances only 5.7 cm per tick. A distant tread can determine the lift. Adding 1.5 cm to a measured 28 cm rise also moves the body 5 mm beyond the vertical clearance tested. In the [stair experiment](measurements.md), the 20 and 28 cm rises on 32 cm treads blocked ascent at all three loads. The single ramps cleared every trial.

`project.godot` leaves 3D physics unspecified. Godot 4.7 maps `DEFAULT` to GodotPhysics3D and selects Jolt for newly created projects. Record the engine build, backend and tick rate before tuning. [Godot 4.7 project settings](https://docs.godotengine.org/en/4.7/classes/class_projectsettings.html) Retest separate terrain and sidewalk bodies after any backend change. Jolt’s internal edge handling stops at body boundaries. [Jolt collision differences](https://docs.godotengine.org/en/4.7/tutorials/physics/using_jolt_physics.html)

### Proposed collision experiment

1. Attempt ascent only from grounded, non-rising movement after jump handling. Sweep the active capsule through one tick’s horizontal motion with `test_move()`. Request several contacts. Require an opposing static face and exclude `AnimatableBody3D` doors, characters and tangential scrapes. Tests can return contacts without displacing the player. [PhysicsBody3D motion tests](https://docs.godotengine.org/en/4.7/classes/class_physicsbody3d.html)
2. Cast vertical rays at points 3 and 13 cm beyond that face. Require both to land on that obstacle’s walkable top. Accept rises over 2 cm through 29 cm. Try a 1 mm lift margin within the cap. Sweep up, across and down from temporary transforms. Confirm room along the actual tick path and a usable landing over the lip. Reject blocked lifts, thin rails and missing support. Commit only the tested vertical lift and let one `move_and_slide()` own horizontal travel. For repeated 16 cm rises with 32 cm runs, compare a single ramp collider. It avoids repeated edge contacts but sacrifices exact foot placement on individual treads.
3. Compare 29 cm snap against 40 cm. Measure drop from the last supported tread before the rounded capsule rolls off. Probe beneath the predicted centre before sliding. Reduce snap to the recovery margin over larger discontinuities until airborne. Reset that decision on reversal, jump or teleport. Godot 4.7.2 attempts automatic snap after losing floor contact from a grounded, non-rising start and allows 0.01 radians beyond the configured floor angle. [Godot 4.7.2 character solver](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/3d/physics/character_body_3d.cpp) Match that tolerance in the controller’s stricter cosine test.

### Restricted spaces

`set_crouched(false)` shifts the full standing query up 4.5 cm, requiring 1.825 m overhead. Test only the upper cap’s sweep from the 1.14 m crouch to 1.78 m standing. At radius 0.32 m the sphere centre rises from 0.82 to 1.46 m. The swept volume is one capsule of height 1.28 m centred 1.14 m above the feet. [Capsule dimensions](https://docs.godotengine.org/en/4.7/classes/class_capsuleshape3d.html) Use `intersect_shape()` during physics with mask 1 and self excluded. A motion cast alone ignores initial overlaps. [Space queries](https://docs.godotengine.org/en/4.7/classes/class_physicsdirectspacestate3d.html)

When crouching into a 1.30 m tunnel, limit camera height against the underside during eye easing. The capsule shrinks immediately. Check the camera near plane while looking up.

### Proposed acceptance gates

Repeat both directions straight and diagonally with 0, 4 and 8 kg. Log body position before `_try_step()` and after sliding, head displacement, floor contact, blocking collider and landing signals. Require ascent through 28 cm, rejection at 30 cm, grounded descent at 28 cm and actual airtime at 35 cm. A 20 cm step beneath a lintel 1.99 m above the lower floor should pass upright. Fail on false landing noise, head jumps of 8 cm or more on a curb at 60 Hz, climbing a 54° slope or stalling at 50°. From crouch, C and Space must refuse standing at 1.77 m clearance and allow it at 1.79 m without launching.

Extend the live walk in `tests/smoke_anchor_physics.gd` across the 2 m terrain grid, nominal 9 cm sidewalk, station `RampCollision` and `WesternCreek/AgriculturalCreekCrossing/FarmCrossingCollision` at Z 79. Enter `EntranceDetails/FrontWest` mid-swing. `scripts/levels/crossroads_benchmark_door.gd` samples 13 poses before moving and checks the next pose every tick through `scripts/levels/crossroads_interaction_motion.gd` with mask 3. Require a pause and clean resumption without penetration. The old garden treads are dormant because `scripts/terrain/crossroads_profile.gd` leaves `RESIDENTIAL_TERRACES` empty.

<a id="study-03"></a>

## 03 · First-person camera, hands and motion comfort

**Connect Reduced Motion to the field camera first.** Give the player a stable view through a sprint, hard landing and flashlight inspection. Then compare camera timing on the same route. Keep the full-body rig in the character lab.

### Where motion enters the view

In `scenes/levels/crossroads.tscn`, `Player/Head` carries four siblings, `Camera3D`, `Flashlight`, `Arms` and `FieldWatch`. In `scripts/levels/exploration_player.gd`, physics moves the capsule and limits eye travel across steps to 2.6 m/s. Both physics and rendering write head height through `_apply_head_height()`. Each draw integrates bob from the latest speed, applies breathing, roll and landing dip, then drives the beam from camera displacement and a separate look spring. Footsteps in `scripts/levels/crossroads_audio.gd` already count grounded distance in physics. These clocks can disagree during a hitch.

`scripts/levels/crossroads_expedition.gd::_apply_options()` writes camera FOV directly. The arms and watch read reduced motion, yet the controller still adds 4° during sprint and up to 0.6° of breathing modulation. Give the controller one setter for base FOV and reduced motion. Label the existing 65–95° control **Vertical FOV** and retain 78° as default. The camera uses the default `KEEP_HEIGHT` projection. [Godot 4.7 Camera3D](https://docs.godotengine.org/en/4.7/classes/class_camera3d.html)

With Reduced Motion enabled, suppress camera bob, roll, breathing, landing dip and every dynamic FOV offset. Clear the landing spring’s displacement and velocity. Keep deliberate crouching, step smoothing, stamina effects on movement and manual look. Offer separate bob strength later. Adjustable camera motion and FOV give players control over comfort. [Xbox Accessibility Guideline 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)

### Proposed update order

1. **Input.** Keep yaw and clamped pitch responsive to captured mouse events. Use `screen_relative` without multiplying by frame time. Compare identical recorded deltas at 720p and 1440p because `relative` follows viewport stretch. [Godot mouse motion](https://docs.godotengine.org/en/4.7/classes/class_inputeventmousemotion.html)
2. **Physics.** After `move_and_slide()`, store previous and current world anchors using body X/Z and `_follow_y` plus smoothed stance height. Share the footstep accumulator and its remainder for continuous gait phase. Store an unwrapped step count so interpolation crosses footfalls in order. Freeze phase when blocked or airborne. Seed both samples identically on arrival. Advance the real beam spring once per tick, independent of cosmetic camera offsets. Publish current aim and beam transforms for `_ray_target()`, range checks, `crossroads_threat.gd::_visibility_exposure()` and hand clearance. Make these readers use the physics samples directly. This prevents a previous draw’s offset leaking into gameplay.
3. **Draw.** Compare current anchor A with interpolated anchor B. For B, use `previous.lerp(current, Engine.get_physics_interpolation_fraction())`. Test with `Engine.physics_jitter_fix` zero in both experimental runs and restore it afterward. Leave automatic interpolation off for this branch. Budget one tick of positional latency, about 16.7 ms at 60 Hz. Keep mouse rotation current. [Engine timing](https://docs.godotengine.org/en/4.7/classes/class_engine.html) [Godot camera interpolation](https://docs.godotengine.org/en/4.7/tutorials/physics/interpolation/advanced_physics_interpolation.html)
4. **Equipment.** Set `Head.global_position` from the chosen anchor each draw. Apply camera effects locally. Sample the beam’s local angle with the same interpolation fraction. In `scripts/player/crossroads_arms.gd` and `scripts/player/field_watch.gd`, set `process_physics_priority` and `process_priority` to +10 so both run after the player at 0. [Godot callback priorities](https://docs.godotengine.org/en/4.7/classes/class_node.html) Probe clearance in physics. Interpolate only clear watch poses and retract immediately on obstruction. Derive the lit grip from the beam without a second spring. Let inspection roll the housing around that axis. Preserve its arm exclusion mask. The lab’s `player_presentation.gd::_sync_flashlight()` zeros the very light checked by `crossroads_threat.gd`.

### Acceptance trial

Extend `tests/smoke_player_movement.gd` and `tests/smoke_field_kit.gd`. Keep existing checks for landing dip, flashlight settling and sprint zoom in normal mode. In reduced mode require zero added roll and less than 0.01° FOV drift through sprint and exhaustion. These are proposed gates.

Record an unchanged baseline first. On Windows Godot 4.7.2 with `gl_compatibility`, hold physics at 60 Hz and record actual frame intervals and camera travel at 30, 60 and 144 FPS. Repeat flat walking, stairs, crouching at a drawer, F/H/T use and arrival reset at 65°, 78° and 95° on 16:9 and 21:9 displays. At 3.4 m/s with bob off expect roughly 24 mm per 144 Hz frame on level ground. Reject repeated stationary frames during smooth travel, changed drawer targets, beam exposure or battery use, clipping at the 0.08 m near plane, or teleport streaks. In a separate run inject an 80 ms frame stall and check for missed footfalls or a second jolt on recovery. Alternate A/B order and ask players about comfort and aiming separately.

Compare first and repeat equipment draws. A first-use spike warrants a separate shader warm-up trial during loading. Compatibility lacks the Forward+ ubershader path. Check the 4.7 guidance against the actual driver and patch. [Godot stutter diagnosis](https://docs.godotengine.org/en/4.7/tutorials/rendering/jitter_stutter.html)

<a id="study-04"></a>

## 04 · A character rig that holds up at arm’s length

**Prove one shoulder, sleeve and gloved hand before commissioning the whole character.** Author one Blender armature and derive two meshes from shared geometry. Keep the complete body in the lab. Give Crossroads an arms-only mesh with matching joint axes and grip sockets. This keeps shoulders continuous in third person and lets us hide sleeve ends outside the first-person camera. Check both exports after every wrist edit.

### What the checkout actually renders

`dev/labs/character/character.tscn` loads `scenes/player/player_presentation.tscn`. Its `Body/Skeleton3D` gets 52 bones from `scripts/player/player_rig.gd`. The clavicles stay still during the procedural arm swing. All five digits start in a straight row and share the same 22 mm spacing between joints. `player_presentation.gd` attaches rigid torso ellipsoids and finger segments. `player_skin_builder.gd` generates each limb from 49 circular rings of 16 sides. The sleeve blends upper arm and forearm weights. The hand sets the endpoint and has zero influence.

In `scenes/levels/crossroads.tscn`, `Player/Head/Arms` and `Player/Head/FieldWatch` use fixed three-bone sleeves and fitted gloves. The watch hand mirrors the torch glove. `tools/art/build_grip_gloves.py` sculpts around two cylinders, extracts triangles with marching cubes and bakes leather shading into vertex colors. Reading the source GLBs gives 43,736 triangles for `glove_flashlight.glb` and 43,708 for `glove_beans.glb`. Neither contains skin weights. `scripts/player/field_food_grip.gd` reshapes the tin grip for five more packages. Preserve these as contact references. Additional triangles alone cannot articulate the fingers.

### Build the deformation test

1. Join chest and sleeve topology around the armhole. Route loops over the deltoid into the back, allowing the underarm fold to compress. Blend chest, clavicle and upper arm weights. Test a scapular helper that rotates the shoulder blade upward with the reach. Measured arm elevation involves motion of the clavicle, scapula and humerus. [Ludewig and colleagues’ shoulder measurements](https://pmc.ncbi.nlm.nih.gov/articles/PMC2657311/)
2. Taper the forearm asymmetrically. Separate wrist bend from axial rotation. Imaging of ten forearms located the rotation axis near the radial head at the elbow and the ulnar head at the wrist. [Matsuki and colleagues’ forearm study](https://pubmed.ncbi.nlm.nih.gov/20696507/) Try two sibling twist bones parented to `forearm_r`, following one-third and two-thirds of the hand’s relative twist. Weight successive rings toward each helper, leaving the hand at full twist. Keep `hand_r` directly under `forearm_r` because `solve_limb()` checks direct parents. Bake helper rotations into the test poses.
3. Stagger knuckle heights, cup the palm and angle the thumb base across it. Give the thumb web room to open. Align the thumb pad to the switch and wrap the other fingertips around the actual barrel. Place loops on both sides of each bend. Keep the rolled cuff overlapping the glove. Confirm glove seams and jacket fasteners against dated Ukrainian SSR photographs before treating them as 1980 costume details.

### Export and reject bad fits early

Retain Ashfall names on the master. In a separate retarget import, use `BoneMap` to map `clavicle_r`, `upper_arm_r`, `forearm_r`, `hand_r` to `RightShoulder`, `RightUpperArm`, `RightLowerArm`, `RightHand`. [Godot humanoid hierarchy](https://docs.godotengine.org/en/4.7/classes/class_skeletonprofilehumanoid.html) Preserve helper tracks. Rotate the profile’s +Z T-pose to Ashfall’s −Z at one visual parent. Replace the proxy’s identity-based rotations with local deltas composed onto imported rests. Godot 4 includes rest transforms in poses. [Godot retargeting](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/retargeting_3d_skeletons.html)

Use metres, applied object scales and at most four influences per vertex, normalized after pruning. Export GLB in armature rest position. Record installed Blender and exporter versions since upstream options change. [Khronos Blender exporter](https://github.com/KhronosGroup/glTF-Blender-IO/blob/main/addons/io_scene_gltf2/__init__.py) Reimport twice on Godot 4.7.2 Compatibility. Verify each mesh’s skeleton path, named skin binds and inverse bind matrices survive unchanged. [Godot 4.7 skin import](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html)

In Blender, compare identical front and side orthographic views with and without twist helpers. Use the same mesh and poses, redistributing helper weights to the adjacent main bones for the control. Raise the arm 90°, bend the elbow 120° and separately roll the forearm ±70°. Trace the same middle sleeve ring perpendicular to the forearm axis. Proposed failures include over 10% area loss against neutral during pure twist or over 2 mm drift between Blender and imported wrist landmarks. Compare both sides in lab views `2–4` with skeleton overlay `K`.

Extend `tools/check_lab_grips.gd` to sample posed vertices via `bake_mesh_from_current_skeleton_pose()` in a rendered test. This stalls rendering and skips blend shapes. [Godot mesh snapshots](https://docs.godotengine.org/en/4.7/classes/class_meshinstance3d.html) Retain the torch and tin penetration limit below 1 mm. In a Crossroads development build at 65° and 95° FOV, cycle all six foods, inspect, raise the watch and switch on the flashlight. Reject exposed sleeve ends, floating pads or a second beam. Keep the full body excluded in `tools/check_release_pack.gd`.

<a id="study-05"></a>

## 05 · Full-body locomotion and foot contact

**Keep the capsule in charge and prove one walk cycle in the labs first.** In `scenes/levels/crossroads.tscn`, `Player` owns movement. `Player/Head` carries the camera, flashlight, arms and field watch. The separate `scenes/player/player_presentation.tscn` has an empty `AnimationPlayer` and inactive `AnimationTree`. Its 52-bone proxy is posed procedurally. Keep this baseline available for comparisons.

### Resolve cadence before commissioning clips

`scripts/levels/exploration_player.gd` and `scripts/levels/crossroads_audio.gd` use 0.91, 1.22 and 0.64 metres per footfall for walking, sprinting and crouching. `scripts/player/player_locomotion.gd` approaches 0.62, 0.90 and 0.38 respectively. At the configured walk speed of 3.4 m/s, that predicts 3.74 audible versus 5.48 visual steps per second. The [controller trial](measurements.md) measured 3.74 camera and 5.48 proxy phase steps per second. Recorded sound playback and final foot contacts still need a synchronized test. A left-to-left walk cycle would last only 0.535 s at the controller rate. Compare this against the source performer’s recorded footfalls before stretching a slower clip.

Record grounded horizontal displacement after `move_and_slide()`, including wall stops. Use the same distance accumulator, remainder and leading foot for body phase and sound. Preserve the existing hearing event count and radius. Clip markers describe contacts, with no second noise emitter. Test cadence changes separately because every audible step can alert a threat.

### Build a small animation graph

Use in-place loops for responsive starts, reversals, load changes and sliding along obstacles. Root motion can preserve authored travel for a future constrained step-over. Godot exposes blended motion deltas while removing that movement from the visible root. Test collision-limited application and interruption separately before adopting it. [Godot 4.7 root motion](https://docs.godotengine.org/en/4.7/tutorials/animation/animation_tree.html#root-motion)

1. Once art is authorized, import one skinned body and one walk alongside the lab proxy. Check `BoneMap`, parent chains, rest rotations and scale. Account for the humanoid profile’s +Z facing versus the proxy’s −Z forward at a single visual parent. Reject reversed feet, missing tracks and changed limb lengths. [Godot retargeting guide](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/retargeting_3d_skeletons.html)
2. Let `AnimationTree` drive grounded, airborne and landing states. Inside grounded, separate idle, travel and turn. Add four directional loops each for upright and crouched travel, forward sprint, crouch entry and exit, left and right pivots, starts and stops, takeoff, fall and two landing intensities. Filter watch and carry gestures above the pelvis.
3. Feed each travel `BlendSpace2D` local planar velocity. Mark left and right strikes at matching phases. Test Cyclic Constant with one second per two-step cycle and outer `TimeScale` set to speed divided by twice the step length. Use finite, fixed-length `AnimationNodeAnimation` points. Verify this 4.7 API on the pinned 4.7.2 build before handing off assets. [AnimationTree blending and synchronization](https://docs.godotengine.org/en/4.7/tutorials/animation/animation_tree.html#sync-mode)

### Plant, release and verify

The proxy samples one ray per planted ankle and can replace a lock after 24 cm of separation. Probe heel and toe, preserve heading on the support plane and hold the contact point through stance. Ease out at toe-off, release on lost support or reset, and avoid averaging across a stair edge. [Johansen’s locomotion research](https://runevision.com/thesis/rune_skovbo_johansen_thesis.pdf)

Run corrections after blending under `Skeleton3D`. Give each `TwoBoneIK3D` a stable forward knee pole. Limit pelvis correction to the visual rig and blend out unreachable targets. [Modifier order](https://docs.godotengine.org/en/4.7/classes/class_skeletonmodifier3d.html) [Two-bone solver](https://docs.godotengine.org/en/4.7/classes/class_twoboneik3d.html)

Disable overlapping procedural bone writes in `scripts/player/player_presentation.gd`. Its `_align_body()` can already lower the body 25 cm on top of the locomotion script’s 16 cm pelvis drop. Check crouched reach before adding another offset. Sample `skeleton_updated` after all modifiers and transform skeleton-space bone poses into world space to measure planted drift. [Final skeleton pose](https://docs.godotengine.org/en/4.7/classes/class_skeleton3d.html)

### Proposed release checks

In `dev/labs/character/character.tscn`, step through crouch and sprint at 1/60 s. Require normalized skin weights, closed seams and zero knee flips. Add a 20 cm curb, 15° ramp and 1.30 m clearance bar under `Obstacles` in `dev/labs/movement/movement.tscn`. Drive the trial body from the live controller here. Replay ten cycles with 0, 4 and 8 kg at 60 physics ticks per second, including a reversal and a blocked stand-up. Reject planted drift over 20 mm, penetration over 10 mm or sound offset over two physics ticks.

Require `tests/dev/check_character.gd` and `tests/smoke_player_movement.gd` to pass before a reversible Crossroads trial. On Windows with the Compatibility renderer, compare matched routes for unchanged collision, stamina, landing noise, flashlight aim and watch clearance. Hide duplicate head and arm geometry from the first-person camera. Keep the body lab-only until those comparisons pass.

<a id="study-06"></a>

## 06 · First-person hands and prop contact

### 1. Protect the flashlight alignment

In `scenes/levels/crossroads.tscn`, `Player/Head/Flashlight` affects enemy detection. `scripts/levels/exploration_player.gd` supplies bob and aim lag. `scripts/levels/crossroads_threat.gd` checks the light’s position, range and cone. Keep this single gameplay light, its battery logic and the arm-layer exclusion. Godot directs a spotlight along its global negative Z axis. [Godot 4.7 SpotLight3D](https://docs.godotengine.org/en/4.7/classes/class_spotlight3d.html)

In `scripts/player/crossroads_arms.gd`, the earlier housing missed the beam axis by 17.9 mm while carrying and 48.8 mm during inspection at 78° FOV. The current version moves the lit grip along the optical axis and rolls it to inspect the switch. The settled poses matched at 65°, 78° and 95° in a [wall test](measurements.md). Sideways inspection remains available when unlit.

The 120 mm hand probe now checks for initial overlap before sweeping. Keep testing the extended reach to avoid oscillating at a doorway. Try separate wrist and food envelopes if oblique approaches clip. A motion cast alone ignores initial overlaps. [Godot 4.7 space queries](https://docs.godotengine.org/en/4.7/classes/class_physicsdirectspacestate3d.html) Keep `scripts/player/field_watch.gd` reading `sky_hour`, yielding to sprint or menus and reserving space during inspection.

### 2. Author repeatable contacts

`scripts/player/field_food_grip.gd` fits six foods using two-dimensional cross sections and per-item transforms. Both glove GLBs under `assets/models/player/` contain a single mesh node and zero skins. Finger IK requires a different rig. Reuse the gloves and cached fits. Inspect thumb pad, opposing fingers and cuff in profile before approving another item.

Start with the flashlight, tin and juice carton. Define a read-only grip resource per supported ID with glove, wrist offset, contact marker path, inspection pose and clearance shape. Keep model lookup in `scripts/items/field_item_visuals.gd`. Godot shares loaded resources and supports Inspector editing. [Godot 4.7 resources](https://docs.godotengine.org/en/4.7/tutorials/scripting/resources.html) Keep transient state on the hand instance.

Place a `Marker3D` directly under each prop at its contact point. Align an item using `world_prop = world_palm * local_grip.affine_inverse()`. [Godot 4.7 Marker3D](https://docs.godotengine.org/en/4.7/classes/class_marker3d.html) [Transform3D composition and inversion](https://docs.godotengine.org/en/4.7/classes/class_transform3d.html) Calibrate the existing flashlight `Grip` first because today’s fit uses only its Z offset.

### 3. Reach only where hands can touch

First apply menu lock, ownership and clearance checks. Then resolve stow, active tool contact, inspection and idle motion. Watch checks yield to two-handed tasks.

Keep transfers in `scripts/levels/crossroads_expedition.gd`. Searching locks controls and hides field hands. Keep Hold and Q gated by pack ownership. Borrow the lower, swap and raise sequence from `scripts/player/player_equipment.gd`. Put away on J and let F recall the flashlight. Cancel on ownership loss. Reduced motion can switch immediately.

Test world contact separately in `dev/labs/equipment/equipment.tscn`. For pickup, record the visible tin’s pose before `_take()` refreshes stock and replay a reach only after a successful transfer. For `store_counter`, follow the front edge of `HingedLid` through the 0.38 s opening in `scripts/levels/crossroads_expedition_props.gd`. `HandleGrip` belongs to the stationary case. For a two-hand carry test, use a detached visual copy with opposed side anchors and leave the source collider in place. Skip unreachable contacts even inside the 2.7 m interaction range. Compare `solve_hand()` in `scripts/player/player_rig.gd` against `TwoBoneIK3D` with the same wrist target and elbow pole. Godot’s solver requires a pole to define the bend plane. [Godot 4.7 TwoBoneIK3D](https://docs.godotengine.org/en/4.7/classes/class_twoboneik3d.html) Record endpoint error and elbow flips.

In `scripts/architecture/police_station_cooking_props.gd`, target `Saucepan/InsulatedHandle` with the left hand and `Saucepan/StirringSpoon/Handle` with the right during attended stirring. Read their transforms after `set_job_progress()` once stirring starts at 2.2 s. Follow the spoon’s position without copying continuous yaw into the wrist. Release both contacts on departure. Preserve unattended cooking and skip stirring during water treatment or reduced motion.

### How to test the prototype

Keep the axis check in `tests/smoke_field_kit.gd` at 60 fixed FPS on Windows Godot 4.7.2 Compatibility. At 65°, 78° and 95° FOV, compare lit carry and inspection against wall planes 1 m and 3 m ahead. Cast one ray along the beam. Start the other at `Geometry/Diode` and use the flashlight root’s negative Z, since the diode mesh is rotated. Proposed limits are 5 mm between beam and housing rays on the wall and 3 mm contact drift. Start the probe 10 mm inside a blocker, then strafe past a jamb while holding T and toggling H. Fail on clipping, flicker, illegible digits or stale hands after J, F or pack changes. Search the case twice and take one tin. Require exactly one stock decrement. Repeat `tests/smoke_crossroads_threat.gd` and `tests/smoke_field_kitchen.gd` to catch exposure changes or broken unattended completion.
