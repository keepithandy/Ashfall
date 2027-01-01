![Ashfall · Verbove / Вербове. A survey map of the playable village.](docs/verbove-roadmap/cover.svg)

# Verbove master roadmap

**Ashfall · Northline Game Development** &nbsp; / &nbsp; Windows PC · Godot 4.7.2 · Solo first &nbsp; / &nbsp; 1 January 2027

[**Current work**](#field-card) &nbsp;·&nbsp; [Indoor Occlusion](#indoor-occlusion) · [Weather](#clouds-before-rain) · [History](#what-changed) &nbsp;·&nbsp; [Village atlas](#village-atlas) &nbsp;·&nbsp; [Research](#research-notes) &nbsp;·&nbsp; [18 phases](#phase-index) &nbsp;·&nbsp; [Next sprint](#next-sprint) &nbsp;·&nbsp; [Release checks](#test-bench) &nbsp;·&nbsp; [Data](#data-library)

## Field card

**Keep all 60 homes in place for the first comparison.** At Mill Street, nearly the entire gap between two yards is open. On School Lane, two roads run through what looks like spare ground. Test a working yard on Mill Street and protect the junction on School Lane.

| Where we are | What the team can do |
|---|---|
| **Current · VER-01 Survey** | Six of ten survey tasks have evidence. Roadside checks and landmark recognition still need field review. Foundation testing remains open in parallel. |
| **Active · Indoor Occlusion** | [Nine interiors measured](#indoor-occlusion). Start with the Mill co-op, station and farm depot. |
| **Active · Atmosphere** | [Watch the sky change first](#clouds-before-rain). Local tests cover god rays, rain, sound and shelter. |
| **Next · VER-01.07** | Check the 40 field entrances against gardens, paths and fences. Start on [Elm Road](#next-sprint). |
| **First repair to review** | Trace the fence through the Dairy counter. Retest the alternate aisle and all three searches before accepting a change. |
| **Decision ahead** | Use the [three-layout comparison](#ver-02-residential-reconstruction) to decide whether any house needs to move. |
| **Release** | No current Windows package, performance target or public release has been accepted here. |

> [!IMPORTANT]
> **One plan, two kinds of evidence.** The VER numbers below organize Verbove development. The older AF numbers preserve Ashfall's game-wide goals. A script can prove a route was traversed. A first-time player must show whether the route can be found.

### Player promise

A player steps off the market green with a light pack. A church roof fixes north. A worn delivery path points toward the Dairy, but the player needs the police desk first. On the way back, a full pack and fading light make the same fork a different decision. The player should remember a household, a route and a risk they want to prepare for next time.

| [![The market shelter and the road at the start of the game](docs/screenshots/verbove/market-bend.webp)](docs/screenshots/verbove/market-bend.webp) | [![St Michael’s church rising over the village](docs/screenshots/verbove/church.webp)](docs/screenshots/verbove/church.webp) |
|---|---|
| **First decision** · Can a new player find reception without coaching? | **First landmark** · Can they recognize the church on the return? |

[Play and edit Verbove](docs/VERBOVE.md) · [Environment references](docs/VERBOVE_REFERENCES.md) · [Development workflow](README.md#local-workflow) · [Crossroads archive](docs/archive/crossroads/README.md)

![Past · The build record](docs/verbove-roadmap/past.svg)

## What changed

| When | Work that survives into this plan | Evidence boundary |
|---|---|---|
| December 2026 · early scope | The two-year sketch set out a solo expedition, a first district, linked operations, testing and release. | The [eight planning windows](#capacity-and-years) retain the order. Dates depend on measured capacity. |
| 29 Dec · integration | [11fb995](https://github.com/keepithandy/Ashfall/commit/11fb9956a2ae6625560bd2f124a460bc54a52e82) brought the playable village and Crossroads test range together. | Choose a location before starting. Load follows that location's save selection. |
| 30 Dec · Northline 01–02 | Crossroads controller, save, signage, prompt and audio work created reusable tests. Crossroads production closed. | The [old field card](https://github.com/keepithandy/Ashfall/blob/94bb09500e005869e00eddd77441176ad55cbf24/ROADMAP.md) records the handoff. Map-specific results stay with that map. |
| 31 Dec · stability | [94bb095](https://github.com/keepithandy/Ashfall/commit/94bb09500e005869e00eddd77441176ad55cbf24) integrated map loading, recovery, cleanup and regression work after the [patrol loot changes](https://github.com/keepithandy/Ashfall/commit/44daaf38a72e5cc7d762b36651b673a2dc1b1346). | Source baseline for the first surveys. Older diagnostic measurements predate some fixes. |
| 31 Dec – 1 Jan · VER-01.01–04 | Registered homes, gates, yard spacing and public sites. | The surveys used `94bb095`. The public inventory matched the later local audit build. |
| 1 Jan · Northline 03–04 | Measured sightlines and roadside space. An independent audit recovered omitted bands and tested collision. | Audit build [6b085d9](https://github.com/keepithandy/Ashfall/commit/6b085d9dc6db4b8fa80089757162bb48c244f07d) adds two standalone house studies. Neither was added to the village. The published tables preserve the observed results. |

### Repository review

The board held **800 records**. Of those, 52 were earlier assignments and 748 were sprint assignments. The 187 roles per sprint include 176 development roles and 11 Studio Notes roles.

| Sprint | Filed | Stopped | What the audit established |
|---|---:|---:|---|
| 01 · Crossroads routes | 187 | 0 | 3,164 source hashes matched. Replaying the candidate yielded 38 passes and three expected rejections. |
| 02 · Crossroads field work | 169 | 18 | 11 development teams filed handoffs. Five retained drafts. Twelve combined checks passed, including two successful returns and one abandonment across four launches. |
| 03 · Verbove landmarks | 187 | 0 | One shared physics survey, 17 parallel recounts and 187 sequential written responses. The assignments used 69 distinct site and viewpoint combinations. |
| 04 · Verbove verges | 187 | 0 | Parallel calculations covered 187 road bands. Templated reports left 14 outer bands unsampled. The audit supplied them separately. |
| **All records, including earlier work** | **782** | **18** | Report totals describe filing activity. They cannot establish independent playtest coverage. |

<details>
<summary><strong>What changed after the audit</strong> · attribution, source links and expedition cost</summary>

- **Versioning.** Northline's viewer pointed at `ccc363e`. Of 3,411 reference occurrences, 249 were unavailable there, including 58 in the stopped draft. Another 125 pointed to changed lines. Record the source revision on each new report. Keep the combined local handoff `746080b` separate from the draft `a1af5cf`.
- **Review quality.** 135 written recommendations repeated the same request for a follow-up. Give each reviewer a named position, a measurable question and a counterexample. Keep the result if another person can repeat the observation.
- **Round trips.** The original Crossroads route survey replenished food and water at the turn. The corrected trial preserved condition on all 49 round trips at both loads. Main Road ended with 90.3% water under the old reset, 80.5% empty and 74.6% carrying 8 kg with a continuous budget. Each trip began fresh with threats disabled. [49 route comparisons](docs/verbove-roadmap/crossroads-control.csv)
- **Test setup.** Setting a new arrival abandoned the active expedition. The corrected fixture places the actor once, then checks active state and pack weight at departure and at the turn. Carry this check into Verbove before comparing travel costs.
- **Game changes.** The audit corrected survey records and test methods. It left game geometry, saves and the original sprint reports intact.

</details>

![Now · The survey](docs/verbove-roadmap/present.svg)

## Village atlas

The creek separates the mill and western farmland from the central streets. Survey letters match the in-game map. The coral lines mark six gaps selected for closer inspection. Two begin at the same corner of K01. The center label identifies the proposed School Lane comparison.

[![Surveyed layout of streets, river, residential yards, priority gaps and the eleven public destinations A through L, skipping I.](docs/verbove-roadmap/atlas.svg)](docs/verbove-roadmap/atlas.svg)

*Central area, north up. The map uses surveyed road paths, property outlines, field polygons, river points and destination coordinates. Open the graphic to zoom. Coordinates below use Godot world X and Z in metres. North is decreasing Z.*

| Village inventory | Survey result | Where to inspect |
|---|---|---|
| Residences | 60 homes on 30 streets, 18 plans, 55 single-level and five two-level homes | [Property register](docs/verbove-roadmap/homes.csv) |
| Interiors | 281 doors, 562 door actions and 393 unique domestic storage locations | [Houses and searches](docs/verbove-roadmap/homes.csv) |
| Boundaries | 360 fence runs over 2,770 m. The controller completed all 120 front-to-rear and return legs. | [180 damaged openings](docs/verbove-roadmap/openings.csv) |
| Civic buildings | 11 destinations, 26 searches in eight public interiors. The separately loaded station explains the difference from the ten village-scene sites. | [Site register](docs/verbove-roadmap/sites.csv) |
| Cultivation | 40 fields and 12 farm outbuildings. Preserve domestic gardens and farm approaches. | [Field entry points](docs/verbove-roadmap/field-entries.csv) |
| Roads and paths | 67 routes, each measured on both sides in three distance bands | [201 road bands](docs/verbove-roadmap/roads.csv) |

**Save continuity depends on stable identifiers.** The earlier catalogue recorded 82 buildings, 725 interaction IDs and 419 storage IDs. The 393 domestic and 26 public storage IDs are disjoint. Preserve the IDs across moves and verify old saves against the resulting scene.

### Research notes

**Verbove is a fictional Ukrainian settlement in 1980.** The design question is how one household used the space between its kitchen door, the street and its neighbors. The answer can change from one side of a road to the other.

| Research | What to test in the game |
|---|---|
| A homestead can include a house, working court, orchard, cultivation and rear access. [Liudmyla Hnes, 2016](https://ena.lpnu.ua/bitstreams/a35929bf-5d27-410f-85a9-2b2856a51ac3/download#page=2) | Walk from a front gate to the pantry, then out to a vegetable bed. Place paths where those trips would wear the soil. |
| In studied experimental settlements, broad streets and compact plots prompted residents to extend their boundaries. [Hnes, 2022, p. 37](https://ena.lpnu.ua/bitstreams/9737a85f-1411-4410-be00-8de62e10d699/download#page=8) | Test an irregular fence extension before moving a house. A historical plot width cannot tell us the correct distance between two game yards. |
| Volyn Polissia farmyards used different arrangements of domestic and agricultural structures. [Hryhorii Koshil, 2015](https://ethnic.history.knu.ua/data/2015/45/articles/17.pdf) | Compare a shared roof, a right-angled work court and a detached shed. Vary them with the household's occupation and resources. |
| Terrain planning benefits from reviewing the whole settlement before detailing individual sites. [Bohemia Interactive terrain workflow](https://reforger.armaplatform.com/news/terrain-tutorial) | Check the road, view and terrain first. Repeat the walk after dressing the yard and after dark. |

Use period sources for construction and household life. Use modern photographs of abandoned places for wear and damage only. Check provenance and rights before importing an asset. [Visual research register](docs/VERBOVE_REFERENCES.md)

### Where a yard can grow

The median nearest neighbor is **52.88 m** away by building center, **42.94 m** by building outline and **36.14 m** by yard boundary. These are different measurements. A stretch of road can look empty while still serving as a crossing.

[![At the same scale Mill Street has 46.56 m of clear ground across the strip, while School Lane has 1.98 m.](docs/verbove-roadmap/comparison.svg)](docs/verbove-roadmap/comparison.svg)

*Dashed outline = shortest yard-to-yard corridor. Gold = longest clear run across its full 12 m width. Both diagrams use the same scale. The 12 m spacing test is separate from the three roadside bands below.*

| Yard pair | Boundary gap | Open run | Proposed field check |
|---|---:|---:|---|
| **M08–M10** | 47.55 m | **46.56 m** | Compare longer gardens with a shared work area. Retain the house positions. |
| K01–V03 | 51.42 m | 41.43 m | Include the tree and rise when walking from K01. |
| K01–V01 | 48.72 m | 40.77 m | Treat both K01 corridors as one decision. Check rear access from the other street. |
| R02–R08 | 35.73 m | 34.74 m | Use the slope to guide the orchard boundary. |
| B08–B10 | 34.28 m | 32.29 m | Test a planted edge that follows the grade. |
| B02–B05 | 50.13 m | 28.79 m | Begin near B05. Keep the existing tree break. |
| V07–V08 · comparison | 34.67 m | **1.98 m** | Preserve the School Lane and Linden Row junction. |

All **1,770** pair distances were checked independently. Of the 60 homes, 34 have their nearest yard at least 30 m away. The detailed pass used 495,825 ground samples on 121 direct and 15 comparison pairs. It tested 25 positions across each 12 m strip at intervals no longer than 0.5 m along it. [136 detailed comparisons](docs/verbove-roadmap/spacing.csv)

| [![Mill Street looking from M08 toward M10 across the grass](docs/verbove-roadmap/mill-street.jpg)](docs/verbove-roadmap/mill-street.jpg) | [![A roadside rail crosses the counter and vats at the Dairy](docs/verbove-roadmap/dairy-aisle.jpg)](docs/verbove-roadmap/dairy-aisle.jpg) |
|---|---|
| **Mill Street · M08 toward M10** — The open slope makes this the first land-use inspection. | **Dairy · south aisle** — A detour exists behind the vats. The rail still needs review. |

### Roadside land

[![Six inner roadside bands, comparing the original estimate with placement rules and then collision checks. Quarry Road falls from 538.29 m to 51.68 m.](docs/verbove-roadmap/verges.svg)](docs/verbove-roadmap/verges.svg)

**Read from left to right.** Original means the survey found no mapped use. Rules removes points outside world limits or inside protected margins, approaches and parcels. Collision additionally removes points where a player-sized shape overlaps a non-terrain object. Each figure reports the longest uninterrupted full-width run on one side after that step. The winning stretch can change sides.

| Coverage | Points sampled | Unclassified | Excluded by rules | Further object overlaps | Still candidates |
|---|---:|---:|---:|---:|---:|
| 187 original bands | 3,159,656 | 2,133,299 | 62,974 | 13,854 | 2,056,471 |
| 14 recovered bands | 215,800 | 139,865 | 5,899 | 752 | 133,214 |
| **201 bands** | **3,375,456** | **2,273,164** | **68,873** | **14,606** | **2,189,685** |

All original classifications reproduced. The additional checks shortened the longest candidate in **181 of 187** original bands and **13 of 14** recovered bands. A single post can interrupt a full-width strip while leaving a walkable bypass. These results help choose inspection sites. They cannot establish how much land is buildable.

<details>
<summary><strong>Sampling method and remaining uncertainty</strong></summary>

1. Step along each road segment at intervals of at most 0.5 m. Test both sides at 0.5 m across the bands 1–7, 7–15 and 15–25 m beyond the road edge. The first metre is outside the study.
2. Exclude mapped roads, access, a 15 m creek buffer, 2 m gate corridors, yards, fields and civic reserves. A point with no match starts as unclassified.
3. Check the [street rules](scripts/terrain/verbove_streets.gd), [farmsteads](scripts/terrain/verbove_farmsteads.gd), [crop access](scripts/terrain/verbove_cropland.gd) and [player limits](scripts/levels/exploration_player.gd). Rule columns can overlap. Use `flagged` for their union.
4. Test remaining points with a layer-1 capsule of radius 0.32 m and height 1.78 m, centered 1.02 m above the surface. The first object contacts included 12,271 vegetation points, 1,281 everyday-world points, 892 field-building points, 161 house points and one river point.
5. Inspect bends and grade changes. The offset paths exceeded 1 m between neighboring sample rows somewhere in 132 final runs. Resample those corners and walk both edges before proposing a site. Sample counts are correlated and do not convert directly to area.

The recovered 15–25 m bands are Salt Track, School Lane, Smithy Cut, Station Yard, Thresher Lane, Threshers Path, Threshing Track, Upper Well, Wagon Road, Wash Lane, Weir Path, Well Path, Willow Bank and Willow Street. The [register](docs/verbove-roadmap/roads.csv) identifies them as **Audit supplement**.

</details>

### Sightlines and landmarks

[![Standing upper and front probe clearance at six landmarks. The tower has 26.2% clear front rays and 70.6% clear upper rays.](docs/verbove-roadmap/sight.svg)](docs/verbove-roadmap/sight.svg)

The survey used 10,944 positions along streets, approaches and prior walks. Some paths overlap, giving 10,811 distinct horizontal positions at millimetre precision. For each eligible site, two heights and two targets produced four rays. The church and tower use a 500 m range. Other sites use 280 m. Each percentage uses that site's in-range sample count.

| What the first hit means | Rays | Interpretation |
|---|---:|---|
| Another collider | 65,803 | Something blocks that particular line. Other parts of the landmark may show. |
| The target site's collider | 30,911 | The ray reached part of the site's collision geometry. |
| Nothing hit | 68,734 | The line was unobstructed. The endpoint may be empty air. |
| **Replay total** | **165,448** | All results reproduced. **278 of 326** clear standing front rays on the dedicated approaches hit nothing. |

**A useful counterexample.** Stand inside the market at X 109.00, Z 22.48. The upper church ray is clear while the player looks at the ceiling. Hiding the church and bringing it back changes no stable pixels there. At the bus shelter on Chumak Way, both market rays are blocked, but part of the market appears beside the shelter. Use both cases when changing occlusion.

<details>
<summary>How to repeat the visual check</summary>

Use the [camera register](docs/verbove-roadmap/cameras.csv) and [ray counts](docs/verbove-roadmap/landmarks.csv). Aim at the front target 1.5 m up and the upper target at 85% of recorded site height. The eye heights are 1.66 m and 1.03 m. Flag the 61 samples beyond player limits and two possible standing overlaps before using them as spawn points.

The audit captured 69 assigned site-position pairs at both heights, 11 approaches and 18 distance comparisons. For each of 167 views, hold the camera at 14:00, 78° field of view and 1152 × 648. Compare the visible site, hidden site and restored site against a second normal frame. Count reversible RGB changes of at least 16 levels where control variation stays within four levels. `core_px` covers the central 500 × 380 pixels. Shadows and child props can contribute. This test cannot tell whether a player recognizes the place.

</details>

### What needs repair

| Priority | Location | Verification before accepting a repair |
|---|---|---|
| **First** | Dairy L · `Verge15` | The fence stops the player 2.171 m before the wall on the tested line. Move only the offending segment in a trial copy. Walk the aisle and the bypass, test the opposite wall, search all three targets and check the exterior. |
| **Second** | Farm depot E · `Verge11` and `Verge12` | Wall contact changes by 0.021 m with the rail excluded. Check the silhouette, both bays, both searches and the crossing to H. |
| **Review intent** | 12 damaged fence bays | Of 180 bays, 170 could be crossed in each direction in separate trials. Only 168 allowed an immediate return. Nine were exit-only, one entry-only, and two at V06 failed the immediate turn. Record whether one-way use is deliberate. |

[Three conflicts and an opposite-wall control](docs/verbove-roadmap/conflicts.csv) · [All damaged openings](docs/verbove-roadmap/openings.csv)

### Next sprint

**Proposed · VER-01.07 Field boundaries and domestic garden exclusions** · Run the [Indoor Occlusion](#indoor-occlusion) work alongside this survey. Keep their test results separate.

The first inspection is the **7–15 m band on Elm Road**. Check farm access near X 151.12, Z −434.68 and the field entrance near X 132.53, Z −438.70. The original 273.92 m estimate fell to 135.28 m with reservation checks and 43.78 m with object checks. Record which parts serve existing work before extending a garden.

| Parallel assignment | Deliverable | Check before filing |
|---|---|---|
| World and level design | Annotate [40 field approaches](docs/verbove-roadmap/field-entries.csv), 60 yards and 12 outbuildings with the intended land use and a named route. | Every ID accounted for once. Document shared boundaries and ambiguous uses. |
| Gameplay and QA | Walk entrances at both loads in both directions. Recheck the 12 awkward fence returns. | Record the first contact, pack mass, position and reset count. Preserve an unsuccessful control. |
| Environment and art | Photograph Elm Road, the Mill Street slope and the School Lane junction at player height. | One existing use, route or sightline to protect per image. Include the reverse view. |
| Engineering and technical art | Reproduce occlusion at the market, station and Dairy. Check the region around Linden Row, X 0, Z −55.7, as a possible streaming boundary. | Pair capture positions and quality settings. A predicted hitch stays a hypothesis until measured. |
| Production and Studio Notes | Reconcile field IDs, house IDs, disputed strips and every source revision. | Report missing work, duplicated observations and actual simultaneous test runs separately. |

**Exit decision.** Record each contested boundary as preserve, adjust or inspect again. For a proposed change, include its affected field, household, access route, sightline, rollback and before/after test. Keep the survey open where the nearest household and the field owner disagree.

[↑ Field card](#field-card) · [Evidence downloads](#data-library)

## Indoor Occlusion

**Active · VER-15 and VER-10** · IO-01 measured on [94bb095](https://github.com/keepithandy/Ashfall/commit/94bb09500e005869e00eddd77441176ad55cbf24). Start the pilot in the Mill co-op. The doorway frames a second building through two windows. That view needs to survive any attempt to skip drawing the village outside.

| [![Mill co-op counter with a clear view through both windows](docs/verbove-roadmap/mill-inside.jpg)](docs/verbove-roadmap/mill-inside.jpg) | [![Station desk and the view through the end and side windows](docs/verbove-roadmap/station-inside.jpg)](docs/verbove-roadmap/station-inside.jpg) |
|---|---|
| **C · Mill co-op** · 4,938 indoor draws | **D · Police station** · 4,808 indoor draws |

**36 camera positions · 864 sampled frames · 0 occluder nodes.** The viewport had occlusion culling off in every observation. The figures below count draw calls from each standing camera. The two views face different geometry. Only a toggle at the **same** camera can measure savings.

| Site | Approach | Inside | What to keep visible |
|---|---:|---:|---|
| C · Mill co-op | 1,563 | 4,938 | Both windows, neighboring façade and counter searches |
| D · Police station | 5,790 | 4,808 | Desk, rear exit and side windows |
| E · Farm depot | 4,470 | 4,558 | Open bays and route to H |
| F · Repair shop | 1,499 | 1,492 | Workshop apron |
| B · Market | 1,538 | 1,381 | Street through glass, ceiling blocking the church |
| A · Church | 1,419 | 1,160 | Doorway toward the cemetery |
| K · Threshing barn | 872 | 893 | Light gaps and rear silhouette |
| H · Machinery shed | 836 | 759 | Crossing to E |
| L · Dairy | 765 | 711 | Counter, alternate aisle and exit |

**IO-02 · Rendering team.** Compare culling off, culling on with no occluders, then simple opaque interior walls and ceilings at C, D and E. Keep glass, open bays and moving doors out of static occluders. Godot tests object bounds, so a large batch that extends past a wall can still be drawn. Inspect batch bounds before splitting geometry. [Godot 4.7 occlusion guide](https://docs.godotengine.org/en/4.7/tutorials/3d/occlusion_culling.html)

**IO-03 · QA and lighting.** Replay all 36 poses, then walk both ways, stop at the threshold, crouch, climb, turn quickly and open each usable door halfway. Repeat by day, after dark and with a torch. Include broken walls, reflected light, window gaps and a passing patrol. Reject vanishing actors, missing prompts, flicker or blocked exits. Revert the pilot if paired warm runs at 1080p show no repeatable improvement in frame time after CPU cost.

**IO-04 · Audio and gameplay.** Compare an open door, closed door and solid wall with one fixed source. [Listener acoustics](scripts/levels/field_acoustics.gd) samples three paths at distances from 1.1 to 32 m. Check the clear 20 kHz and blocked 1.8 kHz, −12 dB endpoints, plus urgent warnings. Recheck [patrol hearing](scripts/levels/crossroads_threat.gd) and [detection](scripts/levels/crossroads_threat_brain.gd) separately. A hidden mesh must never erase a sound, change collision or grant stealth. Check contact shadows and direct light leaks independently.

<details>
<summary><strong>Repeat IO-01</strong> · Camera data, script and collection settings</summary>

Use a disposable imported Windows checkout of the cited revision and a fresh PowerShell session. Copy the two linked inputs from this roadmap to the same relative paths in that checkout first. Point `GODOT_EXE` to the Godot 4.7.2 executable. Keep the profile and output directories outside the project. These commands use a unique scratch folder.

```powershell
$run = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid().ToString()))
$env:INDOOR_OUT = $run.FullName
$env:APPDATA = $run.FullName
$env:LOCALAPPDATA = $run.FullName
$env:ASHFALL_EPHEMERAL_PROFILE = '1'
$env:ASHFALL_HEADLESS_ACCEPTANCE = '1'
$env:ASHFALL_DISABLE_THREAT = '1'
$env:ASHFALL_AUDIO_NO_PACK = '1'
$env:ASHFALL_LEGACY_RESIDENTIAL_TEST = '0'
$probe = Join-Path $run.FullName 'probe.gd'
Copy-Item docs/verbove-roadmap/indoor-probe.gd.txt $probe
Copy-Item docs/verbove-roadmap/indoor-views.json $run.FullName
& $env:GODOT_EXE --path . --windowed --resolution 1152x648 --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --disable-vsync --max-fps 60 --script $probe -- --verbove
```

The script writes `poses.jsonl` and screenshots. The reference machine used an RTX 4080 SUPER, driver 610.60, Windows, OpenGL Compatibility. The camera was fixed at 14:00 with a 78° field of view. Each of 18 views settled for 12 frames at each eye height, then supplied 24 samples. The 1.03 m camera is a lowered view. Actual crouch movement still needs testing. The other camera sits at 1.66 m. The substation and tower have no matching indoor view.

[Camera manifest](docs/verbove-roadmap/indoor-views.json) · [Measurement script](docs/verbove-roadmap/indoor-probe.gd.txt) · [All 36 rows](docs/verbove-roadmap/indoor.csv)

</details>

### Clouds before rain

**Local development · separate from the measured build.** Watch the village from the market. First the sky changes, then the rain, its sound, gusts and new surface water arrive. Keep the roofline dark until the last drops stop. Leave damp ground to dry gradually.

**God rays** follow the projected sun. Look toward it through branches, turn away and walk behind a wall. Repeat later in the day. The effect should move with the sun and disappear when the sun is hidden. Use **Settings → Graphics → God rays** to skip the extra depth samples. The Fast preset turns them off. The F4 dashboard has a **Daylight & weather → God rays** strength slider. Check that zero, the saved switch and reduced flashes each suppress the effect.

| [![Sun just left of the market trees at ten in the morning](docs/verbove-roadmap/sun-east.jpg)](docs/verbove-roadmap/sun-east.jpg) | [![Afternoon sun above the road west of the church](docs/verbove-roadmap/sun-west.jpg)](docs/verbove-roadmap/sun-west.jpg) |
|---|---|
| **10:00** · Looking toward the morning sun | **14:00** · Turned to follow the afternoon sun |

These clear-sky comparisons use the debug slider at 0.68. The regular village preset starts at 0.36. Both use the sky's solar direction, independent of moonlight, flashlight and lightning. The renderer samples the scene depth along lines to the visible sun. This screen-space method can miss light sources outside the camera view.

| [![Morning view of the market before the front](docs/verbove-roadmap/sun-break.jpg)](docs/verbove-roadmap/sun-break.jpg) | [![The same view after cloud cover and rainfall arrive](docs/verbove-roadmap/storm.jpg)](docs/verbove-roadmap/storm.jpg) |
|---|---|
| **08:30 · Market** · Dry interval before the front | **Same camera** · Full cloud layer, rain, rays off |

In the [six-second preview trial](docs/verbove-roadmap/weather.csv), the sky reached 99% of its storm blend by the 3.1 s sample. Rain, wetting, gusts and the lane audio loop were still off. At 3.6 s the sky was fully covered and all four had begun. Cover measures the shader blend. Pixel coverage will vary with the camera. The local test suite passed 53 checks. An additional half-hour simulation exercised 16 automatic changes. The audio test checked playback state using a dummy driver. Listening on headphones is still open.

| Transition | First visible change | Next check |
|---|---|---|
| Clear → rain | Cloud cover moves to 0.69 over the first 55% of the transition | No new rain, wetting or gusts for the initial 13.2 s of the 24 s automatic change |
| Rain → storm | The overcast thickens into a dark, continuous cloud layer | Intensify only after full coverage. No solar disc, directional glow, lens streaks or god rays. Lightning waits for the heavier rain. |
| Storm → clear | The deck lightens but stays overhead | Rain stops before blue sky returns. A delayed thunderclap may still arrive. |
| Doorway → indoors | The roof blocks sunbeams and falling drops | Compare rain heard from the lane, roof and eaves. Test reduced motion and reduced flashes. |

[↑ Field card](#field-card) · [Performance checks](#test-bench)

![Next · Reconstruction and the path to release](docs/verbove-roadmap/future.svg)

## Phase index

**Read across the rows to follow the work.** The first two phases overlap. Performance and player testing accompany each build. A proposed phase becomes scheduled only when its owner, dependencies and test build are recorded.

| Thread | Start | Develop | Prove |
|---|---|---|---|
| Baseline | [00 Foundation](#ver-00-foundation) | [01 Survey](#ver-01-survey) | [02 Residential reconstruction](#ver-02-residential-reconstruction) |
| Land | [03 Homesteads](#ver-03-homesteads) | [04 Infrastructure](#ver-04-infrastructure) | [05 Cultivation](#ver-05-cultivation) |
| Village | [06 Nature](#ver-06-nature) | [07 Habitation](#ver-07-habitation) | [08 Civic life](#ver-08-civic-life) |
| Experience | [09 Abandonment](#ver-09-abandonment) | [10 Atmosphere and horror](#ver-10-atmosphere-and-horror) | [11 Survival and scavenging](#ver-11-survival-and-scavenging) |
| Expedition | [12 Hostility and encounters](#ver-12-hostility-and-encounters) | [13 Player embodiment](#ver-13-player-embodiment) | [14 Operations and progression](#ver-14-operations-and-progression) |
| Delivery | [15 Performance](#ver-15-performance-and-optimization) | [16 Integrated playtest](#ver-16-integrated-playtest) | [17 Release](#ver-17-release) |

### VER-00 Foundation

**Open · Engineering and QA.** The original diagnostics below span multiple builds. Re-run the affected tests on one revision before promoting it.

| Task | Evidence already collected | Remaining decision |
|---|---|---|
| 00.01 · Revision | [Stability fixes](https://github.com/keepithandy/Ashfall/commit/94bb09500e005869e00eddd77441176ad55cbf24) and [standalone houses](https://github.com/keepithandy/Ashfall/commit/6b085d9dc6db4b8fa80089757162bb48c244f07d) are separate changes. | Pin executable, content and save format together. |
| 00.02 · DEBUG-01 through DEBUG-07 | 84 earlier automated cases and 472 checks across 20 launches in four namespaces. | Repeat after the identical-slot fix. Reopen unexpected errors. |
| 00.03 · Progression | 1,056 save checks over 100 launches. Item exercise covered 118 items and 20,480 operations. | Compare active map, carried pack, storage and consequences after restart. |
| 00.04 · Identity | 82 buildings, 419 search IDs and 725 interactions in the baseline inventory. | Diff IDs and include a migration test for any change. |
| 00.05 · Windows | [Short rendered walks](docs/verbove-roadmap/frame-times.csv) provide a diagnostic baseline. | Run the full 1080p route matrix. |
| 00.06 · Light | 15 views × daylight, twilight, darkness and torch = 60 frames. | Repeat after sky, geometry or lighting edits. |
| 00.07 · Recovery | Disposable profiles and 76 restoration checks across 12 files. | Demonstrate interrupted, rejected and restored saves with a fresh profile. |
| 00.08 · Package | Two older builds matched on 1,562 entries. | Rebuild the candidate twice, compare manifests and run it outside the checkout. |

### VER-01 Survey

**Active · World design and research.** For each gap, choose a residential extension, agricultural plot, domestic work area, public space, access route, natural landscape, intentional exposure or potential building site. Record the existing function and what would be lost.

| Task | Status | Evidence or next deliverable |
|---|---|---|
| 01.01 · Properties | Measured | [60 household records](docs/verbove-roadmap/homes.csv) |
| 01.02 · Boundaries | Measured, review open | [180 damaged bays](docs/verbove-roadmap/openings.csv) and 12 awkward returns |
| 01.03 · Spacing | Measured | [Neighbor comparisons](docs/verbove-roadmap/spacing.csv) with 6 m and 12 m corridor checks |
| 01.04 · Public sites | Measured, repair open | [11 destinations](docs/verbove-roadmap/sites.csv) and [collision controls](docs/verbove-roadmap/conflicts.csv) |
| 01.05 · Landmarks | Sampled | [Ray and image evidence](#sightlines-and-landmarks). Test unaided recognition. |
| 01.06 · Roadside space | Recounted | [201 bands](docs/verbove-roadmap/roads.csv). Walk the plausible sections. |
| 01.07 · Fields | Next | [Resolve boundaries](#next-sprint) and garden exclusions at every field entrance. |
| 01.08 · Drainage | Planned | Trace slopes, ditches and floodplains. Mark low points at crossings, then compare with wet ground in a storm. |
| 01.09 · Escape | Planned | Overlay patrols and fallback routes. Walk with both loads after dark. Protect retreats before adding cover. |
| 01.10 · District plans | Planned | Publish annotated boundaries, reservations, exceptions, order and cost for every district. |

### VER-02 Residential reconstruction

**Proposed · Level design.** Keep a copy of the existing district at every step. Start only after the survey explains the gaps affected by each option.

- **02.01** Assign density by place. Compare a compact center, linked residential streets, irregular older lots, orchard properties, broad farmsteads and deliberately isolated homes.
- **02.02** Extend fences toward a use. Connect the gate, shed, garden and kitchen without blocking rear access.
- **02.03** Move a house only if a remaining problem survives the yard treatment. Record slope, address, save IDs, search positions, route cost and how to undo the move.
- **02.04** Pilot School Lane and Linden Row around **V05** Feast of the Bell, **V06** Mulberry Chalk, **V07** A Blackboard in the Hall, **V08** White Lilacs and **B01** The Missing Rake. Preserve the junction.
- **02.05** Review one district at a time. Follow the pilot with market and Dairy, Station Yard, Mill, Orchard and East Yards, Riverbank, Quarry and Ridge, then the southern farms.

| Comparison | What changes | What the observer records |
|---|---|---|
| A · Existing | Nothing | Which house and gate the player remembers and how they return |
| B · Working yards | Fences, paths, gardens and useful secondary buildings | Wrong turns, obstructions, time, domestic purpose and cost per frame |
| C · Selective moves | B plus the minimum justified house relocations | What improved beyond B, what broke and whether the player noticed |

Run A–B–C, B–C–A and C–A–B with at least three first-time players, one order per person. Hold arrival, hour, cloud state, light, settings, objectives and pack constant. Record the first run separately to expose learning. Keep A if the alternatives add no clear value. A tiny sample guides the next trial and cannot establish a population preference.

### VER-03 Homesteads

**After a layout wins · Architecture and props.** Build one household from gate to back plot. Use its work to decide which modules belong there.

| Package | Numbered work |
|---|---|
| Layout | **03.01** Modular outbuildings · **03.02** fences and gates · **03.03** summer kitchens and covered work |
| Stores | **03.04** wood and fuel · **03.05** root cellars · **03.06** small livestock shelters |
| Services | **03.07** wells, pumps and barrels · **03.08** sanitation · **03.09** workshop and repair space |
| Human traces | **03.10** worn paths and work surfaces · **03.11** household possessions · **03.12** decay variants |

Walk the full loop with a loaded pack. Verify steps, headroom, gate swings, prompts, shelter, night silhouettes and a clean retreat. Approve the kit after a second household can use it without looking like a duplicate.

### VER-04 Infrastructure

**After access reservations · Environment and technical art.** Complete a connected street before scaling out.

| Package | Numbered work |
|---|---|
| Travel | **04.01** road hierarchy and joins · **04.02** drives and thresholds · **04.03** ditches and culverts |
| Services | **04.04** power lines and transformers · **04.05** telephone network · **04.06** water supply |
| Public routes | **04.07** bus stops and notices · **04.08** period Ukrainian signage · **04.09** bridge and pedestrian crossings |
| Work and transport | **04.10** maintenance storage · **04.11** retired farm machinery · **04.12** vehicle era and placement review |

Trace each utility to a destination. Walk across each ditch, bridge landing and driveway. Check text with a Ukrainian reader, keep doorways clear and repeat the walk in rain.

### VER-05 Cultivation

**After drainage and parcel review · Environment.** Choose season, crop, labor and last maintenance date. Separate kitchen plots, orchards, machinery routes and collective fields. Follow one harvested crop to storage. Verify rows follow drainage and that machinery can reach the field without crossing a fence.

### VER-06 Nature

**After land use · Foliage and performance.** Map wet banks, field margins, shelterbelts and regrowth around abandoned yards. Keep cuts beside worked gates. Recheck landmark silhouettes in wind, nighttime flashlight readability, density changes with distance and the cost of each planted strip.

### VER-07 Habitation

**After the kit · Narrative and props.** Give each household an occupation, task and interruption. Start with the hand mill at M03, white lilacs at V08 and a birthday in the garden at R03. Have a new player describe the household and find it again without an objective marker.

### VER-08 Civic life

**After public repairs · Level design and gameplay.** Connect the bus stop, market, church and cemetery, then the Mill, repair shop, farm buildings, Dairy and station. Preserve both station approaches, tower climb, utility perimeter and the crossing between depot and shed. Repeat the [11 site loops](docs/verbove-roadmap/sites.csv) with every intended search and exit available.

### VER-09 Abandonment

**Before broad decay passes · Narrative and art.** Decide what happened, when people left, what they could carry and who expected to return. Compare two households and one civic site. Keep competing explanations labeled as proposals until the story owner chooses one. Check clues for contradictions and remove damage that obscures useful doors.

### VER-10 Atmosphere and horror

**Active prototype · Lighting and audio.** Rewalk the market, church, exposed field, station and river in clear weather, incoming rain, storm and recovery. Use [cloud timing](#clouds-before-rain) and [indoor checks](#indoor-occlusion) at each threshold. Log when a player hears danger, locates it, commits to a route and finds relief. Repeat with reduced effects, muted audio and captions.

### VER-11 Survival and scavenging

**After household and civic identities · Systems design.** Compare a quick safe trip with a longer search for a scarce item. Start from identical supplies. Record every consumed, discarded, lost and banked item.

| Question | Numbered work |
|---|---|
| What belongs here? | **11.01** district distribution · **11.02** household loot profiles · **11.03** agricultural food |
| What makes a detour worthwhile? | **11.04** water and treatment · **11.05** outdoor cooking · **11.06** tool-assisted scavenging |
| What survives a return? | **11.07** equipment wear · **11.08** scarcity and prices · **11.09** persistent depletion · **11.10** shelter, exposure and temperature feasibility |

Treat each new mechanic as a design question. Check the trip remains recoverable after the player spends a critical resource.

### VER-12 Hostility and encounters

**After patrol mapping · AI and QA.** Test open ground, vegetation, thin fencing, masonry and a moving door. Record sight, sound, physical cover and the escape route independently. Check an unarmed retreat, the search of a fallen patrol, an interrupted pickup and a second visit. Verify search contents and avoid duplicate rewards.

### VER-13 Player embodiment

**Alongside traversal · Animation and controls.** Check hands, pack, flashlight and tools at a gate, counter, narrow stair, ladder and low opening. Compare standing, crouching and loaded movement with keyboard and controller. Watch clipping, horizon stability, prompt ownership and reduced motion.

### VER-14 Operations and progression

**After the first readable route · Mission and persistence teams.** Complete a market-to-station objective, return, restart and launch a second operation shaped by the first. Test success, abandonment, death and interrupted saves. Require one settlement per attempt and a valid recovery path. Compare the ledger with the actual pack and station stores.

### VER-15 Performance and optimization

**Continuous · Rendering and QA.** Retain the same routes, camera poses and time of day before and after each change. Start with [Indoor Occlusion](#indoor-occlusion). Then isolate vegetation, geometry batches, lights, post-processing, wet surfaces and weather. Keep a change only after paired traces and visual review. [Measurement protocol](#test-bench)

### VER-16 Integrated playtest

**Before release · Independent QA.** Put an unfamiliar player in the packaged village. Record the first wrong turn without helping. Ask them to find the station, return to a remembered house, explain a risk and resume after restart. Repeat under load and at night. Resolve blockers and retest their original reproduction steps.

### VER-17 Release

**After acceptance · Production.** Freeze the tested revision. Review licenses, credits, save migration, accessibility, known issues, package hashes and rollback. Install on a clean second machine and recover an older profile before promotion. Publish only the approved package. Keep support, hotfix ownership and save recovery available after launch.

[↑ Phase index](#phase-index) · [Shared production work](#shared-work) · [Data](#data-library)

![Delivery · People, production and checks](docs/verbove-roadmap/production.svg)

## Shared work

**The root roadmap sets the order.** The [village guide](docs/VERBOVE.md) describes what to play. The [reference register](docs/VERBOVE_REFERENCES.md) records visual sources. Use the specialist plans for implementation details and report changes back here.

| Workstream | Sequence retained from the source plan | Evidence to bring back |
|---|---|---|
| [Interface](docs/ASHFALL_UI_QUALITY_ROADMAP.md) | Q01 theme → Q02 field HUD → Q03 inventory and storage → Q04 trade and recovery → Q05 menus → Q06 icons → Q07 access and cost → Q08 sign-off | Captures at 720p, 1080p, 1440p, ultrawide and small windows. Include keyboard focus, scale, reduced effects, busy inventory and failed transactions. |
| [Performance](docs/performance/PERFORMANCE_MASTER_PLAN.md) | P01 baseline → P02 isolate → P03 fix and compare → P04 stability → P05 budgets → P06 integrated candidate | Keep P01 open on Verbove until the route matrix is repeatable. Attach raw frames, matched views and changes in memory. |
| [Art production](docs/performance/ASSET_PRODUCTION_STANDARD.md) | Inventory existing meshes and material rights → test scale, collision and distance variants → place in context → measure | One approved example and its cost before repeating a kit across districts. |
| [Decorative backlog](docs/ASHFALL_DECORATIVE_WORLD_PROP_BACKLOG.md) | Review the 16 proposals below at their actual locations. | Record reuse, adaptation, rejection or new work. A proposal alone creates no asset order. |

<details>
<summary><strong>Prop register</strong> · Four placement reviews</summary>

| Place | Candidates | First check |
|---|---|---|
| Road | Guardrail, shelter, tires, leaning utility pole | Reuse the bus shelter. Keep the departure view and crossing clear. |
| Home | Mailbox, chair, pots, laundry line | Connect the object to the owner and the work path. Check period fit. |
| Industrial | Duct, cable tray, metal offcuts, broken factory window | Confirm an appropriate structure exists. Check light leaks and usable cover. |
| Outskirts | Picnic table, footbridge, memorial, drainage culvert | Confirm drainage, destination and local context before occupying open ground. |

</details>

### Capacity and years

The original two-year proposal supplied eight planning windows. These are relative quarters. Fit them to demonstrated production rates before announcing dates. Track person-days per accepted household, time spent on revisions, defects reopened, playtest results and the number of operations still to build.

| Window | Original goal | Verbove checkpoint |
|---|---|---|
| Y1 · Q1 | District and vision | Confirm the setting, village footprint and first route. |
| Y1 · Q2 | Foundation and first loop | Repeat startup, extraction, safe return and reload. |
| Y1 · Q3 | Playable slice and horror | One polished residential street, indoor sequence and understandable threat. |
| Y1 · Q4 | First district | Approve a complete district and measure the cost of repeating it. |
| Y2 · Q1 | Expansion and narrative | Connect a second operation to a lasting consequence. |
| Y2 · Q2 | Content complete | Finish the approved solo scope, finale and recovery paths. |
| Y2 · Q3 | Alpha and beta | Lock features, then content. Run independent compatibility and accessibility sessions. |
| Y2 · Q4 | Release | Verify packaging, migration, distribution, rollback and support. |

**Northline's proposed sequence** was Survey → Property Lines → Homesteads → First Walk → Mill District → Orchards and River. Keep those themes separate from the [four numbered sprints already audited](#repository-review). Survey finishes with VER-01.10. Property Lines tests VER-02. First Walk links market and station, and the final two themes test whether the district method scales.

### Ashfall program map

The AF numbers preserve the wider game commitments. Treat the old Crossroads results as controls. The [Crossroads archive](docs/archive/crossroads/README.md) keeps its original project history.

<details>
<summary><strong>AF00 through AF12 and AX01–02</strong> · Original phase links and scope</summary>

### AF00 ANCHOR

Verify startup, controls, clean shutdown, Windows packaging and rendered performance on the target build. [Build handoff](docs/production/AF00_WINDOWS_PLAYTEST_HANDOFF.md)

### AF01 EXTRACT

Check that a new player can find their way, understand audio cues, extract and retry without coaching. Adapt the [observer packet](docs/production/AF01_E04_PLAYTEST.md) to the target location.

### AF02 RETURN

Verify inventory, survival, loss and recovery across two expeditions and a restart. [Return accounting](docs/production/AF02_RETURN_R01.md) · [Survival update](docs/ASHFALL_SURVIVAL_UPDATE.md)

### AF03 DREAD

Review threat behavior, atmosphere and player comprehension. The [Windows test packet](docs/production/AF03_DREAD_WINDOWS_ACCEPTANCE.md) records the original checks. Location-specific results apply only to the tested build and map.

### AF04 ROUTES

Archived with the [Crossroads route survey](docs/archive/crossroads/README.md#routes-and-homes).

### AF05 HOMES

Archived with the [Crossroads residential pilots](docs/archive/crossroads/README.md#routes-and-homes).

### AF06 SLICE

Deliver one polished end-to-end Windows expedition with briefing, traversal, a finished interior, fear, extraction, recovery and a visible consequence after restart. Meet the established performance and usability budgets.

### AF07 CHAIN

Prove two linked operations with distinct choices, meaningful consequences, safe migration and replayable recovery.

### AF08 PRODUCE

Finish the scoped solo campaign using measured asset and operation production rates. Integrate the finale, author remaining content and maintain a costed inventory.

### AF09 ALPHA

Feature lock. A fresh profile can play the full campaign to its ending. Every remaining defect or content gap has an owner.

### AF10 BETA

Content lock. Independent packaged playtests, supported hardware, performance, accessibility, localization, save compatibility and regression fixes.

### AF11 GOLD

Approved release package, rights/credits, hashes, distribution, update rehearsal and rollback/recovery plan. Ship only the tested revision.

### AF12 CARE

Stable patches, save protection, player support and evidence-led investment after launch.

### AX01 BRIAR

Optional area proposal. Requires a separate scope and cost review.

### AX02 LINK

Optional co-op experiment. Requires stable solo persistence, proven demand, separate engineering/QA budget and an explicit owner decision.

</details>

## Deferred work

Keep movement refinements, cooking presentation and food assets visible for review. Additional areas, co-op, new enemies and a renderer switch require separate decisions. Track each idea with its user benefit, cost, dependency and smallest reversible test.

## Test bench

**Reference routes.** Start at the market, identify the church and find the police desk. Walk School Lane at dusk. Cross Willow Bridge and Long Stubble with an empty pack and again with 8 kg. Visit the Mill, Dairy, depot and tower. Return without replenishing at the turn. Preserve the active expedition and record threats, injuries, supplies, time and any reset.

| Route | Day p95 | Twilight p95 | Dark p95 | Worst single frame |
|---|---:|---:|---:|---:|
| Market Passage | 3.714 | 3.963 | 4.598 | **90.956** |
| School Lane | 10.558 | 10.052 | **11.914** | 12.975 |
| Willow Bridge | 9.996 | 10.339 | 11.244 | 13.654 |
| Long Stubble | 3.373 | 3.408 | 4.160 | 4.879 |

**Milliseconds per frame · historical diagnostic.** Each walk lasted about four seconds at 720p with 4× MSAA, uncapped, on an RTX 4080 SUPER in Compatibility mode. The [12 summaries](docs/verbove-roadmap/frame-times.csv) cover 10,418 frames before the later fixes. The 95th percentile is the time at or below which 95% of samples fell, using nearest rank. One twilight frame at the market exceeded 50 ms. Repeat that route cold and warm before assigning a cause.

**Provisional 1080p review targets.** Aim for median and p95 at or below 16.67 ms, p99 at or below 25 ms and no unexplained frame over 50 ms. Investigate a regression over 10% in paired runs. Collect one cold and three warm runs at matched settings, then record capped play separately. Keep CPU, GPU, memory, resource counts and raw frame logs. Confirm the hardware target before making a public performance claim.

<details>
<summary><strong>Source smoke tests</strong> · Run after import on an isolated checkout</summary>

Use a fresh PowerShell session with `GODOT_EXE` set to Godot 4.7.2. Check each exit code and log before continuing. See the [project instructions](README.md) for the broader suite.

```powershell
$env:ASHFALL_EPHEMERAL_PROFILE = '1'
$env:ASHFALL_HEADLESS_ACCEPTANCE = '1'
& $env:GODOT_EXE --headless --path . --script res://tests/smoke_verbove_startup.gd
& $env:GODOT_EXE --headless --fixed-fps 60 --path . --script res://tests/smoke_verbove.gd -- --verbove
& $env:GODOT_EXE --headless --fixed-fps 60 --path . --script res://tests/smoke_verbove_ladder.gd -- --verbove
```

Step through the rendered routes afterward. Headless checks cannot establish the appearance, frame cost or audibility of a scene.

</details>

### Release checklist

- [ ] **QA** records one build hash, machine, settings, save origin, exact route and first failure per report.
- [ ] **Engineering** repeats ten complete extraction and return cycles. Compare resting memory after each, restore a backup and recover from interrupted writes.
- [ ] **World and gameplay** confirm traversable gates, searches, patrol exits and the station route. Repeat the daylight, storm, indoor and night checks with both pack loads.
- [ ] **Research** observes uncoached first runs and a continuous two-hour session. The earlier endurance run stopped at **22 min 53 s**, after 358 legs and 2.98 km. Resume with a fresh full session.
- [ ] **Accessibility** verifies text, controls, motion, flashes, warnings and recovery on the packaged build.
- [ ] **Production** archives two manifests, clean-machine results, approved exceptions, rights, hashes, rollback instructions and the signing decision.

## Data library

All tables open directly on GitHub. Distances are meters. X and Z are game coordinates. Camera heights are relative to the ground. Render counts are per frame. Each dataset has its own unit of observation, so summing row counts would misstate the number of tests.

| Data | Scope and source | How to read it |
|---|---|---|
| [Homes](docs/verbove-roadmap/homes.csv) · [Openings](docs/verbove-roadmap/openings.csv) | VER-01.01–02 · 60 homes, 180 bays | Match the household IDs. Compare each direction with immediate return. |
| [Spacing](docs/verbove-roadmap/spacing.csv) | VER-01.03 · 136 pairs | Gap, usable width, elevation span and midpoint. Inspect the [comparison map](docs/verbove-roadmap/comparison.svg). |
| [Sites](docs/verbove-roadmap/sites.csv) · [Conflicts](docs/verbove-roadmap/conflicts.csv) | VER-01.04 · 11 destinations, four collision rows | Match site letters to the [atlas](docs/verbove-roadmap/atlas.svg). One conflict row is a control. |
| [Landmarks](docs/verbove-roadmap/landmarks.csv) · [Cameras](docs/verbove-roadmap/cameras.csv) | VER-01.05 · 11 summaries, 167 selected views | [Probe chart](docs/verbove-roadmap/sight.svg). Read a clear line, visible pixels and recognition as separate observations. |
| [Road bands](docs/verbove-roadmap/roads.csv) · [Field entries](docs/verbove-roadmap/field-entries.csv) | VER-01.06–07 · 201 bands, 40 approaches | Compare entry coordinates with the nearest road. [Comparison chart](docs/verbove-roadmap/verges.svg) |
| [Indoor measurements](docs/verbove-roadmap/indoor.csv) · [Views](docs/verbove-roadmap/indoor-views.json) · [Script](docs/verbove-roadmap/indoor-probe.gd.txt) | IO-01 · 18 views at two heights | Match front and inside by site, then compare identical poses across builds. |
| [Weather observations](docs/verbove-roadmap/weather.csv) | Local weather build · 11 snapshots | Storm and break labels give approximate seconds since the command. Cover, rain, surface film, gust and shelter are normalized. The rays column records shader strength. |
| [Frame times](docs/verbove-roadmap/frame-times.csv) | VER-00 · 12 historical walks | Compare like-for-like routes, light and settings. |
| [Crossroads controls](docs/verbove-roadmap/crossroads-control.csv) | Northline audit · 49 round trips | Use the uninterrupted budget to design new tests. Keep these results with Crossroads. |

## Technical reference

[Archived December 21 plan](docs/archive/crossroads/2026-12-21.md) · [Crossroads history](docs/archive/crossroads/README.md) · [Game guide](README.md) · [Original root roadmap](https://github.com/keepithandy/Ashfall/blob/94bb09500e005869e00eddd77441176ad55cbf24/ROADMAP.md)

**At each sprint close**, update the field card, dated history and affected phase together. Include the revision, route, conditions, sample size, exceptions and a link to the retained evidence. Preserve the prior baseline with a commit link. Give every open decision an owner and a test that could change the verdict.

[↑ Back to Verbove](#verbove-master-roadmap) &nbsp;·&nbsp; [Next sprint](#next-sprint) &nbsp;·&nbsp; [Indoor Occlusion](#indoor-occlusion) &nbsp;·&nbsp; [All phases](#phase-index)
