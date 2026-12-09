# Decorative world prop backlog — transferred from issue #3

Owner requested issue-tracker consolidation. The following original scope is retained in the production backlog, not marked implemented or accepted. Reconcile the existing Crossroads asset library before creating duplicates.

## Objective
Create **non-interactive decorative environment props** for use throughout Ashfall's world, not gameplay items, loot, equipment, or usable containers.

## Firm scope: decoration only
- **No pickup, searching, inventory, crafting, healing, repair, loot, quest, or equipment functionality.**
- **No interact prompts, new scripts or gameplay systems, animations that imply use, save-data changes, or interactable physics objects.**
- Static scene dressing only; static collision where needed to prevent the player walking through substantial objects.
- Assets should be reusable in many maps and environments, not made exclusively for the station.
- Prefer grounded, realistically weathered post-collapse materials, with dirt, rust, decay, and subtle variation—not bright or clean prototype styling.
- Preserve all existing gameplay, scenes, saves, and dark/overcast environment settings.

## Verified existing assets: avoid duplication
Current `scenes/props/` already contains generator, electrical cabinet, tool box, concrete barrier, fence, pallet, drums, radio, crate, warning sign, cable spool, sandbags, shelves, and other environmental objects. Inspect the current asset library before implementing new props and avoid remaking existing scenes.

## Decorative prop pack — 16 environment-only objects
### Roads / checkpoints
1. Bent roadside guardrail sections (straight, twisted, collapsed)
2. Crumpled bus-stop shelter (glass missing, roof partly collapsed)
3. Roadside tire pile / scattered tire debris
4. Leaning or fallen utility pole with dead hanging cables (no power functionality)

### Residential / abandoned settlements
5. Rusted roadside mailbox on bent post
6. Sagging porch chair (whole, broken)
7. Cracked ceramic and concrete plant pots with dead soil
8. Torn laundry line with faded hanging cloth

### Industrial / maintenance
9. Crushed ventilation duct segment and elbows
10. Collapsed cable-tray framework (no exposed functional wiring)
11. Large corroded metal sheet offcut stack
12. Broken factory window frame with partial cracked panes

### Wilderness / outskirts
13. Rotting wooden picnic table (intact and collapsed variants)
14. Weathered wooden footbridge fragment (scenic only; not a traversable mechanic)
15. Abandoned roadside memorial with faded flowers and weathered board
16. Broken concrete drainage culvert segment, mossy and partly buried

## Asset requirements
- Godot 4 reusable `PackedScene` for each prop, with organized asset paths and consistent naming.
- High-quality Blender-authored geometry or equivalent, realistic materials, source files, optimized meshes, sensible pivots and dimensions.
- Clean static collision for solid props where appropriate; no rigidbody interactions.
- 2–3 visual variants for most props (intact/weathered/heavily damaged), using material variations where sensible.
- Performance conscious: shared material sets, instancing-friendly meshes, appropriate geometry complexity; no unnecessary expensive shaders or lighting.
- A **prop gallery/test scene** with every prop clearly arranged for inspection.
- Documentation listing each file, dimensions, variants, and intended dressing environments.

## Implementation sequence
1. Review existing prop assets and determine what is genuinely new.
2. Build the first four roadside props and add them to a standalone gallery.
3. Build residential, industrial, and wilderness sets, validating Godot import and static collisions.
4. Prepare example dressing layouts for several area types; do **not** automatically replace the current main scene or rearrange existing levels.
5. Submit a reviewable PR; do not merge without approval.

**Important:** This is a production request/specification; models have not yet been built. Do not implement gameplay functionality for any item in this issue.
