# PLAYER-01.4 — First-person presentation acceptance

Implementation is isolated to the player model lab. Open scenes/levels/player_model_lab.tscn and run F6.

- 01.4.1: compare standing eye alignment and body offset; camera controller unchanged.
- 01.4.2: look straight down while standing and turning; check torso, legs and boots.
- 01.4.3: U toggles skeletal arms versus legacy viewmodel; hold T and compare wrist alignment.
- 01.4.4: approach walls and door jambs with each hand; verify independent clearance and recovery.
- 01.4.5: crouch beneath low ceiling, walk stairs, jump and reset; inspect body offset and clipping.
- 01.4.6: compare B body toggle and U arms toggle in bright/dim lighting; inspect seams and equipment contact.

All visual acceptance checks are pending a rendered playtest. Procedural geometry and approximate sphere clearance are not final art or guaranteed collision prevention. Flashlight beam remains controlled by the host, independently of visual retraction.
