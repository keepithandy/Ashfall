> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads — Living Countryside

## Production intent

Following the first Windows walkthrough, the owner described the settlement as looking nuked. This candidate changes the environmental identity toward an intact rural village in late spring or summer, recently abandoned rather than devastated. Horror should arise from absence, tension and later threats, not universal desolation.

## Authored changes

- More natural soft daylight, warmer neutral ambient illumination, lighter stratocumulus and lower fog density.
- Green meadow coverage blends photographic ground texture, fine grain and broad soil variation; harvested fields retain earth tones. Road and shoulder materials are less charcoal gray.
- Crossroads-only leaf and bark shaders override instances without altering reusable nature resources. Local and distant woodland use fewer bare trees. Fence tones retain weathering with fewer missing planks.
- Three reusable mesh variations of thirty individually shaped, curved grass blades. Seeded placement uses 28 m cells, visibility limits, route/porch/house clearances and actual terrain height.
- Three shared, individually modeled leaf canopy variations wrap the existing orchard tree branch envelope. Approximately 1,995 folded leaf forms per canopy prototype, with seven irregular branch-centered clusters, no opaque spheres or rectangular billboard cards.
- Four kitchen gardens with ground-following planted strips, 17-leaf cabbage rosettes and occasional missing plants.
- Four wood stores with staggered layers of cylindrical logs, cut-end ring shader, timber bearers and conservative colliders, positioned behind their respective homes away from plot openings.

All additions are deterministic. No changes to Briar Creek, reusable house scenes, shared nature assets, player controls, startup code or extraction systems. The previous scene's architecture and terrain geometry remain intact.

## Acceptance gate

The production startup test now requires at least 1,800 meadow clumps, at least 15 orchard crowns, four gardens and four wood stores. In addition to the existing arrival frame it records four actual level views for grass, orchard, garden and firewood review. The existing route and residential smoke tests remain unchanged. Check that vegetation looks natural at player height, does not invade roads or thresholds, and that crop/wood-store placement matches the property. Check actual Windows performance and scene startup. Review the canopies for unnatural floating leaves and adjust before final acceptance; inspect the new grass from several angles.

This is an authored candidate, not a visual sign-off. No manual Godot render was available when it was committed. Do not promote it to the tested baseline until the actual renders and traversal are reviewed. No external assets or licenses were introduced.

## Residential identity follow-up

All twelve existing homes receive a separate HouseholdDetails composition. Six kitchen-oriented homes have a freestanding enamel cooking range, hollow mugs and plates, preserve jars and a bread board. Four workyard homes have recognizable hand tools, a bound notebook and a small parts tray. Two quiet homes have books and everyday tableware. All twelve have a timber chair and front-window curtain assemblies (22 windows total). The curtains use folded mesh geometry, a woven surface shader, rods and rings. Small articles sit on existing furniture; new chairs and ranges use conservative collision envelopes and are positioned away from the central hall and side-room portals. No new gameplay or loot behavior is introduced.

The existing 36 original furniture bodies and doorway layout remain unchanged. The startup smoke test now checks 12 household compositions, 12 chairs, six ranges and 22 curtained windows, and requests four additional room/asset captures. The traversal test checks the 6/4/2 household distribution and new collision bodies while retaining its previous door and room checks. These are implementation targets, not evidence of successful rendering or traversal. Final art acceptance requires inspecting the actual screenshots and a Windows playtest; the branch remains a candidate until those gates pass.

## Connected village infrastructure

This follow-up connects the homes to a believable rural road network without changing the playable map footprint or terrain heights. Fourteen tapered timber utility poles carry three continuous sagging conductors across thirteen spans; porcelain insulator skirts, braced crossarms, five unpowered streetlights and pole collars complete the assembly. Roadside surface runoff channels follow the existing terrain and stop before driveway crossings. They are shallow lined channels rather than excavated ditches.

A physical village entrance sign and open bus shelter provide landmarks. The shelter includes a continuous corrugated roof, steel framing, timber backboards, slab, and seating. Every property has a folded-metal mailbox mounted outside its gate. Four rainwater drums, three additional garden benches, a capped hand-pump well, a two-wire clothesline with hanging linen, and two open-tub wheelbarrows are assigned to appropriate properties. The existing grass and local vegetation passes reserve the infrastructure footprints. Major furniture and posts have physical collision; overhead lines, cloth and runoff strips are visual only. No electrical interaction or functional water system is introduced.

The startup test requires the expected service counts, at least ninety runoff sections and four additional actual render captures for the new landmarks. Existing traversal and doorway checks remain required. This branch is being merged at the owner's request as a playtest candidate, not as final visual acceptance. No external assets were added, and no other maps or shared asset definitions were changed. Windows performance, appearance, startup and traversal still require confirmation on the merged revision.

## Animated sky follow-up

Crossroads starts at 05:00. A full cycle takes 24 minutes of play. The clock starts when the player takes control, pauses during field menus and resets when the scene reloads.

The sky and directional light share the same sun and moon positions. At sunrise and sunset the direct light fades out as the shadows change direction. Ambient light and fog keep the landscape visible through twilight. The editor preview and native sky cubemap stay fixed at night. The flashlight, station power, room switches, brightness controls and threat detection still work independently of the clock.

To preview a day in 30 seconds, run [Crossroads](../scenes/levels/crossroads.tscn) with **F6**. Select **Remote → Crossroads** in the Scene dock. Under **Visible Sky** in the Inspector, set **Sky Cycle Minutes** to `0.5`. To hold a specific time, set the duration to `0` and adjust **Sky Hour**. Clouds continue drifting. Stop with **F8** to discard the temporary settings.
