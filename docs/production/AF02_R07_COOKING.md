# AF02 RETURN / R07 — Cooking system draft

Owner approved R07. Three prepared meals and existing ingredient sources are activated without spawning finished meals in random loot. Live cases guarantee a saucepan, beans, soup and noodles via minimum quantities; original water remains available. Existing legacy fixture stock, six case IDs, 8 kg field limit and rewards are unchanged.

| Recipe | Ingredients | Reusable tool | Seconds | Output effects |
| --- | --- | --- | --- | --- |
| Beans | Canned beans | Saucepan | 12 | +45 energy / +5 hydration |
| Soup | Canned soup | Saucepan | 12 | +30 energy / +20 hydration |
| Noodles | Instant noodles, one sealed water | Saucepan | 20 | +50 energy / +25 hydration |

Provisional design: one portable serving per batch; meal mass and resale values are initial tuning, not balanced. Noodles incorporate water; empty-container tracking belongs to R08. Meal use is gated by field condition. No raw food activation yet. Use the existing staff-room maintenance counter (local interaction ray) to access cooking. A provisional heat gate uses the station breaker/limited supply; a physical appliance model and utility-load tuning belong to R11. No microwave use with metal cookware is implied. The panel displays recipes, ingredients, timed status, cancellation and stored outputs. Prepared meals are usable from the field pack.

The progression owner holds one session-only timed job. Cancellation and stale/profile/station checks precede a commit; stock is planned again at completion. The existing two-slot commit publishes ingredients, output and optional craft receipt fields atomically. The historical market_transactions field remains the aggregate durable safehouse transaction count for revision validation; craft terms are distinct from market trades. Old periods retain their original schema. No new currency or parallel stash.

Tests cover catalog, source minimums, cancellation, duplicate completion, failed temporary write, all three recipes, reload, consumption and subsequent return. Godot runtime/CI evidence pending. R06 documentation describes the previous registry-only revision. Before acceptance: verify counter access, physical appliance art/heat, UI, tuning, legacy migration and packaged Windows playtest; resolve main conflicts and AF01 gates.
