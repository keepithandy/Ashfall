# AF01 EXTRACT / E01 — continuous expedition

[Draft PR #73](https://github.com/keepithandy/Ashfall/pull/73) · [Test](../../tests/smoke_extract_e01.gd) · [Roadmap](../ASHFALL_MASTER_ROADMAP.md#af01-extract)

## Windows evidence · 12 December 2026

Godot 4.7.2 headless, GL Compatibility, 60 fixed frames per second. Each run started a fresh process with an empty, disposable profile.

| Start and return | Checkpoints | Distance walked | Largest step in a physics tick | Resets | Completed / abandoned | Payment |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| F5 intro → police reception → utility → reception | 62 | 597.7 m | 0.066 m | 0 | 1 / 0 | 60 CR |
| Direct scene → field board → utility → board | 53 | 563.0 m | 0.071 m | 0 | 1 / 0 | 60 CR |

The distances sum three-dimensional player movement from arrival, including the walk to the board. The test listens for arrival resets and rejects any single step of 0.5 m or more. The production controller moves the player from start to finish.

### Route and prompts

1. **Reception** · Enter from the configured intro. At the “Safehouse / trade / prepare” prompt, open Briefing and Accept. The original straight line from reception hit the open east door leaf near world coordinates `(8.0, 1.04, 182.2)`. Walk across the aisle, turn around the tip of the leaf and exit along the doorway center. No collision geometry changed.
2. **Independent board start** · Open the current Crossroads scene directly, walk from South Road to “Field briefing” and accept. This preserves the second route independently of the historical housing suite.
3. **Records** · Follow South Road north to Village Utility Station. Approach the case through the entrance, confirm “Search Sealed records case” and use “Take 1” on the service records card. Verify the case lost the records and the pack has them. Return guidance must name both exits.
4. **Return** · Retrace the road to the starting exit. Confirm “Extract with recovered records” and hold focus for three seconds. The progress bar and prompt identify reception or the field board. Check zero commits and zero credits just before completion, then verify one recovery, one payment and a report containing the records. The records must stay out of the stash.

## Reproduce

After importing the project with Godot 4.7.2, run each command from the repository root.

```sh
godot --headless --verbose --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/smoke_extract_e01.gd -- desk
godot --headless --verbose --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/smoke_extract_e01.gd -- board
```

The [acceptance workflow](../../.github/workflows/anchor-a01.yml) runs both processes after the live registry check in `a03`. Download `af01-e01-routes` for the tested revision and both logs. Look for `E01_TRACE` positions, `E01_INTERACT` prompts, `E01_RESULT` settlement and the matching `AF01_E01_DESK: PASS` or `AF01_E01_BOARD: PASS` line. A nonzero exit, engine error, missing pass line or leaked instance fails the check.

## Scope

The test steers and aims automatically, queues interaction requests for the next physics ray and activates enabled UI buttons by signal. Threat and grass processing are disabled for repeatability. The runs exercise an in-memory profile. They leave physical input, on-disk persistence and unassisted navigation unverified.

**Next · E02** · Break focus just before completion at each exit. Compare the ledger before cancellation and after a retry. Check missing records and a full pack. Keep the normal-threat, uncoached Windows run open for E04.
