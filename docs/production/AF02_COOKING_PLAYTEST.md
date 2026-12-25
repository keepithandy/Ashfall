# Cooking playtest scene

Open `res://dev/reviews/cooking/cooking_playtest.tscn` in Godot and press **F6**. Normal F5 startup remains unchanged. Walk with WASD and mouse; E collects supplies or interacts with fixtures; Tab opens/closes the lab pantry; Esc closes a panel; F4 restarts the lab. R retains the normal movement controller's arrival reset.

1. Collect the physical provisions and equipment on the four outdoor tables (three units per displayed item). E transfers one unit into the test pantry using the actual pickup and recovery ledger. The collection fixture uses a synthetic records return; no campaign economy or saves are involved.
2. Walk into the existing police station, staff room (left), face the hotplate and press E. Cook any available recipe, observe actual countdown, cancel or toggle the breaker. The existing registry and profile transactions decide success. No ingredients are created by opening the panel.
3. Visit the washroom (right), face the sink cabinet and press E. The lab starts with restored utilities, pump and tap on. Collect water with an empty bottle; close the tap or stop the pump to interrupt. Treat water at the hotplate. Actual breaker and utility scripts are used.
4. Tab opens the pantry. Taste an edible item to stage it using the real progression ledger. Eat all or half where supported, inspect weight and vitals, and return the remaining pack. Lower test vitals with the provided button. Refill a returned empty bottle or taste a stored half again.
5. F4 resets the entire test session. No persistence across lab reloads by design; the existing production save regression tests cover disk persistence.

This is a test harness, not a shipping level. It reuses the production building, controller, inventory/accounting, crafting and condition logic; the lightweight lab menu and remaining geometric pickup placeholders are test-only. The first two reusable food-art candidates (canned beans and canned meat) are in the active food scene library and displayed at twice real-world scale; neither establishes campaign-wide asset coverage. There is no threat, no normal campaign save access, and no change to default startup. The fixture covers physical supply rays and core state transitions; actual Windows walkthrough and visual acceptance are still required.

## Food art review (FAP-01 / FAP-02)

- Open the cooking lab and inspect the beans and meat pickups on the outdoor tables. Compare their silhouettes, paper wrap, lid detail, table contact and stock labels. Pick up each once and verify the pantry increases by one and the display stock decreases by one.
- The beans label uses the existing generated photographic-style WebP. FAP-02.2 uses original AI-generated photographic-style NORTH FIELD packaging, downsampled to a 288 × 96 JPEG for this review candidate. Its 3:1 panel approximates half the meat tin circumference divided by sleeve height. The procedural SVG is superseded and removed; the high-resolution source is not yet committed. Inspect readability and replace the review texture with a higher-resolution source before production art acceptance.
- The new scenes are in the active food library, separate from excluded legacy props. Do not weaken the environment audit to admit retired assets. No new recipe, loot ID, balance or campaign save behavior is introduced.

The FAP-02.2 texture was generated specifically for this fictional game asset (not a sourced commercial label or actual product photograph). The committed JPEG is a reduced review copy of the generated image. No claims of registered trademark rights are intended by decorative packaging marks.
