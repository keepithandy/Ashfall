# ER-02 — Ground and surface realism

Status: expanded implementation, pending Godot validation and visual acceptance.

## Reusable ground detail stamp

Drop the scene `scenes/nature/ashfall_ground_detail.tscn` into a level. Choose a preset:
- Mud: mottled exposed damp earth.
- Tire impressions: parallel visual tracks; no physical rut deformation.
- Shallow puddle: low-roughness reflective lighting response, not a planar reflection or simulation.
- Pavement cracks: feathered procedural fissures; place on a flat pavement surface.
- Leaf litter: deterministic small folded leaf geometry with muted brown colors.
- Moss: feathered, fragmented dark-green colonies on ground and pavement.
- Loose gravel: batched angular centimetre-scale stones.
- Broken concrete: sparse, low-profile angular rubble fragments.

Use flat local mode on authored roads and sidewalks; Crossroads mode samples central terrain at 20 cm intervals. Keep scale at one and use yaw-only rotation. Puddles reject uneven terrain and stay horizontal; use small patches on level surfaces. On uneven triangulated terrain, the sampled mesh may still clip between vertices; visual review is required. Tire impressions work best at width >= 2 m. Stamps are visual only, non-colliding, and culled beyond 55 m. They do not alter movement, footsteps, loot, AI or lighting.

Existing exposed roots, branch piles, stone scatter and other nature scenes remain reusable; no duplicate assets were created. A limited property-specific placement pilot is now integrated into Crossroads.

## Acceptance
- Static audit and Godot import/parse.
- Smoke test all fourteen presets, repeatable fragment seeds, collision absence, terrain height and out-of-bounds rejection.
- Visual inspection in moonlight and flashlight on actual pavement and terrain, check edge clipping and puddle lighting.
- Validate the representative placement pilot in Crossroads; reconcile with ER-01 before production merge.
- Reconcile the reusable-scene count with ER-01 (39 baseline + 5 ER-01 + 1 ER-02 = 45 if both land unchanged). Both branches touch the environment smoke test.

## Abandoned property debris

Six additional choices use small metre-scale geometry batched by material: discarded bottles (opaque weathered green glass approximation with recessed necks), rusted cans (recessed rims), folded paper, chipped bricks, splintered boards and mixed property debris. They are decorative only, not collectible loot or obstacles. Position on relatively flat surfaces; terrain mode samples each object center, not its full footprint. Use larger footprints for boards, which may extend beyond the stamp. Materials and geometry require close-up visual review. The shared smoke test checks geometry, collision absence, seed repeatability, and all five material groups in the mixed preset.

## Crossroads placement pilot

Twenty authored candidates (ten property, six verge, four woodland) are attempted at runtime and in the graphical editor. Sites are rejected through the existing Crossroads clearance callback, using a conservative radius around each stamp. The actual count can be lower; no rejected location is forcibly filled. Property types guide the debris choices. This adds no collision or collectible items, preserves the original vegetation seed, and leaves existing roads, houses, lighting and monsters unchanged. The smoke test checks all 20 candidates with a permissive callback and confirms that a rejecting callback yields zero. Actual level placement, overlap with existing props, rendering cost and visual quality remain acceptance items. Road-surface details are not automatically applied on raised road strips.

## Acceptance receipts

The production physics smoke now checks actual accepted stamp count (1–20), consistent metadata, clearance and absence of collision. The isolated graphical review captures all fourteen presets on controlled soil or existing concrete under moon and flashlight, for 28 PNGs and a draw-call/primitive JSON receipt. It is a required CI gate, but screenshots still require art review; it does not establish target PC frame rate. Graphical import excludes only the previously observed exact Linux desktop-portal accent-color diagnostic while retaining all other errors and the original log. Production startup and every other existing gate remain required. ER-01 and ER-02 modify the same workflow; reconcile both review gates before integrating branches.
