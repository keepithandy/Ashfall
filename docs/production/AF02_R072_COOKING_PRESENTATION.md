# AF02 RETURN / R07.2 — Physical cooking presentation

**Status: DRAFT — R07.2.1–R07.2.4 source implementation staged; R07.2.5 acceptance authorized, evidence pending.**  
Review baseline: `f940130ad68774b4f24e3884c906fb4f7438118e` (December 15, 2026).

[Original cooking PR #80](https://github.com/keepithandy/Ashfall/pull/80) · [Food assets PR #84](https://github.com/keepithandy/Ashfall/pull/84) · [R07 cooking history](AF02_R07_COOKING.md) · [Water](AF02_R08_WATER.md) · [Cooking lab](AF02_COOKING_PLAYTEST.md)

## Goal

Make existing cooking look and sound like preparing actual food in the police station, rather than waiting on a menu timer. This resumes the previously deferred R07.2 presentation work as a proposed bounded RETURN follow-up before DREAD. Keep the functional cooking and survival loop intact.

## Reviewed starting point

- PR #80 shipped timed atomic cooking, a physical hotplate, interruption, six prepared meals, portions and inventory feedback. R08 provides a reusable bottle collection/treatment loop.
- PR #84 shipped reusable bean and meat tins, currently used only in the isolated cooking lab.
- The current facility creates a procedural hotplate and switches an off/idle/active indicator material. The campaign and lab drive this indicator through `set_cooking_active`; cooking itself remains governed by the progression owner.
- Neither existing food meshes nor the indicator establish an authored cooking animation, recipe-specific cookware presentation, or dedicated cooking audio. Existing food art still needs visual review.
- The previously verified movement candidate #81 is independent; reconcile with its eventual merge before final verification. Do not copy its changes into this work or mark upstream acceptance complete.

## Implementation sequence

| Pass | Deliverable | Exit condition |
| --- | --- | --- |
| R07.2.1 — Kitchen presentation | Life-size saucepan with handle and interior on the existing burner; appropriate tin/ingredient and utensil staging; off, ready and heating states. Reuse accepted food assets where appropriate. | Normal walking-height and close-up screenshots in the lab; readable contact, silhouette, materials and usable hotplate ray. |
| R07.2.2 — Cooking animation | Shared reusable presentation scene and AnimationPlayer or equivalent bounded transitions: place cookware/ingredients, heat, subtle stirring or simmering where appropriate, ready/clear. Start with beans and water, then cover other existing recipe families. | Animation follows authoritative job progress, is visible in normal gameplay and stops cleanly on cancellation. No animation callback grants inventory. |
| R07.2.3 — Steam and audio | Restrained heat/steam for appropriate foods and water; quiet spatialized burner, simmer, utensil and completion cues. No-pack fallback and documented source rights; no noise events or threat tuning introduced. | Listen in the staff room and nearby corridor, verify no persistent particles, looping sounds, excessive brightness or masking after cancellation. |
| R07.2.4 — Campaign integration | Reuse the same presentation in the F6 lab and live police station. Keep the existing hotplate target, menus, power and access requirements. Provide visible status alongside the existing timer and accessible text feedback. | Real campaign and lab have equivalent state transitions, no blocked doors or rays, no hidden extra inventory or altered startup. |
| R07.2.5 — Acceptance | Exact-head Godot regressions, rendered evidence and Windows visual/audio review. | All existing strict gates pass; owner reviews one consolidated candidate before merge. |

These are internal engineering passes, not five separate owner approval requests.

## Technical contract

- `scripts/levels/crossroads_progress.gd`: the existing `craft_job`, `start_craft`, `advance_craft`, and `cancel_craft` remain authoritative. Read accepted job identity, station and remaining time for presentation only. Never call settlement, grant food, consume stock or persist a cosmetic state from an animation or particle callback.
- `scripts/architecture/police_station_facility.gd`: attach a reusable visual-only presentation beneath the existing hotplate. Keep its registered interaction/collision owner and maintenance target intact. Default to idle/off on instantiation and stop effects on power loss and teardown.
- `scripts/levels/crossroads_expedition.gd` and `dev/reviews/cooking/cooking_playtest.gd`: synchronize presentation from accepted start, ongoing job and actual completion/cancellation. Kitchen effects must not run for medical preparation or washroom filling. Distinguish committed completion from unsuccessful termination, including failed write or stale revision.
- `scripts/levels/crossroads_crafting_registry.gd` and `scripts/levels/crossroads_expedition_state.gd`: existing IDs, recipe durations, costs, effects, item weights, source minima and receipt semantics remain unchanged.
- `scenes/food/canned_beans.tscn` and `scenes/food/canned_meat.tscn`: use correctly scaled visual instances, not interactive duplicates. Any new asset must meet import/export and provenance requirements. Do not make a real-world food label claim from fictional art.
- Camera/input: retain the normal field controller and modal behavior; no forced cutscene, viewpoint snap or mandatory extra minigame. Prefer world-space cookware animation before any first-person hand rig; a hand rig is out of scope for this draft.

## Regression and review

Extend the existing `tests/smoke_cooking_playtest.gd` fixture and relevant facility/crafting tests for:

- Accepted kitchen start, active presentation and correct cleanup on successful single commit.
- Power loss, closing the menu, losing the ray/distance, reset/scene exit, repeated starts, protected inputs, stale revisions and failed writes; no stock changes or active effects after rejected/interrupted jobs.
- Subsequent recipe starts and washroom/medical separation; no effects that persist across jobs or instances. Existing inventory, save, water and portion assertions remain.
- Reconcile changed reviewed test fingerprints in `tests/test_disposition.json` after reviewing actual changes; retain strict scene inventory and update it only for deliberately added reusable assets. Do not weaken any acceptance gate.

Record pinned Godot 4.7.2 import, existing ANCHOR CI, F6 lab screenshots, live staff-room screenshots, normal night/flashlight review, audio/no-pack checks and Windows feedback. A headless pass alone does not establish visual or audio quality.

## Scope boundary

No new recipes, economy rebalancing, spoilage, hunger redesign, loot sources, new rooms, first-person hand rig, campaign-wide food catalog expansion, or AF03 threat work. FAP-03 onward remains separate. This proposed pass does not close E04/E05, R13, or #81. Update the concise master roadmap when the owner adopts the scope; do not start DREAD until closeout is complete.

**Single keyword:** `AF02 COOKING — Physical Presentation & Animation`.

## R07.2.1 — Owner-approved implementation (December 15, 2026)

Source implementation staged: open steel saucepan with a rolled rim, inner wall, insulated handle and retained existing hotplate interaction; recipe-specific ingredient props (existing life-size tins plus restrained provisional unbranded package/bottle forms). Props appear only for accepted kitchen recipes and clear on completion, cancellation and loss of power. They are visual-only; the craft owner and all inventory rules are unchanged. Shared facility is used by lab and campaign. Updated lab fixture checks staging, collision absence, and cleanup. Exact-head CI, rendered contact/scale and Windows review remain open. Animation, steam and audio are reserved for later passes.

## R07.2.2 — Owner-approved implementation (December 15, 2026)

Deterministic world-space cookware poses sample the accepted recipe's existing remaining milliseconds: pan placement, contents appearing, spoon rotation for meals, water-only heating and settling. Completion remains the result of the durable craft transaction, never a pose or animation callback. Active kitchen menus dock below the view, retaining their cancel/close controls; full recipe menus return when the job ends. No forced camera motion or first-person hand rig. Current food surfaces and spoon are procedural review geometry, not final art; closed packages remain staged rather than depicting an implausible closed-can pour. Lab assertions verify sampled motion, no early output, water separation and reset. Steam, audio and production visual validation remain separate. Exact-head Godot CI must pass.

## R07.2.3 — Owner-approved implementation (December 15, 2026)

Fixed the preceding A03 GDScript type inference failure in the lab's active cooking panel (explicit bool in both panel layouts). Introduced six bounded soft billboard wisps and eight small surface bubbles, sampled from the existing recipe clock with an initial heat ramp and final fade. No independent effect timer or particle emitters; all visuals clear at completion/interruption. The original synthesized 22.05 kHz PCM simmer and boil loops, quiet 50 Hz electrical component and short cookware start/completion cues are created in code; no recorded assets or external rights are involved. Spatial emitters are limited to the staff-room area and no AI hearing events are emitted. Successful durable completion alone plays its cue; failed commits and power loss stop effects. Existing recipes, save rules and controls are unchanged. Lab assertions check heat staging, original loop state, water separation, committed completion and interruption cleanup. Sound quality, steam readability and actual Windows frame/audio behavior require independent review; source implementation is not a runtime pass.

## R07.2.4 — Owner-approved implementation (December 15, 2026)

Campaign cooking now requires the real hotplate ray at accepted start as well as throughout the timed job. The existing accessibility preference suppresses placement/stirring movement and animated steam/bubbles while keeping static cookware, status, countdown and local sound. Cooking voices use the existing production interaction mix and short-range distance filtering, honoring master volume/mute. No new light source or threat/audio gameplay coupling; night readability and room-to-corridor listening remain visual/audio acceptance tasks. The assembled Crossroads registry fixture now exercises the real campaign controller and transformed station with a separate ephemeral recovery profile: ray loss, rejected start, reduced motion, no early stock mutation, one completed meal, retained cookware, unchanged credits and no duplicate settlement. It restores the original scene/profile afterward. This is simulated source-level coverage, not human travel, disk persistence evidence or Windows acceptance. Existing durable save fixtures remain in the strict gate. R07.2.5 owns final validation, including rendered kitchen evidence and independent listening.

## R07.2.5 — Production acceptance (owner authorized December 15, 2026)

The earlier R07.2.3 candidate passed A01/A02 and A03; R07.2.4 has separate CI. Neither is evidence for the final head. A04 now runs the existing lab smoke a second time with a real Compatibility renderer at 1280 × 720, captures beans stirring, water boiling and the interrupted-power frame, and checks that the active controls do not cover the projected saucepan. Headless and other existing gates remain mandatory. The resulting A04 artifact supplies lab evidence, not a Windows campaign visual or listening pass.

### Merge checklist

- [ ] Exact-head A01–A05, including live registry, cooking regression and rendered screenshots; inspect the screenshots (not only file existence).
- [ ] Reconcile the independently green movement PR #81 and rerun strict integrated verification; do not treat its prior head as a pass for cooking.
- [ ] Windows candidate: launch normal Crossroads with a disposable profile; inspect the hotplate at normal eye height, at night and with the existing flashlight. Cook beans, then treat water; compare visible animation and status, normal and reduced motion. Confirm power loss and cancel/close stop effects and preserve ingredients; restore power and complete a fresh job. Listen to simmer/boil and the completion cue with volume/mute, from the staff-room approach and corridor; check that sound does not mask normal threat cues. Review provisional food surfaces and menu clearance at supported resolutions. No new recipe or gameplay scope.
- [ ] Record named candidate, screenshots, listening findings and any fixes; merge only with required acceptance evidence. Verify merged main and keep E04/E05/R13 separate.

No rendered result, Windows review, merge or DREAD authorization is claimed by this specification.

### Combined closeout candidate

PR #81 exact head `61e065b4ec973287449fe0dbb5dce5df6bf6b070` (all A01–A05 green) is incorporated as a second parent of the cooking branch after R07.2.5. Only its two movement files and its reviewed test entry are incorporated; cooking changes and reviewed fingerprints are retained. This is an integration candidate for one Windows session, not proof of merged main or owner playtest. Both PRs remain separate until their gates are met. Fresh exact-head CI and the rendered cooking fixture are mandatory; earlier standalone results cannot establish combined acceptance.
