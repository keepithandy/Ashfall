> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads — Operation 01: Service records

## Purpose

The first playable extraction slice follows the environment and commercial expansion in PR #27. The player begins at the existing southern arrival point. Explore freely or approach the physical Northline field station board on the eastern verge near z=169. Accept the briefing, recover a sealed set of service records from the Village Utility Station, and return to the same board. Additional supplies are optional. This is a single-player recovery mission with one sound-sensitive hostile patrolling the northern road. There are no player weapons or melee actions.

## Playtest controls

| Input | Action |
| --- | --- |
| WASD / mouse | Move and look |
| Shift / C / F | Sprint, crouch, flashlight (existing) |
| E | Interact with a visible case or field board within 2.7 m |
| Tab | Field pack or completed extraction report |
| Mouse | Take or discard individual items, accept briefing |
| Esc / E / Tab while panel open | Close panel and regain movement |
| R in field | Return to arrival; confirms abandonment during active run |

Interaction uses the actual camera and a world collision ray, so a wall or nearer obstacle blocks the target. UI locks movement while a panel is open. The active run can revisit a previously searched case but cannot duplicate stock. Opening the case exposes its modeled contents; accepted transfers remove one matching visible item. Closed cases and stock reset only for a new accepted run.

## Source inventory

| Location | Case | Stock |
| --- | --- | --- |
| General store | Counter supply case | 3 food tins, 2 water bottles |
| General store | Reserve stock box | 2 food tins, 3 field dressings |
| Agricultural depot | Farm supply chest | 2 seed samples, 1 mechanical parts package |
| Repair workshop | Mechanic tool case | 1 tool kit, 2 mechanical parts packages |
| Equipment shed | Equipment supply chest | 2 cable coils, 1 field dressing |
| Utility station | Sealed records case | 1 required service-record bundle |

Total stock: 20 units, 8 item types, 14,780 grams. The pack starts empty unless the player selects stored equipment; it carries at most 8,000 grams; the required record bundle is 900 grams. Optional supplies cannot all be carried simultaneously. Weight is integer grams and transfer is atomic: rejected transfers leave both pack and source unchanged. Discarded optional items are destroyed for this run; the required records cannot be discarded. Food, water and field dressings now have field-condition effects; monetary values are not implemented.

## Expedition lifecycle

READY → ACTIVE (accept at board) → EXTRACTED (return with required item, maintain ray focus for 3 seconds and commit recovery to disk). ACTIVE → ABANDONED on arrival reset, including out-of-bounds recovery, zero health or restarting the game after an unfinished run. An abandoned run loses its pack; previously banked supplies remain. A completed run stores a durable last-success report and transfers optional supplies to the recovery stash; required records are delivered, not reusable inventory. A new accepted run restores authored world stock, transfers any selected loadout from the stash and resets field condition. There is no in-progress mission resume, player combat, multiplayer, commercial economy or persistent world depletion. This is an initial extraction mechanics slice, not a complete survival-horror game.

## Acceptance plan

- Headless ledger checks source identity, item counts, mass, invalid phase transitions, unsearched/absent items, atomic stock transfer, discard, capacity rejection, required objective, duplicate take/extraction, abandonment, report and fresh-run reset.
- Production startup checks six cases and twenty modeled item units. Captures field board view.
- Rendered Crossroads smoke uses real physics ray and UI callbacks from test-only local positions at all six cases. Checks modal movement lock, transfer and visible item removal, extraction requirement, canceled extraction, successful three-second extraction, report mass, and arrival reset abandonment. Captures briefing, container panel and report. The existing building traversal tests are retained; test-only repositioning is not evidence of a continuous end-to-end mission walk.
- Final acceptance: a first-time player on Windows completes the route unaided, readable prompts and signs, acceptable PC frame rate, no unreachable containers or path obstructions. Full visual/UX review is reserved for owner playtesting.

All scene additions are confined to Crossroads. The existing player gains generic input-lock and arrival-reset hooks that are inactive unless the expedition controller uses them. Existing movement physics, sky, grass, lighting, maps and shared art assets are unchanged. No external asset downloads are required.


## Persistent recovery and loadout

