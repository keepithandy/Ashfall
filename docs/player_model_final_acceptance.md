# PLAYER-01.10 — Historical integration checklist

See the [current two-item lab and grip checks](player_equipment_foundation.md) for the revised equipment scope and rendered results. The notes below describe the earlier prototype.

Source refinements: head/neck use a separate render layer visible in the inspection camera but not first person; monitor excluded from its own feed; M disables viewport updates when hidden; L adjusts both directional and ambient light; K displays bone count, invalid transforms, clearance and watch progress at 4 Hz; watch display updates only on changed minute/backlight; return pose retains IK during lowering.

Manual acceptance (not executed): F6 player_model_lab; walk/sprint/crouch/jump and reset; cycle all equipment, swap hands and detach; verify F beam follows flashlight and is absent with other equipment; hold/release T, sprint cancellation and left-hand conflict; inspect midnight rollover; test wall/door/ceiling; compare B/U and monitor M; check K invalid poses remain zero; test L presets; inspect standalone assets in editor. Record screenshots and errors before merge.

Remaining: procedural body/strap/hand art, exact two-hand contact, slope alignment, final skin deformation and Windows performance. No production integration.
