# AF00 ANCHOR / A02 — Test disposition and reconciliation

**Passed on 12 December 2026 at `ae00c50`.** See the [verified ANCHOR baseline](AF00_A05_CLEAN_BUILD.md) for current results. Earlier checkpoints below retain their original status.

## Windows verification · 12 December 2026

After the Linux run on `ae00c50`, a clean Windows checkout with `core.autocrlf=true` exposed a portability issue. The inventory compared CRLF working files with LF Git blobs. The checker now normalizes CRLF to LF before computing the Git blob ID. All reviewed hashes are unchanged.

Both the Windows checkout and a separate LF copy passed with 54 tests and 31 findings. In temporary copies, reverting the dressing assertion from 10 to 20 triggered the expected review error with both line endings. The missing-classification control also passed. This checker change was tested locally after the archived build.

## Earlier inventory

Staged only on PR #72. Reviewed candidate 22b50f2ab326ad046ee46717c6f064e641a183cb. A01 exact-head workflow [48889706916](https://github.com/keepithandy/Ashfall/actions/runs/48889706916) passed: 37 reproduced diagnostics, no unexpected or missing diagnostics, 552 text resources checked, ten negative/positive controls passed. A02 is source inventory, not an engine execution receipt.

The current profile declares zero HOMES and RESIDENTIAL_TERRACES, 30 BUILD_PLOTS; the expedition registry has zero residential and shed kinds and six sources. Historical LEGACY_HOMES data and the legacy test flag do not make those live constants nonempty. A01's explicit asset library remains available.

## Inventory

This table records the original review. Links for retired tests point to their last pre-cleanup versions. See the [current test inventory](../../tests/test_disposition.json) for active checks.

- live: 14
- fixture: 25
- replace: 11

Each executable test in the reviewed tree is named below, plus the new inventory checker. The [machine-readable register](../../tests/test_disposition.json) records exact reviewed Git blob IDs and concrete assertion anchors, replacement, and discipline owner. The verifier resolves anchors to actual line numbers, rejects unclassified/missing/changed scripts, and exercises a missing-classification negative control. The checker itself is not self-hashed. On subsequent edits update the register deliberately; no runtime test is removed or weakened in this ticket.

