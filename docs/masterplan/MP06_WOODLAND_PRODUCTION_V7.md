# MP-06 — Woodland production finalization V7

Staged only. V1–V6 exact revision d8f8f81 passed run 48882131028: 1,899 background trees, 2,107 scrub; 952 V5 floor objects in the source survey; four V6 source-survey landmarks and 48 approach samples. Both existing preview scenes ran. These counts do not represent final live scene acceptance.

## Production changes
- V6 keeps editable geometry; live landmarks now use a production assembly. A single layer-1 static body per site owns selective box/cylinder shapes for substantial crate, fence, trough, log and stump components. Cloth, bedroll, tiny stones, thin loose debris and vegetation remain pass-through. Collision is approximate, not exact concave geometry.
- Merge rigid BoxMesh and CylinderMesh parts by mesh type and shared material, without discarding triangles or merging flora/cloth/rocks. This reduces authored mesh/surface submissions, not a measured hardware FPS gain. Triplanar sampling may shift at merged local coordinates.
- Replace countryside MultiMesh transform readback with the original CPU tree source anchors. Dead trunks reserve space without stamping living canopy, eliminating a renderer-dependent difference; the resulting corrected infill may differ from the old headless layout. No original tree is deliberately removed.
- Live forest floor rejects footprint overlap with indexed living trunks; all original category and density caps remain. Live story fitting now also considers existing local scrub, stone/fern batches, background scrub, countryside understory and accepted ER02 ground dressing. Reserve earlier approach samples, verify intermediate clearance, and record actual accepted positions in receipts. Small interrupted grass exclusion rectangles reveal faded approaches without changing global grass settings. No new route topology, waypoint UI, interaction, mission, monster or save behavior. Sites that cannot fit are still safely omitted; CI requires all four in the live build.
- Scope is landmark/floor/root clearance, not a universal proof of no cross-layer crown intersection; existing background and countryside tree layers may still overlap. Far visual vegetation collision remains unchanged.

## Verification gates
1. All V1–V6 strict tests and two previews unchanged except story preview now exercises production assembly.
2. V7 source geometry: triangles preserved, bounded visual footprint, fewer rigid surface submissions, collision layer and shape ownership.
3. V7 live headless scene: ephemeral profile, threat disabled, actual field installation, all four accepted locations, country species anchor accounting, floor cap, ambient layer presence, registered collision probes and clear player-sized approach sample queries. Grass streaming disabled only in this CPU/physics test; prior grass acceptance remains separate.
4. Eight separate standalone landmark review PNGs, 960x540 Compatibility renderer, four moonlit and four with a production-like flashlight. Reject empty or uniform capture; archive images and logs. These are review renders, not actual in-game screenshots or visual sign-off.

## Owner acceptance
Review actual landmarks and routes, collision against visible solids, flashlight and moonlight readability, audio, terrain/grass transition and performance on the Windows PC. Use the existing walk profile tool for actual timings. Exact V7 CI is pending; no merge authorized.

## Final cross-layer audit refinement
The initial physical tree scatter now consumes the original pose RNG draws, then rejects new roots within 1.8 m of an already accepted root. The same source function drives the reduced V6 test; ridge/village infill retain their existing larger spacing. The live V7 gate independently audits every accepted forest-floor footprint against living tree anchors and counts close root pairs by local, country and background layer. Zero local-local close pairs are required; distant cross-layer close pairs are diagnostic review candidates, not grounds for deleting horizon trees. This is a root clearance audit, not exhaustive crown intersection or terrain walk simulation.
