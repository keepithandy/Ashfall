# AF02 RETURN / R06 — Crafting registry foundation

Owner approval: R06 crafting registry, 14 December 2026 ET. Draft #80 only.

## Implemented scope

- Stable recipe IDs, copied definitions, required station, provisional duration, ingredient/tool/output counts.
- Pure stock planner: catalog validation, unknown recipe and wrong/unavailable station rejection, protected and selected stock, reusable tools, per-ID stash capacity, independent preview dictionaries. No field-pack or save mutation.
- First recipes: beans and soup heated without adding water; noodles consume one existing water item. Saucepan retained. Durations 12/12/20 seconds are initial tuning proposals, not observed.
- Reserved output IDs `prepared_beans`, `prepared_soup`, `prepared_noodles` are intentionally absent from the live catalog. The registry fails closed until R07 adds actual outputs, effects and appropriate loot exclusion.
- Dedicated smoke fixture with synthetic output metadata; added to A03 and the test inventory. Runtime execution not yet verified.

## Remaining R06 transaction gate / R07 integration

1. Resolve [R12 source audit](AF02_R12_SOURCE_AUDIT.md): deterministic cooking supplies and an accessible heat source; validate the actual station.
2. Add production meal item definitions and condition effects without adding meals to random loot by accident. Decide sealed-water/container bookkeeping with R08 in mind.
3. Use the existing profile as sole transaction owner. Capture starting revision and validated station interaction, keep a single cancellable job in memory, use elapsed gameplay time, and revalidate before completion. Reject stale revision, read-only/active profile, loss of station access, missing stock, protected/selected changes. Cancellation and early completion must not call the save writer.
4. Extend balance receipts with distinct consumed/produced counts and craft transactions; retain old save compatibility and the current two-slot atomic commit. Do not misclassify crafting as market sales or facility repairs. Successful commits increment the existing durable revision once; failed writes leave stock unchanged. Report the change in history and reconcile across a subsequent extraction.
5. Test timing, cancellation, failed writes, duplicate completion, restart, old snapshots, zero-stash recovery, and physical kitchen interaction. A fixture preview is not a durable craft or a playable cooking system.

No new item, price, stash, save schema, live UI, station, or loot distribution is changed by this registry increment. No merge or acceptance claim.
