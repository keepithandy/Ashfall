> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Ashfall / Crossroads — Village Masterplan V3

**Owner-approved visual direction:** December 10, 2026. **Status:** production planning and initial creek candidate; no claim of completed expansion. **Scope:** Crossroads / Area 01, single-player, Godot 4.7.2 Compatibility, PC first. The approved illustrated masterplan is a visual target, not surveyed terrain, a measured map or an in-engine render.

## 01. Vision and non-negotiables

Crossroads is a small rural village built around a valley road, a watercourse, agricultural parcels and decades of incremental settlement. It should feel inhabited until recently: roads follow contours, yards are cut into slopes, fields have boundaries and working access, and public facilities sit where people actually use them. Preserve grounded rural architecture, living muted vegetation, night horror and readable silhouettes. Avoid identical plots, perfectly mirrored streets, circular forest clumps, ubiquitous debris and uniform grass.

The masterplan shows a north hamlet, village green/community facilities, utility station, workshop, general store, farm depot, orchards, a western creek corridor with two crossings, and the southern police safehouse. Five primary planning districts group these landmarks; the creek is a cross-district landscape corridor. The map labels the watercourse "Brier Creek"; use **Western Creek** as the working name until naming is reconciled with the separate planned **Briar Creek / Area 02**. Do not silently conflate the two areas.

## 02. Baseline and proposed targets

| Measure | Existing repository baseline | Masterplan design target |
| --- | --- | --- |
| Central physical terrain | 360 × 420 m, 2 m spacing | Approximately 750 × 1,000 m of settlement and connected exploration space, sized after route testing |
| Outer countryside | 1,400 × 1,500 m, coarser physical mesh | Retain existing outer terrain initially; re-tile/promote only needed inner districts |
| Residences | 12 established sites | 30 reserved sites; future custom residential assets, no legacy placements |
| Primary districts | Existing dispersed destinations | Five connected identities plus creek corridor |
| Creek crossings | One authored candidate in PR #63, untested | Two physically traversable crossings |
| Relief | Shared height profile, background hills and southern hillside | Asymmetric terraces, stream valley and wooded slopes; illustration suggests 298–340 m absolute elevation, or about 42 m relative relief |
| Main road | Existing north–south route and two back tracks | Curving spine plus local lanes and paths; illustration suggests ~1.4 km paved road, subject to measured route feasibility |
| Exploration | Main road/back tracks | Four meaningful route families: main road, residential lanes, creek and hillside |

Target numbers are planning envelopes, not fixed requirements or promises. Use local engine elevation relative to a documented datum; never raise the whole map merely to match the illustrative absolute labels. Road distance, elevation and property totals must ultimately be derived from actual geometry. No new mission, combat system, multiplayer or Area 02 expansion is required for this roadmap.

## 03. District program

| District | Character | Required connections / landmarks |
| --- | --- | --- |
| South Road entrance | Low roadside bench, practical municipal frontage, scattered mature trees, older homes | Police reception and dispatch, parking, bus stop, road and pedestrian return links |
| Village centre | Historically clustered, mixed-size plots and a recognizable public meeting place | Existing green, hall, general store and repair workshop, small parking/service courts, branching residential lanes |
| North hamlet | Older houses and gardens on irregular terraces, quieter lanes | Utility station remains a clear objective landmark; alternate southern connections and northern road continuation |
| Western agricultural edge | Long narrow fields where slope and water allow, barn/working yard, equipment access | Farm depot, equipment shed, field lanes, second creek crossing and drainage |
| Eastern orchard/hillside | Contour-following orchard rows, grass margins, elevated dwellings and mixed woodland | Eastern local lanes and reserved hillside plots; hillside viewpoints and alternate return paths |
| Western creek corridor (overlay) | Meanders, wet banks, gravel bars, floodplain and trees | Footbridge, second crossing, bank trail, overlooked bends and safe connections to farm/village lanes |

### V3 spatial implementation allocation

| District | Target total residences (including existing) |
| --- | ---: |
| Northern hamlet | 8–10 |
| Village centre | 8–10 |
| Southern entrance | 5–6 |
| Western agricultural edge | 3–4 |
| Eastern hillside | 4–6 |
| **Total** | **28–36** |

