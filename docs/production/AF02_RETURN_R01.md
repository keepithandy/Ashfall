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

## Review example

In `_test_durable_accounting()`, the player starts with two food tins and 60 credits. Stage one tin, find two more, consume one and collect the records. Extract without trading.

| Check | Expected result |
| :--- | :--- |
| Expedition report | 1 tin carried in, 3 units found including the records, 1 tin used, 0 discarded, 3 units returned |
| Deposit | 2 tins enter the stash. The records are delivered. |
| Saved stash | 2 opening − 1 staged + 2 deposited = **3 tins**, a net gain of **1 tin** |
| Saved credits | 60 opening + 60 reward = **120 credits**. Reloading or repeating settlement grants nothing extra. |

## Remaining R01 checks

- [ ] Reconcile each item from opening to closing stash across staging, deposits, purchases, sales and repair inputs. Track credit changes from rewards, trades and upgrades over the same period.
- [ ] On Windows, capture the live report and reopened history for the same run. Compare both with `last_report`, `last_accounting`, `stash` and `credits` in the committed snapshot. Record the build and evidence in the [save matrix](../../ROADMAP.md#save-and-economy-matrix).
- [ ] Verify an interrupted run and a failed save followed by retry on a disposable profile. Confirm that the last successful report survives and the retry pays once.

## Delivery sequence

Follow the [RETURN roadmap](../../ROADMAP.md#af02-return) for the full acceptance criteria.

- **R01–R05** cover accounting, a second expedition to the workshop reserve, save recovery, upgrade and repair consequences, and economy balance.
- **R06 and R07** deliver the recipe transaction and playable cooking together. Start the R12 audit of the existing 100-item catalog and its sources before setting recipe requirements.
- **R08–R12** cover water treatment, medical preparation, equipment maintenance, physical stations and the remaining catalog audit.
- **R13** tests two live trips with a restart, an intentional failure and reconciliation of units and credits. RETURN also requires AF01 acceptance.

Keep common and uncommon objects useful. Distinguish reusable tools from ingredients and use practical physical stations. Preserve both exits, the recovery reward, protected staging and old saves. Avoid mandatory rare drops, a grind tree, a second stash or a new currency.
