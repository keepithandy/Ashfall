# Ashfall — Safehouse V7.x.x

## V7.0.0 — standalone architectural foundation

The original 6 × 4.8 m shelter is embedded in Crossroads. This independent candidate is an 18 × 14 m enclosed facility with a central corridor, six accessible rooms, textured existing materials, collision, warm task lighting, furniture, labeled stations and the existing first-person controller. It is an editor-visible authored scene, not a change to the expedition map.

| Room | Planned function |
| --- | --- |
| Recovery storage | Persistent stash, dual-panel loadout preparation |
| Equipment workshop | Existing equipment upgrades, future station upgrades |
| Recovery exchange | Existing buy/sell economy and bulk trade |
| Medical / rest | Recovery and medical storage; no new effects yet |
| Living quarters | Rest area, personal belongings, environmental storytelling |
| Operations | Mission board, deployment and debriefing |

Open `res://scenes/levels/ashfall_safehouse.tscn` and run the current scene (F6). WASD movement, F flashlight, E on a station, Esc close/release mouse. The current interaction panels identify each station and explicitly state preview limits. No save access, new rewards, free stock, mission transitions or startup changes. Existing shelter and PR #56 remain intact. This is a playable-scene candidate, not a claim of runtime acceptance.

## Roadmap

- V7.0.1: validate collision, room reachability, lighting, station rays and scale; replace block-built furnishings with detailed production props and add believable clutter.
- V7.1.x: integrate inventory UI from PR #56 after reconciliation, one persistent profile owner, actual stash and loadout stations, trade and upgrades using the same recovery ledger.
- V7.2.x: implement startup-to-safehouse, explicit mission departure, transition loading, durable extraction return, abandon/quit handling, save compatibility and no duplicate payout. Keep the original entry until tests pass.
- V7.3.x: furnishing, real material/weathering pass, ambient audio, utility lighting, environmental storytelling and visible upgrade displays.
- V7.4.x: safehouse upgrades and expansion only after stable core loop; tests and Windows acceptance. No monster changes in this track.

Acceptance: independent editor scene; room door clearances; collision and camera navigation; all station rays; no unauthorized production-profile access; eventually exact-once deployment/settlement/return and inventory regressions. No Godot or Windows execution in this commit.

## V7.0.1 — furnishing and architectural detail

Added 246 authored mesh details: numbered doorways, steel jambs, thresholds, corridor fixtures, conduit, station drawer/desk detailing, room-specific shelf stock, workshop vice and parts, exchange ledgers/scales, medical wash basin and dressing packs, bed rail/blanket details, and operations radio/map details. Reoriented station faces toward the corridor, redistributed crates and beds, and added approach markers and current-room HUD. Existing station previews remain non-economic and non-deploying. Details are modeled from primitive meshes with existing shared materials and supplementary muted materials; not imported photoreal assets. Smoke test now checks station rays from approach markers and room identification. Actual navigation, lighting and visual acceptance remain outstanding.

Static navigation cross-check: projected standing-height collision boxes onto a 0.10 m grid, expanded by 0.34 m (player radius 0.32 m plus 0.02 m margin). Flood-fill from spawn reached all six station approach markers after relocating the bunk and adjusting approach markers. This is a conservative static geometry check, not a Godot movement or raycast run.

## V7.0.2 — interactive rooms

Six reusable paired pocket-door assemblies, each with physical controls on both sides of the opening and room-specific light switches. E uses the existing short-range occlusion-aware ray. Doors start open, retract into the partitions, and reject closing while the player is in the guarded threshold; a closing door reverses when the player enters the safety zone. The six room lights and corresponding fixture material toggle independently; corridor lighting remains on. The HUD describes the current action and gives short feedback. No save, economy, health, mission or Crossroads changes. Added regression cases for open/close, occupied doorway, automatic reversal and individual room lights. Runtime engine and rendered acceptance remain outstanding.

Door-state follow-up: fully closed doors remain closed until deliberately opened; obstruction reversal applies only to an in-progress closing motion. Smoke coverage explicitly distinguishes these cases.

## V7.0.3 — environmental realism

Six station drawers and two sliding-front cabinets now move independently, with conservative player obstruction protection and physical moving collision. Furniture is display-only: it creates no loot, purchases, or persistent state. Reused existing iron/rust and wood materials for architectural details; added ventilation grilles, conduit junctions, threshold wear, utility distribution cabinet, signage and two collidable chairs. Chairs are furniture, not a sitting mechanic. Safehouse-specific spatial audio reuses original procedural door/drawer/switch/blocked cues, adds a quiet original synthesized ventilation loop, and plays the existing optional installed indoor recording when present. No recorded audio is bundled by this change. No new profile access, economy, startup or deployment changes. New smoke coverage checks furniture animation, obstruction behavior, and audio dispatch; Godot and Windows acceptance outstanding.

