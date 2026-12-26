# Village, roads and public life

[Back to the plan](README.md) · [Measured results](measurements.md)

<a id="study-17"></a>

## 17 · A rural reference for Crossroads in 1980

Use the **Moryntsi–Shevchenkove area of Cherkasy oblast in late summer** for the first study of the Ukrainian SSR in 1980. Keep the village fictional and leave its location, season and reason for the empty streets open. Prioritize a legible route between home, work and public transport. A player should understand what people did here before finding a single note.

### Two landscapes against the playable map

**Central Ukraine.** Around Zvenyhorodka the Dnipro Upland has gently rolling loess, dark soils, small rivers, ponds and stands of oak and pine. [Encyclopedia of Modern Ukraine, Zvenyhorodka district, 2010](https://esu.com.ua/article-16611) This fits the low ridges, western creek, mixed canopy and three agricultural parcels in `scripts/terrain/crossroads_profile.gd`. Keep the ridge silhouettes low. Let a drainage ditch, worked soil and a break in the hedge identify an entrance from walking height.

**Northern alternative.** Around Horodnia in Chernihiv oblast, the glacial plain has shallow depressions, lowland marshes and substantial woodland. The district account identifies flax and potato growing. [Encyclopedia of Modern Ukraine, Horodnia district, 2006](https://esu.com.ua/article-31447) This would suit the creek and forest but call for broader wet margins and less emphasis on elevated plots. Both surveys describe regional geography. Their modern farm statistics cannot establish the crop in a particular field in 1980.

### What a local reference actually supports

The Ukrainian SSR Academy’s 1972 account of Moryntsi in **Zvenyhorodka district** records a mechanized collective farm with orchards and livestock, a brickworks, an asphalt through road, regular buses, central street lighting, shops and a cultural centre. It describes homes with metal or sheet roofing and mentions a woman managing a livestock farm. The village won a development award, so its civic investment makes a poor minimum standard for every settlement. [Institute of History of Ukraine, Cherkasy volume, pp. 235–236](https://resource.history.org.ua/item/0013545)

- **Work and home.** Separate a wide field entrance and loading track from a narrow household garden path. Articles 12 and 13 distinguish collective land use from household plots where residents could garden and keep livestock. This supports both scales of activity within one village. [Ukrainian SSR Constitution, 1978](https://static.rada.gov.ua/NEWSAJT/site/const/istoriya/1978.html)
- **Public life.** The Moryntsi village council inventory lists residents’ meeting minutes and executive work plans through 1980. Use the benches and approach at `EverydayWorld/VillageMeetingGreen` to suggest a gathering place. The meeting location and any emergency roll call remain fictional. [Cherkasy State Archive, R-3829, pp. 494–495](https://ck.archives.gov.ua/images/news/%D0%90%D0%BD%D0%BE%D1%82%D0%BE%D0%B2%D0%B0%D0%BD%D0%B8%D0%B9%20%D1%80%D0%B5%D1%94%D1%81%D1%82%D1%80/%D0%90%D0%9D%D0%9E%D0%A2%D0%9E%D0%92%D0%90%D0%9D%D0%98%D0%99_%D0%A2%D0%BE%D0%BC%202_%D0%BA%D0%BD%D0%B8%D0%B3%D0%B0%203_%D0%B7%20%E2%84%96%20%D0%A0-3100%20%D0%94%D0%9E%20%E2%84%96%20%D0%A0-4600.pdf#page=494)
- **Visual checks before modeling.** The archive identifies a new grocery sales floor at Chervona Sloboda in the same oblast in 1980. Check counter layout against exhibit 17 before designing a shop. [Cherkasy State Archive, photo 62-1-137](https://ck.archives.gov.ua/?id=30&type=vystavka) For yard scale, the 1977 television catalogue entry 6686, segment XVI, lists Shevchenkove village views and a tractor yard. These are reference leads. The catalogue and caption alone establish neither colours nor exact fixtures. [Central audiovisual archive, Shevchenko catalogue](https://tsdaea.archives.gov.ua/wp-content/uploads/2024/03/shevchenko.pdf#page=265)

### First in-game comparison

Treat the 30 `BUILD_PLOTS` as reservations. `scripts/levels/crossroads_agriculture.gd` leaves all 18 orchard slots empty, and `scripts/levels/crossroads_destinations.gd` creates outdoor cache sites. Leave the cause of any abandonment unspecified. Reuse the travel bag, ticket and bench in `scripts/levels/crossroads_everyday_world.gd` at `NorthBusStop`. Treat its English destination board as a placeholder until a local period sign and its lettering can be checked.

Late summer is an art hypothesis based on the leafy canopy and patchy dry grass. For a controlled comparison in `scenes/levels/crossroads.tscn`, freeze `sky_cycle_minutes` at zero and set `sky_hour` to 12. Across two fresh runs compare `AshfallGrassCoverage.seasonal_dryness` at the current 0.25 and a proposed 0.45 with the same seed. Walk from the pasture gate at X/Z (−82, 143) to the loading turnout and compare the nearby creek bank. Repeat at 05:00 with the flashlight. Reject a setting if damp margins read as uniformly dry, the gate disappears into the verge or the service track becomes harder to follow. Keep the baseline if the difference is negligible.

<a id="study-18"></a>

## 18 · One working household yard for Crossroads

Start with a single, reversible exterior study at S04. Give the player two routes to discover from the road, a short walk to the porch and a side path to the work yard. Use the Middle Dnipro forest-steppe as a reference region. The game's locality remains open.

### What belongs in 1980

**Older buildings could survive alongside replacements.** In 1973 Z. Hudchenko surveyed H. Prylutska’s house in Sharnopil, Cherkasy region, dating its construction to the eighteenth or early nineteenth century. The field notes, plan and photograph document plastered and whitewashed timber walls, straw roofing and a central passage between two rooms. Reserve that silhouette for an inherited house. [Rylskyi Institute field collection, pp. 828–829](https://www.etnolog.org.ua/pdf/stories/spadshchyna/2020/jytlo.pdf#page=828)

**Use a newer house for S04.** Pyrohiv’s 1978 copy of a 1967 Ruska Poliana house places windows and a porch toward the street. Two-tone exposed brick frames the openings. The kitchen opens to a service yard, while the well, garden and orchard occupy the cleaner domestic side. [Pyrohiv, Ruska Poliana, Cherkasy region](https://www.pyrohiv.com/exponat/budinok-iz-sela-ruska-polyana-cherkaskoi-oblasti)

A 1975 Kahamlyk design also separates household and work entrances. Its yard includes a workshop, summer kitchen, cellar and livestock sheds. [Pyrohiv, Kahamlyk, Poltava region](https://pyrohiv.com/exponat/budinok-iz-sela-kagamlik) Borrow this separation selectively. The museum says its 1979 exhibition favored homes affordable to wealthier villagers and aimed to showcase Soviet living standards. [Pyrohiv exhibition history](https://www.pyrohiv.com/exposition/ukrainske-selo-seredini-khkh-st)

**Fences and wells changed independently.** A Koshary resident in Sumy region recalled woven boundaries giving way to spaced wooden boards, paired gate leaves with a pedestrian wicket, and later metal gates. Three households shared a boundary well with a wooden cover, pulley and bucket before the family acquired a powered well. This is a 2019 recollection of a changing village. The individual changes lack precise dates. [Rylskyi Institute, Koshary interview, pp. 628–631](https://www.etnolog.org.ua/pdf/stories/spadshchyna/2020/jytlo.pdf#page=631)

Even a photograph dated exactly 1980 needs a regional check. The wraparound porch, pole fence and high shingled roof recorded at Shepit belong to a Carpathian hillside example. Leave that combination out of S04. [Hudchenko’s 1980 field record, p. 878](https://www.etnolog.org.ua/pdf/stories/spadshchyna/2020/jytlo.pdf#page=878)

### One pilot using existing resources

`scripts/terrain/crossroads_profile.gd` has empty `HOMES` and 30 `BUILD_PLOTS`. These reserve building footprints and approaches. Yard boundaries still need surveying. In `scripts/levels/crossroads_scene.gd`, `_build_plots()` creates stakes, signs and visual gravel strips over the existing terrain. S04 faces east. Its 9 × 11 m footprint centers on X/Z (−31, 141). The 2.3 m approach runs from (−9.75, 141) to (−25.5, 141).

These dimensions are gameplay trials. Keep the default map untouched. In the pilot, hide the S04 marker and gravel pad, retain the approach and place the modules using the profile coordinates. The marker’s child meshes already carry the world offsets.

1. **House and porch.** Block a 7 m frontage and 9 m depth around (−31.5, 141), leaving 1.5 m for a street-facing porch inside the footprint. Try `assets/materials/public/brick.tres` and `assets/materials/shared/wood.tres`. Limit ornament to one recessed window surround. Give the side exit a worn path toward the shed.
2. **Gate and well.** Adapt `scripts/levels/crossroads_homesteads.gd` fence spans along X = −18. Leave 2.8 m clear at Z = 141 with the leaves parked open and a separate 1.25 m wicket at Z = 143.5. Break the fence for a covered well at (−18, 137.5). Reuse the cap from `crossroads_village_services.gd`’s `_well()`. Its hand pump remains unverified for this example. Seek a local 1975–80 photograph before choosing hardware.
3. **Work yard.** Test a north-facing 2.7 × 3.4 m shelter at (−30, 149.5). Reuse the shell and leaning tools from `crossroads_everyday_world.gd`’s dormant `_shed()`. Omit its searchable box and identifier. Park the existing wheelbarrow beside the wall, handles clear of the path.

### Acceptance walk

Sample `surface_height_at()` at corners, posts and thresholds. Check the roadside swale and vegetation outside the reservation. Give solid fence spans individual box shapes with gaps at openings. Keep collision shapes directly under their physics bodies. [Godot stable collision guide, verify on 4.7.2](https://docs.godotengine.org/en/stable/tutorials/physics/collision_shapes_3d.html)

Walk both entrances, reverse around the well, crouch and stand in the shed, then sprint back to the road. Try a 0.15 m porch rise against the 0.29 m step setting in `scripts/levels/exploration_player.gd`. Reject any snag, floating post, interaction through a wall or accidental loot prompt. With the pilot off, rerun `tests/smoke_crossroads_mp04_plots.gd` and `tests/smoke_anchor_live_registry.gd` to preserve all 30 reservations and six cases.

<a id="study-19"></a>

## 19 · A readable civic entrance for Crossroads

Fix the station entrance first. Its sign names the wrong institution for 1980 and the canopy crosses the line of sight to the lettering. Keep the building, collisions and `PoliceStation` node used by `scripts/levels/crossroads_safehouse.gd`.

### Name and public function

The Ukrainian SSR’s 1962 code amendments use `міліція` for the state public-order service and distinguish its staff from volunteer auxiliaries. [Ukrainian SSR decree of 10 September 1962, arts. 188-1 and 189-1](https://docs.dtkt.ua/doc/1063.2184.1) A contemporary Kirovohrad newspaper uses the same term alongside the formal district internal affairs department name. [Molodyi Komunar, 10 November 1976, p. 3](https://library.kr.ua/wp-content/elib/molkom/1976/MK2238-19761110.pdf#page=3)

In `scenes/buildings/crossroads_police_station.tscn`, replace `ПОЛІЦЕЙСЬКА СТАНЦІЯ` on `EntranceDetails/DepartmentName` with `МІЛІЦІЯ`. This is a proposed short identifier. The sources establish the institution and vocabulary. A dated photograph from the chosen district is still needed for plaque language, colour, crest and administrative title. Leave the district unspecified. Keep English “police reception” in `scripts/levels/crossroads_expedition.gd` for navigation and the existing `tests/smoke_extract_e01.gd` assertion. English “militia” could suggest an armed faction.

The 1973 Soviet regulation assigns the service responsibility for acting on citizens’ reports. The linked compilation includes later amendments. [USSR Council of Ministers resolution 385, §§6 and 9](https://www.tehnorma.ru/doc_ussrperiod/textussr/usr_8094.htm) The March 1980 all-Union rules required officials to receive visitors at announced times. [Decree 1662-X, revised §6](https://meganorm.ru/mega_doc/dop1/4/federalnyy_zakon_ot_02_05_2006_N_59-fz_red_ot_04_08_2023_o/0/ukaz_prezidiuma_vs_sssr_ot_04_03_1980_N_1662-X_o_vnesenii.html)

Keep `PublicCounterText` (`ПРИЙОМ ГРОМАДЯН`), the three vinyl seats, `IntakeRegister` and paper `HoursSheet`. The weekday schedule is fictional. Hide the permanent `HoursClosed` while players can enter. Leave `ReceptionSign` hidden so the duty unit and the public counter remain distinct. Trade, extraction and recovery are gameplay uses.

### One reversible model trial

At the authored eye in `dev/reviews/station/police_station_full_review.tscn`, the line from `(0, 1.71, 8.5)` to the sign centre crosses `FrontCanopy` at approximately `(0, 2.48, 5.455)`. The canopy spans local Z 4.97–6.33 m. In the [station review](measurements.md) the canopy blocked the current sign centre from all four fixed cameras. Both canopy-edge versions cleared the rays. A continuous walk in the live map remains open.

Compare the corrected word in place against the same word on the canopy edge. Reuse the dark `FrontSignBacking` and pale letters. Use the same 1.1 × 0.22 × 0.05 m backing and `pixel_size = 0.0035` in both trials. For the second, centre the backing at `(0, 2.48, 6.353)` and text at `(0, 2.48, 6.387)`. Check from review spawn, switching night with `N`, then from both sidewalk approaches in Crossroads. Reject clipped letters, a floating edge or unreadable text under the flashlight.

### Staff kitchen and village services

Single burners and enclosed heating elements appear in a 1968 Soviet appliance manual. [Lepaev and Shtekhman, Household Electrical Appliances, pp. 3–4, fig. 1](https://djvu.online/file/zZt3bUbth9MYb) A staff hotplate is plausible. Its presence in a Ukrainian station remains unverified. Retain `EnamelHousing`, `CastIronBurner`, indexed knob and indicator in `scripts/architecture/police_station_facility.gd`. Its `_sync_cooking()` hides three floating maintenance labels during cooking and restores them afterward. Move their English status to the maintenance panel to keep the pan visible even when idle.

At Kodaky, shops, a buffet, household service workshops, post office, council and club shared a civic centre. This was a showcase village. [I. Denysenko panorama and report, 16 December 1971, p. 2](https://library.kr.ua/wp-content/elib/molkom/1971/MK1473-19711216.pdf#page=2) Mala Vyska’s larger shop offers a town analogy for broad display glazing. [Store under construction, 6 September 1969, p. 4](https://library.kr.ua/wp-content/elib/molkom/1969/MK1119-19690906.pdf#page=4) For a future study, group separate entrances around a shared approach and reserve wide glazing for retail.

Today `scripts/levels/crossroads_destinations.gd` creates outdoor anchors. Keep both wooden cases at `VillageGeneralStore`. Try a fixed `МАГАЗИН` tag on each `StockLabelPlate` for `store_counter` and `store_stock`, moving search state to the prompt. Update both creation and `refresh_from_ledger()` in `scripts/levels/crossroads_expedition_props.gd` or English text returns. Check both plates after opening and emptying each case.

In live Crossroads, start the expedition, take beans and cookware from `store_counter` and recover the records from `utility_records`. Extract by keeping `safehouse_desk` in focus for three seconds. Verify supplies at `safehouse_storage`. With power on, aim at `facility_cooking` beside `facility_maintenance`. Fail if the wrong target opens. Follow `tests/smoke_anchor_live_registry.gd` to confirm one prepared beans meal and retained cookware.

<a id="study-20"></a>

## 20 · The south junction and village bus stop

Start with one walk from the southern approach to the former store. Give the player three decisions in sequence. Which track branches west? Where does the village begin? Which way does the bus travel? Resolve these with the road, signs and passenger information before commissioning a shelter model.

### What Crossroads already builds

`scripts/levels/crossroads_scene.gd` lays 5.8 m of asphalt between gravel shoulders, with two gravel branches and separate sidewalks. In `scripts/terrain/crossroads_profile.gd` the tracks meet at Z 198. Walking north toward decreasing Z, the player passes the English fingerpost at Z 192, the village plate at 172 and the shelter at 158. Despite its name, `SouthboundBusShelter` stands 10.8 m **east** of the road centre, on the right for northbound traffic. Keep its internal name stable and orient passenger information northbound.

`scripts/levels/crossroads_village_services.gd` mounts the plate and shelter. Reuse the bolted, non-emissive panel in `scripts/architecture/municipal_sign.gd`. Replace the county branding in `assets/textures/signs/` together with the English map legend in `scripts/levels/crossroads_wayfinding.gd`. The evacuation sheet in `scripts/architecture/county_transit_shelter.gd` is hidden with collision layer zero. Keep it inactive.

### What belongs in 1980

GOST 13508-74 governed road markings from January 1975. [Standards registry](https://protect.gost.ru/gost/details/febaff97-44b4-43f3-8a8a-78778f575030) GOST 10807-78 took effect on 1 January 1980. Its amended 2002 reprint shows a tall blue 5.12 with a bus in a white square and black lettering on white for 5.22. Use these silhouettes cautiously. Later caption details need an original plate before final artwork. [Sign standard, table 5, printed pp. 17–19](https://files.stroyinf.ru/Data2/1/4294849/4294849191.pdf#page=18)

Use the USSR rules effective **1 June 1980** as a dated test case. They specify right-hand traffic, 5.21 direction signs, 5.22 where settlement rules begin and 5.24 where those rules do not apply. Ordinary opposing traffic lines are white. Yellow marking 1.17 identifies route stops or taxi stands. Check the earlier rules if the story moves before June. [December 1979 publication, §§1, 4.5 and 5](https://www.zr.ru/archive/zr/1979/12/pravila-dorozhnogo-dvizhieniia)

For a proposed suburban service, mount a route diagram and service intervals by time of day. If intervals exceed 20 minutes, include arrivals and departures for this stop. The Ukrainian SSR statute distinguishes this from intercity information. [1969 road transport statute, article 78](https://zakononline.ua/documents/show/140186___140186) Leave names, language mix and times provisional pending a dated operator example from the chosen district.

Kopachivka photographs from 1970 and the 1970s show a projecting flat roof, glazing and benches. Borrow the sheltered sightline. [Volyn archives reproduced on p. 183](https://www.istvolyn.info/storage/uploads/8PQ68kLXS8lLeYZ1yKvarBxqY97hC7Tcbt6Db6GE.pdf#page=185) Romanivka in Ternopil region supplies a ceramic tile precedent. The catalogue dates the work to 1980, leaves the photograph undated and identifies a specific Olympic theme. Keep that imagery local. [Romanivka catalogue record](https://sovietmosaicsinukraine.org/ua/mosaic/624)

### Test a full-size layout against the existing bend

At the fork, point west to the depot and east to the farm lane. Keep these local pointers visually distinct from the village entry plate. Face 5.22 and the separate 5.12 toward arriving traffic. Put the passenger diagram on the rear board at eye height. Repeat the shelter symbol on the community map and retain its north-up orientation.

Use a straight, level category IV road at 40 km/h as a design assumption. Soviet guidance gives 50 m of sight distance beyond the intersection, a 3 m wide single-bus bay at least 10 m long, a 10 × 2 m minimum boarding platform raised 0.20 m, and at least 3 m from bay edge to pavilion. [SoyuzdorNII, 1975, §§2.12 and 3.2–3.14, figure 3](https://meganorm.ru/Data2/1/4293854/4293854425.htm)

In a temporary straight blockout measure north from the junction. Begin the entry taper at 10 m, reach full width at 40 m, brake for 40 m, stop at 80–90 m, then allow 40 m to accelerate and 30 m to merge. Mark the bay boundary solid white and transitions dashed. Route the sidewalk behind the kerb and divert the drainage strip at offset 5.72 m. The live bend offers only 40 m in Z to the shelter. Retain it for sign trials until the road can be regraded.

### Player checks

- Approach from both directions. Ensure arrows still point toward their actual tracks after turning around.
- Identify the stop from the fork, read the diagram by flashlight with **F**, then find the outdoor store cases near (18, 95). Continue to the community map at (11.5, 35) and use it to retrace the walk.
- Fail if a tester follows the wrong branch, catches on the kerb, sees an invisible **E** prompt or needs glowing lettering. Preserve the ray check in `tests/smoke_county_transit_shelter.gd`.

<a id="study-21"></a>

## 21 · Parked vehicles in 1980 Soviet Ukraine

Start with the two compact cars. Their round lamps and single door on each side already suit a Zaporozhets. Changing the roofline and rear deck would give Crossroads a recognisable Ukrainian-made car in two places without adding another vehicle. Keep the vehicles parked. Driving, loot and a new patrol are separate design decisions.

### What the player passes

`scripts/levels/crossroads_vehicles.gd` builds six unbranded vehicles under `CivilianVehicles` from three road body profiles and a separate tractor. The seventh is `MotorRepairWorkshop/ParkedFlatbedUtilityTruck` in `scripts/levels/crossroads_destinations.gd`. Its exposed lamp brackets, timber sides and short bed need their own reference. Keep it unbadged. The `SouthboundBusShelter` in `scripts/levels/crossroads_village_services.gd` establishes a stop. There is no bus or marked militia car in this fleet.

### Five references in priority order

1. **ZAZ-968A passenger car.** A June 1975 technical feature dates production to late 1974 and gives a 3.73 m overall length and 2.16 m wheelbase. [Period ZAZ-968A specification](https://www.zr.ru/archive/zr/1975/06/sovietskaia-tiekhnika) The Zaporizhzhia-built family used two-door saloon bodies and rear-mounted, air-cooled engines. [Encyclopedia of Modern Ukraine on the Zaporozhets](https://esu.com.ua/article-15470) Both `GardenHatchback` and `OrchardHatchback` have a 2.35 m wheelbase. Keep their fitted wheels for a first approximation. Give the rear glass a clear lower edge above a short engine lid and try projecting air intakes behind the doors. Reduce the front grille.

2. **Moskvich-2140 civilian or militia saloon.** A February 1977 technical article reports a Donetsk reader seeing more of these cars on the roads and includes AZLK test engineers’ findings. [Period road report](https://www.zr.ru/archive/zr/1977/02/klub-avtoliubitiel-1) A historical appendix in a 2024 Kharkiv National University of Internal Affairs textbook records increasing militia use from 1976 and describes the lemon-yellow body and blue side stripe. [Internal affairs transport history, pp. 173–174](https://dspace.univd.edu.ua/server/api/core/bitstreams/a9e73959-bc10-43b5-9d2e-34d7bed166dd/content#page=174) Reuse the four doors, rectangular lights and metal bumpers of `SouthParkedSaloon` and `RepairRoadSaloon`. Keep both civilian until a dated district photograph supports the assignment, lettering, plates and roof equipment.

3. **Izh-2715 delivery van.** The factory records production from 1972 and a rectangular metal cargo compartment with a removable rigid top. Its windowed passenger derivative dates to 1987. [Izhevsk factory model history](https://www.ladaizhevsk.ru/index.php?r=staticContent&uri=modelsHistory) On `NorthernDeliveryVan`, keep the solid sides and split rear doors. Remove the two sliding tracks and lower the cab roof relative to the cargo box. Confirm the operator locally before adding any lettering.

4. **Kharkiv T-25 farm tractor.** Derkach illustrates the early open driving position and distinguishes it from the later T-25A following the 1972 production transfer. [Agricultural machinery history, figures 6.69–6.70](https://dglib.nubip.edu.ua/server/api/core/bitstreams/4acca4cc-33d9-44cc-81c3-538363067748/content#page=200) Keep `FarmTractor`’s unequal wheels, exposed seat and exhaust. Compare a version without `PressedCanopy` or its four supports against the early photograph.

5. **LAZ-695M bus.** A 1970 Lviv design bureau sheet documents the urban bus, with series production from 1969. [Lviv Urban Media Archive design sheet](https://uma.lvivcenter.org/uk/photos/50694) Retain the shelter alone until a period route photograph or operator record supports this size of bus serving the settlement.

### First comparison in Crossroads

Capture the current compact cars, then shift the hatch profile’s `rear_roof` and `rear_base` forward in `scripts/architecture/production_road_body.gd`. Try 0.30 m as a first experiment. This increases the exposed rear deck from about 0.22 m to 0.52 m while leaving the axles and collision boxes unchanged. Compare separate runs because `meshes()` caches by kind and dimensions without those two roof and glass coordinates.

Use the side, rear and cabin views in `tests/capture_production_assets.gd`. Approach on foot at dusk and with the flashlight, then crouch beside the rear wheels. Reject a change if the backrest crosses the glass, the rear still reads as a liftgate or walking clearance changes. Run `tests/smoke_crossroads.gd` to retain six civilian vehicles, 24 wheels, one collision box per vehicle and the separate workshop truck.

<a id="study-22"></a>

## 22 · Village power lines, lamps and desk equipment

Keep the timber poles on the west road. Test a hanging lamp silhouette first on the approach to the police station. It can make the road recognizable from either direction without adding street furniture, light sources or obstacles. Reserve a separate review for the two desk phones, which repeat the same conspicuous keypad.

### What the references establish

A 1974 photograph from Obodivka, Vinnytsia oblast, shows the village club on sugar factory grounds. Look along the road past the whitewashed poplar trunks. Fine lines cross the sky and small dark lamp heads hang from projecting arms. The museum identifies foreground telegraph poles and rooftop aerials. This is a useful example of how several services share a view. The image cannot establish the material or function of every pole. [Obodivka local history museum, village club photograph](https://museum.mincult.gov.ua/collections/foto-nove-prymishchennya-silskogo-klubu-na-terytoriyi-tsukrovogo-zavodu-v-s-obodivka-vinnytskoyi-oblasti-1974-rik)

A Soviet rural street lighting catalogue effective June 1978 documents wooden poles with both projecting and hanging fixtures, including the СПО family. [Soviet Ministry of Energy, 1978 rural lighting catalogue](https://meganorm.ru/Data2/2/4294853/4294853571.pdf#page=1) A photographed СПО-2-200 in a private collection, dated 1970 by the collector, has a bell-shaped metal cap and prismatic glass. Use the outline as a comparison only. Identifying the Obodivka lights as this model would go beyond the photograph. [Photographed СПО-2-200 specimen](https://old-lighting.ru/ru/content/spo-2-200-lzs)

Reinforced concrete was also available. A separate 1975 Soviet album documents it for overhead power lines of a different class. [1975 overhead line catalogue, album II](https://files.stroyinf.ru/Data2/1/4293795/4293795354.pdf#page=1) Neither catalogue establishes the proportions of wood and concrete in a particular village. Defer any mixed run until a locality is chosen and dated views show both the pole bases and tops on the same street.

### One test on the south approach

In `scenes/levels/crossroads.tscn`, `VillageInfrastructure` runs `scripts/levels/crossroads_village_services.gd`. Its `_powerline()` builds `VillageServices/WestRoadPowerline` with 14 tapered poles, short concrete collars, timber crossarms and pale porcelain details. `_cable()` gives the three wires continuous sag across 13 spans in one mesh. Every third pole gets an unlit two-box lamp. That spacing is a game choice. The trunk uses `BARK` despite the name `TaperedTreatedTimber`.

Compare the existing `UtilityPole_00` at Z 190 with a version changing only the two shapes under `UnpoweredStreetLamp`. Use the script’s tapered `_beam()` primitive for a flared dark cap and deeper pale diffuser directly below the tip of `LampArm`. Reuse `steel` and `glass`. Keep the trunk finish fixed for this comparison. Preserve `POLE_Z`, planting exclusions, `TrunkCollision` and `ThreeContinuousConductors`.

Walk from the south bus shelter past the nameplate to the station, then look back from the opposite verge. Compare matching first-person views with the flashlight off and on. Keep the change only if the lamp reads at the station entrance and the road, nameplate and door remain easy to pick out. Reject a floating shade, a bright spot mistaken for an objective or any change to the walking line.

### Interior priorities

- In `scripts/levels/crossroads_destinations.gd`, keep the three `SwitchgearCabinet` props and `CableConduit` visually quiet. The English utility sign and panel labels need a language review. Reserve interaction cues for actual repair options such as `station_task_lamp` in `scripts/levels/crossroads_economy.gd`.
- In `scenes/buildings/crossroads_police_station.tscn`, `DeskPhone` and `DispatchPhone` each have twelve key meshes. Prefer a broad handset and rotary face for the lobby. A black BAGTA-50 from the 1950s provides that shape. [Bilopillia Bread Museum telephone](https://museum.mincult.gov.ua/collections/307810) A bespoke 1970 push-button console shows that buttons existed, while leaving the ordinary village dispatch set unresolved. [Zabashtanskyi Literary Museum console](https://museum.mincult.gov.ua/collections/telefonnyy-aparat-pult-telefonnoho-zvyazku-spetsialno-vyhotovlenyy-dlya-v-o-zabashtanskoho)
- Keep `Interiors/DispatchOffice/Radio` generic. A 1970 VEF-12 offers a black case, glass tuning scale and carry handle for a portable broadcast receiver. A two-way dispatch set needs its own documented reference. [Haisyn local history museum receiver](https://museum.mincult.gov.ua/collections/256573)
