# PLAYER-01.5.1–01.5.8 refinement

Procedural locomotion, isolated to the player model lab.

- Idle: breathing and upper-body sway.
- Directional gait: distance-based phase and directional hip motion.
- Sprint: blended stride length, amplitude and torso lean.
- Crouch: blended stance and stride length.
- Airborne: ascent/descent tuck and impact-scaled landing compression.
- Foot placement: stance-phase ray sampling, short-lived world-space locks and leg IK; release on swing or airborne.
- Upper body: torso coordination before equipment IK.
- Acceptance: F6 lab, compare idle, directional movement, sprint transitions, crouch, stairs, ramp, jumps, landing, watch inspection and reset.

Pending runtime and rendered verification. Foot locking is approximate; slope-normal alignment and authored clips are not included. Production movement remains unchanged.