| Test | Disposition | Owner | Next action |
| --- | --- | --- | --- |
| [audit_environment.py](../../tests/audit_environment.py) | live | Build | Keep; execute on the named candidate with its required environment. |
| [benchmark_grass_coverage.gd](../../tests/benchmark_grass_coverage.gd) | live | World/Performance | Keep; graphical benchmark, not Windows FPS acceptance. |
| [capture_er01_vegetation.gd](../../tests/capture_er01_vegetation.gd) | fixture | Art/World | Retain as asset review; use smoke_grass_coverage.gd and benchmark_grass_coverage.gd for current world coverage. |
| [capture_er02_ground_detail.gd](../../tests/capture_er02_ground_detail.gd) | fixture | Art/World | Keep as isolated evidence only; do not infer live placement. |
| [capture_mp01_2_creek.gd](../../tests/capture_mp01_2_creek.gd) | live | World/Art | Keep; recheck actual current camera locations and inspect images; no traversal claim. |
| [capture_production_assets.gd](../../tests/capture_production_assets.gd) | replace | Art/QA | A04: separate current public/vehicle/ER02 captures; replace residential shots with explicit asset fixture, remove live ER01 stamp expectation. |
| [check_briar_creek_road_grades.gd](https://github.com/keepithandy/Ashfall/blob/0546c308c7e85ab09aa3a102726a4a1657fad531/tests/check_briar_creek_road_grades.gd) | fixture | World | Keep parked under AX01; no live Crossroads claim. |
| [check_test_disposition.py](../../tests/check_test_disposition.py) | live | QA | Keep inventory in sync when tests are added or edited. |
| [probe_police_station_site.gd](../../tests/probe_police_station_site.gd) | fixture | Architecture | Keep as isolated evidence only; do not infer live placement. |
| [profile_crossroads_walk.gd](../../tests/profile_crossroads_walk.gd) | live | Performance | Keep; report route, renderer and hardware, not a frame budget pass without measurements. |
| [render_field_sizes.gd](../../tests/render_field_sizes.gd) | fixture | UI | Keep as isolated evidence only; do not infer live placement. |
| [reproduce_a01_baseline.py](../../tests/reproduce_a01_baseline.py) | fixture | Build | Keep as isolated evidence only; do not infer live placement. |
| [smoke_cardboard_box.gd](../../tests/smoke_cardboard_box.gd) | fixture | Art | Keep as isolated evidence only; do not infer live placement. |
| [smoke_county_transit_shelter.gd](../../tests/smoke_county_transit_shelter.gd) | fixture | Art/World | Keep as isolated evidence only; do not infer live placement. |
| [smoke_crossroads_agriculture.gd](../../tests/smoke_crossroads_agriculture.gd) | live | World | Keep; execute on the named candidate with its required environment. |
| [smoke_crossroads_background_relief.gd](../../tests/smoke_crossroads_background_relief.gd) | live | World | Keep; execute on the named candidate with its required environment. |
| [smoke_crossroads_creek.gd](../../tests/smoke_crossroads_creek.gd) | live | World | Keep; execute on the named candidate with its required environment. |
| [smoke_crossroads_masterplan.gd](../../tests/smoke_crossroads_masterplan.gd) | replace | World/QA | A04 split terrain and protected corridors into live suite; retire old live terrace assertion, retain explicit nonempty terrace fixture for AF05. |
| [smoke_crossroads_mp04_plots.gd](../../tests/smoke_crossroads_mp04_plots.gd) | live | World/QA | A03 promote to actual live scene/registry and add broken ID negative control; source pass alone is insufficient. |
| [smoke_crossroads_progress.gd](../../tests/smoke_crossroads_progress.gd) | live | Gameplay/Save | Keep; execute on the named candidate with its required environment. |
| [smoke_crossroads_residential_terraces.gd](../../tests/smoke_crossroads_residential_terraces.gd) | replace | Architecture/World | AF05 explicit historical terrace fixture; A03/A04 current reserved-plot access and terrain checks. |
| [smoke_crossroads_sky.gd](../../tests/smoke_crossroads_sky.gd) | fixture | Art/Rendering | Retain graphical fixture, then validate actual production startup rendering in A04. |
| [smoke_crossroads_surface_routing.gd](../../tests/smoke_crossroads_surface_routing.gd) | replace | World/Audio | A04 retain current road, junction and district checks; replace house loops with actual reserved plot access tests in A03; preserve former frontage as fixture. |
| [smoke_crossroads_threat.gd](../../tests/smoke_crossroads_threat.gd) | live | Gameplay | Keep; execute on the named candidate with its required environment. |
| [smoke_crossroads_western_rise.gd](../../tests/smoke_crossroads_western_rise.gd) | replace | World | A04 keep real terrain grade/rays; A03 replace old-home overlap with reserved plot/civic checks. |
| [smoke_crossroads.gd](../../tests/smoke_crossroads.gd) | replace | World/QA | A03 current map registry and A04 live physics split; preserve legacy geometry and mechanical assertions as separate fixtures; E01 owns uninterrupted extraction. |
| [smoke_environment.gd](../../tests/smoke_environment.gd) | fixture | Art/QA | Keep isolated with graphical readback; current streamed grass uses dedicated coverage tests. |
| [smoke_exchange_ui.gd](../../tests/smoke_exchange_ui.gd) | live | UI/Gameplay | Keep; execute on the named candidate with its required environment. |
| [smoke_expedition_state.gd](../../tests/smoke_expedition_state.gd) | replace | Gameplay/QA | A03 adapt to current civic cases and zero ghost residential/shed source IDs; preserve deterministic generation, no-refill and transfer invariants with explicit fixture sources. |
| [smoke_field_integration.gd](../../tests/smoke_field_integration.gd) | replace | Gameplay/QA | A03 isolate current case/interaction bindings; E01 uninterrupted reception route; keep old inspection as historical evidence only. |
| [smoke_field_showcase.gd](../../tests/smoke_field_showcase.gd) | fixture | UI | Keep as isolated evidence only; do not infer live placement. |
| [smoke_field_theme.gd](../../tests/smoke_field_theme.gd) | fixture | UI | Keep as isolated evidence only; do not infer live placement. |
| [smoke_grass_coverage.gd](../../tests/smoke_grass_coverage.gd) | live | World/Rendering | Keep both --live-config and graphical modes; headless cannot prove graphical readback. |
| [smoke_grass_disturbance.gd](../../tests/smoke_grass_disturbance.gd) | fixture | World | Keep as isolated evidence only; do not infer live placement. |
| [smoke_grass_geometry.gd](../../tests/smoke_grass_geometry.gd) | fixture | Art | Keep as isolated evidence only; do not infer live placement. |
| [smoke_interaction_motion.gd](../../tests/smoke_interaction_motion.gd) | fixture | Gameplay/Physics | Keep as isolated evidence only; do not infer live placement. |
| [smoke_intro_layout.gd](../../tests/smoke_intro_layout.gd) | live | UI | Keep; execute on the named candidate with its required environment. |
| [smoke_player_movement.gd](../../tests/smoke_player_movement.gd) | fixture | Gameplay/Physics | Keep as isolated evidence only; do not infer live placement. |
| [smoke_police_station_asset.gd](../../tests/smoke_police_station_asset.gd) | fixture | Architecture/Gameplay | Keep as isolated evidence only; do not infer live placement. |
| [smoke_production_geometry.gd](../../tests/smoke_production_geometry.gd) | fixture | Architecture | Keep as isolated evidence only; do not infer live placement. |
| [smoke_residential_large_v2.gd](https://github.com/keepithandy/Ashfall/blob/0546c308c7e85ab09aa3a102726a4a1657fad531/tests/smoke_residential_large_v2.gd) | fixture | Architecture | Keep as isolated evidence only; do not infer live placement. |
| [smoke_residential_v2_preview.gd](https://github.com/keepithandy/Ashfall/blob/0546c308c7e85ab09aa3a102726a4a1657fad531/tests/smoke_residential_v2_preview.gd) | replace | Architecture/QA | AF05 move detailed V2 interior/door checks to independent asset fixture; A03 verifies no active legacy residences. Stop treating old full-world preview as live acceptance. |
| [smoke_retail_cash_register.gd](../../tests/smoke_retail_cash_register.gd) | fixture | Art | Keep as isolated evidence only; do not infer live placement. |
| [smoke_rural_cottage_v2.gd](https://github.com/keepithandy/Ashfall/blob/0546c308c7e85ab09aa3a102726a4a1657fad531/tests/smoke_rural_cottage_v2.gd) | fixture | Architecture | Keep as isolated evidence only; do not infer live placement. |
| [smoke_safehouse_scene.gd](../../tests/smoke_safehouse_scene.gd) | fixture | Gameplay/Architecture | Keep independent legacy hub evidence; normal startup/reception handled in A04. |
| [smoke_safehouse_storage.gd](../../tests/smoke_safehouse_storage.gd) | fixture | Gameplay/UI | Keep as isolated evidence only; do not infer live placement. |
| [smoke_settings.gd](../../tests/smoke_settings.gd) | fixture | UI | Keep as isolated evidence only; do not infer live placement. |
| [smoke_startup.gd](../../tests/smoke_startup.gd) | replace | Build/QA | A04 split current intro, police reception and rendered frame from legacy asset captures; A03 current registries and no phantom map markers. |
| [smoke_worn_white_house_v2.gd](https://github.com/keepithandy/Ashfall/blob/0546c308c7e85ab09aa3a102726a4a1657fad531/tests/smoke_worn_white_house_v2.gd) | replace | Architecture/QA | AF05 fix fixture site via explicit historical data, keep ray, clearance and registry assertions; not current live acceptance. |
| [test_environment_audit.py](../../tests/test_environment_audit.py) | fixture | Build | Keep as isolated evidence only; do not infer live placement. |

## Priority repair ledger

| Current failure or blind spot | Resolution owner |
| --- | --- |
| Startup: 12 homes, old interiors, three sheds, fixed grass counts, house screenshots and map markers | A04 split startup/police/render and historical fixtures; A03 registry |
| Physics: legacy flag, empty live house registry, old track paths, retired ER01 live stamp layer, old cabinet/shed interactions | A03 current scene registry; A04 route physics; E01 reception run |
| Field integration inherits the same residential inspection helper | A03 current bindings, E01 independent route |
| Ledger: 12 residential sources and empty shed loops | A03 live cases and explicit nonempty stock fixture |
| Masterplan: terrace count becomes -1, other loops are vacuous | A04 keep terrain/roads; A03 live plot checks; AF05 historical terrace fixture |
| Terrace wall suite requires positive walls even though current map has no terraces | AF05 explicit nonempty historical fixture |
| Western rise and surface-routing house loops silently run zero times | A03 plot checks; A04 preserve non-residential terrain and routes |
| Worn White candidate reads missing live site; V2 preview expects 12 live homes | AF05 independent prefab fixture with explicit historical site |
| Production capture modes rely on historical homes, old ER01 stamps or fixed home indexes | A04 separate current render and historical captures |

## Existing workflow ownership

The manual environment-foundation workflow still calls smoke_startup, smoke_crossroads and smoke_expedition_state as mixed legacy/current acceptance. Its old green results do not establish current map acceptance. It also runs standalone station, movement, interaction, geometry, asset library and ER01/ER02 renderer fixtures; preserve these as separate evidence. Grass-coverage runs current live-config and real graphical readback plus component tests. The full workflow remains manual-only and unchanged until A03/A04 implement replacement checks; nothing in this inventory silently marks it green or skips a failing gate.

A02 exit: reviewed inventory, exact-head inventory receipt, no unclassified executable tests. A03 next: live registry, unique reservations and actual accesses, six case bindings, civic anchors and no phantom residential sources, with deliberately broken ID negative control. A04 owns the startup and physics separation. No Godot execution or Windows acceptance is claimed by this static ticket.
