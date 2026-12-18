# AF03 DREAD — D16 Windows acceptance packet

**Status: prepared, not executed.** No release or merge approval. Select one exact PR #86 revision only after its ANCHOR A01–A05, D16 reconciliation and woodland gates pass. Do not mix artifacts across revisions. The preceding A04 run 50137007083 failed the settings fixture; its passing threat and render subtests are historical evidence, not final candidate acceptance.

## Candidate identity

Record the full commit, Actions run URL, Windows artifact ID and SHA-256, exported package verifier receipt, Godot version, Windows version, CPU/GPU/RAM, driver, resolution and actual settings. Save these with observer receipts outside the package. Verify the ZIP using the existing [Windows package handoff](AF00_WINDOWS_PLAYTEST_HANDOFF.md). Use a fresh isolated playtest profile and retain it across relaunch; never delete the owner's profile. Normal threat is enabled. No debug recorder or test-only flags on uncoached runs. A separate editor session may record controlled diagnostic scenarios using the D15.2 opt-in.

## Gate ledger (all human results remain open)

| Gate | Required observation / evidence | Status |
| --- | --- | --- |
| G01 | Hidden movement behind solid cover, no fabricated last-known position; compare observed trace | Open |
| G02 | Clear/blocked, stance, surface, flashlight, cosmetic cues and nondefault settings | Open |
| G03 | Road, woodland edge, slope, bridge approach and southern boundary; stall recovery and collision | Open |
| G04 | Creature silhouette, animation, windup and recovery at real player viewpoint; decide deferred D04.1 | Open |
| G05 | Windows speakers and headphones, normal/no-pack essential cue clarity and masking | Open |
| G06 | Threat-off quiet route versus normal threat; plausible uncertainty, no forced encounter | Open |
| G07 | Standalone interior fixture with both door directions, acoustics and retreat; no claim of live building | Open |
| G08 | Avoidance, contact, physical cover, depleted escape and no unavoidable spawn death | Open |
| G09 | Fixed 32+ seeds and targeted worst cases; record complete route outcomes, not only seed arithmetic | Open |
| G10 | Both extraction endpoints, safehouse preparation, active-run return versus settled recovery | Open |
| G11 | Restart, treatment/crafting, failed write and exactly-once accounting; retain migration controls | Open |
| G12 | All six recovery cases, required outdoor records and both exits on current map | Open |
| G13 | Same hardware, settings, route and camera against baseline; p95/p99, worst stall, CPU/GPU and repeated memory cycles | Open |
| G14 | At least five independent participants; at least four explain encounter and response unaided; record dissent and assistance | Open |
| G15 | Zero open S0/S1; all S2/S3 tracked, fix/retest and explicit dispositions | Open |
| G16 | Named Windows revision/export hash, full gate ledger, separate technical and creative approval, owner decision | Open |

## Observer order

1. Verify package, launch and relaunch normally. Run E04 first-time observation without coaching or spoilers. Record actual inputs, failures, completion, intervention and participant explanation; do not teach the solution. Complete E05 corrections and independent retest if needed.
2. Conduct normal-threat outdoor comparisons: quiet movement, heard distraction and physical retreat. Record position, route, sight/cover, actual audible warning and outcome. Controlled developer traces are separate from the first-time human run.
3. Inspect D07 physical notes, D08 matched light/brightness, D09 standalone fixture, D10 prepared/depleted runs, D11–D12 pacing/variation, D13 recovery and D14 accessibility with mute and reduced flash. Record actual observations; no inferred acceptance from screenshots.
4. Perform R13 two real expeditions across restart, complete preparation and intentional loss (extra attempt as needed), both exits, inventory/history/credits reconciliation. Preserve existing AF00–AF02 gates.
5. Perform matched PERF measurement and repeated memory cycle protocol. Record raw data, settings and hardware; CI timing is not a hardware budget.
6. Record defect IDs, severity, reproduction, revision, correction and independent retest. Separate technical and creative reviewers sign the actual evidence, then owner decides merge.

## Result record (copy per scenario)

Candidate SHA / package hash:  
Scenario / participant alias / first attempt or repeat:  
Settings / device / threat mode / route and seed:  
Observed result / actual duration / assistance:  
Evidence path or link:  
Gate(s) / PASS, FAIL, BLOCKED or NOT RUN:  
Defect ID / severity / retest revision:  

No acceptance values are prefilled. A green mechanical receipt does not replace Windows execution, route observation, artistic judgment or hardware measurements. PR #81 and #85 acceptance/merge and main reconciliation remain required. Final report and ROADMAP.md closeout occur only after evidence is collected.
