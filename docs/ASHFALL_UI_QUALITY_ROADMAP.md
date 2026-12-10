# Ashfall — HUD & UI visual quality roadmap

Status: proposed for owner review on PR #60. A quality workstream under the existing V7.1 inventory roadmap, not a replacement production roadmap. Do not start mission transitions or change the police station asset to satisfy UI work.

## Direction

Ashfall is a grounded, first-person survival-horror extraction game. The interface should feel like restrained field equipment: charcoal/olive surfaces, warm off-white text, muted operational accents, subtle texture only where it supports readability. Avoid generic bright game menus, excessive borders, neon colors, heavy blur, unnecessary animations, and decorative widgets that obscure the world. Build a recognizable Northline visual identity rather than imitate another game's interface.

### Design system
- Establish one reusable Godot Theme with semantic colors, typography, spacing, corner treatment, buttons, focus and disabled states; keep source and license provenance for any acquired fonts or art.
- Proposed initial palette (subject to rendered review): near-black #101613, panel #19211D, text #E0E3D8, muted #A0AD9E, operational #8FA47C, caution #C9A46B, danger #B86D62, hydration #7DA4B6. Rarity uses text as well as color. Reserve high contrast for urgent state and primary actions.
- Use a readable condensed or utilitarian heading face and highly legible body face, with real font assets only after licensing/import verification. Use current engine fonts until then. No fake screenshots or claimed new art.
- Default to restrained transitions, no compulsory motion; respect reduced-flash preferences. Keep interaction and mission information independent of color.

## Quality passes

| Pass | Focus | Deliverable / acceptance |
| --- | --- | --- |
| Q01 — Visual identity | Audit current live HUD, inventory, storage, market, briefing, reports and pause/settings; set typography, palette, layout grid and component states | Reusable theme and reference captures from the actual game; no inconsistent default button families |
| Q02 — Field HUD | Recompose V7.1.6 meters, objective, interaction, crosshair, prompts and alerts; separate quiet idle and active states | At night, clear silhouette and readable critical text without dominating the scene; no overlapping meters, prompts or legacy widgets |
| Q03 — Inventory & storage | Unify item cards, inspection, dual panels, backpack/equipment, sorting and quantity inputs | Fast scanning, consistent hierarchy, readable ownership and weight, empty/error states; preserve ledger behavior and protection |
| Q04 — Trade & recovery | Coordinate deferred V7.1.4 trade work and V7.1.7 reports with the visual system | Distinct purchase/sale/settlement information, totals and confirmation; never misrepresent credits or duplicate rewards |
| Q05 — Menu & transitions | Main/title, pause/settings, briefing and failure/debriefing visual consistency | Distinct authored hierarchy, restrained transitions and legible focus navigation; no mission-flow redesign |
| Q06 — Iconography & polish | Audit current V6 catalog art; produce coherent, recognizable icons with consistent stroke, silhouettes and size; replace weak artwork only with documented sources or originals | Readable at actual sizes and across rarity states; no invented asset provenance |
| Q07 — Accessibility & performance | Integrate V7.1.8: resolution, contrast, UI scaling, text clipping, keyboard focus, reduce flash/motion and allocation review | 1280×720, 1920×1080, 2560×1440, ultrawide; check small window and scaling; record actual frame timings on target PC |
| Q08 — Quality acceptance | Integrate V7.1.9: actual Godot render review, regressions, continuous first run and repeat recovery | Owner review of captured day/night screens; import/script and relevant functional gates on exact revision; no claim of acceptance from static code or mockups |

## HUD composition target

Top-left: compact objective and direct guidance. Center: subtle crosshair and contextual E prompt only when relevant. Bottom-left: low-profile condition meters, carried weight and supply counts; alerts have words, not color alone. Preserve existing stance/light and telemetry where appropriate, avoid screen overlap. During menus hide redundant world HUD. Critical messages appear only when meaningful, without changing simulation thresholds. HUD supplies are actual owned units, not decorative slots.

## Implementation constraints

