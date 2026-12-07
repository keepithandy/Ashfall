# ER-01 — Vegetation library and Nature Painter foundation

Status: implementation in review; Godot acceptance and visual review pending.

## Scope

- Five reusable vegetation stamps: short verge, meadow, dry grass, overgrown edge, woodland understory.
- Shared grass, fern and sedge meshes; MultiMesh batching by species.
- Optional central Crossroads terrain conformity, slope limits and existing thoroughfare exclusions.
- Editable density, seed, dimensions, and local rectangular clearance masks.
- Stable deterministic thinning and grass detail options.
- Automated environment acceptance for scene load, nonempty geometry, deterministic placement, density thinning, masks, terrain height and road exclusion.

## Completion gates

1. Static package audit and Godot import/parse succeed.
2. Reusable scene smoke test passes all 44 scenes, including five stamps.
3. Inspect representative patches in moonlight and flashlight, on flat ground and slopes. Check clipping, visual density and performance; record results separately.
4. Merge after automated acceptance and disclose any outstanding visual review.

## Boundaries

Inspector-based stamps are the foundation, not a viewport brush plugin. No automatic map-wide placement, arbitrary collision sampling, or automatic building masks. No gameplay, threat, lighting, or existing Crossroads placement changes. See [placement guide](ASHFALL_GRASS_PATCHES.md).

ER-02 follows with ground debris and surface deterioration.

## Renderer review receipts

The dedicated ER-01 CI step runs before full startup acceptance and uploads 14 PNGs plus an `er01-review.json` receipt under `receipts/er01/`. It samples each preset under controlled night lighting and a camera-mounted flashlight, captures a hidden meadow baseline and reduced-detail meadow, and reviews a woodland stamp on actual Crossroads terrain. Each view records 20 frame intervals, median/p95, draw calls, primitives, batches and clump count. These are isolated software-renderer measurements, not PC gameplay benchmarks or proof of visual quality. The screenshots still require human visual inspection; the test checks successful capture and nonempty patches, not realism. The production scene remains unchanged.

The integrated branch now adds a limited ten-candidate production placement pilot, with existing Crossroads clearance and ER-02 overlap rejection. See [integration notes](ASHFALL_ENVIRONMENT_REALISM_INTEGRATION.md). This supersedes the earlier no-map-placement boundary for that branch only; actual accepted count and appearance are unverified.
