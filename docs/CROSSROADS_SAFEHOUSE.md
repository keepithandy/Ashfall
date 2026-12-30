> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# South Road safehouse — playable alpha candidate

## Player loop

1. Approach the grounded shelter east of the southern arrival, near z=181. E at the dispatch desk opens the safehouse; the existing briefing board also offers Prepare.
2. Inspect persistent stash, select loadout, choose difficulty and accept Operation 01.
3. Search the existing six containers, recover service records, evade the hostile and return to the original board. Extraction takes three seconds of maintained focus.
4. Successful durable settlement deposits optional supplies and grants 60 fictional recovery credits exactly once. Lost expeditions grant nothing; banked credits, stash and purchased upgrades remain.
5. Return to the shelter or field board and trade, unlock equipment, and repeat.

## Initial economy (tuning candidate)

| Item | Buy | Sell |
| --- | ---: | ---: |
| Food tin | 15 | 7 |
| Water | 22 | 10 |
| Dressing | 25 | 12 |
| Tool kit | — | 55 |
| Mechanical parts | — | 32 |
| Seed sample | — | 20 |
| Cable coil | — | 24 |

Trade is between expeditions only, into/out of the persistent stash. Required service records cannot be traded. Selected loadout items cannot be sold through the UI. Buy/sell spread prevents profitable immediate round trips. The optional 3 kg target is informational, not a second credit payout; returned loadout does not generate salvage credits unless actually sold. Balancing remains open.

| Upgrade | Cost | Effect |
| --- | ---: | --- |
| Field harness | 120 | Sprint stamina cost ×0.85 during runs |
| Field ration kit | 180 | Energy and water drain ×0.90 during runs |

The equipment shelf reflects acquired upgrades. They are account-bound field equipment, not carried consumables; cannot be resold or lost. They apply on active runs, not to idle movement. No weapons, NPC traders, extra missions or new maps.

## Save compatibility

The existing user://crossroads_progress_v1 prefix is deliberately retained. Both old v1 and new v2 snapshots are accepted by the new reader. Migration normalizes old values in memory with zero credits, no upgrades and zero new transactions; no retroactive reward. First successful transaction writes v2 to the inactive slot. Old executable versions cannot understand v2; back up both save files before changing build versions. Each trade/upgrade increments revision and market transaction count; extraction reward is part of the same settlement transaction. Existing corruption, stale-writer and unfinished-run rules are retained. No separate currency save. Playtest and ephemeral test profiles remain distinct.

## Acceptance

- Disk migration/restart, exact single payout, invalid transaction, buy/sell, active-run rejection, failed write, stale writer and upgrade persistence.
- Physical player approach, indoor audio, actual collision ray at desk, live UI market purchase/sale, upgrade panel and exit.
- Existing ledger, threat, extraction, terrain and renderer gates remain mandatory. Current build is not certified until exact-revision results and a Windows threat-enabled run. Economy and equipment tuning are authored defaults, not playtest-calibrated.

## Windows test route

Use the usual Play-Ashfall.ps1 -PlaytestProfile launcher. Try extracting twice, sell useful salvage, buy a harness and check the shelf and subsequent sprint cost. Abandon a run with a selected loadout and verify credits/upgrades survive while carried supplies do not. Restart to confirm the recovery state. Report any collision, economy or rendering defect with commit and logs.

Follow-up: loadout can be opened directly from the safehouse and returns there; equipment shelves have open geometry so unlocked props are visible. Previous continuous-operation revision c13840e traversed 504 m road round trip and printed PASS, but the full physics gate failed on Ogg audio teardown and editor import failed. Explicit playback shutdown is now attempted before teardown; verify actual fresh logs. Do not confuse the earlier test with validation of the new safehouse or save migration.

### V7.1.0 storage continuation
The live police station records desk and reception/briefing loadout route now share a responsive two-pane recovery stash and staged next-expedition view. Exact quantities reserve the required 0.90 kg; staged items cannot be sold or spent on facility repairs, and remain in the existing stash until the existing begin-run transaction. No separate save or player profile. Runtime acceptance pending for this update.