Construction order: MP-01.5.2 road cross-sections and drainage; MP-01.5.3 residential and service entrances; MP-01.6 compare actual terrain to approved reference; MP-02 creek and second crossing; MP-03 road network; MP-04 district/property boundaries; MP-05 residential construction; MP-06 vegetation; MP-07 environmental storytelling and horror; MP-08 gameplay integration; MP-09 optimization and playable acceptance. The detailed gates below remain authoritative. Reconcile the existing orchard pilot against the approved southeastern orchard relationship before relocation. The police station remains the starting and recovery location. All residences must have walkable, functional interiors and purposeful street connections; no empty shells.

Preserve all established site names, existing interactive furniture and mission target IDs. New lots must have a believable front door, service/rear access, utilities and relationship to the street. Avoid moving an existing site before its route, collision, interaction and save dependencies are reconciled.

## 04. Dependency-ordered production roadmap

**State legend:** [ ] planned; [~] candidate authored, unverified; [x] acceptance evidence recorded. Every gate records exact commit, commands, environment, actual results and unresolved defects. No phase becomes verified merely by merging. Phase labels MP are masterplan work packages, separate from existing ER and game milestone numbering.

### MP-00 — Baseline and spatial contract (in progress)
Initial candidate: [source-coordinate map, spatial registry and terrain promotion](masterplan/MP00_MP01_INITIAL_DELIVERY.md). Engine survey and acceptance pending.
- [ ] Reconcile main with PR #63 and inventory all current sites, access points, route geometry, terrain grids, field source IDs, fences, services, audio routing and profile dependencies.
- [~] Capture source bounds, horizontal route lengths and site coordinates; engine elevation exporter authored, output pending.
- [~] Source-derived site/route registry and provisional district polygons authored; final parcels and live registry integration pending.
- [ ] Establish locked anchors: safehouse reception and spawn, field board, utility records, existing five destination buildings, twelve residences, Blue Sill walk and all mission source IDs.
- [ ] Produce an orthographic map and terrain cross-sections from the game, with proposed overlay separately identified. Store source coordinates and scale, not an AI-generated picture as a heightmap.
- [ ] Record import/startup/mission baseline and target-PC frame time/memory where the engine is available.
- [ ] Review creek candidate for script/import hazards, shoreline sampling, ramp grades, collision continuity, planting exclusions and route winding.
**Gate:** a reproducible, spatially coherent baseline and a map showing known locations, proposed land use and measurable distances. No production save migration.

### MP-01 — Landform, valley and walkable terrain

Substages: **MP-01.1 natural valley formation (in progress)**; **MP-01.2 creek basin/floodplain (candidate started)**; **MP-01.3 residential terraces (eleven ordinary lots authored through MP-01.3.4 closeout candidate; bespoke Blue Sill retained; runtime acceptance pending)**; MP-01.4 agriculture/orchard slopes (parcel, gateway, boundary, contour, farm service and working landscape candidate through MP-01.4.3; [review record](masterplan/MP01_4_AGRICULTURAL_LANDSCAPE.md)); MP-01.5 road grading and transitions (MP-01.5.1 junction mouth candidate and road survey; MP-01.5.2 bounded northern/central cross-section and verge pilot; MP-01.5.3 existing residential and civic frontage transitions authored; [review record](masterplan/MP01_5_ROAD_GRADING.md)); MP-01.6 actual landscape comparison and approval (source reconciliation and evidence tooling staged; physical review pending; [comparison record](masterplan/MP01_6_SPATIAL_REVIEW.md)). [MP-01.1 initial alignment](masterplan/MP01_1_NATURAL_VALLEY.md). Every stage uses the [approved concept reference](../concept-art/01-crossroads/VILLAGE_MASTERPLAN_V3.md).
- [~] Six additional local ridge forms and western creek grade authored in PR #63.
- [~] Six asymmetric outer valley shoulders authored, preserving existing core; detailed floodplain/terrace/orchard grading pending survey.
- [~] Promote outer terrain intervals toward the 750 × 1,000 m envelope (≤5 m grid), retaining original knots and shared borders; physical acceptance pending.
- [~] MP-01.2 asymmetric creek cuts, pools, submerged gravel shelves, variable flood terraces and bank material transitions authored. [Basin development](masterplan/MP01_2_CREEK_BASIN.md). Physical and visual acceptance pending; broader swales/berms and rock exposures remain open.
- [ ] Establish slope limits with the actual player controller; proposed design aim: main roadway ≤8% sustained, local vehicular tracks ≤12% where possible, steeper short pedestrian grades only after traversal tests. Existing accepted grades remain until reviewed.
- [~] MP-01.3 eleven existing rear-garden terraces use the shared physical terrain with original foundation/door/rear-gate exclusions. [Residential terrace pilot](masterplan/MP01_3_RESIDENTIAL_TERRACES.md). Runtime survey, retaining structures where justified, property fixture clearance and road/access grading pending.
- [ ] Add terrain section/probe tests: seams, ray heights, slope change, no stuck capsule, no unexplained voids, no buried foundations, no floating trees.
**Gate:** continuous traversable terrain and measured grade profile, actual editor and player captures from representative sites.

