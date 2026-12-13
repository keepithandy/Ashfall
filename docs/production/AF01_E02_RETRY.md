# AF01 EXTRACT / E02 — interrupted extraction

[Watch the reception retry](AF01_E02_RETRY.gif) · [Route and test commands](AF01_E01_ROUTE.md)

## Reproduction and fix

On Windows with Godot 4.7.2, both exits on the E01 build reset progress when the player turned away at 2.9 seconds. The controller wrote the reason to the ledger, but the active objective occupied the status area. The visible notice was empty. Both new regression checks failed before the fix.

The existing HUD notice now identifies the lost focus, names the exit and explains how to retry. Pressing E during extraction confirms cancellation. Starting again clears the notice and starts a fresh three-second hold. Both exit IDs, the focus rule, payment and save format stay unchanged.

## Evidence · 13 December 2026

The same checks passed independently at police reception and the field board. Each run used a fresh in-memory profile, automated steering and no threat. The test compares the entire profile and pack across focus loss.

| Moment | Timer | Records in pack | Recovery commits | Credits |
| --- | ---: | ---: | ---: | ---: |
| Before looking away | 2.9 s | 1 | 0 | 0 |
| After losing focus | 0 s | 1 | 0 | 0 |
| Retry before completion | ~2.9 s | 1 | 0 | 0 |
| After three seconds | 0 s | Delivered in report | 1 | 60 |

Without records, the desk asks for the records and the board reopens the assignment. Neither starts extraction. A temporary 8 kg test load disables Take 1 and shows 0.90 kg required with 0.00 kg available. The fixture restores the original load before picking up the records.

Run the [E01 commands](AF01_E01_ROUTE.md#reproduce) to repeat both routes. The CI route logs include E02_SPACE, E02_BEFORE, E02_AFTER and the final E01_RESULT. The 7.8-second GIF samples the rendered desk attempt every 12 physics ticks. For PNG frames set ASHFALL_E02_CAPTURE to an existing output directory and replace --headless with --disable-render-loop on the desk command.

The board was tested headlessly. On-disk persistence, physical keyboard input and comprehension by an uncoached player remain unverified. Next is [E03 audio parity](../ASHFALL_MASTER_ROADMAP.md#first-ten-tickets).
