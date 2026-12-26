# Clothing, equipment and model priorities

[Back to the plan](README.md) · [Measured results](measurements.md)

<a id="study-23"></a>

## 23 · Civilian clothing for Crossroads in 1980

Start with the few centimetres of clothing a player studies every time they lift the flashlight. Establish the jacket's weight, cuff construction and glove fit there. Carry those decisions into the full-body mannequin once they work in motion. Use one hypothetical adult on foot in cool, dry weather as a fitting exercise. Occupation, gender, locality and season remain open.

### Read the period photographs in context

Three front pages of the Kirovohrad regional youth newspaper *Molodyi Komunar* provide local references published in 1980. V. Hryb's April pictures pair a tractor operator's portrait with a vegetable brigade at work. Compare the shoulders at rest with the reach to the machine controls. [Spring field work, 26 April 1980](https://library.kr.ua/wp-content/elib/molkom/1980/MK2779-19800426.pdf#page=1)

I. Korzun photographed a knitter at a hosiery factory. Use her working posture and the space between sleeves and machinery as a second reference. [Kirovohrad factory, 7 June 1980](https://library.kr.ua/wp-content/elib/molkom/1980/MK2797-19800607.pdf#page=1) Hryb's portrait of a combine operator beside his machine gives an outdoor comparison. [Onufriivka district, 4 November 1980](https://old.library.kr.ua/elib/molkom/1980/MK2860-19801104.pdf#page=1)

An earlier tractor driver's chest-up portrait is useful for the jacket outline around the neck. [L. Myrhorodskyi, Novhorodka district, 12 December 1978](https://library.kr.ua/wp-content/elib/molkom/1978/MK2563-19781212.pdf#page=1) These are selected work portraits. Publication dates do not establish the shooting day. Black-and-white newsprint leaves dye, weave and small fasteners unresolved.

### One outfit and two variations

K. Bardin's 1973 Moscow hiking manual discusses low-heeled walking boots, dense trousers, a jacket that closes high, and a canvas pack with wide straps and a sewn-in bottom. It also distinguishes specialist storm clothing from simpler jackets. This is broader Soviet outdoor guidance. [Bardin, *Azbuka turizma*, clothing and packing chapters](https://djvu.online/file/1nAMOCABWOoYB) An earlier Soviet museum example shows a frameless fabric pack with a broad flap and side pockets. Borrow the construction idea only. The large climbing pack predates the setting by decades. [Abalakov brothers museum, rucksack](https://abalakov.org/eksponat/1524)

- **First outfit.** Try a faded blue-grey hip-length jacket over a darker knit, with a small turn-down collar, plain front and two low patch pockets. Keep the shoulder soft. Let straight charcoal trousers break once over rounded lace-up ankle boots. Give the heel a separate low block and crease the upper where the toes bend. These are proposed cuts and colours.
- **Light load.** Open the collar, expose the knit and omit the pack. Leave breathing room between elbow and waist in the front view.
- **Carrying supplies.** Close the jacket and add the outline of a compact soft pack. Keep its top below the neck and its weight against the lower back. Show compressed cloth beneath the straps. Fade the outer elbow, polish the gripping thumb and collect soil along the sole edge. Avoid uniform grime, ammunition pouches and rank markings.

The Soviet occupational mitten standard took effect in 1976. Its amended reprint illustrates several thumb and palm constructions. [GOST 12.4.010-75, scope and figures](https://files.stroyinf.ru/Data/18/1855.pdf#page=3) The fitted five-finger gloves remain a gameplay choice. Before final detailing, seek a dated close-up from the selected district showing fingers, palm seams and how the glove meets the sleeve.

### First fitting test

Keep the 52-bone `Body/Skeleton3D` in `scenes/player/player_presentation.tscn` and its lab poses. The torso and boots in `scripts/player/player_presentation.gd` are still primitive shapes. The live `Player/Head/Arms` and `Player/Head/FieldWatch` use separate sleeve rigs. Preserve both fitted glove meshes, their wrist offsets and the six food fits in `scripts/player/field_food_grip.gd`. For a later colour pass, change the sleeve fabric in `scripts/player/field_sleeve.gdshader`. The arm builder assigns that shader in place of its plain colour material.

For a first comparison, vary only the outer cloth profile in `scripts/player/player_skin_builder.gd` at `build_cuff()`. Keep the glove opening fixed. Compare the existing concentric ridges with a flatter folded band under identical lighting. Check both wrists in Crossroads at 65°, 78° and 95° camera FOV. Cycle carried items with **Q**, inspect with **H**, hold **T** while stationary and crouch beside a doorway. Reject a visible wrist gap, a cuff crossing the watch digits or a sleeve clipping through the item as the arm retracts. Confirm elbow and boot outlines separately in `dev/labs/character/character.tscn` during crouch walk.

<a id="study-24"></a>

## 24 · Food packs and drink vessels in 1980 Ukraine

Prioritize the noodle cup, juice carton and water bottle. Players recognize their silhouettes across a counter. Inspection then exposes English branding and duplicated artwork on the other packs. The six held foods share `scripts/items/field_item_visuals.gd` and `scripts/player/field_food_grip.gd` with the field kit. Preserve gameplay IDs, weights and recipe behavior throughout.

### Local evidence and label direction

Earlier Svitoch confectionery wrappers from Lviv document both Ukrainian and Russian designs. Choose language by maker and product. This collection cannot establish a universal rule for canned goods in 1980. [Lviv Urban Media Archive, Svitoch collection](https://uma.lvivcenter.org/en/collections/166/photos)

Keep English in the interface. For ordinary domestic packs, remove unsupported English translations, `LOT` blocks and retail barcodes. Treat Ukrainian names below as drafts for native review. Source a dated producer label before specifying plant codes, prices or standards. Earlier Soviet canning guidance shows prominent names, colorful food illustrations, smaller maker and weight details, printed or paper-wrapped tins, stamped ends, partial glass labels and crown-capped juice bottles. [Namestnikov’s illustrated canning guide, 1963, pp. 26–29 and fruit juices](https://djvu.online/file/jhXjRO8K6hsgQ)

### Six held foods

- `instant_noodles` has a sealed English chicken soup cup. Japan had instant noodles in 1958 and cup noodles in 1971. Ordinary Ukrainian SSR retail distribution of this format remains unverified. [Cupnoodles Museum Osaka Ikeda](https://www.cupnoodles-museum.jp/en/osaka_ikeda/about/) Use short dry noodles in a glued folding carton and display “Dry noodles.” Existing water and pan requirements suit this interpretation.
- `buckwheat` can retain the brown 500 g pack. Replace the crimped appearance and Countryside Mill branding with folded paper and “КРУПА ГРЕЧАНА.” A June 1980 Soviet equipment standard lists 500 g paper bags for buckwheat and 500 g glued packs for short pasta. It took effect in 1982. The game's 110 g noodle portion remains an inference. [GOST 18518-80, equipment tables](https://files.stroyinf.ru/Data2/1/4294834/4294834670.pdf)
- `juice` can keep its apple illustration and “ЯБЛУЧНИЙ СІК.” Favor narrow-neck glass with a crown cap pending evidence for the green screw-capped carton. Reconcile the printed 250 ml with the 260 g inventory weight before claiming a glass capacity.
- `canned_beans` has a ribbed cylinder worth retaining. Replace the repeating River front with one illustrated “КВАСОЛЯ В ТОМАТНОМУ СОУСІ” face and a rear information panel.
- `smoked_sprats` can keep the shallow rectangular body, fish illustration and “ШПРОТИ.” A period 160 ml can measured 125.5 × 80.5 × 25 mm externally. Use this as a shape reference only. [GOST 5981-71, drawings and table 2](https://meganorm.ru/Data2/1/4294731/4294731454.pdf)
- `pickled_cucumbers` can keep the visible dill, low red lid and “ОГІРКИ МАРИНОВАНІ.” A 350 ml jar measured 72 mm across and 125 mm tall. Slight glass tint and multiple neck finishes including threads were permitted. [GOST 5717-70, sections 1.2 and 2.1](https://standartgost.ru/g/%D0%93%D0%9E%D0%A1%D0%A2_5717-70)

### Kitchen and water

Odesa’s Kuialnyk plant used half-liter glass in 1961 and introduced PET there in 1995. [Encyclopedia of Modern Ukraine, Kuialnyk](https://esu.com.ua/article-75007) Replace ribbed blue plastic in `scenes/items/water_bottle.tscn` with smooth glass. Use a crown for sealed stock, a stopper for refills, fill level and paper marks alongside the four existing UI states.

In `scripts/architecture/police_station_cooking_props.gd` distinguish blank soup, cereal and powdered milk packs with a bowl, grain head and milk jug. Replace North Field meat branding and favor a plain stamped lid pending evidence for `PullRing`. Retain all six unbranded dishes and half portions from `scripts/items/prepared_meal_serving.gd`.

### First controlled trial

Change only the noodle package in `scenes/food/instant_noodles.tscn`. Preserve the 2×1 slot. Refit the circular grip to carton dimensions and recalculate the 48.8 mm center offset in both kitchen placement and `scripts/levels/crossroads_expedition_props.gd`. Replace the `SealedCup` assertion in `tests/smoke_field_kitchen.gd` with checks for the shared visible model and counter contact. Verify the store case, Tab grid, Q selection, H inspection and both noodle recipes under daylight and flashlight. Reject floating stock, clipped fingers, inverted labels or changed ingredient returns.

<a id="study-25"></a>

## 25 · The staff hotplate and the household kitchen in 1980

Give the station one unmistakable cooking target. First clear the decorative microwave, replace the box kettle and reuse the village mugs. Use the retained homestead study for the domestic range and fridge doors. The live map has no occupied residential plots. The station needs enough space to make tea and heat a meal. A household needs somewhere to wash, store and serve dishes. This distinction is a staging choice. No dated inventory of a comparable Ukrainian SSR station was verified.

### What belongs on the counter

Lviv’s Elektropobutprylad factory lists electric hotplates among its 1964 products. [Lviv factory chronology](https://elvo.lviv.ua/index.php/history.html) The burner pattern, knob and lamp remain design choices pending a dated model photograph.

In `scenes/buildings/crossroads_police_station.tscn`, hide the six `Interiors/StaffBreakRoom/PS2Furnishings/Microwave*` meshes for review. The 510 mm wide cabinet, window and three keys compete with the usable burner. Industry director Oleg Morozov recalled limited production of several microwave models. [Electronics industry roundtable](https://www.electronics.ru/journal/article/1161) His account leaves both this control layout and use in a small station by 1980 unverified. Look for a dated interior photograph or equipment list before restoring it.

Keep `FacilityServices/CookingHotplate` in `scripts/architecture/police_station_facility.gd`. Retain the 280 × 290 mm footprint, interaction shape, dial index and three states of `HeatingIndicator`. Round the pressed housing edges, keep the cast disc dull and run a dark cord behind the work area to a visible connection. Reserve the brightest warm accent for active heat.

### One new model and two shared finishes

Shepetivka’s local press documents a labelled 1980 enamelware set in the Museum of Propaganda collection with four pots, two large mugs, a dipper and a kettle. This gives the kit a dated Ukrainian reference. [Museum set and photographs](https://shepetivka.com.ua/novyny/kultura/20362-u-muzei-propahandy-pokazaly-emalovanyi-posud-shepetivskoho-zavodu-metalovyrobiv-1980-roku.html)

Replace `StaffBreakRoom/Kettle` with a squat body, fitted lid, projecting spout and overhead bail. Set its foot at station Y = 0.9575 m. The current box sinks 12.5 mm into the counter. Extract the hollow `EnamelMug` with its loop and rolled lip from `scripts/levels/crossroads_household_details.gd` and place two in the vacated right rear corner. Keep the front left free for ingredients. Try cream enamel with a blue rim, a satin steel interior for bare cookware, fine base scuffs and one chip beside a handle mount. These are proposed finishes.

Keep `scenes/items/saucepan.tscn` and its 188 mm rim, open inner wall and insulated grip. Preserve `PAN_REST` in `scripts/architecture/police_station_cooking_props.gd`. Carry the rim colour onto the smaller serving dish in `scripts/items/prepared_meal_serving.gd` without changing its 24 and 10 mm fill heights.

### Rural kitchens and fridge variants

Pyrohiv’s 1979 exhibition reconstructed 25 homes and favoured prosperous households. [Museum selection criteria](https://pyrohiv.com/exposition/ukrainske-selo-seredini-khkh-st) Its 1975 Krymske prototype had gas, a kitchen and a pantry. The display includes regional coloured glass. [Krymske house](https://pyrohiv.com/exponat/budinok-iz-sela-krimske)

Retain the four burner supports per ring, dials and adjacent sink in `scripts/architecture/production_household_fixtures.gd`. Dress one sideboard with stacked plates and a coloured glass cup. Avoid repeating that equipment in every house.

For a single-door station fridge, omit `FridgeSeam` and `FreezerPull` while retaining collision. Donetsk produced a rectangular magnetic-closure model in 1970 and five single-chamber models by 1977. [Donetsk factory history](https://nord.ua/uk/history)

The two-door Minsk-15 provides a broader Soviet comparison from 1978 with an upper freezer, wire shelves and dimensions of 145 × 58 × 60 cm. [Onur Yıldırım’s design study, figures 188–190](https://katalog.marmara.edu.tr/veriler/yordambt/cokluortam/5F/5d6f6f761255e.pdf#page=190) The 145 × 58 × 52 cm unit in `scripts/levels/crossroads_benchmark_homestead.gd` matches its height and width. Retain the shallower cabinet, wire shelves and independently opening doors. Local distribution remains unverified.

### Check the change

Frame both versions from station coordinates `(-4.5, 1.62, -3.5)` in `dev/reviews/cooking/cooking_playtest.tscn` and live Crossroads. Compare idle, stirring, boiling and power loss. Reject obscured controls, floating cookware, ingredient overlap, stirring during water treatment or heat after interruption. Run `tests/smoke_cooking_playtest.gd`, `tests/smoke_field_kitchen.gd` and `tests/smoke_crossroads.gd`. Confirm that either homestead door still opens independently and the sink aisle stays clear.

<a id="study-26"></a>

## 26 · A working field edge for Crossroads

Start with one planted vegetable strip visible through the existing western gate. For this trial, use a late July day in the Right Bank forest-steppe south of Kyiv. Both choices remain provisional. A player should recognize where wheels pass, where someone tends the crop and where water collects, even with the interface hidden.

### What belongs in the landscape

Kyiv Oblast records dated 7 July 1980 identify the Kyiv Vegetable Factory as a state farm and record land in both collective and state farm use. The catalogue establishes the institutions, leaving crop layout and ownership of this fictional plot open. [State Archive of Kyiv Oblast, decisions 364 and 369](https://opisi.dako.gov.ua/opisi/administrations/index?page=46&per-page=50&sort=-date_decission)

The Ukrainian SSR had 7,016 collective farms in 1980. The 1979 average of 3,400 hectares sown describes an entire collective enterprise across its fields. Households also worked their own plots. [Encyclopedia of Ukraine, Collective farm](https://www.encyclopediaofukraine.com/display.asp?linkpath=pages%5CC%5CO%5CCollectivefarm.htm) In 1983 almost half of Soviet Ukraine’s orchards were on private plots, with apple the leading orchard crop nationally. [Orcharding and fruit farming](https://www.encyclopediaofukraine.com/display.asp?linkpath=pages%5CO%5CR%5COrchardingandfruitfarming.htm) Reserve long, uninterrupted views for large fields. When houses return, cluster short vegetable beds and a few fruit trees behind them. Avoid boxing every field in clipped hedges.

Regional climate averages give 155–165 days above a daily mean of 10 °C. Winter wheat and sugar beet suit this forest-steppe, with potato and flax more characteristic of Polisia farther north. [Kyiv oblast geography and agricultural history](https://www.encyclopediaofukraine.com/display.asp?linkpath=pages%5CK%5CY%5CKyivoblast.htm) Summer outdoor vegetables are plausible. Cabbage is a documented Ukrainian crop. [Encyclopedia of Modern Ukraine, Овочівництво](https://esu.com.ua/article-74753) Use a dated local garden photograph to refine the proposed spacing and growth stage.

Use the native vegetation as a guide to uncultivated pockets. Group oak and hornbeam on ravine slopes, willow and black poplar in wet bottoms, hazel beneath trees and broken blackthorn thickets beside meadow grasses such as fescue. [Encyclopedia of Ukraine, forest-steppe flora](https://www.encyclopediaofukraine.com/display.asp?linkpath=pages%5CF%5CL%5CFlora.htm) Keep the verge green with isolated straw tips and a darker drain margin. Leave the open field visible between shrubs.

### What is live

In `scenes/levels/crossroads.tscn`, `Countryside` and `DistantLandscape` disable trees. Streamed grass, understory and farm details remain. `scripts/levels/crossroads_agriculture.gd` builds gates, broken hedges and drain sedges, leaving all 18 orchard slots empty. Before restoring trees, review the leaf shapes and silhouettes in `scripts/environment/woodland/woodland_ecology.gd`. Its Ohio palette includes sugar maple and river birch.

The 20 × 46 m `CROP_FIELD` in `scripts/terrain/crossroads_profile.gd` already has worked soil. `scripts/environment/grass/grass_surface.gd` blocks grass on the cultivated part, preserving grassy margins. In `scripts/levels/crossroads_living_landscape.gd`, `_yards()` builds a folded cabbage rosette but places none because `HOMES` is empty.

### Plant and check one strip

1. Pass that mesh to an optional strip generator outside the house loop under `LivingLandscape`. Try seven rows of sixteen plants around X/Z `(-72, -141)`, 0.62 m apart along each row. Use a separate seed for slight size variation and occasional gaps.
2. Align plants to the bright ridges using `crop_row_axis()` as the cross-row direction, 0.95 m spacing and both sine offsets from `assets/shaders/crossroads_living_earth.gdshader`. Reject points outside `cultivated_soil()` or in reserved access. Seat the lowest leaf at `surface_height_at()`. Skip the raised garden soil overlay and extra collision.
3. Reuse `_batch()` once for the strip with its existing garden distance of 65 m. At 17 leaves of six triangles each, 112 plants total at most 11,424 mesh triangles before rendering passes. Keep future fields separate because Godot culls a MultiMesh as a unit. [Godot stable MultiMesh reference](https://docs.godotengine.org/en/stable/classes/class_multimesh.html)

Test on Windows using Godot 4.7.2 Compatibility. Set `sky_cycle_minutes = 0` and compare the strip on and off at noon and again at 05:00 under the flashlight. Approach from beyond 65 m, enter at `(-82, -142)` and crouch by the drain. After grass streams in, compare draw calls and 95th percentile frame times over three matched walks per version. Reject floating leaves, a visible whole-strip pop or any loss of the 4.4 m gate clearance. Extend `tests/smoke_crossroads_agriculture.gd` with placement checks, retain its empty orchard assertion and rerun `tests/smoke_grass_coverage.gd`.

<a id="study-27"></a>

## 27 · Lettering for Crossroads in 1980

Start with the station entrance, the field board and the cases players search. Use Ukrainian for this first set of locally made signs, matching the existing `ВХІД`, `ЧЕРГОВА ЧАСТИНА` and `ОГОЛОШЕННЯ` inside and around the station. Keep actions, search status and objective guidance in the English player interface. This gives players a consistent way to identify a place even if they cannot read Cyrillic.

### Who made the sign?

Jennifer Dickinson found restrained storefront lettering in Soviet Lviv. Public writing there was predominantly Ukrainian, with Russian also present. [Dickinson, *Pragmatics*, p. 521](https://benjamins.com/getpdf?webfile=a619215556#page=5) Treat Lviv as an urban comparison. Crossroads has no established region.

An archive catalogue transcribes a Russian family inscription dated 6 November 1980 on a photograph from Artemivsk. That supports a possible handwritten detail for an individual character. It tells us little about municipal plaques. [Urban Media Archive, Yelizaveta Honcharova collection](https://uma.lvivcenter.org/uk/photos/55217) A 1978 Lviv record documents Russian test lettering on an experimental bus’s route panel, useful evidence for distinguishing factory markings from local signs. [Urban Media Archive, Yurii Krainyk collection](https://uma.lvivcenter.org/uk/photos/50753)

Record the maker, language and reference for each surface. Avoid a random language mix or automatic bilingual duplicates. Before specifying a district name, badge or official office title, choose the locality and check a dated exterior photograph with a Ukrainian reader from that region.

### Five proposed signs

These are fictional inscriptions. The spelling reference is the Academy’s 1970–1980 Ukrainian dictionary. [Potebnia Institute, eleven-volume dictionary](https://inmo.org.ua/sum.html) Its entry for `міліція` covers both the Soviet policing institution and a local office. [Period dictionary entry for міліція](https://slovnyk.ua/index.php?swrd=міліція) The exact façade layout remains unverified.

| Live surface | Proposed lettering | English gloss |
| --- | --- | --- |
| `EntranceDetails/DepartmentName` replacing `ПОЛІЦЕЙСЬКА СТАНЦІЯ` | МІЛІЦІЯ | Police |
| `SouthRoadFieldBoard` replacing the four English lines headed `NORTHLINE` | ОГОЛОШЕННЯ | Notices |
| `store_counter` supply case | ЗАПАСИ | Supplies |
| `workshop_tools` case | ІНСТРУМЕНТ | Tools, collectively |
| `utility_records` case | ДОКУМЕНТИ | Documents |

Reuse the 3.70 × 0.44 m blue-grey backing and cream letters in `scenes/buildings/crossroads_police_station.tscn`. Center the shorter word with generous margins. Keep the board’s paper and fasteners. Use compact dark lettering on the case plates. Keep Cyrillic `І` distinct from Latin `I` in source text.

### Build and verify one route

In `scripts/levels/crossroads_expedition_props.gd`, give `_board()` its heading and assign the case words once in `_cache()`. Remove the label rewrites in `refresh_from_ledger()` while retaining lid and stock updates. Show empty or searched state in the existing focus prompt in `scripts/levels/crossroads_expedition.gd`. Preserve interaction IDs. The dormant shop lettering in `scripts/levels/crossroads_destinations.gd` never appears in its outdoor-cache build.

The embedded Barlow font in `assets/ui/fonts/BarlowSemiCondensed-Medium.tres` matches its TTF byte for byte. Its two character maps contain zero entries in U+0400–052F. System fallback is enabled and these 3D labels lack an explicit font. Assign a licensed Cyrillic face directly. With system fallback disabled, use `Font.has_char()` on every inscription plus `ІЇЄіїєЁёЫыЭэЪъ’`. Measure full lines with `get_string_size()`. [Godot 4.7 Font](https://docs.godotengine.org/en/4.7/classes/class_font.html)

Disable Auto Translate on physical labels. Register UI translations under Project Settings → Localization → Translations and use `tr()` for complete prompts. Compare `--language en` and `--language uk` with one translated test prompt. [Godot 4.7 internationalization](https://docs.godotengine.org/en/4.7/tutorials/i18n/internationalizing_games.html)

The tool case is 490 mm wide in `scripts/levels/crossroads_expedition_sites.gd`. Its plate takes 52% of that width, about 255 mm. Target a maximum line width of 230 mm to leave margins. On the Windows 4.7.2 Compatibility export, approach at night with the flashlight, then inspect each case at the 2.7 m interaction limit and up close. Fail if a glyph disappears, lettering spills off a plate, changing locale repaints a sign, or an English-only player cannot find the records and return. This is a proposed test, pending a rendered pass.

<a id="study-28"></a>

## 28 · Field equipment for 1980 Ukraine

**Revise the held flashlight first. Keep the digital watch.** The flashlight’s finned head, flat emitter and second switch on the tail read as a modern combination in close-up. The watch has a credible Soviet precedent. The references below establish available designs across the USSR. Local ownership, retail stock and the player’s means remain open questions.

### Build one flashlight variant

The 1960 Soviet trade dictionary describes a cylindrical Dzimtene flashlight measuring 42 × 118 mm, with a plastic shell, flat 38 mm protective glass, an Мн-3 incandescent lamp and two dry cells. Its general pocket-lamp entry describes a parabolic reflector. The illustrated oval Dzimtene is a different variant. [Soviet Trade Dictionary, vol. IX, pp. 79–80, Фонари электрические](https://djvu.online/file/23yj4hpQBRUKH)

Use those dimensions for a future replacement of the tapered cylinder in `scenes/items/spare_flashlight.tscn`. Treat the larger held light as an original design. In `scenes/equipment/flashlight.tscn` retain the 50 mm barrel, nine 54 mm grip rings, side switch and `Grip` transform. These surfaces fit the glove. Keep the 76 mm bezel envelope for the first comparison. Replace the three cooling fins with a smooth flared shoulder, the tail button with a plain screw cap and the stacked front discs with a recessed silver bowl and small rounded bulb under flat glass.

Keep `Geometry/Diode` as the bulb mesh with a `StandardMaterial3D` on surface zero. In `scripts/player/crossroads_arms.gd`, `_fit_torch()` duplicates that material and removes `Emitter` and `WorldCollision` from the field copy. Leave both nodes in the source for the equipment lab. Crossroads uses `Player/Head/Flashlight` for the actual beam. Keep its color, aim, falloff and charge cost fixed during the comparison.

### Make the watch legible and specific

A September 1977 advertisement shows a rounded rectangular Minsk Elektronika with metal bracelet at 135 rubles. The same issue shows mechanical Chaika watches with hands and crowns. [Novye tovary, September 1977, Elektronika advertisement and pp. 26–27](https://vidachestvo.ru/images/5/5b/%D0%9D%D0%BE%D0%B2%D1%8B%D0%B5_%D1%82%D0%BE%D0%B2%D0%B0%D1%80%D1%8B_1977_%E2%84%969.pdf#page=16) The museum chronology identifies Kirovohrad’s Segment plant in the Ukrainian SSR as a 1976 case supplier and dates the backlit 30352 to December 1978. [Museum of Time and Watches, Minsk chronology](https://www.watchmuseum.ru/portfolio/elektronnye-chasy-sssr)

Round the corners of the 48 × 39 × 14 mm case in `scenes/equipment/wristwatch.tscn`. Rework its sixteen dark strap blocks into fitted metal links. Try dark segmented digits on a softly side-lit display against the present pale green lit lettering. Preserve `Digits`, `WristMount` and the live `sky_hour` conversion in `scripts/player/field_watch.gd`. A mechanical face is a good candidate for the separate trade item `wristwatch`.

### Smaller props in priority order

1. **Cells.** The 1980 handbook lists А-316 cells at 14 × 50 mm. [Varlamov, electronic equipment design handbook, table 9.8](https://ru.djvu.online/file/1fZQW22Eo8YoI) Keep the four-cell count in `assets/models/pickups/batteries.glb` and station service rules. Test a folded paper sleeve in place of the clear blister. Packaging and interchangeability with the Dzimtene cells remain unverified.
2. **Matches.** A Kyiv museum study reproduces 1963 forest conservation labels and documents early 1970s bird designs. [Natural History Museology 5, fig. 7](https://museumkiev.org/public/museology/museology2019/museology5-2019.pdf#page=87) Give the plain red box in `scenes/items/matches.tscn` a sliding tray seam, dark striker and original two-color bird silhouette.
3. **Tools.** Double-ended open spanners and 17 and 19 mm jaw sizes appear in the 1975 handbook. [Myagkov, design handbook, table 108](https://djvu.online/file/hkdibUSUUpmn9) Replace one oversized ring and rod in `scripts/architecture/production_commercial_interiors.gd` at `_workshop()` with a flat shank and two distinct open jaws.
4. **Bag.** The Abalakov hiking pack had a pocket lid, compression straps and wide felt-reinforced straps. Canvas was one fabric option. [Kolesnikov, Tourist Equipment, 1968](https://sheba.spb.ru/za/tur-snar-1968.htm) Use a slumped canvas version for `spare_backpack`. Preserve its trade-only status in `scripts/levels/crossroads_expedition_state.gd`.

### Acceptance checks

Compare both lights from the same Crossroads doorway at dusk. Toggle F, inspect with H, stow with J and approach the wall. Reject a second beam, displaced hotspot, glow after switch-off or visible hand clipping. Run `tools/check_lab_grips.gd` for thumb contact and penetration below 1 mm. Run `tests/smoke_field_kit.gd` for F and T, then read the watch through midnight in darkness. Reject any face that requires zoom or stays lit after releasing T.

<a id="study-29"></a>

## 29 · From Ukrainian archives to a playable bus stop

Start with the southbound shelter. Give every proposed detail two independent decisions. **Historical fit** records what the evidence supports in the Ukrainian SSR in 1980. **Production use** records which actual files can enter Ashfall. A useful photograph can stay in the first column forever. A well-documented texture can pass the second while telling us nothing about where people waited for a bus.

### A worked reference record

Record the following in a proposed text-only ledger at `docs/research/1980/sources.json`. Use the Ukrainian catalog alongside translations. The Ukrainian entry includes information about kiosks and an announcement board at the Rustaveli Street terminus. [Center for Urban History, Urban Media Archive, photograph 2462](https://uma.lvivcenter.org/uk/photos/2462)

| Field | Reviewed entry |
| --- | --- |
| Institution and object | Center for Urban History, Lviv, Urban Media Archive 2462, paper photograph |
| Creator, collection and rights credit | Андрій Дрималик (Andriy Drymalyk), named in all three fields |
| Place and date | Rustaveli Street, Lviv, urban trolleybus terminus, catalog range 1970–1980 |
| Evidence | Catalog description supports a separate place for announcements. Board dimensions, lettering, construction and village use remain unresolved. |
| Decision on 26 December 2026 | Reference only. No source file acquired. No permission for game reproduction recorded. |
| Proposed use | Check information placement on `SouthboundBusShelter`. Create original graphics after locality and wording review. |

**Check dates independently.** The same photographer's Stryiska Street record gives 1970–1980 in its date field and 1980 in the description. Preserve both and flag the difference. It provides route context, with little independent support for the design of another stop. [Urban Media Archive, photograph 2461](https://uma.lvivcenter.org/uk/photos/2461)

**Check place and subject separately.** Suspilne and Ukraine’s Central State Audiovisual and Electronic Archive document a 1980 rural arts school in Slavne, Crimea. The catalog flags propaganda and identifies the institution. This is an exact-year village lead for school interiors only. [Suspilne Mediateka, Slavne film record](https://mediateka.suspilne.media/media/15752)

Once the team chooses an oblast, search its regional archive for `автобусна зупинка`, `автопавільйон` and the settlement's period name. Pair a dated roadside photograph with a separately produced route plan, opening report or district newspaper. Match road junction, building frontage and route endpoints. Log conflicting dates, later alterations and publication dates separately. Leave the shelter's regional design provisional until a comparable rural stop is identified.

### From evidence to files

1. Store the source link, original place spelling, creator, collection, date precision, visible detail or catalog claim, interpretation, reviewer, rights statement link and access date. Keep archive scans, screenshots and permission correspondence outside the game repository. Suspilne directs commercial requests to its official contact and restricts copying and incorporation. Keep its footage reference-only pending a documented decision. [Suspilne usage terms](https://mediateka.suspilne.media/terms-of-use)
2. For original work, record the artist, editable master revision and resulting scene, material and texture paths. For external files add the specific grant, attribution text, acquisition date, original SHA-256, edits and output hash. Route unresolved permissions to production review before import.
3. Reuse `assets/materials/architecture/timber.tres` for a test board. Its four local maps match the SHA-256 values in `assets/materials/architecture/receipt.json`, which still labels the pack a candidate. The offline check passed for all 12 maps across three materials. Repeat with `python tools/acquire_crossroads_materials.py --pack architecture --output assets/materials/architecture --verify`. Poly Haven credits Dimitrios Savva and Rico Cilliers for the 1.5 m source. [Wood Table 001](https://polyhaven.com/a/wood_table_001) Poly Haven identifies its texture assets as CC0. [Publisher’s asset license](https://polyhaven.com/license)
4. Keep the approved source and its adjacent `.import` settings together. Leave generated cache files under `.godot/imported/` out of version control. [Godot 4.7 import process](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/import_process.html) The Windows preset excludes `docs/` and `receipts/`. It explicitly includes field foley credits and the Barlow license. Add any required new credit to the distribution and verify it in `tools/check_release_pack.gd`.

### Controlled review

Compare the current `StopNameplate` with an original route plate above the entrance and a separate, passive information panel on `NoticeMountingBoard`. Keep the slab, bench, bolts and non-emissive face in `scripts/architecture/county_transit_shelter.gd`. Leave the existing evacuation clue hidden and its collision disabled. The board layout is a design hypothesis.

Inspect in `dev/labs/props/props.tscn`, then approach `VillageInfrastructure/VillageServices/SouthboundBusShelter` at road Z 158 by day and flashlight. Fail if the route marker disappears at 15 m, the panel reads as a pickup at 2 m, `tests/smoke_county_transit_shelter.gd` fails, or the exported pack contains research files.

<a id="study-30"></a>

## 30 · Which Crossroads models to build first

Start with the hands, the mission records and South Road. A player can finish both extraction routes without seeing most catalog items. Keep the full body in the character lab until a playable camera, reflection or shadow needs it.

### What reaches the player

South Road accounts for 817.1 of 883.5 m from New Game via reception and 528.4 of 563.4 m via the direct-scene board route. These figures sum distances between `E01_TRACE` endpoints labelled South Road in the two `receipts/labs/kit-live/extract_e01+*/run.log` files. At the 3.4 m/s walk speed in `scripts/levels/exploration_player.gd`, that suggests about 240 and 155 seconds on the road. `tests/smoke_extract_e01.gd` disables the threat and records no gaze or menu dwell.

The checkout contains 41 `.tscn` files under `scenes/`. Following literal scene and script paths from `scenes/levels/ashfall_startup.tscn` reaches 40, including dormant references. Only 27 declare a `MeshInstance3D` directly. Eight have a single scripted root, including `scenes/items/saucepan.tscn` and `prepared_meal.tscn`. The export excludes `scenes/player/player_presentation.tscn` and all 17 development scenes under `dev/`.

The existing Godot 4.7.2 Compatibility log `receipts/labs/kit-release/field_kit/run.log` reports six vehicles, one shelter, 14 poles and six cases at five outdoor sites. `scripts/levels/crossroads_destinations.gd` preloads the cash register but builds zero civic buildings. `VillageGeneralStore` is an outdoor anchor. `tests/smoke_anchor_live_registry.gd` checks 30 reserved plots and zero houses. All 30 household draft scenes listed in `tests/environment_asset_disposition.json` are absent.

### Coverage by use

- Matching `scripts/levels/crossroads_expedition_state.gd` against `scripts/items/field_item_visuals.gd` gives 32 of 118 IDs with 3D grid previews across 18 scenes. Four bottle states share one scene and six meals plus six half portions share another. The equipment flashlight is a separate lookup, making 33 supported IDs across 19 scenes if included. The other 86 catalog IDs fall back to icons in `scripts/ui/crossroads_pack_grid_view.gd`. Six foods support hand inspection.
- `scripts/levels/crossroads_expedition_props.gd` builds 20 baseline units across eight IDs. Counting `SOURCES`, `CRAFT_SUPPLIES` minimums and supported `CASE_SLOTS` gives 33 represented units out of 43 guaranteed on a first run across all six opened cases, before random extras. Across seeds the case code covers 24 distinct IDs. Six, including `service_records`, have procedural geometry and only icons in the grid. Keep occasional trade goods on icons.

### Production order

| Rank | Model family | Camera and interaction test |
| --- | --- | --- |
| 1 | `Player/Head/Arms` and `FieldWatch` | Check the glove web, thumb contact and cuff gap during strides, wall clearance and inspection. Compare both grips in `tests/smoke_field_kit.gd` captures. |
| 2 | `RecoveryCase_utility_records` | Recognize the mandatory case at the 2.7 m reach limit. Look down close to check the folder and seal. Reuse latch and hinge work across six cases. |
| 3 | South Road | Give the shelter, field board and `SouthParkedSaloon` distinct profiles at bends. Keep repeated pole fittings simple. |
| 4 | `RoadPatroller` | Test hood, elbow gap and stepping feet at 10 and 25 m before detailing cloth. Keep the rigid rig for comparison. |
| 5 | `scenes/buildings/crossroads_police_station.tscn` | Keep the shell and its existing detail. The scene declares 1,265 mesh instances. Detail the desk edge, drawer pulls and hotplate where repeated interactions bring the camera close. |

Test recognition in silhouette first, adapting Valve’s character validation method to route landmarks. [Valve’s original study, figure 2](https://cdn.steamstatic.com/apps/valve/2007/NPAR07_IllustrativeRenderingInTeamFortress2.pdf#page=2)

### One controlled change

Extract the existing 0.30 × 0.21 m folder, paper and seal from `_stock_visuals()` into one scene. Register it through `field_item_visuals.gd` for the grid and instantiate it with `_item_model()` in the case. Keep the case collider, lid pivot, ledger ID and 900 g mass. Author at metric scale. [Godot 3D coordinates](https://docs.godotengine.org/en/stable/tutorials/3d/introduction_to_3d.html#coordinate-system)

An archival inventory of 1980 village council files in the Ukrainian SSR lists minutes spanning 28 leaves and commission papers spanning 80. [Cherkasy archive inventory, entries 430–431](https://ck.archives.gov.ua/files/2025-07-21-13%3A06%3A14-1798.pdf#page=56) This provides an analogy for varied paper bundles. Treat the red seal as a gameplay cue and seek a dated utility-office example before finalizing stamps or lettering.

Compare icon and model at 1280 × 720 on the same route, hour and loadout. Walk reception → outdoor store cases → utility case → reception. Check the case at 1.66 m and 1.03 m eye heights, toggle F, take the records and reopen the pack. Reject any blocked ray, duplicate folder, unreadable thumbnail or second settlement. Repeat with threat enabled and sample visible seconds by family from a recording.

Compatibility lacks Forward+ automatic instancing. [Godot 3D optimization](https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html#use-automatic-instancing) Compare draw calls at matching camera poses in the debugger. [Godot Performance monitors](https://docs.godotengine.org/en/stable/classes/class_performance.html) Verify these rolling stable references against 4.7.2.