Furniture follow-up: replaced the six solid station desk blocks with authored hollow drawer bays, separate side/rear/roof/lower collision and a dedicated station board hit shape. This exposes the moving tray instead of clipping through a solid desk. Obstruction checks distinguish sideways cabinet motion and forward drawer travel. Closed-position static route checks still cover all six station approaches; engine checks of open furniture and ray interactions are required.

## V7.0.4 — safehouse infrastructure

Extended the enclosed footprint from 18 × 14 m to 18 × 20 m (360 m² nominal). Added an arrival vestibule with a seventh operable inner gate, sealed exterior field exit, dedicated utility room, washroom and kitchenette. Includes water tanks, pump, distribution controls, ventilation fan, piping, basin/tap assemblies, toilet, privacy partition, cooking/preparation surfaces, lighting, signage and furnishings. Spawn now occurs inside the vestibule. The physical power switch disconnects ordinary room lights, fan and pump while preserving room switch preferences; corridor and arrival lighting remain independently available. Fan and pump requests are independent, water flow is visually indicated and taps close when supply fails. No drinking, cooking, restoration, resource gain, durable save or actual deployment is enabled. Fan sound reuses the existing synthesized loop and follows utility state. Added utility state and room-identification regression cases. Godot execution and visual/listening acceptance remain pending.

V7.0.4 follow-up: utility indicator lamps, animated flow thickness, original spatial running-water audio and signal-based audio updates for every utility state change. Corrected coplanar slab/ceiling seam. Added preservation of local light preferences across power cycles, arrival gate motion, actual utility ray and flow visibility regression cases. Static navigation projection including all seven open gate modules reached all ten authored approach points from the new spawn (19,137 cells before seam cleanup). Actual physics/audio/render acceptance remains unverified.

## V7.0.5 — safehouse immersion

Added four backup luminaires and backup status signage, additional floor/tile detailing, room directory signs, personal belongings and four readable in-world notes (arrival checklist, night watch, dispatch log and maintenance record). Added a kitchenette cupboard and utility cupboard using the existing collision-aware motion controller. Toilet flush is a local timed visual/audio interaction requiring the pump; loss of supply cancels the effect and no resource is awarded. Indoor footsteps are distance-driven and surface-specific (concrete, tile, rubber, four original synthesized variants each), ignoring teleports, airborne and locked movement. No new recordings bundled. Existing independent safehouse scene, inventory PR, saves and mission flow remain unchanged. Scene reference, clearance and resource consolidation checks follow; Godot execution/visual/listening acceptance still required.

V7.0.5 follow-up: relocated maintenance note to a clearer wall position, moved directory above the gate, and routed timed flush audio through the utility-state signal. Exact duplicate immutable BoxMesh/BoxShape3D resources consolidated (599 duplicate declarations removed from 865 eligible declarations). This reduces scene resource duplication, not a measured FPS gain. Static open-door/closed-furniture projection before these non-blocking signage edits reached all ten approach markers (18,876 cells; 265 standing-height collision boxes). Additional smoke checks cover note panels and flush audio/timing. No engine or Windows test execution performed.

Final immersion refinement: separate quiet spatial transformer hum follows distribution power, independently of ventilation. The final static projection after mesh consolidation and signage relocation still reaches all ten approach markers, and an independent box-ray check found a reachable standing position within interaction range of each of the four notes, two new cupboards and flush handle. These are approximate geometry checks, not runtime raycast or listening acceptance.

## V7.0.5.1 — immersion refinement

Interaction requests now resolve against a fresh, occlusion-aware physics-tick target rather than the prior frame's cached target; opening/closing a modal, releasing the mouse and arrival reset clear pending input and footstep accumulation. Interaction cues emit at the hit body rather than at the player or room center. Indoor footsteps share the existing movement controller's stance-dependent stride length, use independent four-variant cycles for each surface, and vary volume/pitch for crouch and sprint. Backup lights transition smoothly between standby and active while independent corridor illumination remains available. Idle doors and furniture avoid redundant moving-body transforms; unchanged power state avoids redundant room-light updates. Added smoke coverage for modal cancellation, lighting ramp, stance/surface audio and locked stride reset. No geometry, persistence, mission or inventory changes. Godot execution remains required.

## V7.0.5.2 — tactile controls and transitions