Recovery uses two alternating, versioned JSON snapshots at `user://crossroads_progress_v1.0.json` and `user://crossroads_progress_v1.1.json`. Each has a SHA-256 checked payload. A new transaction writes a temporary file, flushes it, reads and validates it, then publishes the inactive slot without deleting the currently valid slot. Recovery reports are acknowledged only after settlement succeeds. An unavailable or invalid save prevents the affected transaction; two unreadable snapshots block new expeditions instead of silently replacing data. When one valid snapshot survives, it may represent an older revision. A stale-writer check rejects a changed revision before publication; this is local single-process storage, not multiplayer synchronization, anti-cheat protection, or a guarantee against power loss.

The persisted profile records started, completed and abandoned expedition counts, the active-run marker, optional supply stash, and the last successful recovery report. The invariant is started = completed + abandoned + active (0 or 1). Every accepted start and terminal outcome advances one revision. Select stored supplies through the briefing's Loadout screen: at most 7.10 kg, reserving 0.90 kg for required records. The selected items are deducted when the run starts. If the run is abandoned, carried items—including selected loadout—are lost, not refunded. Closing the application with an active run forfeits that run on next startup; a durable active marker prevents an unintended fresh recovery claim. Active pack, position and opened container state are intentionally not resumed across process restarts. A new expedition replenishes the six cases; after the first accepted run, seeded optional quantities may be reduced by one per multi-unit stack. Saved supplies and previously completed recoveries survive.

## Field condition

Energy, hydration and health begin at 100 for each accepted run. Condition advances in active field simulation with inventory panels closed (no offline or modal drain). Normal energy drains 0.035 points/sec and hydration 0.055 points/sec; sprinting doubles both. Once either reaches zero, health declines 0.35 points/sec, with exact handling of crossing the depletion threshold. Zero health abandons the run and returns to arrival. These are prototype tuning values, not final survival balance. The pack Use action consumes a food tin (+35 energy), water (+45 hydration) or dressing (+25 health), clamped to 100. Items cannot be consumed without sufficient need (below 99) and are removed only on successful use. Other inventory types remain non-consumable. Existing movement physics and stamina remain separate.

## Additional verification

The dedicated recovery/condition smoke exercises actual temporary disk files, reload, finite quantities, loadout withdrawal, duplicate settlement, stale writers, save failure with retry, single/double corruption, unfinished-run forfeiture, retained successful reports, in-memory isolation and deterministic condition changes. Scene tests use an ephemeral profile explicitly so they do not touch player saves. The real-scene mission test adds last-report, stash, selected-loadout, consumable and abandonment assertions. A new capture records the loadout screen. The earlier Operation 01 revision passed import, script checks, ledger checks and startup render; all new acceptance checks require fresh execution. Multi-instance simultaneous gameplay, crash/power-loss durability, Windows write behavior, accessibility and balance require separate validation.


## Hostile encounter — first implementation

One workwear-clad road patroller activates after accepting an expedition and is removed on extraction or abandonment. Its model is procedural, with articulated limbs, gait poses, layered clothing, covered face and contact animation; final creature art is not established. The agent has five behavior states: patrol, investigate, pursue, search and return. It moves at 2.1 m/s on patrol, 2.9 m/s while investigating and 4.2 m/s in pursuit; the player walks at 3.4 m/s and sprints at 5.6 m/s subject to stamina. Physical collision and local clearance rays steer around nearby obstructions. No navigation mesh or general indoor pathfinding is implemented. The patrol and sensing area is bounded to the central village between z=-146 and +118, x ±55; the southern briefing station and western farmland are outside that operating area. This is an intentional initial gameplay constraint, not an invisible damage zone.

Actual player footsteps produce gameplay noise independent of optional audio playback: crouch 4.5 m, walk 14 m, sprint 32 m. Interior noise radius is multiplied by 0.82; physical obstruction multiplies the radius by 0.35. Opening or re-inspecting a case emits an 11 m event. Vision checks forward cone and a collision ray, with standing range 24 m, crouched range 13 m and close awareness 3.5 m in any direction. Sustained sight acquires pursuit after 0.35 seconds standing or 0.65 seconds crouched. After 2.2 seconds without sight the agent searches its last-known location for 8 seconds, then returns to the patrol road. Investigation timeout is 14 seconds. Contact requires clear sight, close range (1.65 m) and limited vertical separation. A 0.35-second visible attack windup precedes damage; breaking sight or leaving reach cancels the strike and starts a 0.50-second miss cooldown. A successful strike applies 22 health damage and starts the existing 1.4-second cooldown. Zero health fails the expedition, discards carried items and preserves previously secured stash. Dressings can treat injuries. The damage overlay provides short feedback but does not expose an enemy location marker. The existing modal inventory pauses field simulation, including threat motion.

