# Crossroads — Operation 01: Service records

## Purpose

The first playable extraction slice follows the environment and commercial expansion in PR #27. The player begins at the existing southern arrival point. Explore freely or approach the physical Northline field station board on the eastern verge near z=169. Accept the briefing, recover a sealed set of service records from the Village Utility Station, and return to the same board. Additional supplies are optional. This is a controlled, single-player recovery mission; no active enemy or combat has been added.

## Playtest controls

| Input | Action |
| --- | --- |
| WASD / mouse | Move and look |
| Shift / C / F | Sprint, crouch, flashlight (existing) |
| E | Interact with a visible case or field board within 2.7 m |
| Tab | Field pack or completed extraction report |
| Mouse | Take or discard individual items, accept briefing |
| Esc / E / Tab while panel open | Close panel and regain movement |
| R in field | Reset to arrival; abandons active mission and loses carried items |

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

Total stock: 20 units, 8 item types, 14,780 grams. The pack starts empty and carries at most 8,000 grams; the required record bundle is 900 grams. Optional supplies cannot all be carried simultaneously. Weight is integer grams and transfer is atomic: rejected transfers leave both pack and source unchanged. Discarded optional items are destroyed for this run; the required records cannot be discarded. No actual consumable effects or monetary values are implemented.

## Expedition lifecycle

READY → ACTIVE (accept at board) → EXTRACTED (return with required item, maintain ray focus for 3 seconds). ACTIVE → ABANDONED on arrival reset, including out-of-bounds recovery. An abandoned run loses its pack; a completed run stores a read-only session summary and clears carried stock. A new run can be accepted at the board after either terminal state; it restores the authored stock and clears the previous summary. There is no disk save, bank/stash, death, enemy, multiplayer, time limit, medical simulation or permanent economy. This is deliberately an initial extraction mechanics slice, not a complete survival-horror game.

## Acceptance plan

- Headless ledger checks source identity, item counts, mass, invalid phase transitions, unsearched/absent items, atomic stock transfer, discard, capacity rejection, required objective, duplicate take/extraction, abandonment, report and fresh-run reset.
- Production startup checks six cases and twenty modeled item units. Captures field board view.
- Rendered Crossroads smoke uses real physics ray and UI callbacks from test-only local positions at all six cases. Checks modal movement lock, transfer and visible item removal, extraction requirement, canceled extraction, successful three-second extraction, report mass, and arrival reset abandonment. Captures briefing, container panel and report. The existing building traversal tests are retained; test-only repositioning is not evidence of a continuous end-to-end mission walk.
- Final acceptance: a first-time player on Windows completes the route unaided, readable prompts and signs, acceptable PC frame rate, no unreachable containers or path obstructions. Full visual/UX review is reserved for owner playtesting.

All scene additions are confined to Crossroads. The existing player gains generic input-lock and arrival-reset hooks that are inactive unless the expedition controller uses them. Existing movement physics, sky, grass, lighting, maps and shared art assets are unchanged. No external asset downloads are required.
