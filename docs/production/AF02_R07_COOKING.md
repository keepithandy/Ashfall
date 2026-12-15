# AF02 RETURN / R07 — Cooking system draft

Owner approved R07. Three prepared meals and existing ingredient sources are activated without spawning finished meals in random loot. Live cases guarantee a saucepan, beans, soup and noodles via minimum quantities; original water remains available. Existing legacy fixture stock, six case IDs, 8 kg field limit and rewards are unchanged.

| Recipe | Ingredients | Reusable tool | Seconds | Output effects |
| --- | --- | --- | --- | --- |
| Beans | Canned beans | Saucepan | 12 | +45 energy / +5 hydration |
| Soup | Canned soup | Saucepan | 12 | +30 energy / +20 hydration |
| Noodles | Instant noodles, one sealed water | Saucepan | 20 | +50 energy / +25 hydration |

Provisional design: one portable serving per batch; meal mass and resale values are initial tuning, not balanced. Noodles incorporate water; empty-container tracking belongs to R08. Meal use is gated by field condition. No raw food activation yet. R07.1 replaces the original maintenance-counter cooking entry with a dedicated staff-room hotplate. The heat gate still uses the station breaker/limited supply; utility-load tuning belongs to R11. No microwave use with metal cookware is implied. The panel displays recipes, ingredients, timed status, cancellation and stored outputs. Prepared meals are usable from the field pack.

The progression owner holds one session-only timed job. Cancellation and stale/profile/station checks precede a commit; stock is planned again at completion. The existing two-slot commit publishes ingredients, output and optional craft receipt fields atomically. The historical market_transactions field remains the aggregate durable safehouse transaction count for revision validation; craft terms are distinct from market trades. Old periods retain their original schema. No new currency or parallel stash.

Tests cover catalog, source minimums, cancellation, duplicate completion, failed temporary write, all three recipes, reload, consumption and subsequent return. Godot runtime/CI evidence pending. R06 documentation describes the previous registry-only revision. Before acceptance: verify hotplate access, appliance appearance/heat, UI, tuning, legacy migration and packaged Windows playtest; resolve main conflicts and AF01 gates.

## R07.1 — Physical cooking and interruption hardening

Draft-only scope selected for this follow-up: finish the first physical cooking interaction before expanding into water treatment.

- A compact enamel single-burner electric hotplate occupies the existing staff break-room counter. Its own collision/interaction target preserves the maintenance service. Burner, control and status indicator are generated with the facility; no new external asset, room or traversal obstacle. The mug moves to the staff table.
- Breaker off cancels heat; turning power back on does not resume an interrupted recipe. Starting a recipe still needs recovered cookware and ingredients, not a rare utility repair. No real electrical load calculation.
- Cooking opens from the local hotplate ray; the ongoing physics tick checks that ray and interaction distance, station supply, profile revision, stock and protection. Closing the panel, changing the station view or resetting arrival cancels the job and clears the indicator.
- Save validation rejects impossible craft receipt counts without reinterpreting historical prices or recipe terms. Regression fixtures check the hotplate ray, supply and heat indicator, reservation/protection changes, unrelated transactions, reload, read-only profiles and stale disk writes.
- Existing meal effects, prices, recipe times, capacities and return rewards are unchanged. The appliance is a procedural art pass, not a visually accepted asset.

Verification: source changes and fixture assertions committed to draft #80. No Godot execution, screenshot or packaged Windows playtest performed here; CI results and main-branch conflict resolution remain required.

## R07.3 — Small food expansion

Owner requested a simpler increment rather than broad cooking simulation. Four existing loot items now have practical direct-use effects: crackers (+15 energy), dried fruit (+20 energy), protein bar (+25 energy), juice (+10 energy/+25 hydration). The only new item is meat-and-bean stew: one canned meat and one canned beans, retained saucepan, 18 gameplay seconds, 770 g, +65 energy/+5 hydration, 20 CR sale value (below the 22 CR ingredient value). Canned meat remains a recipe ingredient. Existing sealed and treated water rules, loot weights, fixed source minima, hotkeys, capacity and prior recipe terms are unchanged. All consumables use the existing ready-use inventory section; the original three quick-use keys remain unchanged. No spoilage, nutrition simulation, portions, recipe discovery, animation, additional appliances or new systems. Values are provisional game tuning. Tests added for reserved inputs, timed completion, retained tool, receipt and direct consumption without duplication; runtime not verified.

## R07.3.1 — Existing food catalog

Six existing provisions are now usable without the hotplate: cold canned beans (+35 energy/+5 hydration), cold canned soup (+20/+15), canned meat (+35/+0), cereal (+25/+0), soda (+5/+20) and emergency rations (+55/+0). Canned foods remain eligible recipe ingredients; cooked versions keep their existing effects. Dry noodles and powdered milk are not directly consumable; milk preparation remains deferred. No new loot IDs, prices, weights, rarity changes, quick-use keys or survival subsystems. Values are provisional. Added direct-use, cap, no-duplication and recovery settlement fixtures. Current Godot runtime and CI unverified.

## R07.3.2 — Two additional meals

Owner approved a small expansion using existing ingredients. Meat noodles: canned meat + dry noodles + drinking water, 24 gameplay seconds, 1190 g, +75 energy/+25 hydration, 17 CR. Milk cereal: cereal + powdered milk + drinking water, 15 seconds, 1340 g, +55/+35, 22 CR. Both retain the saucepan and support separate sealed-water and treated-water variants; treated-water variants return one empty bottle. Untreated water is rejected. Both outputs are craft-only and trade below ingredient cost, even with the returned bottle. No new station, loot source, storage or survival system. Provisional values. Four-variant fixtures cover reserved inputs, heat interruption, atomic completion, exact receipts, field use and subsequent settlement. Runtime verification pending.

## R07.3.3 — Food portions and storage

Owner approved a bounded two-portion mechanic for the six prepared meals. Eat all preserves the existing action; Eat half consumes one full-meal ID and creates one corresponding leftover ID at half the mass and half the survival effects. A leftover cannot be split again. Six craft-only IDs represent the leftovers (115 catalog IDs total), with half the sale value rounded down. The existing stash, loadout, pack, discard, market and save mechanisms carry leftovers without instance-level metadata or a new storage system. No new loot sources, recipes, appliances, spoilage or animations. The optional meal_halves accounting map records how many whole meals were split by ID; settlement checks counts against full meals consumed and disallows leftover pickups from world stock. The existing save version is retained and old receipts without portions remain valid. Fixtures exercise all six types, mass, additive effects, invalid split, forged receipt, persistent storage, second expedition and no duplicate return. Runtime/CI not yet verified.

## R07.3.4 — Cooking menu and ingredient availability

Keep the existing hotplate and washroom interaction. Ready recipes appear before unavailable recipes; each shows all input/tool quantities, owned versus usable counts, staged and protected stock, missing quantities, output quantities and a readable blocked reason. Stored full and half meals and water are summarized. The same read-only detail helper is used at the tap; the existing transaction planner remains authoritative. A general supply hint reflects existing former-store cases; loot rates, source minima, prices, recipes and effects are unchanged. Added focused menu requirement fixtures. The preceding R07.3.3 CI run 49448913245 failed on water return settlement; this pass replaces the serialized bottle-receipt dictionary comparison with validated numeric counts and adds a JSON round-trip check. Runtime confirmation is required before calling the failure resolved. No new assets or systems.
