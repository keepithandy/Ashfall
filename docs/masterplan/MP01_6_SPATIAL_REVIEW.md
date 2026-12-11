# MP-01.6 — Spatial comparison and acceptance preparation

Source reviewed at `85e3e962f2f37d8e1f3c7227f936cefc4cd100da` on PR #67. Approved visual relationships are recorded in [masterplan reference](../../concept-art/01-crossroads/VILLAGE_MASTERPLAN_V3.md); actual PNG visual comparison and engine captures are still required. This is not an approval or completed terrain survey.

## Source reconciliation

The historical baseline is preserved. [Current source registry](spatial_review_candidate.json) refreshes route knots and horizontal lengths directly from the profile and checks all twelve home center coordinates against it. Civic coordinates remain inherited from the historical registry pending independent reconciliation. District membership uses provisional polygon center tests only.

| Provisional district | Existing centers | Target total | Additional centers |
|---|---:|---:|---:|
| north_hamlet | 3 | 8–10 | 5–7 |
| village_centre | 7 | 8–10 | 1–3 |
| south_entrance | 2 | 5–6 | 3–4 |
| western_agriculture | 0 | 3–4 | 3–4 |
| eastern_orchard | 0 | 4–6 | 4–6 |

Unassigned/overlapping centers: none in this source-only polygon test. No new lots, relocations or parcel boundaries are accepted.

## Comparison gaps

- Existing paved spine: 1462.4 m horizontal plan length across the wider world; village-only walked length and grade still require measurement.
- Back tracks still form broadly loop-like connections, so MP-03 must design purposeful branches and verify new connections before removing any existing return route.
- Existing orchard rectangle spans X 65–85 m, Z -94 to -50 m (north of village center); the approved orchard relationship is southeastern. Preserve the pilot until a suitable site and all access dependencies are reconciled.
- Western Creek currently fades before Z ±208 m, with one candidate bridge at Z -20 m and short trails. MP-02 must extend the channel and bank trails, then establish a practical second crossing after grade review.
- Existing 12 homes remain concentrated near the spine; district allocation is indicative rather than final.
- Relative relief, grade, walkability, frame time and actual visual similarity are not established by source geometry.

## Evidence workflow

Run the existing masterplan survey, road survey and masterplan terrain smoke script on the exact candidate commit. New output spatial_evidence.json records height range, profile route lengths, home and station heights, and creek center depth statistics. New creek_longitudinal.csv records water and physical bed elevations every 2 m. Extended ray tests sample the actual terrain colliders along road and verge cross sections. Collect orthographic and first-person captures from the actual game (north hamlet, center, station, creek, fields and hillside). Compare them to the approved PNG and retain both source revision and observations. Survey output alone is not evidence of traversal.

## Hold point

MP-01.6 acceptance remains open: Godot runtime, real terrain ray results, captures and owner visual acceptance absent. MP-02 design may proceed as a candidate only, with no claim that this gate passed. No police station, gameplay, terrain or scene geometry was changed in this evidence pass.