All seven paired room/arrival gate assemblies now display synchronized door state (open, closed, moving, blocked) and light state (on, off, no power) on both sides. Switch faces briefly depress on activation. Utility loop audio ramps in and out, supports reversal during fade, and shuts down immediately on scene teardown. Input now cancels an interaction if the fresh ray hits a different body than the originally focused body, and click-to-resume unlocks movement after releasing the mouse. Toilet prompts reflect pump availability and an active flush. Added smoke assertions for switch status, audio transitions and immediate teardown. No geometry or profile changes, no new recordings, no engine execution. Visual production remains V7.0.6.

Refinement follow-up: successful door commands clear the previous blocked indication, and the same-target guard is explicitly tested for unchanged targets, a different physical switch and looking away. Sound fade tail is intentional; utility simulation state still changes immediately. No engine execution performed.

## V7.0.6 — visual production, first pass

Safehouse-only materials reuse existing repository concrete-block, worn-floor, industrial painted metal and wood-table texture maps (albedo, normal, roughness and AO). Added original procedural normal detail for fabric, linen and ceramic. Three original rounded OBJ bedding models replace box-shaped mattresses, pillows and covers at the same dimensions; original collision retained. Ceiling beams, cable trays, fixture guards, wall rails, bedding hardware, tank connections, pump flange/bolts, valve, fan cage and sealed-gate detailing authored in the scene. Existing lighting nodes retain their utility dependencies, with room-specific temperature/energy and lower ambient fill. 223 visual nodes use 33 shared primitive meshes; no new gameplay collision or persistent state. Existing material sources reused, no external asset downloads. Actual editor import, lighting, rendering, frame rate and Windows acceptance remain outstanding.

Visual production follow-up: shared pocket doors and control housings use the new industrial metal finish; washroom tile has ceramic surface detail, folded clothing uses fabric normal detail, and the three block boots are replaced with a modeled pair (soles, curved toes, ankles, laces). Utility, washroom and kitchenette fixture lenses follow actual circuit state instead of remaining visually bright when unpowered. The first commit's mesh audit confirmed 5,184 nondegenerate triangles across three original OBJ assets with correct face winding, unit normals and original bounding dimensions; all 16 texture references exist. Collision nodes/shapes were unchanged. No measured rendering performance or engine acceptance claimed.

## V7.0.6.1 — visual fidelity refinement

Five original low-complexity OBJ models: rounded radio shell, canvas kit bag, hollow enamel mug, contoured thermos and open bed frame with support rails/slats. The former solid bed frame visual is replaced while its conservative existing collision remains. Added modeled radio speaker grille, tuning window and handle; bag straps and buckles; mug handle; fixture joints and floor coves; localized gate scratches, tank wear and basin scuffs; motor cooling fins, cable and decorative gauges. Added an original fictional crew identification print rather than an unavailable photographic image. Existing light positions and power logic retained; adjusted shadow bias and attenuation for visual review. 103 new visual nodes share 31 new primitive resources, with no added collision bodies. Added smoke assertions for imported models and structure. Actual engine import, shadow quality, performance, material appearance and Windows visual acceptance remain unverified.

Fidelity follow-up: removed the obsolete block cup and redistributed the mug and notebook so the new canvas bag does not overlap them. Sealed the tiny lathe endpoint openings on the mug and thermos. Original gameplay collision definitions are preserved. Static mesh audit and tabletop placement review are not rendered visual acceptance.

## V7.1.0 — recovery storage and loadout preparation

V7.0.6.2 is deferred. The standalone recovery station uses the existing versioned Crossroads recovery ledger, catalog, V6 icon library, sorting, filtering, mass and exact loadout selection helpers. The four shared files from inventory PR #56 at 130294f6589a9f6a6f6fb3f1f1474de649c65e98 are included as dependencies (progress adds an explicit inspect-only option); the Crossroads UI and inventory tests remain on #56. Both PRs remain unmerged. Reconcile the shared file changes before eventual merges. Opening the storage panel reads existing validated snapshots and does not reconcile an active interrupted run, write snapshots or grant supplies. An active/corrupt profile blocks preparation. Session-local exact quantities and light/extended presets preserve the 900 g objective reserve; refresh clears staging if the snapshot changed. Two scrolling panels display owned and staged stock, category/search/sort, icons, estimates, current credits and weight. No trade, upgrade, departure, extraction transition or durable new selection schema. The persistent stock remains owned by the existing recovery ledger; staging is intentionally session-only until deployment is connected. F6 opens the safehouse; E at recovery storage opens the panel. Runtime/Windows acceptance remains outstanding.

V7.1.0 follow-up: responsive wrapping filter/action controls, explicit scripted-panel API calls, and a dedicated isolated disk-backed smoke test for recovered stock, exact quantity, mission exclusion, search, unchanged/changed snapshot refresh, active-run inspection and corrupt-save preservation. Test authored, not executed. The real player profile is never used by either smoke test.