One existing expedition controller, profile and inventory ledger. No loot, monster, movement, survival balance, reward, capacity or save-schema changes solely for visual quality. Preserve the V11.5 police station baseline. Prefer reusable theme/components and original or verified licensed assets over hardcoded restyling across every screen. Do not introduce a parallel interface system. No manual full CI dispatch during routine internal alpha unless requested; keep release gates and distinguish authored, verified and visually accepted states.

Next proposed implementation: Q01 theme foundation and HUD audit on PR #60, then Q02 polish using real captures. V7.1.4 is still deferred, V7.1.7–9 remain open. This document does not implement any UI or establish visual acceptance.

## Field interface implementation on PR #60

The development branch incorporates main through `bcdb494`. V7.1.4 implements exact exchange orders. V7.1.6 adds contextual field readings and V7.1.7 adds recovery and loss manifests. The following Q01 work is available for review.

| Area | Implementation |
| --- | --- |
| Q01.0–3 | Field direction, charcoal surfaces, olive operational accents, warm focus outlines, Barlow Semi Condensed typography, and a project-wide Godot theme. |
| Q01.4–8 | Button states, editable fields, panel and progress styles, 100 explicit catalog art assignments, reusable equipment slots and inventory inspection. |
| Q01.9–12 | Short modal fades, saved reduced-motion preference, synthesized interface cues, acquisition and assignment feedback, aligned paired inventories. |
| Q01.13–16 | Canvas scaling with ultrawide expansion, labeled conditions, keyboard focus, throttled HUD text updates, and an independent interactive review scene. |
| Q01.17–18 | Godot walkthroughs, exact-resolution showcase rendering and in-engine inspection of the operational screens. Human playtest acceptance remains open. |

### Design references and provenance

Crytek describes how side-by-side loadout comparisons reduce the amount a player must remember. Ashfall keeps reservations and owned quantities in view during staging. Motive's accessibility discussion informed the choice to keep warnings readable in words and to make presentation effects optional. [Crytek developer insight](https://www.huntshowdown.com/news/developer-insight-upcoming-ui-improvements) · [Motive on accessibility](https://www.ea.com/games/starwars/jedi/news/accessibility-and-player-choice-in-dead-space)

Barlow Semi Condensed Medium is distributed under SIL OFL 1.1. Its license ships beside the font. The additional inventory pictograms were drawn for Ashfall in the existing vector icon library. Related items share silhouettes. The five new interface cues were synthesized for this implementation. [Font source](https://github.com/google/fonts/tree/main/ofl/barlowsemicondensed)

### Local review

Run `tools/Review-FieldUI.ps1` with `GODOT_EXE` set, or pass `-GodotExe`. The showcase creates no recovery store. Its purchase controls use simulated credits. For gameplay use the existing `tools/Play-Ashfall.ps1 -PlaytestProfile` launcher. At the exchange, inspect an item, set the quantity, review the total and confirm. In storage, set the desired total and press Stage or drag Stage onto the tray.

### Verification

Godot 4.7.2 on Windows with the compatibility renderer and an RTX 4080 SUPER. Focused tests cover expedition inventory and art (2,096 checks), recovery persistence and condition (146), safehouse staging, title layout, modal search, cancelled and stale drops, and trade settlement. The live expedition regression exercised 14 interactions and one extraction. The showcase rendered at 960×540, 1280×720, 1920×1080, 2560×1440, 3440×1440 and 3840×2160 using offscreen framebuffers. Operational captures are 1280×720. The frame-size run verifies the showcase controls and framebuffers. It does not measure frame times for a complete expedition.

[Showcase](screenshots/field-ui/field-review.png) · [Stable HUD](screenshots/field-ui/field-hud.png) · [Critical HUD](screenshots/field-ui/critical-hud.png) · [Container](screenshots/field-ui/expedition-container.png) · [Staging](screenshots/field-ui/staging.png) · [Exchange](screenshots/field-ui/exchange.png) · [Extraction](screenshots/field-ui/expedition-extracted.png)