Enemy footfalls reuse four optional recorded samples through a positional audio emitter; no bespoke creature vocalizations are present. The new headless acceptance fixture tests sensory policy, a real collision wall, body movement and injury. The rendered level test isolates the threat-free extraction sequence, then activates the actual hostile for damage and failure checks. These test cases require engine execution; they do not replace a full Windows pursuit and escape playtest.

## Windows candidate playtest

Use the current feature revision in a separate detached Git worktree. Launch with tools/Play-Ashfall.ps1 -PlaytestProfile and a per-session LogDir. The candidate uses user://crossroads_playtest_progress_v1.0.json and .1.json instead of the regular recovery profile. This profile persists between playtests. Never run two copies concurrently. Close Godot before importing. The launcher clears smoke-test overrides for the candidate. Optional PowerShell installer tools/Install-CrossroadsAudio.ps1 uses the existing pinned manifest and verifies file size, Ogg signature and Git blob hash, reusing already verified local recordings when possible; Python is not required. If installation is unavailable, the candidate can still run, but recorded ambience and footfalls may be missing. Test results are revision-specific; the latest branch is not a release-approved main build.


## Stabilization pass

Commercial single-entry rooms now guide the hostile toward the authored front entrance using the building's actual interior dimensions and entry width. Rear and side approaches select outside-corner waypoints instead of targeting through walls; exiting aligns to the same opening. The agent can attempt a collision-checked step up of at most 0.26 m. Low actual horizontal movement triggers a steering preference reversal after 1.25 seconds. These are localized navigation aids, not a baked navigation mesh or proof that every doorway can be traversed. Tests cover portal policy, attack windup and cancellation. Core damage, pursuit speed, hearing and recovery rules remain unchanged.

The preceding candidate ed9b8c0 returned 39/39 threat assertions and 68/68 recovery/condition assertions, but the threat gate failed on Godot resource-leak diagnostics and the asset import gate logged Vulkan initialization errors. The earlier mission revision also timed out at the visible startup gate. The new CI separates deterministic fixed-60-FPS headless physics/gameplay acceptance (all traversal and interaction assertions retained) from the real OpenGL startup-frame gate. Headless simulated input is explicit and cannot activate in a normal graphical build. Full art-review screenshots are opt-in with ASHFALL_FULL_ART_REVIEW=1. Stage receipts and timeouts aid diagnosis. Vulkan software dependencies and explicit OpenGL driver selection address the import environment; threat test teardown releases its local RefCounted values before deferred quit, with verbose leak diagnostics enabled. These changes need new execution evidence and do not waive errors or establish that the leaks are resolved. A clean startup render, latest physics pass and Windows manual acceptance remain required.


## Approved production backlog pass

The first expedition now has four selectable difficulty tiers (Explorer, Standard, Survivor, Hardcore). Their condition drain multipliers are 0.65, 1.0, 1.4, 1.8 and hostile damage multipliers are 0.65, 1.0, 1.25, 1.5. Difficulty is selected before a run and not changed mid-run. Standard drain and base damage retain previous values; the new weight effect scales movement from 100% at empty to 82% at 8 kg and sprint stamina cost from 100% to 135%. All difficulty modes share the same local stash and reward rules for now; they are not separate challenge profiles. Optional recovery mass of at least 3 kg is recorded in the completion panel, without additional rewards.

G requests a finite sound distraction: the next physics tick casts up to 12 m along the camera, requires a physical impact more than 1.2 m away, plays a short synthesized impact and emits 20 m hearing range from the hit. Three uses per accepted run; one-second cooldown. This is an impact-based distraction without a simulated projectile. Case, attack windup and injury cues are procedural audio candidates, not final recorded creature vocals. Repeated expeditions vary optional stock counts within authored physical model capacity and choose one of three patrol starting points. Search sweeps remain around the last known location. The required records and exact recovery transaction rules are unchanged.

