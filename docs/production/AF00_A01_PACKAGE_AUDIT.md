# AF00 ANCHOR / A01 — source package audit reconciliation

> **Historical audit.** The paths below refer to the original baseline. The [current asset policy](../../tests/environment_asset_disposition.json) records subsequent removals.

**Passed on 12 December 2026 at `ae00c50`.** See the [verified ANCHOR baseline](AF00_A05_CLEAN_BUILD.md) for current results. Earlier checkpoints below retain their original status.

Baseline: [be91f40](https://github.com/keepithandy/Ashfall/commit/be91f403af5842bac8b6cdb5e0a66e5ab470b629), the master roadmap commit. Staged only, independent from woodland PR #71.

## Disposition before changing exclusions
The complete Git tree contains exactly the following 35 tracked paths matching the old forbidden prefixes. No asset is deleted or relocated.

| Disposition | Paths | Count |
| --- | --- | ---: |
| Draft household scene library, standalone review only | `scenes/decorative_interiors/household_30/` (exact named files in policy) | 30 |
| Standalone gallery | `scenes/decorative_interiors/household_30_gallery.tscn` | 1 |
| Library catalog | `assets/decorative_interiors/HOUSEHOLD_30.md` | 1 |
| Reusable prop scenes with existing smoke tests | `scenes/props/cardboard_box.tscn`, `scenes/props/county_transit_shelter.tscn`, `scenes/props/retail_cash_register.tscn` | 3 |
| Removed legacy content | All remaining old prefix matches | 0 tracked at baseline |

The gallery explicitly references its 30 household scenes, triggering the old broad removed-prop dependency check once. The optional room recording is referenced by safehouse audio through an existence guard, with procedural cues already available. Its path is absent from the tracked tree and intentionally excluded from the Windows preset. These are the 37 expected historical diagnostics, not yet a clean execution receipt when this document is authored.

The [exact inventory](../../tests/environment_asset_disposition.json) is the authoritative path-level decision. The previous legacy prefix checks remain; only named paths are retained. Existing prop scenes may be referenced; the household gallery's explicit edges are permitted, but a new live scene referencing these draft resources still fails. All literal required resource checks, scene resource IDs, embedded GLB checks and project configuration checks remain. A missing optional recording is informational only for its exact guarded source/target pair, not for unrelated references or unguarded loads. A stale optional manifest entry fails.

## Evidence protocol
Focused workflow checks out the exact candidate head, reproduces the original script on a clean detached baseline, requires the 37 expected diagnostics with no extras or missing lines, runs the candidate audit, then executes isolated negative controls. Archives baseline log and JSON classification, candidate revision, after log and controls. No full Godot CI or Windows execution is requested here; no claim about export inclusion or audio playback. Existing full workflow remains manual-only. The retained library is source content, not release approval. No gameplay, asset, export preset or audio code changed.

## Exit and next ticket
A01 is complete only after the exact candidate workflow has passed and receipts have been reviewed. A02 (inventory/classify stale live-world tests) is a separate scope. Do not mark ANCHOR or the full game accepted on this static test.
