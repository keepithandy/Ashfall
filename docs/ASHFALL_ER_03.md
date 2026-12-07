# ER-03 — Architectural weathering

First production implementation; visual and Godot acceptance pending.

Build on Crossroads' existing dimensioned drainage, window flashing, wall overlays, weathered timber textures and damaged fence geometry rather than creating duplicate building systems.

- Plaster: irregular damp/moss along foundations, fine flaking and runoff patterns using the existing fitted wall-face overlays. Per-property exposure varies deterministically. Runoff is procedural, not an exact simulation of water emerging from each gutter or window.
- Roofs: four restrained corrugated-iron finish tints reuse the original photographic PBR material and existing roof geometry. The SouthWhiteYard benchmark retains its existing dedicated finish.
- Fences: individual board and rail color variation in the existing MultiMeshes; reuse weathered timber PBR maps. No changes to fence layout, missing boards, gates or colliders.
- Tests: production smoke checks exposure metadata, shader-backed wall overlays and varied MultiMesh fence colors. Existing architectural geometry and gameplay tests remain required.

Acceptance requires real rendered close-ups of foundations, wall finishes, roofs and fences under neutral inspection light and production night/flashlight, comparison against the existing finish, and a target-PC walkthrough. No new structural damage, navigation changes, interior or monster behavior. This branch is independent of ER-01 and ER-02; reconcile the shared production smoke test before merging.
