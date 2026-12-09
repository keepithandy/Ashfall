# Immersion phase 01 — physical interaction foundation

Status: implementation candidate, not yet accepted in Godot.

## Existing contracts preserved
The accepted movement controller, threat behavior, expedition ledger, inventory limits, source stock, save schema and playtest launcher are unchanged. Interaction still uses the nearest physical ray hit at the existing range. No added loot sources or artificial lock/key mechanics.

## First implementation
- Two benchmark doors use eased hinge travel with preflight character sweep checks and safe pauses during movement.
- Twelve existing stock-bearing top drawers animate over 0.30 seconds. The existing extension collision reserves the swept space before opening and releases only once closed.
- Six existing mission cases animate their lids over 0.38 seconds; ledger refreshes do not restart animations or replenish stock. The existing conservative case collision is unchanged.
- Contextual door/drawer prompts, distinct original procedural hinge/slide/blocked/pickup cues, successful-pickup feedback. Existing AI hearing calls and radii remain unchanged.
- Existing smoke checks now allow animation to finish and check intermediate drawer travel, collision synchronization and reopening without changing stock.

## Remaining phase work
Validate with the production level and real playtest. Extend operability to other authored doorways and individual non-stock drawers only after checking physical clearance and targeting. Locked-door and switch behavior must have authored reasons; do not invent live power or new loot rules. Inspect actual audio quality before phase 02.

## Focused acceptance
The independent mechanical test checks blocked extension, intermediate movement, reversal, collision reservation, reopening and endpoint synchronization. The production level test also checks all six case lids animate to the open endpoint and taking a food tin does not reset the lid. The acceptance workflow requires both the new mechanical test and all existing gates. No acceptance result is claimed until the new revision runs.

## Second pass: targeted compartments and unpowered switches
All twelve existing cabinets now have three separately operable drawers: the top retains the original stock/source identity; the lower and middle drawers are empty mechanical interactions. Front-face ray hit location selects the correct drawer. Rear and side hits do not search stock. Every drawer independently reserves its existing-sized extension collision, supports reversible motion, and releases collision at the closed endpoint. No inventory or persistent state additions.

The twelve existing entry light switches are now physical targets with a moving lever and quiet original click. Houses remain unpowered: the switch gives explicit no-power feedback, never generates light, loot or power state. This is a local environmental interaction, not an electrical puzzle. Modal input also consumes Space to keep jumping commands out of menus.

The focused test exercises front targeting, independent lower drawer motion and preservation of the stock drawer; level acceptance tests all registries, benchmark switch toggling and a middle-drawer ray during an active run without stock or pack changes. Pending Godot and target-PC acceptance. Additional doorways and authored locks remain separate tasks; no new access restrictions were imposed.

## Third pass: restore whole-level acceptance
PR #36 focused mechanical acceptance passed 25 checks, and parser, movement, ledger, persistence and threat tests passed. Both prior main and PR #36 showed the same whole-level failures (fence color readback, interaction rays and continuous recovery). PR #36 also recorded an editor import process abort (134) and startup timeout (124). These are not accepted release results.

The real controller updates local camera rotation each frame; test-only direct camera.look_at calls no longer persist. Smoke tests now aim using player yaw and head pitch, retaining the physical ray, distance, modal, inventory and extraction checks. Fence color variation moves to the mandatory real-renderer startup test; headless checks retain instance count and color configuration. No production controller or rendering acceptance gate is removed. The import abort and startup timeout remain under investigation; rerun the complete workflow before declaring acceptance. Further door expansion is deferred until these regressions are resolved.

## Fourth pass: authored modular entries and static-finish audit
Four existing metal entrance-door visuals (Blue Sill and Lane Brick houses) use the same physical hinge mechanism as the two benchmark timber leaves. The authored open pose is preserved. A new animatable collider replaces each disabled kit collider; no new visual placeholder or blocked default route. Door feedback handles a locked closed leaf, but no gameplay entrance is made locked without an authored access design. Static plaster/weathering now excludes disabled, non-colliding and moving shapes; in particular a propped door must not be baked into a permanent wall-like surface.

The production test verifies all four real leaves are present, closed doors block rays, locked doors reject opening without moving, and the real player interaction ray reopens each leaf. Existing residential traversal and extraction tests remain mandatory. Full Godot and PC validation pending. Other original timber houses still require individually authored hinge locations.

The focused mechanical suite now also checks generic nonzero hinge poses, occupied endpoint rejection, intermediate movement, duplicate-action handling, late obstruction pause/resume, locked feedback and restoration of the authored open pose. The level reopening test deliberately stands beyond the leaf swing and character radius rather than inadvertently testing an obstructed open request. The user-facing blocked-door notice suggests stepping clear.
