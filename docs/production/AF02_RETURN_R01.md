# AF02 RETURN — R01 draft and delivery contract

[Master roadmap](../../ROADMAP.md#af02-return) · [Save and economy matrix](../../ROADMAP.md#save-and-economy-matrix) · [Draft PR #80](https://github.com/keepithandy/Ashfall/pull/80)

**R01 is in progress.** [PR #79](https://github.com/keepithandy/Ashfall/pull/79) merged into [`main` at 534b376](https://github.com/keepithandy/Ashfall/commit/534b3766f39f340cae47064c8981edcf424e13c7) with owner approval. PR #80 now targets `main`. [AF01 E04 and E05](../../ROADMAP.md#af01-extract) still need human acceptance before RETURN can close.

## Audit

The profile keeps two alternating save slots. Successful extraction pays 60 credits once and deposits optional goods in the stash. The player delivers the mission records. The 3 kg optional target measures gross carried cargo, including staged supplies. The payout, weight limit and market rules are unchanged.

## R01 first increment

The live expedition balances each item ID against its sources and destinations.

```text
staged + found = used + discarded + held + lost
```

Single and bulk transfers count only after they succeed. A rejected transfer leaves the counts unchanged. The report shows gross pickups and returned units separately. Identical units share an item ID, so the report cannot identify which individual unit came from the stash.

## R01 second increment — durable reports

The existing v2 save transaction writes optional `active_staged` counts and the latest successful `last_accounting` breakdown. Settlement checks staged quantities, the returned manifest and each item balance. A successful recovery must have zero lost units. It needs no separate file or extra save revision.

A failed write preserves the previous report and credits. Abandonment clears the active counts and retains the last success. History reads the committed breakdown. Older v1/v2 saves remain readable without invented counts. A successful settlement from a caller that omits detail clears the previous breakdown. Writing new metadata with an older binary remains unverified.

[CI on `4497d1d`](https://github.com/keepithandy/Ashfall/actions/runs/49204532248) passed. [A03 logs](https://github.com/keepithandy/Ashfall/actions/runs/49204532248/job/151370012954) show 2,988/2,988 [expedition checks](../../tests/smoke_expedition_state.gd) and 161/161 [progression checks](../../tests/smoke_crossroads_progress.gd), including failed-write retry, duplicate settlement rejection and reload.

## Stash, market and credit reconciliation

Each successful return closes the period that began at the previous return. The profile keeps the closed period in `last_balance` and records later activity separately in `balance`. The new opening doubles as the previous closing. An older profile starts tracking from the first observed transaction. Each period stores totals by item ID, so repeated purchases do not grow a transaction log.

```text
closing units = opening + bought + deposited − sold − repair parts − forfeited − staged
closing credits = opening + sales + extraction reward − purchases − upgrades
```

Apply the first equation separately to each stash item. Staging removes the loadout once. Interrupted deployments move their staged counts to forfeited. Deposits exclude the delivered records. The report counts gross finds separately and the credit calculation excludes estimated resale value.

The save checks both equations, the number of market transactions and the installed upgrades on write and reload. A batch counts as one trade. Each new facility consumes its recipe once. Reconciliation uses the v2 price and recipe tables, so a future rebalance needs to preserve those terms for existing periods or migrate them explicitly.

## Review example

In `_test_durable_accounting()`, the player starts with two food tins and 60 credits. Stage one tin, find two more, consume one and collect the records. Extract without trading.

| Check | Expected result |
| :--- | :--- |
| Expedition report | 1 tin carried in, 3 units found including the records, 1 tin used, 0 discarded, 3 units returned |
| Deposit | 2 tins enter the stash. The records are delivered. |
| Saved stash | 2 opening − 1 staged + 2 deposited = **3 tins**, a net gain of **1 tin** |
| Saved credits | 60 opening + 60 reward = **120 credits**. Reloading or repeating settlement grants nothing extra. |

### A trip with trading and repairs

The [panel test](../../tests/smoke_return_balance.gd) opens with two tins, a camera, a coil, a fuse and 60 CR. Sell the camera, buy two tins, install the field harness and repair distribution. Stage one tin, pick up two, use one and return with two. The stash closes with **five tins**. The camera, coil and fuse each close at zero.

The closed balance is **60 CR** (60 opening + 90 sale − 30 purchases − 120 harness + 60 reward). Buying water afterward leaves **38 CR**. History shows both balances after reload.

## R01 verification

- [x] [Progression tests](../../tests/smoke_crossroads_progress.gd) cover item and credit reconciliation, legacy profiles and fallback from a snapshot with a valid checksum but invalid balances.
- [x] On Windows with Godot 4.7.2 headless, compare the live extraction and history panel text against the saved stash and credits. A03 runs the same check after import.
- [ ] On Windows, capture the live report and reopened history for the same run. Compare both with `last_report`, `last_accounting`, `stash` and `credits` in the committed snapshot. Record the build and evidence in the [save matrix](../../ROADMAP.md#save-and-economy-matrix).
- [x] On a disposable profile, verify interruption, failed settlement, retry and duplicate rejection. The last successful report survives and the retry pays once.

## Delivery sequence

Follow the [RETURN roadmap](../../ROADMAP.md#af02-return) for the full acceptance criteria.

- **R01–R05** cover accounting, a second expedition to the workshop reserve, save recovery, upgrade and repair consequences, and economy balance.
- **R06 and R07** deliver the recipe transaction and playable cooking together. Start the R12 audit of the existing 100-item catalog and its sources before setting recipe requirements.
- **R08–R12** cover water treatment, medical preparation, equipment maintenance, physical stations and the remaining catalog audit.
- **R13** tests two live trips with a restart, an intentional failure and reconciliation of units and credits. RETURN also requires AF01 acceptance.

Keep common and uncommon objects useful. Distinguish reusable tools from ingredients and use practical physical stations. Preserve both exits, the recovery reward, protected staging and old saves. Avoid mandatory rare drops, a grind tree, a second stash or a new currency.

## R05 — Optional cargo balance

The 3 kg target is a descriptive optional goal, not an extra reward. It measures all non-mission cargo carried home, including staged supplies that survive the trip. Consumed and discarded goods no longer count. The 900 g records never count. This pass preserves the 60 CR recovery reward, 8 kg limit, loot stock, trade prices and existing save format. The briefing names the rule; field guidance, extraction report and saved history share the same gram-precise target line. This avoids presenting 2.995 kg as a completed 3.00 kg target.

The following are expected fixture outcomes, not completed human runs. Each starts with the same independent secured stock (three tins and two waters) and 60 CR earned from an earlier recovery. The new trip collects the records and settles once.

| Scenario | Staged / field action | Optional cargo | Target | Estimated resale | Reward |
| :--- | :--- | ---: | :--- | ---: | ---: |
| Cautious | Records only | 0 g | Below | 0 CR | 60 CR |
| Scavenging | Tool kit, mechanical parts, dressing | 2,970 g | Below | 99 CR | 60 CR |
| Exact target | Stage one water; find two waters and one tin | 3,000 g | Met | 37 CR | 60 CR |
| Loadout only | Stage three tins and two waters; no optional pickups | 3,050 g | Met | 41 CR | 60 CR |
| Consumed | Same loadout; use one tin | 2,600 g | Below | 34 CR | 60 CR |
| Discarded | Same loadout; discard one water | 2,200 g | Below | 31 CR | 60 CR |

The [panel fixture](../../tests/smoke_return_balance.gd) checks the same text before extraction, at return and after reopening the saved profile. It checks exact stash movement, unchanged 60 CR reward, duplicate rejection and resale estimates. The 2,995 g boundary is checked separately. CI for this revision and physical Windows observation remain pending.

**Human acceptance:** compare three real routes on a named packaged candidate with the same tier and starting conditions; record route time, threat exposure, consumables, staged and recovered weight, resale, and whether the player understands the optional target and can explain the next trip. Do not infer travel cost or player comprehension from the headless fixture. Revisit the goal or a separate net-recovery metric only if this evidence supports it.
