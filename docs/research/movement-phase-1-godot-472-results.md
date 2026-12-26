# Phase 1 — Godot 4.7.2 headless results

Tested checkout: `df07e19351ea507ca21706314ac18126f0e0df4d` (the player and tests predate the documentation-only later PR commits). Linux, Godot `4.7.2.stable.official.ed1daf0bf`, compatibility renderer, headless, fixed 60 FPS. The isolated checkout's generated `.godot` cache was cleared and a full 4.7.2 editor import completed with exit 0; no ERROR, SCRIPT ERROR or WARNING matches appeared in its log. The earlier 4.8 import altered tracked `.import` metadata locally; these generated changes were not committed.

After import, each test used `ASHFALL_HEADLESS_ACCEPTANCE=1` and `--headless --rendering-method gl_compatibility --fixed-fps 60 --path . --script res://tests/<name>.gd`:

| Fixture | Exit | Reported result |
| --- | --- | --- |
| smoke_player_movement | 0 | AF03_D10_MOVEMENT PASS; 82/82 acceptance checks passed |
| smoke_interaction_motion | 0 | ASHFALL_INTERACTION_ACCEPTANCE PASS, 37 checks |
| smoke_settings | 0 | ASHFALL_SETTINGS PASS; AF03_D14_SETTINGS PASS |

These scripted headless tests do not establish visual body and foot placement, subjective comfort, Windows-specific behavior, playtest performance, or a complete baseline capture. A Windows visual playtest and measured route, stair and equipment evidence remain outstanding.
