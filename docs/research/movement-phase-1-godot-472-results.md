# Phase 1 — Godot 4.7.2 headless results

Tested checkout: `df07e19351ea507ca21706314ac18126f0e0df4d` (the player and tests predate the documentation-only later PR commits). Linux, Godot `4.7.2.stable.official.ed1daf0bf`, compatibility renderer, headless, fixed 60 FPS. The isolated checkout's generated `.godot` cache was cleared and a full 4.7.2 editor import completed with exit 0; no ERROR, SCRIPT ERROR or WARNING matches appeared in its log. The earlier 4.8 import altered tracked `.import` metadata locally; these generated changes were not committed.

After import, each test used `ASHFALL_HEADLESS_ACCEPTANCE=1` and `--headless --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/<name>.gd`:

| Fixture | Exit | Reported result |
| --- | --- | --- |
| smoke_player_movement | 0 | AF03_D10_MOVEMENT PASS; 82/82 acceptance checks passed |
| smoke_interaction_motion | 0 | ASHFALL_INTERACTION_ACCEPTANCE PASS, 37 checks |
| smoke_settings | 0 | ASHFALL_SETTINGS PASS; AF03_D14_SETTINGS PASS |

These scripted headless tests do not establish visual body and foot placement, subjective comfort, Windows-specific behavior, playtest performance, or a complete baseline capture. A Windows visual playtest and measured route, stair and equipment evidence remain outstanding.

## December 28 rerun — complete six-fixture subset

Tested PR #120 at `7da43eb8691f02da7553239d078989550318d04c` using the official Linux `4.7.2.stable.official.ed1daf0bf` binary, Compatibility, headless, fixed 60 FPS and ephemeral profiles. The fresh editor import from the clean checkout exited 0 with zero error or warning matches. A static inventory on the clean checkout captured 37 declarations. The only local test edits during the rerun were the two command examples and their reviewed hashes described below. The six fixtures and gameplay source were byte-identical to that PR head.

| Fixture | Exit | Receipt |
| --- | ---: | --- |
| `smoke_player_movement` | 0 | 82/82 |
| `smoke_interaction_motion` | 0 | PASS, 37 checks |
| `smoke_settings` | 0 | Settings and D14 settings PASS |
| `smoke_anchor_physics` | 0 | 738 checks, zero failures |
| `smoke_anchor_surface_routing` | 0 | PASS |
| `smoke_police_reception` | 0 | 31 checks, zero failures |

The runner exited 0. On the old direct path the open east entrance leaf produced 535 opposing contacts while movement was held. The last settled contact was Foundation with normal `(0, 1, 0)`. The current sidewalk-to-reception-and-back path passed all ten legs. The barrier control blocked travel. With foundation collision disabled the Terrain supported the player at Y=1.000183 m. Restoring the foundation restored Foundation support at Y=1.039577 m.

### Additional automated checks

- Stair diagnostic exited 0 with both controls valid and nine trials. All three 0.14 m rise / 0.60 m tread trials reached the top. All six 0.20 m or 0.28 m rise / 0.32 m tread trials stalled at the first riser. The zero exit confirms a valid measurement. The six stalls remain a controller characterization result for those synthetic profiles.
- E01 `desk` and `board` each exited 0 with the hostile disabled. Desk reached 92 checkpoints over 883.505 m from New Game. Board reached 53 over 563.367 m from direct Crossroads. Each interrupted and retried, settled once for 60 credits and delivered one set of records, with zero arrival resets.
- Field kit, pack grid (118 item checks), field kitchen and the live registry passed. Progress passed 264/264, expedition ledger passed 3233/3233 and threat passed 549/549. Threat cost samples are synthetic controller timings.
- The resource audit initially read the final period in two unquoted smoke-test command examples as part of the resource path. Quoting those paths in the examples and updating their reviewed hashes resolved both false missing-path reports. The resource audit passed for 695 text resources, its 12 negative/control tests passed, test disposition passed for 85 files and all 14 package-verifier tests passed.

### Windows debug export preflight

Exported the `Windows Development` preset on Linux with the matching official 4.7.2 Windows x86-64 debug template from a separate clean `7da43eb` checkout. The first attempt reported an ObjectDB snapshot-directory error. The retry used a normalized, isolated data directory with the snapshot directory present and completed with exit 0 and no error or warning matches. The packaged PCK passed `AF03_D152_EXPORT_EXCLUSION`, and the repository verifier validated the manifest against the pinned revision and all packaged files.

| File | Bytes | SHA-256 |
| --- | ---: | --- |
| `Ashfall.exe` | 103176704 | `51498b72b3a237f882ebd7d1787f06a4bc1eaf0572daab93837adcfd3cfdc107` |
| `Ashfall.pck` | 315370532 | `58cf4ace61531aa53e815ffe21298481ae13cb4c23129454577a05f8c5410958` |
| `FIELD-FOLEY-CREDITS.txt` | 8201 | `ce9f8d7454a81a17f141e7bcc362a8540133c077924483f74a7ff7aea118c9a6` |

The manifest records `windowsLaunchVerified: false`. Windows launch and full A05 acceptance remain open.

### Remaining evidence

The graphical startup fixture requires a display. The local dummy X server could not open its listening sockets and the GitHub workflow requires an authenticated dispatch. Rendered startup, hands-on movement and equipment presentation, reduced-motion comfort and target-hardware Windows frame times are still open.

The [stair correction receipt](movement-phase-1-stair-diagnostic.md#december-28-stair-correction) records the follow-up controller change and the rerun of these six fixtures. The Windows export above belongs to the earlier package revision.