### MP-02 — Watercourse and drainage
- [~] Seasonal western creek, animated water material, bank planting, two short approach trails and timber footbridge authored in PR #63. MP-02.1 extends the physical channel and stages a continuous east-bank route on PR #67; [review record](masterplan/MP02_WESTERN_CREEK.md). Runtime continuity and trail acceptance pending.
- [~] MP-02.4 tapered headwater and downstream swale candidates and outer-rim imprint correction authored. Monotone water datum retained; actual shoreline continuity and endpoint appearance require survey/render validation.
- [ ] Add shallow riffles, quieter pools, irregular gravel bars, erosion and wet-to-dry bank material transitions; avoid ocean-like waves.
- [~] MP-02.4 lengthens agricultural ramps, measures ordinary-water underside clearance and stages bounded bank-trail grade adjustments. Actual bidirectional controller traversal, flood allowance and structural appearance pending.
- [~] MP-02.2 second agricultural crossing candidate near the farm service reach: concrete deck, timber edge protection, shared graded approaches and existing cart-track link. Site and grade are provisional until survey and traversal; see the [review record](masterplan/MP02_WESTERN_CREEK.md).
- [~] MP-02.3 dry-side farm junction and three provisional creek openings, shared vegetation clearance, decorative bank protection and rooted sedge clusters authored. Physical trail and visual acceptance pending.
- [~] MP-02.3 original synthesized water ambience with spatial attenuation, range-based playback and indoor suppression authored. No change to threat hearing. Actual listening, mix balance and wet-surface classification remain pending.
- [~] MP-02.4 wet soil and shallow-water audio categories use profile depth with optional recording fallback. Existing ground collision remains authoritative; no swimming, drowning, invisible barriers or new survival rules. Bridge/trail traversal and submerged terrain safety still require actual controller tests.
**Gate:** both crossings and creek path are physically walkable, bank mesh and water surface agree, no vegetation in channel or bridge deck, night/day inspection passes.

### MP-03 — Roads, junctions and route network
- [~] Western cart track has added intermediate bends, original waypoints retained in PR #63.
- [ ] Fit the paved north–south spine to contours, retaining safehouse/utility anchors and continuous mission access. Align centerline, asphalt, shoulders, sidewalk, signs, poles, audio and terrain grading.
- [~] MP-03.1–2 adds three staggered district connections, one hillside spur and one western farm headland, with variable-width mouths and two terminal maneuvering pockets, shared route registry, gravel meshes, planting exclusions and sidewalk/drainage transitions. Original back tracks retained until safe replacement is verified. [Road network record](masterplan/MP03_ROAD_NETWORK.md).
- [ ] Validate new east-west connections against actual fences, vehicles, utility poles, collision and player movement. Further branch lanes, turning courts and agricultural access pending.
- [ ] Build accessible transitions between sidewalk, gravel lane, footpath, bridge and yard entrance; add curb cuts, drains and culverts where justified.
- [~] MP-03.3 stages four additional branch streets and two pedestrian links, including western lane to creek bank and northern hamlet to east track. Preliminary 16-lot frontage study retained separately; physical routes and lot boundaries pending. Four route families require traversal and gameplay evaluation.
- [~] MP-03.4 source centerline graph splits at authored endpoint contacts, records public spine access alternatives and disconnected nodes; integrated collision sampling and future frontage grade survey authored. Actual controller route times, bottlenecks and safehouse-to-records acceptance pending.
- [ ] Integrate physical signposts, address signs, landmarks and briefing guidance; no dependency on a minimap.
**Gate:** connected road/path graph, verified crossings and junctions, no fences or props blocking any intended route, continuous safehouse–records–safehouse walk.

