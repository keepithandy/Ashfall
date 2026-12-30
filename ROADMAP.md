# Ashfall — Master roadmap

[Current work](#field-card) · [Phase index](#phase-index) · [Shared work](#shared-work) · [Crossroads archive](docs/archive/crossroads/README.md)

## Field card

**Crossroads development closed December 30, 2026.** [Verbove](docs/VERBOVE.md) is the playable village. [Crossroads](README.md#play-crossroads) remains available for house, movement and equipment tests.

The former route audit, housing pilots and station art passes are retired. No new production ticket has been selected. Closing the map leaves unverified playtests and performance results unverified.

## Phase index

The phase IDs below preserve the original sequence. AF04 and AF05 describe the retired map. Later milestones remain locked until separately approved.

## AF00 ANCHOR

Verify startup, controls, clean shutdown, Windows packaging and rendered performance on the target build. [Build handoff](docs/production/AF00_WINDOWS_PLAYTEST_HANDOFF.md)

## AF01 EXTRACT

Check that a new player can find their way, understand audio cues, extract and retry without coaching. Adapt the [observer packet](docs/production/AF01_E04_PLAYTEST.md) to the target location.

## AF02 RETURN

Verify inventory, survival, loss and recovery across two expeditions and a restart. [Return accounting](docs/production/AF02_RETURN_R01.md) · [Survival update](docs/ASHFALL_SURVIVAL_UPDATE.md)

## AF03 DREAD

Review threat behavior, atmosphere and player comprehension. The [Windows test packet](docs/production/AF03_DREAD_WINDOWS_ACCEPTANCE.md) records the original checks. Location-specific results apply only to the tested build and map.

## AF04 ROUTES

Archived with the [Crossroads route survey](docs/archive/crossroads/README.md#routes-and-homes).

## AF05 HOMES

Archived with the [Crossroads residential pilots](docs/archive/crossroads/README.md#routes-and-homes).

## AF06 SLICE

Deliver one polished end-to-end Windows expedition: briefing, traversal, a finished interior, fear, extraction, recovery and a visible consequence after restart. Meet the established performance and usability budgets.

## AF07 CHAIN

Prove two linked operations with distinct choices, meaningful consequences, safe migration and replayable recovery.

## AF08 PRODUCE

Finish the scoped solo campaign using measured asset and operation production rates. Integrate the finale, author remaining content and maintain a costed inventory.

## AF09 ALPHA

Feature lock. A fresh profile can play the full campaign to its ending. Every remaining defect or content gap has an owner.

## AF10 BETA

Content lock. Independent packaged playtests, supported hardware, performance, accessibility, localization, save compatibility and regression fixes.

## AF11 GOLD

Approved release package, rights/credits, hashes, distribution, update rehearsal and rollback/recovery plan. Ship only the tested revision.

## AF12 CARE

Stable patches, save protection, player support and evidence-led investment after launch.

## AX01 BRIAR

Optional area proposal. Requires a separate scope and cost review.

## AX02 LINK

Optional co-op experiment. Requires stable solo persistence, proven demand, separate engineering/QA budget and an explicit owner decision.

## Shared work

| Reference | How to use it |
| --- | --- |
| [UI quality](docs/ASHFALL_UI_QUALITY_ROADMAP.md) | Check proposals against the current HUD and menus before scheduling a pass. |
| [Performance](docs/performance/PERFORMANCE_MASTER_PLAN.md) · [Asset standards](docs/performance/ASSET_PRODUCTION_STANDARD.md) | Reuse measurement methods and budgets. Establish a baseline on the target map. |
| [Decorative props](docs/ASHFALL_DECORATIVE_WORLD_PROP_BACKLOG.md) | Check existing assets before commissioning more. This backlog covers the whole game. |

## Deferred work

Movement refinements, cooking presentation and food assets remain separate review topics. New threats, renderer changes, additional areas and co-op require separate decisions.

## Technical reference

The [December 21 snapshot](docs/archive/crossroads/2026-12-21.md) preserves the original phase statuses, PRs, evidence, deferred items and links to earlier specifications. Use the [Crossroads archive](docs/archive/crossroads/README.md) to find plans by subject.
