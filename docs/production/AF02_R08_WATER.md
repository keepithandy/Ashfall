# AF02 RETURN / R08 — Reusable water cycle

Owner deferred R07.2 cosmetic cooking presentation and environmental audio. Core survival work continues in draft #80.

## Loop
1. Recover a reusable empty bottle and saucepan. A guaranteed bottle is in the store-stock case. Distribution/pump parts have authored minima (fuse, duct tape; existing coils and spare parts).
2. Complete a return, restore distribution and water pump through maintenance, energize the pump, and open the washroom tap with its existing interaction.
3. Face the sink cabinet and open its existing facility panel. Collect one untreated bottle in four gameplay seconds while the pump and tap remain available.
4. At the hotplate, use the saucepan to boil and cool the bottle's water (25 gameplay seconds). The treated bottle can be staged for an expedition.
5. Drink for up to 45 hydration; the empty bottle remains in the pack. Recover it to refill again. Alternatively, cook noodles with treated water and retain the bottle in storage.

## Data and transaction rules

| Item | Mass | Source | Behavior |
| --- | ---: | --- | --- |
| Empty water bottle | 100 g | Store-stock minimum / contextual household loot / bottle return | Reusable input |
| Untreated water bottle | 850 g | Running tap + owned bottle | Cannot drink |
| Treated water bottle | 850 g | Hotplate + untreated water + reusable saucepan | Drink / cook |

All three bottle states have equal 1 CR sale value, no purchase entry, no profit from filling. Sealed legacy water remains the existing consumable (no new empty-bottle grant); old recipes, values and saves are unchanged. Treatment is an abstract game mechanic, not a real purification protocol. Durations and weights are provisional. No thirst penalty for untreated water because its consumption is disabled.

The same timed job, profile revision, stock protection, atomic commit and craft receipts are reused. No new currency, inventory, or persistent job. Collection requires existing distribution and pump repairs, live pump pressure, an open tap, local sink-cabinet access and a matching physics ray. Closing the view or losing access cancels. The heating indicator only operates for hotplate jobs. Field accounting records an optional drink_returns map exactly matching treated bottles consumed; the profile rejects forged/missing returns, balances all items, and normalizes the field on reload. Older recovery records need no new field.

## Validation

The registry fixture exercises dry/wrong station, reserved containers, interrupted refill, missing bottles, protected cookware, timed treatment, reload, alternate noodle output, untreated refusal, hydration effect, one-for-one bottle return, forged receipt rejection, repeated refill and persistence. Existing live stock and catalog tests updated. No runtime execution or packaged Windows acceptance at this point; current CI and merge conflicts remain open. Full source audit, real station approach, utility transitions, two-expedition playtest and balancing remain release gates. Cosmetic R07.2 deliberately excluded.
