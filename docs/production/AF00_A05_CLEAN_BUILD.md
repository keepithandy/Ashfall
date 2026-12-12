# AF00 ANCHOR / A05 — Clean build and Windows verification

**Passed on 12 December 2026** · [PR #72](https://github.com/keepithandy/Ashfall/pull/72) · [`ae00c506a35393e6bea0a147ddf0e1b94bc8c50e`](https://github.com/keepithandy/Ashfall/tree/ae00c506a35393e6bea0a147ddf0e1b94bc8c50e) · [Actions run 49032080939](https://github.com/keepithandy/Ashfall/actions/runs/49032080939)

This is the technical baseline for [EXTRACT E01](../ASHFALL_MASTER_ROADMAP.md#af01-extract). The candidate still needs the continuous mission, player observation and persistence checks in the [Windows handoff](AF00_WINDOWS_PLAYTEST_HANDOFF.md). It has no release approval.

## What passed on this revision

| Ticket | Evidence |
| --- | --- |
| [A01 · Package](https://github.com/keepithandy/Ashfall/actions/runs/49032080939/job/150818199802) | Reproduced 37 baseline diagnostics. The candidate audit passed on 558 text resources. All ten controls passed, including rejection of a missing required asset and a removed dependency. |
| [A02 · Inventory](../../tests/test_disposition.json) | A01 also checked 54 test files and 31 findings. The register classifies 19 as live, 25 as fixtures and 10 for replacement. Those ten remain outside live acceptance. |
| [A03 · World](https://github.com/keepithandy/Ashfall/actions/runs/49032080939/job/150818317434) | 2,976 ledger checks and 872 registry checks passed. Duplicating the store counter tag on the utility case triggered the intended rejection. The restored scene passed with 30 reserved plots, five civic destinations and six registered cases. |
| [A04 · Startup and physics](https://github.com/keepithandy/Ashfall/actions/runs/49032080939/job/150819104617) | 687 physics checks, rendered arrival and independent fixtures passed, including the 87-scene library. The unrestricted dressing fixture expects six verge and four woodland placements. The live clearance filter accepted six in the Windows runs. |
| [A05 · Build](https://github.com/keepithandy/Ashfall/actions/runs/49032080939/job/150821566459) | Clean Linux import, first and warm launches, renderer shutdown and Windows debug export passed. The matching Godot template was available. Build owns the pinned editor and template downloads. No packaging blocker remains for this candidate. |

The [wayfinding board](../../scripts/levels/crossroads_wayfinding.gd) uses `BUILD_PLOTS` for its 30 future plot markers. The log still labels these `homes_on_map`. The Windows builds registered six sources and zero sheds. A03 checked physical interaction tags for retired IDs. The full prompt sequence along the route remains part of E01.

The [A02 Windows follow-up](AF00_A02_TEST_RECONCILIATION.md) records a local fix for CRLF checkouts after this run. It only affects the inventory checker.

## Build and launch evidence

Godot `4.7.2.stable.official.ed1daf0bf`, GL Compatibility, serial asset import. The launcher reads the project version and the packaged title showed `0.3.0-playtest.5-v7-masterplan`. The [Windows Development preset](../../export_presets.cfg) excludes the optional recordings. The [workflow](../../.github/workflows/anchor-a01.yml) used the official Windows x86_64 debug template.

The [clean build receipts](https://github.com/keepithandy/Ashfall/actions/runs/49032080939/artifacts/16641658743) and [package](https://github.com/keepithandy/Ashfall/actions/runs/49032080939/artifacts/16641703679) ZIP hashes matched the upload log. Both manifests agreed. The EXE and PCK matched the sizes and SHA-256 values in the [original build manifest](anchor-a05/build-manifest.json). Its Windows launch flag records the state at export time, before the checks below.

| Run | Observation | Shutdown |
| --- | --- | --- |
| Linux source, first | Intro waited for confirmation. First sampled world frame at 102,063 ms with 14/96 lit samples. | Zero orphan nodes, no leak report |
| Linux source, warm | Same gate at 49,829 ms with 14/96 lit samples. | Zero orphan nodes, no leak report |
| Windows package, run 1 | Resource load 1,063 ms. Reception, HUD, flashlight and backward movement visible. | Normal close, exit 0 |
| Windows package, run 2 | Resource load 864 ms. Same checks passed, including a visible desk prompt. | Normal close, exit 0 |

Linux used software rendering and disabled the threat for the startup fixture. Windows used build 26300, RTX 4080 SUPER, OpenGL 3.3, driver 610.60, WASAPI and 1280 × 720 captures. The Windows times measure **resource loading only**. Terrain and vegetation construction alone took another 12.7 and 12.5 seconds respectively. These timings do not measure frame rate or total time to control.

Both Windows runs launched the packaged EXE through its default scene with `ASHFALL_EPHEMERAL_PROFILE=1` and `ASHFALL_DISABLE_THREAT=0`. Automated window input pressed Enter, waited for the lobby, toggled F and held S for 700 ms. Captures confirmed the light and viewpoint changes. Both processes closed via the window close request. Neither log reported script errors, Godot warnings or object leaks.

[Title](anchor-a05/intro.png) · [Reception](anchor-a05/reception.png) · [Flashlight](anchor-a05/flashlight.png) · [After stepping back](anchor-a05/moved.png)

## Observations to carry forward

- **QA** · An [early capture](anchor-a05/early-road.png) during a preliminary run showed the road behind the police prompt. The scene initializes a road camera before the expedition sets reception arrival. The lobby appeared afterward. Check transition duration during E01. A ready log alone cannot verify the visible frame.
- **Build** · Both Linux launches reported unsupported V-Sync changes and a missing `crossed_circle` cursor on the virtual display. Neither diagnostic appeared on Windows. Windows reported `NVAPI_EXECUTABLE_ALREADY_IN_USE` (-167) during driver profile creation. Rendering and input worked on both runs. Revisit if a driver profile or display issue recurs.
- **Gameplay** · Trace reception → briefing → utility records → reception without repositioning. Record the interaction prompts and settlement and retain the separate field-board fixture. The manual human run and audio review remain open.