The field menu offers sensitivity, master volume, FOV, meadow render distance, reduced injury flash and FPS/draw-call/static memory overlay. Normal settings persist independently of recovery; playtest and smoke preferences stay in memory only. R confirms abandonment instead of instantly forfeiting the expedition. Fatal contact opens a failure report. Escape pauses simulation through the field menu; quit confirmation explicitly warns about forfeiture. Inventory/menus still pause threat simulation, an intentional prototype behavior requiring playtest review.

Residential cabinetry now has twelve top drawers with detailed interiors, checked extension collision and E interaction; they do not contain loot. Thirty-six decorative electrical fixtures are unpowered. Road shoulder aggregate uses spatial multimeshes and sampled grade without terrain or collision changes. These changes need render and physical acceptance. See CROSSROADS_PRODUCTION_BACKLOG.md for the full approved scope and remaining work.

## Game-first continuation

Active HUD now communicates straight-line distance and cardinal direction to the utility station or south field board, optional recovered-supply mass against 3 kg, and a clear warning when less than 900 g remain for the required records. Direction is a navigation aid, not an assertion of a clear route; no wall-through objective icon, enemy marker or change to loot or combat balance. A continuous automated player route is added to the existing local interaction tests: accept at the physical board, walk along the authored main road, enter utility station, take records through actual ray interaction, walk back and extract. Threat is disabled for this deterministic route only, with hostile integration retained separately. This is not human playtest evidence until the new test passes and a real Windows threat-enabled run is accepted.

## South Road safehouse progression

Visit the physical shelter on the eastern side of South Road, near arrival, or use Prepare at the field board between expeditions. The first mission still recovers sealed records and extracts at the original board. Successfully settled records pay 60 credits in addition to storing optional items. Buy food, water and dressings, sell stored supplies and salvage, and unlock the field harness or ration kit. During an active expedition the safehouse desk refuses trade; there is no invulnerability inside the shelter. No new mission, real money, weapons, or player combat. See [safehouse development and playtest](CROSSROADS_SAFEHOUSE.md) for prices and save behavior.

## Scavenger interface candidate — December 10

The container panel now provides exact single-item pickup, fitting stack pickup and deterministic bulk pickup. Bulk commands reserve 900 g for the required records until they are carried, prioritize the records if present, then fit optional stacks in ascending item-ID order. A preview shows how many units fit; items that do not fit remain in their original container. Manual single-item pickup retains the existing ability to use the reserved space deliberately. Exact transfers reject invalid quantities, unknown items, unsearched sources, inactive runs and capacity overflow before mutation. The stock ledger remains the source of truth; no stock rerolls or extra rewards are introduced.

Container and pack panels show potential safehouse sale value, excluding the objective and completion payment; no credits are granted until the existing market transaction succeeds. Loadout selection can be cleared without mutating the stash. Opening a modal clears queued field interaction/distraction input. Existing save schema, loot probabilities, difficulty, enemy behavior, map and recovery reward are unchanged.

Regression coverage is extended in tests/smoke_expedition_state.gd for exact and fitting batches, invalid transfer atomicity, preview purity, objective reserve, extraction, reset and valuation. Run with the pinned Godot executable: `godot --headless --path . --script tests/smoke_expedition_state.gd`. Review the actual source panel, pack, loadout and recovery report in Windows; verify modeled stock removal, scroll behavior and pickup cues. This candidate is not runtime-accepted until that evidence exists.

The full scene smoke additionally exercises exact stack pickup through the controller, removal of modeled stock, refusal of bulk pickup from the pack modal, discard without stock resurrection, bulk recovery of the objective, and loadout clear without a persistent stash mutation. These assertions retain the original 1.35 kg extraction outcome. They are authored, not executed evidence.

### Value-first scavenging and capacity feedback

A separate **Take valuable** action appears when its plan differs from the normal fitting plan. It solves a bounded integer-weight optimization for the currently searched container, maximizing potential sale credits without exceeding pack capacity or the required record reserve; equal-value outcomes favor lower weight. It does not optimize survival usefulness or guarantee the player can extract. Both bulk actions now validate the complete plan before moving any items. Source and pack/loadout panels display carried mass, free capacity, and the mission reserve where applicable; source previews show the exact mass and sale value of the proposed pickup. Tests cover deterministic optimal selection, invalid-plan atomicity, mission capacity, stock conservation, modal isolation and objective pickup. No changes to prices, rewards, saves, loot probabilities or threat behavior. Godot runtime and visual acceptance remain outstanding.

