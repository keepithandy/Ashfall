# MP-01.3 — Residential terraces and foundation transitions

Reference: [approved V3 masterplan](../../concept-art/01-crossroads/crossroads-village-masterplan-v3.png). The existing map's straight alternating homes are not the final target: V3 shows settled yards fitted to terrain and irregular garden terraces, enclosed by wooded slopes. Begin with actual existing lots, not new buildings or unapproved relocations. Blue Sill's existing hillside bench and access paths remain unchanged.

## First pilot batch
| Existing residence | Grade direction relative to pad | Scope |
| --- | --- | --- |
| SouthWhiteYard | Low rear garden | Feathered earth bench beside rear passage |
| WornWhiteHouse | Low rear garden | Gentle drainage pitch |
| BluePorchNorth | Slightly elevated garden | Shallow cut/fill |
| OchreCollapsedFence | Low rear garden | Uneven rear edge and soft shoulder |
| LastGreenCottage | Low rear garden | Working garden grade |
| NorthernWhiteResidence | Slightly elevated garden | Northern hamlet pilot |

The existing floor and foundation datums are not moved. A bounded grade adjustment (no more than 0.85 m cut or 0.65 m fill before feathering) is applied only in a rear garden mask inside the existing plot. It respects actual rotated foundation extents, a multi-metre apron, front approach, rear passage and fence edges. All visual and collision height consumers still sample the same 2 m terrain. No new walls, stairs or house models are added; use measured grade to decide where masonry retaining walls are necessary in the next pass, rather than placing them arbitrarily. Existing roads, creek and civic locations are unchanged.

## Review / acceptance
- Compare `height_at` with MP-01.3 enabled/disabled to detect any unintended height changes at protected anchors and verify every pilot has a real terrain adjustment. Existing masterplan ray tests now include each pilot garden.
- Survey exporter writes `residential_terraces.csv` with actual interpolated height and analytic before/after/delta/mask for each pilot. Inspect slopes and decide which yards need retaining faces or drainage.
- Walk each front entrance, rear gate and garden. Inspect house walls, thresholds, fencing, planted objects and possible floating fixtures with actual engine images. Review the six sites together against V3 before expanding to the other properties.
- No engine execution, actual screenshots, or traversal verification in this session. MP-01.1/01.2 remain pending visual acceptance. MP-01.3 remains an open candidate on PR #63; main stays untouched. Additional properties and district relocations are deferred to the approved later phases.
