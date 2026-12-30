> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads — World and Player Polish (0.1.1 candidate)

## Implementation

- Twelve distinct homestead boundaries use weathered, batched timber, physical fence spans, open front gates and rear passages. Gate geometry follows the same approach calculation as the footpath.
- Two terrain-following shoulders, separate road elevations, expanded seeded roadside and woodland dressing; original terrain and house library retained.
- Static multi-layer cloudy sky, muted lighting and distance fog. No cloud animation, no new binary art.
- First-person walking, sprint and stamina, collision-aware crouch/stand, small-step handling, flashlight, arrival reset and restrained HUD.
- Shared imported materials are preloaded and retained; null mesh/override checks and orderly scene teardown are introduced as mitigation for previous material errors. The underlying cause is not yet proven.

## Acceptance and limits

Automated acceptance checks structure, all gates, grounded houses, terrain collision, crouch/stand, sprint stamina, flashlight and arrival reset. Rendered arrival, homestead and back-country views are captured as CI artifacts. Import, level and library diagnostics are independent, and every gate must pass; known material errors are not suppressed.

PC Forward+ visual quality, house-interior traversal, fence gaps, threshold step handling, GPU performance and human walkthrough acceptance still require direct testing. Audio is deliberately deferred until genuine sound assets exist. No threat, loot, combat, inventory, extraction or co-op systems are introduced.
