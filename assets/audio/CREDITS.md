# Crossroads audio review pack

Run python tools/install_crossroads_audio.py before opening Godot. The optional recordings are downloaded from pinned commits; the installer checks every byte against the Git blob SHA and size. The project runs silently if files are absent. No runtime downloads. The connector cannot transfer binary audio; recordings are not tracked yet. CI will install and validate them, but listening acceptance and PC mix are still required.

Sources: TinyWorlds (forest), Luke.RUSTLTD (wind), Littleboot (room tone), Fantozzi (sand/stone steps). All are reported CC0 in upstream credits; Littleboot's original Freesound page independently confirms CC0. The three OpenGameArt source pages could not be independently retrieved in this session; retain the manifest and confirm their original licenses before release. Terrarium's loop edits are used as delivered. Stone is a temporary surface mapping for interiors, not a wood recording. Wood, gravel and door foley need distinct recordings before final acceptance.

Upstream credits: https://github.com/BrenoBertucci/Terrarium/blob/aadc04b5cba78c555f367887a6ecfddae8224f93/assets/audio/CREDITS.md
Footstep mirror: https://github.com/petroulacl/fps-asset-kit/tree/a19b7458a593598211c95ec46ef4eb4b6d1f94d7/sfx/footsteps/Fantozzi-footsteps

## Phase 01 surface-routing pass
The existing 11 clips remain the fallback. Optional additional local recordings can be named `grass_L1.ogg`, `grass_L2.ogg`, `grass_R1.ogg`, `grass_R2.ogg` (repeat for gravel, asphalt, wood, concrete, metal). Use licensed real recordings and update this receipt with authors/source/license/checksums before distribution. These extra files are not supplied by this commit. Road and room classifications now select the appropriate named group when available; otherwise use the existing sand/stone clips. Pitch variation is not a substitute for real materials. Monster hearing, stride distances and field-noise emission unchanged.

## E03 shipping field foley
24 tracked mono Ogg clips in `field_foley/` are separate from the optional review pack. See [per-source credits, licenses, pinned revision and blob identities](field_foley/CREDITS.txt). These are original recordings mastered upstream, copied without byte changes. Independent listening and original-source license recheck remain release gates.