### MP-04 — Parcels, civic centre and agricultural landscape
- [ ] Survey parcel sizes, orientation, property lines and access; irregular boundaries follow slope, road and drainage.
- [ ] Make the existing village green and community hall a recognizable gathering space with practical pedestrian links, benches, a focal tree and modest parking; avoid excessive municipal furniture.
- [ ] Improve store and workshop frontage, delivery/service access and back-of-house space. Preserve their existing cases and doors.
- [ ] Refine police forecourt and service access; preserve reception spawn and dispatch. Add grounded parking, controlled perimeter and recognizable entrance only where appropriate.
- [ ] Establish agricultural fields using crop-row/grass/soil bands, hedgerows and turning headlands; keep farming vehicle scale and access coherent.
- [ ] Plant orchards on appropriate gentle slopes using row spacing, irregular missing trees and grass strips; integrate shed, gate and paths.
- [ ] Add drainage and utility infrastructure that follows roads and property boundaries: poles, wires, roadside culverts, access covers, ditches and utility station yard.
**Gate:** six district/corridor identities recognizable by actual first-person landmarks and coherent parcel access; site-to-road collision and clearance verified.

### MP-05 — Residential growth (after terrain and road gates)
- [ ] Assign remaining 16–24 proposed sites across districts, favor clustering over equal alternating spacing. Start with 4–6 pilot lots.
- [ ] Use varied footprint, roof form, orientation, setback and construction age; preserve scale and existing asset licensing.
- [ ] Ensure every accessible house has believable kitchen, bathroom, bedroom and living space, windows and working external/internal doors as appropriate. Include small outbuildings, gardens and rear paths.
- [ ] Add retaining walls, steps, foundation transitions, drainage, gates and fence corners where slope demands.
- [ ] Dress each property with household-specific exterior details and environmental storytelling, not repeated random clutter.
- [ ] Register searchables with stable IDs and existing ledger rules when gameplay is authorized; do not create new economic rewards without explicit balancing.
- [ ] Expand in batches of 4–6 properties, validating before proceeding to the next batch. Existing 12 remain functional throughout.
**Gate:** total count justified by measured map density and playability; each new accessible house passes walk-through, door, collision, furnishing and interaction acceptance. No placeholder empty shells used as completed homes.

### MP-06 — Living landscape and material realism
- [~] PR #63 adds targeted ridge tree/meadow/bank placement attempts and wet soil shading.
- [ ] Establish ecology zones: riparian deciduous growth, mixed woodland, open meadow, orchard, maintained yard and neglected verge.
- [ ] Vary age, scale, crown silhouette and understory; ground roots at grade and avoid overlapping trunk collision, branches through walls and repetitive rows outside orchards.
- [ ] Match grass density to land use with patchy edges, worn tracks, damp ground, leaf litter, moss, exposed stone and mud. Preserve traversal and visual contrast under moonlight.
- [ ] Use local material sets, believable weathering, subtle roughness/normal detail and low-saturation palette; no generic neon green or blanket blackening.
- [ ] Consolidate instancing/LOD, spatial batching and shadow distance; count accepted placements separately from attempts. Measure rather than claim optimization.
- [ ] Refine distant rolling silhouettes and forest boundaries without a visible horizon seam.
**Gate:** day and moonlit comparison captures of every district, measured draw calls/instance counts/frame times, no planting on mission routes.

### MP-07 — Exterior life, audio and horror
- [ ] Add practical exterior lights: restrained porch, station entrance, workshop task and emergency fixtures; make lights local with believable falloff.
- [ ] Use believable traces of abandonment: parked vehicles, closed shop signage, forgotten belongings, evacuation notices and damaged fencing sparingly.
- [ ] Integrate outdoor sound zones (water, wind, woodland, distant creaks) using existing environmental audio architecture and documented licensing.
- [ ] Introduce meaningful darkness and sightline variation without global visibility loss; safehouse remains readable.
- [ ] Check navigation by silhouette and sound from the first-person perspective; preserve existing threat behavior and hearing rules. No new enemy behavior within this environment roadmap.
**Gate:** recognizable navigation at night without an omniscient map, audio transitions and flashlight quality tested; no uncontrolled noise spam or increased threat triggers due solely to decorative audio.

### MP-08 — Mission integration and regression
- [ ] Verify normal F5 and launcher entry into live police reception, not standalone F6 review or roadside arrival.
- [ ] Accept Operation 01 at reception/dispatch, stage equipment, recover records, return to either authorized extraction target, and confirm existing 3-second rule.
- [ ] Exercise all four route families where appropriate: outbound, alternate return, retreat after losing sight, detour to optional loot. Verify no softlocks and no route that unexpectedly bypasses mission rules.
- [ ] Verify enemy patrol remains functional against altered terrain and routes, without redesigning combat or AI.
- [ ] Verify 8 kg capacity, 0.90 kg objective reserve, successful 60-credit base payout, stock deposition, repeat runs, failure loss, quitting/continuing and save compatibility.
- [ ] Check every current source ID, interaction range, doorway, drawer and target ray after geometry changes.
- [ ] Run continuous first-time Windows mission without developer coaching; record route, time, navigation confusion and frame-time observations.
**Gate:** exact-revision mission and persistence evidence; no regression from existing single-player gameplay.

