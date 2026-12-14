# AF02 RETURN — R01 draft and delivery contract

Status: dependent draft; AF01 E04/E05 human acceptance still open. Base is E04 preparation revision b381370ffc1bd4c78f1775b9317ceae7f4a65089 on PR #79, not main. Retarget after AF01 integration and rerun all gates.

## Audit

Current profile already owns two alternating durable save slots, one-time 60-credit settlement, stash, market, upgrades and facility repairs. The existing report records returned manifest but not distinct carried-in, gross pickups, consumption or discard; the 3 kg optional target measures gross carried cargo. Mission records are delivered, not stored. Preserve those semantics. Existing smoke_crossroads_progress.gd covers restart, duplicate settlement, stale writers, failed writes, migration and corruption; these are existing fixtures, not new live acceptance.

## R01 first increment

Track staged, gross found, consumed, discarded, held/returned and lost quantities in the live expedition state. Reconcile each ID: staged + found = used + discarded + held + lost. Successful single and bulk transfers count only after mutation; rejected actions do not count. Snapshot is independent of storage transactions and shows a session summary on the live successful report when balanced. It does not assert which identical item originated from stash, or count gross pickups as profit. No extra currency, no changes to payout, weight limit, save schema or market. No history persistence yet.

Next increment: reconcile opening stash and closing stash, including purchases, sales, upgrade and repair inputs; define versioned optional durable report extension with explicit migration and validation; test crash and retry before showing historical breakdown. Do not write a second ledger or fabricate old details. Capture actual saved snapshot and UI on Windows; add interrupted-run and failed-write accounting cases.

## Delivery sequence

R01 accounting and reports; R02 second expedition and workshop reserve; R03 save reliability; R04 upgrades and repair consequences; R05 gross-vs-found economy balance; R06+R07 recipe transaction foundation and playable cooking; R08 water collection and treatment; R09 medical preparation; R10 equipment condition and maintenance; R11 physical station integration; R12 existing 100-item catalog/source audit (start before recipe requirements); R13 integrated two-trip survival and failure playtest.

Keep common/uncommon real objects useful, reusable tools distinct from ingredients, and practical physical stations. No mandatory rare roll, grind tree, second stash or new currency. Preserve both exits, recovery reward, protected staging and old saves. Closure needs AF01 evidence, two live trips with restart, intentional failure and unit/credit reconciliation. Session accounting is not yet CI or Windows verified.
