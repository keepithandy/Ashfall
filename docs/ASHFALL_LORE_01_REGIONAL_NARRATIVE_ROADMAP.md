# ASHFALL — LORE-01: Regional Identity & Narrative Foundation

**Status:** DRAFT — owner review only; no canon changes approved by this document.
**Audit baseline:** [450bafdb6d8f3b7ddce1931b3e417b274b41e84f](https://github.com/keepithandy/Ashfall/commit/450bafdb6d8f3b7ddce1931b3e417b274b41e84f), 2026-12-24 (default-branch search snapshot).
**Authority:** [ROADMAP.md](../ROADMAP.md) remains authoritative. This proposed workstream supports AF03 D07/D12, AF04 ROUTES and the residential production pilots; it does not reorder or mark any gate accepted. AX01 BRIAR remains optional. No runtime, asset, scene, localization, save, progression, encounter or roadmap edits in this PR.

## 1. Executive finding

Crossroads is a named fictional settlement with a disrupted bus service, a municipal police safehouse, service-record recovery, conflicting traces of missing residents and abandoned daily life. Ukrainian civic language is already present in the police asset; Central European-inspired relief is documented. A precise country, oblast/district, historical year, player identity, emergency cause and creature origin are **not conclusively established** by the reviewed source. No Chernobyl match was returned by indexed code search; that is not proof that no unindexed art or branch mentions it.

Several apparent contradictions come from content lifecycle, not planned mysteries: a temporary text cleanup hid notices; the residential reset removed twelve placements; the subsequent building clearance retired civic buildings but preserved their recovery anchors. A source file is not evidence of a live accessible scene. D07's north shelter and green-bench documents are newer, separately generated targets with collision layer 1; do not describe them as hidden just because older notices were hidden. Reverify on the integrated Windows build before changing any visibility.

## 2. Evidence and canon classification

**LIVE-SOURCE:** wired to the current Crossroads scene or its generators at the pinned revision, not a runtime acceptance claim. **RETAINED/HIDDEN:** authored content, explicitly hidden or disabled; preserve text, do not presume readable. **RETIRED:** assets/helpers retained, former placement removed or historical description. **PROTOTYPE:** independently authored scene or expansion experiment, not part of current accepted campaign. **PROPOSAL:** suggested narrative/feature, not canon. An in-world document may be mistaken; its existence is established, its testimony is not necessarily objective fact.

| ID | Evidence and meaning | Classification | Revision-pinned source (relative links are to this branch's unchanged baseline) |
|---|---|---|---|
| GEO-01 | Crossroads / Area 01, rural village in wooded valley; 1.4 × 1.5 km countryside envelope; Central European-inspired relief. This is art direction, not a country declaration. | LIVE-SOURCE / documented design | [scene](../scenes/levels/crossroads.tscn), [mountain valley](CROSSROADS_MOUNTAIN_VALLEY.md), [README](../README.md) |
| GEO-02 | South Road, south village nameplate, North Bus Stop, western cart track, eastern farm lane/track, local creek, plot districts. Road topology and place names are physical navigation, not world geography. | LIVE-SOURCE | [services](../scripts/levels/crossroads_village_services.gd), [public spaces](../scripts/levels/crossroads_everyday_world.gd), [wayfinding](../scripts/levels/crossroads_wayfinding.gd) |
| GEO-03 | County Transit, South Road Stop 042, Briar Creek washout, county evacuation order, recovery station before dusk; no replacement buses. Last driver reportedly did not return. | nameplate LIVE-SOURCE; notice RETAINED/HIDDEN | [transit script](../scripts/architecture/county_transit_shelter.gd), [shelter design](CROSSROADS_COUNTY_TRANSIT_SHELTER.md) |
| GEO-04 | Briar Creek / Area 02: logging district concept, forest, sawmill, cabins, depot, lookout; terrain resources exist. Whether the notice references the exact future level is not formally resolved. | PROTOTYPE / planning | [profile](../scripts/terrain/briar_creek_profile.gd), [terrain](../scenes/terrain/briar_creek_terrain.tscn), [README](../README.md), [AX01](../ROADMAP.md#ax01-briar) |
| GEO-05 | Ukrainian police signage and fictional rural Ukrainian community-station design references. Mixed Ukrainian and English municipal/mission text. No actual site reproduced. | LIVE-SOURCE exterior / interior mixed visibility; design reference | [station scene](../scenes/buildings/crossroads_police_station.tscn), [PS V7](ASHFALL_SAFEHOUSE_V7.md), [cleanup](TEMPORARY_WORLD_TEXT_CLEANUP.md) |
| CIV-01 | Public board is a north-up local diagram, not a world map. Four signposts and six original panels; there are farm supply and equipment-cache labels, printed public wayfinding and historical mailbox numbers. Reconcile all map labels with cleared buildings and empty lots. | LIVE-SOURCE wayfinding; historical counts not guaranteed | [wayfinding](../scripts/levels/crossroads_wayfinding.gd), [destinations](CROSSROADS_VILLAGE_DESTINATIONS.md), [clearance](CROSSROADS_BUILDING_CLEARANCE.md) |
| CIV-02 | Former store, agricultural depot, motor repair, utilities and equipment shed: ordinary signage and static notices, listed below. Five civic structures now retired; outdoor case IDs retained. | RETIRED structures, LIVE-SOURCE recovery anchors | [destination generator](../scripts/levels/crossroads_destinations.gd), [clearance](CROSSROADS_BUILDING_CLEARANCE.md) |
| CIV-03 | Police station remains the recovery/start facility; original South Road field board retains assignment/extraction. Recovery operation requires sealed service records from utility records cache, now outdoors; no actual contents or emergency explanation established by objective ID. | LIVE-SOURCE mission contract | [mission state](../scripts/levels/crossroads_expedition_state.gd), [expedition controller](../scripts/levels/crossroads_expedition.gd), [police mission start](ASHFALL_POLICE_MISSION_START.md), [clearance](CROSSROADS_BUILDING_CLEARANCE.md) |
| CIV-04 | Retired community hall meeting: attendance sheet, ledger pages, folder, abandoned tea; “RESIDENT ROLL CALL” and “REPORT MISSING HOUSEHOLDS / DO NOT WAIT ALONE”. Open meeting green survives; separate D07 slip below. | RETIRED hall/hidden older labels | [everyday world](../scripts/levels/crossroads_everyday_world.gd), [clearance](CROSSROADS_BUILDING_CLEARANCE.md) |
| DREAD-01 | North stop: waiting bag, ticket, driver sheet at existing bench; no vehicle arrived, woman returned alone, someone moved bag, final line crossed out. | LIVE-SOURCE D07; original WaitingNotice hidden, new sheet independently generated | [everyday world](../scripts/levels/crossroads_everyday_world.gd) lines 660–709; [AF03 D07](production/AF03_DREAD_ENTRY_PACKAGE.md) |
| DREAD-02 | Meeting green west bench: six present north lane, four east lane; three names added afterward, instruction not to cross them out. | LIVE-SOURCE D07 | [everyday world](../scripts/levels/crossroads_everyday_world.gd) lines 674–709 |
| DREAD-03 | D12 marginal observations vary by run: unclaimed spare key; return column filled before departure; second tally; repeated initials. Base wording retained in run one; no objective changes. | LIVE-SOURCE optional variation, not fixed chronology | [run variation](../scripts/levels/crossroads_run_variation.gd), [controller](../scripts/levels/crossroads_expedition.gd) |
| DREAD-04 | Silent, unpowered homestead radio beside handwritten “NO REPLY / Do not answer knocking.” Target has layer 0 and note hidden; former benchmark house no longer a live residence. | RETAINED/HIDDEN + RETIRED placement | [benchmark homestead](../scripts/levels/crossroads_benchmark_homestead.gd) lines 430–485 |
| DREAD-05 | Broken boundaries, forgotten work equipment, stormfall, interrupted foot traces, decorative sites; no explicit cause, objective or enemy inference. | LIVE-SOURCE generator, exact placements conditional | [scene generator](../scripts/levels/crossroads_scene.gd), [woodland story](../scripts/environment/woodland/woodland_story.gd), [MP06](masterplan/MP06_WOODLAND_STORY_V6.md) |
| DREAD-06 | One hostile/threat; uncertainty, auditory/visual behavior and ambience do not establish infection, humanity, experiment or radiation origin. | LIVE-SOURCE mechanics; origin unknown | [AF03](production/AF03_DREAD_ENTRY_PACKAGE.md), [roadmap](../ROADMAP.md) |
| RES-01 | Twelve individual household traces, packed cases, interrupted meals, repair/water warnings, broken frames, ordinary life. Former twelve placements retired and thirty plots reserved. Worn White V2 retains separate candidate letter. | RETIRED placements / RETAINED notes; candidate not accepted | [household details](../scripts/levels/crossroads_household_details.gd), [MP04](masterplan/MP04_RESIDENTIAL_RESET.md), [Worn White candidate](../scripts/architecture/worn_white_house_v2_candidate.gd) |
| HUB-01 | Legacy Northline/South Road hub signage, crew 04, arrival checklist, night watch, dispatch log, maintenance log, utilities and recovery stock. Legacy scene/preview, not proof of an operative fictional organization in current region. | RETIRED/preview, texts hidden per cleanup | [legacy hub](../scenes/levels/ashfall_safehouse_legacy_hub.tscn), [safehouse V7](ASHFALL_SAFEHOUSE_V7.md) |
| COM-01 | Portable radio is trade-only in catalog; radio components are repair/trade materials. No working emergency broadcast found. Earlier kitchen tuning/blue-tarp pump part broadcast is explicitly a proposed return incentive, not implemented radio narrative. | PROPOSAL versus catalog mechanics | [return expeditions](CROSSROADS_RETURN_EXPEDITIONS.md), [catalog](../scripts/levels/crossroads_expedition_state.gd), [R12 sources](production/AF02_R12_CURRENT_SOURCES.md) |
| COM-02 | Personal letter, photograph, ID card, maintenance note, notebook, local map, receipt and journal exist as trade-only document IDs. Content/availability must be verified separately; do not claim readable story or guaranteed spawned items from catalog alone. | catalog LIVE-SOURCE | [catalog](../scripts/levels/crossroads_expedition_state.gd) lines 103–110; [current sources](production/AF02_R12_CURRENT_SOURCES.md) |
| IND-01 | Factory blockout has Machine Hall, Maintenance, Service Yard; work order “P-02 / SHIFT 3 / SEAL LEAKING / HOLD RESTART”, LOT 14 / SEALS and machine labels. Neither a location link to Crossroads nor cause of emergency established. | PROTOTYPE | [factory blockout](../scenes/prototypes/factory_route_blockout.tscn), [dressing](../scenes/prototypes/factory_visual_dressing.tscn), [ambience](../scripts/prototypes/factory_spatial_ambience.gd) |

### 2.1 Retained household text register

These are historical site IDs, not instructions to restore the old residences. The note phrases are transcribed/paraphrased from the original source as appropriate; all were hidden by the cleanup. Preserve their meaning and use only in approved, currently placed buildings.

| Site | Existing note meaning | Existing vignette |
|---|---|---|
| SouthWhiteYard | Supper at six; leave a plate for Dad | Interrupted meal |
| BlueSillSouth | Bus never came; try the south road | Packed luggage |
| LonghouseNorthGarden | Wood in shed; keep door shut | Abandoned repair |
| OchreOrchard | Keys on table; back before dark | Interrupted meal |
| BrickAndLeanTo | Repair unpaid; leave tools | Abandoned repair |
| GreenWellsYard | Water in jugs; do not use the well | Water warning |
| WornWhiteHouse | Washing outside; take warm coats | Packed luggage |
| BluePorchNorth | Porch light on; wait for others | Packed luggage |
| OchreCollapsedFence | Fence broken; take back path | Broken frame |
| TheOldBrick | Generator will not start; spare fuse needed | Abandoned repair |
| LastGreenCottage | Lock up; writer at store | Interrupted meal |
| NorthernWhiteResidence | No answer on radio; leave note | Broken frame |

Source: [HOUSE_NOTES and EVACUATION_SCENES](../scripts/levels/crossroads_household_details.gd), lines 13–55. The candidate Worn White letter duplicates the warm-coats message intentionally. Household stories are personal testimony, not proof the water supply, radio network or specific relatives caused the incident.

### 2.2 Civic signs, notices and language register

- **Police exterior:** ПОЛІЦЕЙСЬКА СТАНЦІЯ (police station), ВХІД (entrance), СЛУЖБОВИЙ ВИХІД (staff exit). Address 12. Internal labels include ЧЕРГОВА ЧАСТИНА (duty office), АРХІВ (archive), ЧЕРГОВА (duty room), КІМНАТА ВІДПОЧИНКУ (break room), САНВУЗОЛ (washroom), ПРИЙОМ ГРОМАДЯН (public reception), СХЕМА ДІЛЬНИЦІ (district/precinct diagram), ОГОЛОШЕННЯ (notices), and СПРАВА 1–4 (case folders).
- **Police retained story details:** reception hours weekdays 09–17, weekends closed; ЗАЧИНЕНО (closed); ПРИЙОМ ПРИЗУПИНЕНО (reception suspended); ОСТАННЯ ЗМІНА (last shift), ЗМІНА НЕ ПРИБУЛА (shift did not arrive); ЗВ’ЯЗОК ВІДСУТНІЙ (no communications); ЧЕРГОВИЙ НЕ ВІДПОВІДАЄ / 23:40 (duty officer not responding); ЛИСТОПАД (November calendar). These provide an in-world month/time artifact, **not** a confirmed date/year of collapse. English “SERVICE RECORDS / Briefing & return: South Road field board” is a retained older direction; reconcile against current reception flow. Review native Ukrainian wording with a fluent reviewer before publishing. [Police asset](../scenes/buildings/crossroads_police_station.tscn), [temporary text cleanup](TEMPORARY_WORLD_TEXT_CLEANUP.md).
- **Former commercial destinations:** GENERAL STORE / SHOP HOURS (Mon–Sat 08–17); FARM SUPPLIES / delivery record (Mon seed, Thu fertilizer, Sat collection); MOTOR REPAIRS / flatbed brakes/oil awaiting parts; VILLAGE UTILITIES / authorized staff, power isolated; EQUIPMENT / spades/rakes return after use. These are routines, not literal new quests. [Destination generator](../scripts/levels/crossroads_destinations.gd).
- **Transport:** CROSSROADS NORTH, south village nameplate, County Transit Stop 042. The southern suspension note has a dedicated disabled target; preserve the mounted enamel sign. [South shelter](../scripts/architecture/county_transit_shelter.gd).
- **Local map and addresses:** existing signs and schematic describe playable roads and former/current sites. Do not add invented distances or advertise inaccessible future levels as currently reachable. [Wayfinding](../scripts/levels/crossroads_wayfinding.gd).
- **Legacy hub:** arrival checklist, night watch, dispatch/maintenance notes, crew identification, service water, utility controls, room directories; do not conflate preview text with current police station canon. [Legacy hub](../scenes/levels/ashfall_safehouse_legacy_hub.tscn).

## 3. Canon boundary

| Question | Supported by source now | Proposed decision, requires approval |
|---|---|---|
| Where am I? | Crossroads, fictional rural Central/Eastern European-inspired settlement; Ukrainian police design evidence. | Fictional northern Ukrainian administrative district in the wider Polissia-inspired region; exact district name and boundary TBD. |
| Why are buildings empty? | Local evacuation order, cancelled transit, sudden departures, absent workers, missing-person traces. | Initially a temporary emergency evacuation, complicated by failed transport and communications. |
| What happened at Briar Creek? | A washout is reported in a transit notice; Area 02 resources exist. | Connect the washout to a credible regional logging/transport corridor, without assuming narratively that the future map is accessible. |
| Who is organizing recovery? | Police reception and field board support recovery; “Northline” appears in earlier field/hub presentation and is the studio name. | Decide whether Northline is diegetic at all, or use a fictional local recovery service. Do not silently turn studio branding into a faction. |
| When is it? | Night ambience, November calendar, isolated times and ordinary duty hours. No verified year. | Select a consistent year/season and relative incident calendar; preserve existing prop dates or document revisions. |
| What is hostile? | A threat exists; supernatural-looking uncertainty in notes. | Keep cause and identity unresolved, including in developer-facing public materials. |
| Where is the player from? | Recovery gameplay and spawn flow, not a biography. | Unnamed recovery runner, local/outsider background deliberately optional. |
| Near Chornobyl/Chernobyl? | No confirmed named connection in reviewed source. | Fictional district near the broader exclusion-region landscape, **not** a recreation of a real disaster or a claim that radiation produced monsters. |
| Human survivors, bandits, traders? | Recovery exchange mechanics and abandoned accounts, not confirmed live NPC populations. | Multiple survivor accounts, dangerous human groups and later traders; no new NPCs or economy work in LORE-01. |

**Geography caution:** the current valley contains pronounced wooded uplands. A literal lowland Polissia placement could conflict with its silhouette, topography, English names (“Crossroads”, “Briar Creek”, “County Transit”) and Ukrainian signs. Choose between (A) a fictional northern Ukraine district with terrain treated as fictional/stylized, or (B) an entirely invented borderland inspired by northern Ukraine and Central European uplands. Recommend A if preserving the user's near-CPP direction; use English as player-facing translations, not necessarily the actual municipal language. Do not place the map at a real facility or assign a real village a fictional tragedy. Validate terrain, naming, historical period and administrative vocabulary before locking geography. Existing internal IDs remain stable; a rename is a localization/display mapping, not save migration.

## 4. Proposed narrative — author-facing, not approved

Residents at first understood the emergency as a short interruption. Roads and bus service were closed; some people left, others waited for the next bus, continued cooking or tried to repair equipment. Local police and public services stayed at their posts as far as they could. Communications failed; staff failed to report, and lists of missing neighbors ceased to agree.

The player enters later, using the former station as a practical place to recover supplies and preserve records. The first expedition is a mundane job with an unsettling implication: recover service records, rather than immediately being told about an apocalypse. Most records should reveal mundane facts (routes, ordinary infrastructure, family routines); a minority should reveal discrepancies. Subsequent exploration can build the impression of a larger district without announcing the cause. Never require the player to know the hidden author explanation to navigate or finish the initial mission.

### Relative chronology (fictional draft, no dates locked)

1. Normal civic life: agricultural deliveries, shift schedules, maintenance orders, bus tickets.
2. Service disruption: water and generator concerns, route washout, interrupted operations.
3. Temporary evacuation: south notice, packed cases, meetings and missed buses.
4. Deterioration: incomplete roll calls, absent shifts, silence on radio, abandoned personal effects.
5. Recovery period: station, service records, scavenging and survival.
6. Future regions: independent corroborating or conflicting accounts; human survivors may be encountered later after separate approval.

The source supports the individual artifacts, **not** this exact relative ordering, elapsed duration or causal chain.

## 5. Story delivery and placement strategy

| Discoverable layer | Existing anchor | Future approved change | Information limit |
|---|---|---|---|
| Orientation | South village sign, local diagram, road junction | Region/district plaque and accurate route legends; no floating text | Name, relative location, safehouse direction |
| Local authority | Police entrance/reception/map | One visually grounded district map and one duty notice | Official response and interrupted staffing |
| Civilian impact | North bus shelter and green | Keep existing D07 notes and physical belongings; reconcile south notice | Evacuation and uncertainty, no explanation dump |
| Daily life | Future residential pilots | Restore/adapt a small subset of old household notes and noninteractive traces in approved plots | Individual lives, not mandatory collectibles |
| Infrastructure | Outdoor utility records cache | Contextual label or manifest near objective, without changing ID, rewards, location, pack or extraction contract | Responsibility and local service failure |
| Weather/terrain | Creek, tracks, woodland | Subtle signs of interrupted ordinary work | Context, not monster proof |
| Industry | Isolated factory prototype | Regional company name/site relationship only after a separate placement decision | Worker routine and shutdown |
| Communications | Dormant radio props and trade catalog | Optional printed dispatch transcript first; audio or radio mechanics require separate approval | Fragmentary messages, no gameplay threat stimulus |
| Future human groups | No accepted factions | One optional rumor/ambiguous trace only after faction approval | No NPC, combat, economy or encounter change |

Text should appear on tangible paper, mounted enamel, documents or a deliberate close-range reading surface. Retain dark flashlight-led exploration and physical wayfinding; do not make a floating text wall, add a mandatory tutorial monologue, spawn free inventory or duplicate the recovery ledger. Provide a readable translation on deliberate interaction where needed; no forced lore reading, no new global UI overlay. Do not restore retired buildings merely to reinstate their old story props.

## 6. Proposed execution roadmap (all pending owner approval)

| Gate | Work and deliverable | Acceptance requirement |
|---|---|---|
| LORE-01.0 — Audit reconciliation | Review this inventory, add full repository tree/local asset text inspection and current branch/scene comparison; build a register with stable clue IDs, source location, live reachability, visibility, language, claim type, branch, dependencies and evidence path. Resolve D07 vs older cleanup and retired building counts. | Current-head inventory; exhaustive text/texture/mesh-label scan where possible, generated-node/runtime walkdown, list exclusions; owner agrees what is existing vs proposal. No runtime edit. |
| LORE-01.1 — Regional identity lock | Approve geography A/B, fictional district name, period, Crossroads display/local-language naming, Briar Creek relation, map boundary and transliteration convention. | One-page approved canon sheet and regional schematic clearly marking off-map/prototype regions; no contradictions with terrain or signage. |
| LORE-01.2 — Incident chronology | Approve event sequence, evidence reliability, author-known vs player-known facts, public/private lore boundary, player identity and recovery organization stance. | Chronology with relative dates, evidence IDs and intentional unknowns; no creature-origin reveal or real-disaster exploitation. |
| LORE-01.3 — Signage and map reconciliation | Draft copy and mockups of district plaque, police map, directional signs, transient county wording and English/Ukrainian presentation. | Translation/native-language review; match AF04 roads and approved boundaries; no map pointer to nonexistent live structures, no scene edits before approval. |
| LORE-01.4 — Police narrative pass | Propose two or three physical notes using existing surfaces, duty/dispatch records and evacuation context. Preserve recovery board, switches, doors, furniture and all transactions. | Compare legacy/current labels; no floating text; existing ray handling and collision unchanged except separately approved note-only targets. |
| LORE-01.5 — Transport/Gathering pass | Reconcile Stop 042 and D07 north/green, decide which hidden old notice to restore and which remain archived; author a coherent sequence with deliberately uncertain details. | All approved notes discoverable, deliberately readable, optional, independently closeable; no hidden target can steal interaction; D12 base facts stable. |
| LORE-01.6 — Residential and wilderness pilot | On 2–3 accepted current houses only, assign named household stories and physical traces; use existing woodland landmarks. Keep other planned lots/cleared properties untouched. | Each vignette makes spatial sense, no obstructed walking/doors, no duplicated loot, no resurrected retired geometry, ambient budget unchanged. |
| LORE-01.7 — Service-record and industrial continuity | Design record cover/context, link local utility, Briar Creek and factory only at the approved authoring level; no inaccessible destination promise. | Existing objective ID/weights/rewards/extraction/save untouched; clear separation between live Crossroads and factory/Briar prototype work. |
| LORE-01.8 — Communications and survivor seeds | Draft optional short printed radio/dispatch fragments; establish rumor register and proposed human groups/trader relationships. No audio, NPCs, weapons, quest or economy changes without explicit separate scope. | Fragments don't resolve incident or conflict with silent prop; classify cosmetic vs gameplay; no new threat stimuli. |
| LORE-01.9 — Integrated review and acceptance | Revision-pinned Windows/Godot walkthrough, source-vs-scene coverage, language/art review, performance and persistence regression. Only owner can approve release/merge. | Uncoached player can identify settlement, region, likely evacuation and one reason to return while cause remains uncertain; no progress/regression failure; report unresolved items and exact test receipts. |

Dependencies: work with AF03 D07/D12's existing reading handler and deterministic run variation; AF04 ROUTES for current roads/landmarks/spawn/extraction; MP04/residential reconstruction for placed houses; AX01/industrial prototype owners for expansion links. Do not assume accepted runtime gates from design docs. Each milestone requires the user to approve its scope before code/content changes. Rebase/re-audit if main changes.

## 7. Verification matrix and production constraints

- **Source:** search GDScript, TSCN text/meta/visibility, SVG paths and embedded textures, localization, item descriptions, mission/UI strings, blueprint documents, audio/dialogue manifests, hidden helpers and test fixtures. Include real current scene composition, not just source grep. Inspect actual assets with rendered views; OCR or manual review raster signs. Record any unavailable branch or binary. This initial connector audit used keyword search and targeted pinned files, not a complete clone/tree crawl.
- **Runtime:** launch a clean Windows Godot 4.7.2 candidate with isolated profile; record revision, scene, settings, and captures for south sign/shelter, north stop, green, station entrance and rooms, outdoor objective, relevant lots/woodland. Check daytime/night flashlight legibility without changing baseline lighting. Confirm hidden notes cannot receive a ray and intentional D07 notes can, subject to reach/range; E/ESC reopen and close normal modals; no duplicate prompts or interactions.
- **Gameplay:** same stock, objective ID, carry reserve, extraction targets, payout, save schema and transaction counts; no hazard changes or artificial navigation, no new AI knowledge/noise; optional note never blocks mission. Re-run existing registry, D07/D12, mission, startup and extraction tests, using revision current at implementation. Test both accepted extraction endpoints; confirm cleared civic/residential geometry remains absent except independently approved replacements.
- **Performance:** baseline and matched route comparison with current optimized build; measure CPU/GPU frame times, draw calls, memory and interaction hot paths. Prefer existing shared materials and static physical sign meshes; lazy-open document views; no per-frame decorative scans. Do not assert FPS improvement without measured data. Use existing PERF gates.
- **Narrative QA:** independent first-time reader identifies location from two independent cues; separates official claims from personal evidence; cannot infer an unintended confirmed origin. Verify all dates, local names, translation, signage arrows against approved registry. Avoid using actual private names, actual emergency notices or real victims as fictional lore.
- **Reporting:** exact commit SHA, current verified build, captures, fixture receipts, discovered contradictions, pending approvals. No generated/mock screenshot as in-game evidence. Never mark runtime or story acceptance from this document.

## 8. Review decisions

- [ ] Approve a geography direction: fictional district near the broader Chornobyl landscape, or wholly fictional Eastern European borderland.
- [ ] Decide whether Crossroads/Briar Creek remain English display names or gain Ukrainian in-world names alongside them.
- [ ] Decide whether the setting year is fixed or deliberately absent and whether November is the incident month.
- [ ] Decide whether Northline appears in-world or remains solely studio branding.
- [ ] Approve temporary evacuation as the official public story, not a full cause.
- [ ] Keep creature origin and precise fate of the residents unresolved.
- [ ] Keep bandits/traders as later expansion concepts, pending separate design decisions.
- [ ] Approve LORE-01.0 reconciliation before proposing any content integration.

**Next approval keyword:** `LORE-01.0 — Regional Narrative Audit Reconciliation`

## 9. Audit limitations and unresolved issues

This is a revision-pinned, targeted Github connector audit. Code search hit rate limits on some broad queries; retried key terms and read relevant files directly. It does not prove every raster decal, imported mesh label, sound, open PR, local uncommitted asset or alternate branch has been inspected. No Godot import, scene traversal, human playtest, render or CI run. Recent historical README and mission documents conflict with later building resets and newer spawn/recovery changes; treat the current level/controller and source placement as primary, not older doc claims. Confirm exact live startup/spawn behavior and all sign visibility as part of LORE-01.0. No claim of a confirmed national boundary, collapse date, radiation, creatures' true origin, functional broadcast network, or reachable Area 02 is made. No source content or master roadmap was changed.