### MP-09 — Optimization, art acceptance and release candidate
- [ ] Set baseline target-PC test settings and hardware; report resolution, renderer, FOV, grass range and capture method.
- [ ] Profile startup, import, CPU/GPU frame time (median and 95th percentile), memory, draw calls, vegetation counts and shadow load in safehouse, village centre, bridge and dense forest.
- [ ] Proposed target 60 FPS at the agreed target-PC settings (16.7 ms/frame) with no sustained stutter; if hardware differs, publish measurements and revise budgets explicitly rather than inventing a pass.
- [ ] Review terrain and collision at seams, bridge, curbs, yards, slopes and remote boundaries; validate day review and production night.
- [ ] Audit textures/models/audio rights, asset source paths, UIDs, import metadata and stale references. No generated cache in Git.
- [ ] Run existing repository tests plus focused masterplan probes, clean import and Windows standalone build. Keep release gates distinct from owner's suspended routine CI policy.
- [ ] Update README, map/route guides and acceptance receipts; archive approved in-engine views, mark unresolved issues openly.
**Gate:** owner-approved playable village, documented performance, reproducible clean build and an uninterrupted solo expedition. Further Area 02 development only after established gameplay milestone acceptance.

## 05. Implementation order and parallel work

MP-00 → MP-01 → MP-02/03 → MP-04 → MP-05/06 → MP-07 → MP-08 → MP-09. Mission smoke and clearance checks run throughout, not just at MP-08. Existing creek candidate is an early MP-01/02/03/06 slice; do not reimplement it or treat it as accepted.

### First delivery: MP-00 + stabilize existing creek candidate
1. Record exact current main and PR #63 heads, reconcile geometry sources and locks.
2. Validate the creek channel, shore, bridge and route access using targeted headless checks and a Windows walkthrough when available.
3. Build authoritative map data from the current profile and the existing destination/service coordinates; render a scaled planning overlay for the proposed district limits.
4. Produce a landform and road staging proposal that honors the current mission anchors.
5. Submit a consolidated milestone update only after meaningful changes or an actionable blocker.

No arbitrary deadlines. Each batch should be substantial but independently reversible. Avoid frequent cosmetic-only updates, broad asset-count claims, and uncontrolled simultaneous expansion.

## 06. Engineering safeguards and acceptance protocol

- Keep the current playable main until an integration slice is suitable for owner playtesting; use the existing creek review branch initially. Follow the owner's current explicit merge instructions; no forced pushes or unrelated history changes.
- Route all ground consumers through the same physical height sampler; keep terrain seam coordinates, shader masks, route meshes and audio classifications synchronized.
- Before modifying any shared profile constant, audit references in placement, vegetation exclusions, route/navigation, audio, threat, tests and mission setup. Keep stable IDs and save schema unless an explicitly approved migration is required.
- New visual detail uses reusable licensed assets, spatial batches and sensible LOD; physical geometry only where it meaningfully affects play. Do not silently add collision that obstructs established access.
- Do not describe procedural art, target counts or generated previews as photographic scans, final in-game visuals, measured geometry or verified performance.
- Record verification per exact revision. If engine or Windows machine is unavailable, say which gate was not run. No full-CI claim or made-up test output.
- Main is internal playtest, not release approval. Older acceptance receipts remain historical; don't reuse them as proof of new terrain.

## 07. Cross-reference and decision log

