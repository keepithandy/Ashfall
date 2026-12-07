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