### V3 — field inventory organization and safehouse logistics

Source, pack, stash and market can cycle display order by name, per-unit sale value, per-unit weight or rarity. Required records are always first; ties are deterministic. Sorting only changes presentation, not bulk selection or stock. Light (one food tin, water and dressing) and extended (two each) kits replace the next loadout using only available stored supplies; partial kits are displayed and no stash is deducted before accepting an expedition. The recovery exchange supports buying three units and selling available unselected stacks, with quantities and total credits shown. Selected loadout quantities cannot be sold through the controller. Every successful batch is one durable transaction/revision; invalid counts, insufficient credits/stock, over-limit sales and failed saves cannot partially apply. Single-item transactions, credit prices, save schema, gameplay balance, and threat behavior remain unchanged. Added catalog ordering, kit, persistent batch market and real scene controller regressions; engine execution remains outstanding.

Loadout rows additionally support adding a fitting stack and removing an entire selected stack. Exact selection edits validate the complete candidate against stored quantities and the 7.10 kg deployment limit before replacing the previous selection. Rejected edits cannot change either input dictionary. Tests cover oversized additions, over-removal, objective rejection and exact removal.

### V4 — inventory presentation and recovery receipt

An inventory category dropdown filters source, pack, stash, market and saved recovery lists using the ten existing catalog categories. Required records are pinned even under other filters. Filters and inspection are presentation-only and reset when switching screens or containers; bulk pickup still operates on the whole opened container, explicitly labeled in the interface. Rarity-colored item labels and explicit rarity text improve scanning. Expandable item details expose catalog descriptions, mass, sale estimate and actual supported use effects (trade-only items remain trade-only). Both current and saved extraction reports show optional unit/mass totals, potential sale value and category breakdown, computed from the existing report (including any returned loadout). No new credits or save fields. Tests exercise category filtering, objective visibility, report arithmetic, non-mutating inspection and screen isolation. Runtime and visual acceptance remain outstanding.

### V5 — advanced inventory, first implementation

The opened source now displays container and carried pack lists together on wide viewports (stacked in the same scroll region on narrow viewports). Search matches case-insensitive item names and IDs, combines with category filters, and never hides required records. Quantity spinners and stack selectors form a multi-item transfer plan; a live preview shows selected units, mass, potential credits and projected mission capacity. The same pure preview validates the entire transfer before stock mutation, with invalid/stale selections rejected atomically. Selection clears on source/view/filter/search changes and successful pickup. Existing quick pickup, fitting and value-optimized actions remain. Session-only item-type protection in pack/stash/exchange prevents discard and sale but does not prevent consumption or loss on failed extraction. Existing catalog tooltips on selection controls and companion rows display name context, rarity, mass, value and description; dedicated custom item art is deferred. Added state and scene regressions; engine/visual acceptance outstanding. No economy, survival, monster or save schema changes.

V5 completion pass: independent scroll regions keep container and carried stock navigable, while the transfer summary and confirmation stay pinned outside both scroll regions. Responsive panel sizing reacts to viewport changes without clearing quantities, with a stacked narrow layout. Modal close releases text focus; over-capacity feedback is explicit. Protection remains session-only, and transfers are container-to-pack (discard is not a return-to-container operation). Runtime layout verification remains required.

### V6 — Northline inventory visual identity

Original monochrome 48px vector pictograms distinguish all ten existing categories, with dedicated silhouettes for tins, bottles, dressings, cameras, batteries, flashlights, watches, radios, packs, wire, maps and boots. Icons use a cached runtime SVG rasterization and category fallback rather than external artwork. Item cards with muted rarity-tinted borders, icon silhouettes and readable labels now cover source, carried companion, pack, market, stash and recovery lists. Compact button states and search styling improve visual hierarchy; source result counts clarify filtering. The icon system changes presentation only and does not alter the item catalog, prices, survival effects or saves. Catalog mapping, SVG rasterization and scene-card regression tests are authored; actual Godot and Windows visual acceptance remains outstanding.