- [Production backlog](CROSSROADS_PRODUCTION_BACKLOG.md): workstream 02 Environment, with technical, audio, horror and mission regressions.
- [Western Creek District](CROSSROADS_CREEK_DISTRICT.md): authored candidate in [PR #63](https://github.com/keepithandy/Ashfall/pull/63).
- [Police mission start](ASHFALL_POLICE_MISSION_START.md): current live entry and extraction contract; supersedes older roadside-only launch descriptions.
- [Operation 01](CROSSROADS_FIRST_EXPEDITION.md): historical mission foundation; current code/mission start documentation controls where superseded.
- [Background relief](CROSSROADS_BACKGROUND_RELIEF.md), [living countryside](CROSSROADS_LIVING_COUNTRYSIDE.md), [hillside playtest](CROSSROADS_HILLSIDE_PLAYTEST.md): retain current terrain, placement and walking evidence.
- Decision: owner approved masterplan visual direction on December 10. This authorizes planning and staged environmental development; it does not verify illustrative dimensions or authorize prematurely replacing playable main with untested terrain.
- Decision: treat the ~750 × 1,000 m envelope, 28–36 homes, two crossings and approximate road/elevation targets as proposed until physically measured.
- Open: final creek name; measured district boundaries, target hardware/settings, exact additional site count, bridge design, final route length, local hydrology and all new runtime acceptance.

## MP-04 — residential reset candidate

The owner directed retirement of the legacy residential placements before building a new architectural asset kit. See [MP-04 reset](masterplan/MP04_RESIDENTIAL_RESET.md) and [plot registry](masterplan/mp04_plot_candidate.json). The prior road-network and frontage candidate JSON files are historical MP-03 evidence, not current placement truth. Runtime acceptance remains open.

## MP-06 — woodland and shelterbelt realism V1 (staged candidate)
Following the integrated V1–V7 grass cycle, this independent slice updates the background shelterbelt layer: reuse the accepted parcel/road/creek/farm clearance contract, enforce bounded same-layer trunk spacing, vary distant botanical crown silhouettes without increasing batches per cell, and expose attempted/accepted/rejected placements. Existing local tree collision, terrain, grass, missions and saves are unchanged. See [woodland V1 review](masterplan/MP06_WOODLAND_REALISM_V1.md). Exact-head CI and visual review pending.

### MP-06 Woodland V2 — Forest floor (staged)
Accepted background, local and countryside tree anchors seed a separate bounded visual floor layer with original deadwood, end grain, root flares, low moss mats and existing fern meshes. Shared infrastructure masks, terrain-face seating and deterministic clearings keep this layer complementary to grass. See [V2 review](masterplan/MP06_FOREST_FLOOR_V2.md). No gameplay or grass changes; exact-head acceptance pending.

### MP-06 Woodland V3 — Mature woodland realism (staged)
Curved tapered trunks with root collars, age-dependent crown widths and bark variation, irregular broken limbs, standing deadwood and matching trunk scaffolds across distance tiers replace existing local and countryside tree visuals. Existing tree roots, collision shapes, placement seeds and routes remain in place; canopy footprints follow the revised living crowns. A moonlight review scene and strict geometry/renderer checks are authored. See [V3 review](masterplan/MP06_MATURE_WOODLAND_V3.md). Exact-head verification and Windows visual acceptance pending.

### MP-06 Woodland V4 — Living woodland atmosphere (staged)
Root-fixed coordinated canopy and woody branch deformation, species-specific flutter and wind audio, occasional spatial creaks, and pooled decorative falling leaves use existing accepted tree placements. Existing moonlight/shadows, grass, footstep hearing and gameplay remain authoritative. See [V4 review](masterplan/MP06_LIVING_WOODLAND_V4.md). V1–V3 passed at 85f759e; V4 exact-head verification remains pending.

### MP-06 Woodland V5 — Ecology and biodiversity (staged)
Ohio-inspired white oak, sugar maple, river birch and eastern white pine profiles reuse existing tree roots, collision and spatial batches. Eight original sapling, fungi, woodland flower and stump variants replace selected V2 floor placements within the same cap. See [V5 review](masterplan/MP06_WOODLAND_ECOLOGY_V5.md). V1–V4 passed at 4e002ca; V5 exact-head verification pending.

### MP-06 Woodland V6 — Environmental storytelling (staged)
Four authored woodland districts support an abandoned camp, broken boundary, forgotten hand equipment and stormfall/regeneration vignette. Deterministic terrain/route/tree/floor clearance fitting and faded foot traces are integrated after the existing forest-floor build. See [V6 review](masterplan/MP06_WOODLAND_STORY_V6.md). V1–V5 passed at bae7f1d; exact V6 head verification pending.

### MP-06 Woodland V7 — Production finalization (staged)
Production landmark collision and rigid primitive batching, source-based countryside canopy anchors, forest-floor trunk clearance, wider story placement obstacle indexing and subtle worn grass traces. Strict live-world physics and eight moonlight/flashlight review captures are added to existing V1–V6 checks. See [V7 acceptance](masterplan/MP06_WOODLAND_PRODUCTION_V7.md). Exact head verification, actual Windows walk and visual review outstanding.
