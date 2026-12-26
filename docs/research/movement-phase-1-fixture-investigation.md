# Crossroads baseline fixture investigation

On source df07e193, Godot 4.7.2 Linux headless, an experimental local change waited up to 1200 process frames for `construction_stage == complete` before the existing 30 physics-frame settling period. The log showed `ASHFALL_PLAY_READY`, but the fixture still exited 1 and reported missing legacy world nodes and interface expectations; the police reception walkthrough also remained blocked. This experiment does not establish why the expected nodes are missing or whether the path is blocked in ordinary gameplay. The experimental fixture change was not committed.

The baseline inventory now restricts candidates to top-level declarations, rather than including local variables inside functions. On the inspected controller it returned 37 candidates; a local check confirmed they precede the functions. This is still a text-based inventory, not a runtime configuration resolver.
