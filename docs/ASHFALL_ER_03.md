# ER-03 — Architectural weathering

First production implementation; visual and Godot acceptance pending.

Build on Crossroads' existing dimensioned drainage, window flashing, wall overlays, weathered timber textures and damaged fence geometry rather than creating duplicate building systems.

- Plaster: irregular damp/moss along foundations, fine flaking and runoff patterns using the existing fitted wall-face overlays. Per-property exposure varies deterministically. Runoff is procedural, not an exact simulation of water emerging from each gutter or window.
- Roofs: four restrained corrugated-iron finish tints reuse the original photographic PBR material and existing roof geometry. The SouthWhiteYard benchmark retains its existing dedicated finish.
- Fences: individual board and rail color variation in the existing MultiMeshes; reuse weathered timber PBR maps. No changes to fence layout, missing boards, gates or colliders.
- Tests: production smoke checks exposure metadata, shader-backed wall overlays and varied MultiMesh fence colors. Existing architectural geometry and gameplay tests remain required.

Acceptance requires real rendered close-ups of foundations, wall finishes, roofs and fences under neutral inspection light and production night/flashlight, comparison against the existing finish, and a target-PC walkthrough. No new structural damage, navigation changes, interior or monster behavior. This branch is independent of ER-01 and ER-02; reconcile the shared production smoke test before merging.

## Fitted window runoff

Actual window mount locations seed a per-wall-face runoff mask. The nearest compatible sill corner is projected onto the original wall box and encoded in its existing overlay's UV2/color attributes. Streaks fade below the sill, respect wall orientation and do not introduce geometry across door/window openings or extra draw calls. No claim of exact physical rain simulation. Geometry tests exercise orientation, distance, projection and encoded mask attributes.

The existing production art capture now supports `ASHFALL_REVIEW_ER03=1` for four representative homes (foundation, roof, sill and fence). Use a graphical Godot build with `ASHFALL_SCREENSHOT_DIR` set; run `--path . --script res://tests/capture_production_assets.gd`. Set `ASHFALL_REVIEW_DAY=1` for labelled neutral inspection lighting, or omit it for night/flashlight. This is an opt-in real-level art review, separate from the required automated isolated vegetation/ground captures. Review camera visibility and images on the target PC.
