# AF00 ANCHOR / A04 — Current startup, rendering and route physics

Staged on PR #72. A03 passed exact head 9d4c85d, run 48899223971: all 2,976 ledger and 872 registry assertions passed, zero orphan nodes at teardown, no reported ObjectDB leaks. No production gameplay changes in A04.

## Separation

- Current graphical startup test retains the original intro confirmation, version, active camera, real police reception arrival and V7 HUD checks, existing moonlight/shader settings and nonuniform frame threshold. Saves intro, first live frame and an additional reception flashlight frame. Does not require absent residences or historical house photography.
- Current physical gate restores the original terrain seam probes and district-route obstruction checks, samples support on the three existing main/secondary road meshes and adds a short out-and-back road walk using real input and controller. Direct scene arrival is not normal F5 or an uninterrupted mission. Uses ephemeral profile, threat disabled and grass streaming disabled only for CPU gate.
- Current surface routing preserves non-residential grade, road junction and district topology checks; replaces vacuous old house loops with plot reservations and sampled access classifications. A03 independently tests plot geometry/support.
- Standalone police asset, mechanical interactions, movement, production geometry and reusable library run independently. Old smoke_startup, smoke_crossroads, smoke_crossroads_surface_routing scripts are retained byte-for-byte and remain marked replace/mixed in the inventory. Their historical residential checks are not green evidence, nor are they silently erased. Extracting complete nonempty historical residential fixtures and remaining mixed gameplay assertions is still AF05/E01 and follow-up QA work. Existing component tests are not equivalent to all original mixed assertions.

The focused A04 job runs after A01–A03 and archives separate logs and real renderer images. The manual environment workflow uses the new current startup/physics scripts while preserving existing separate fixture, threat, recovery, movement, geometry and audio gates. This intentionally narrows the old mixed level gate to current road physics, not a declaration that its other old gameplay assertions have been replaced. Existing broader manual workflow requires independent execution; A04 does not pass that workflow merely by passing the focused job.

Exact head CI and visual review pending. No Windows launch, complete mission, full export or actual FPS acceptance. A05 requires clean import, two launches and shutdowns, warning classification and debug export.

## Exact-head failure and candidate follow-up

Run [48900282979](https://github.com/keepithandy/Ashfall/actions/runs/48900282979) at b81fe83 passed A01–A03, surface routing, 687 physics checks, intro, police arrival and rendered-frame checks. Startup reported zero orphan nodes but 83 RefCounted ObjectDB instances at shutdown; independent fixtures were skipped. A04 remains failed. Candidate drains real rendered frames after scene teardown and after local references leave scope, disconnects the capture callback if necessary, and asserts scene release. This is a lifecycle hypothesis, not an identified root cause. Strict log checks remain; no acceptance until exact-head evidence.
