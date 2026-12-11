# MP-01.1 — Natural Valley Formation / first concept-alignment pass

Reference: [approved V3 concept identity and required visual relationships](../../concept-art/01-crossroads/VILLAGE_MASTERPLAN_V3.md). Reviewed the actual approved map: a low inhabited strip, western creek corridor, wooded ridge along the eastern edge, connected western wooded hills. The village should sit in a single carved valley, not between isolated rounded mounds.

## Implementation
- Add continuous asymmetrical longitudinal valley slopes to the shared terrain profile, layered with the earlier local and background spurs. Crests curve organically along Z; eastern flank is higher, western foot remains beyond the carved creek, and both fade at the far ends.
- The existing central profile and the outer physical mesh sample the same valley component. Outer height subtracts the rim contribution before adding the actual outer one, preventing a shelf caused by projecting rim height outward. Existing seam knots and mesh resolutions remain unchanged.
- Protect the road, mission buildings, all 12 homes, Blue Sill and creek bed by zeroing the new component in the inhabited corridor. The previously authored creek shape and bridge remain unmodified for MP-01.2.
- Extend focused masterplan smoke checks with corridor/creek exclusions, connected ridge heights, bounded seam gradients and home/police anchors. Existing collision/terrain grid checks remain.

## Concept-alignment acceptance
| Concept requirement | Status |
| --- | --- |
| Connected western and eastern wooded ridge landforms | Authored shared terrain shape; rendered acceptance open |
| Broad lower settled valley floor | Existing central geometry protected; actual sections and visual review pending |
| Western creek and two crossings | Earlier creek candidate only; second crossing planned MP-02 |
| Natural irregular parcels and road branches | Planned; no new parcel or road placement here |
| Relative relief approximately 42 m in approved visual | Design target only; survey output pending |

Run `res://tests/smoke_crossroads_masterplan.gd` and `res://tools/survey_crossroads_masterplan.gd` with the project engine. Review aerial views, east-west sections at the bridge/green/police station and player-eye-height silhouettes. No Godot execution or screenshots were available for this pass. No 1:1 match or phase acceptance claimed. Keep MP-01.1 open until owner visual approval.

## Second alignment pass — continuous ridge anatomy

The [approved V3 artwork](../../concept-art/01-crossroads/crossroads-village-masterplan-v3.png) is now tracked on main and incorporated into the development tree by its existing blob SHA. Wandering slope toes, stronger north/south lobes, broad saddles and shallow oblique hollows replace uniform shoulders. The ridge falls continuously on its outer face. Existing inhabited strip and creek remain excluded from this change. Extended ridge and gradient checks are authored. The survey exporter adds a north-up physical-height PNG with 5 m contours, hillshade and approximate road/creek overlays. Neither Godot tests nor exporter have been executed. Keep MP-01.1 open for review; no further phase or merge authorized.
