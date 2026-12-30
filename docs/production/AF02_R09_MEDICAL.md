# AF02 RETURN / R09 — Medical preparation

Implemented candidate consolidated under the [master recovery ledger](MASTER_RECOVERY_2026-12-15.md). Historical base: 379fdc8a5cf0326f93ca8a0b9f4631eef7c8a1fc. R01–R08 are already merged. PR #82 readiness fixes are integrated; movement #81 remains independent.

- Existing store stock cache supplies a deterministic minimum of two gauze rolls, one medical tape and one reusable medical scissors in live runs. No new item IDs or scene changes.
- Open **First aid** at the equipment preparation desk in dispatch. Assembling a field dressing takes eight seconds and consumes two gauze rolls and one medical tape. The scissors stay in storage. Preparation requires access to the desk throughout the job and respects selected and protected supplies. It works without water or power.
- Existing sterile dressing becomes a single-use field consumable, restores up to 35 game health; existing field dressing remains 25. Reject full health and zero health. No bleeding, infection, pain or other unsupported conditions. First-aid kit and medicines remain trade-only pending later design. These are fictional game mechanics, not real medical instructions.
- Inputs have greater combined mass and sale value than the output. No free items, new payout, new currencies or save schema change. Keep old item IDs and existing trade values.
- Existing A03 crafting fixture now tests missing tool, reserved/protected stock, wrong station, interruption, cancellation, exact stock and retained scissors, duplicate completion, restart, treatment and extraction reconciliation. Live UI/physical station observation and packaged Windows play remain open.

Historical base CI on main failed A03 on missing ResidentialPlotStakes and Woodland on actual woodland layers. These failures predate R09; do not waive them or change unrelated map behavior in this draft. Current status belongs to the recovery ledger; fresh exact-head CI required. R10 equipment maintenance is next after R09 review. E04/E05 and RETURN integrated human proof remain open.
