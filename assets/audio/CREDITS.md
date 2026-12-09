# Crossroads audio review pack

Run python tools/install_crossroads_audio.py before opening Godot. The optional recordings are downloaded from pinned commits; the installer checks every byte against the Git blob SHA and size. The project runs silently if files are absent. No runtime downloads. The connector cannot transfer binary audio; recordings are not tracked yet. CI will install and validate them, but listening acceptance and PC mix are still required.

Sources: TinyWorlds (forest), Luke.RUSTLTD (wind), Littleboot (room tone), Fantozzi (sand/stone steps). All are reported CC0 in upstream credits; Littleboot's original Freesound page independently confirms CC0. The three OpenGameArt source pages could not be independently retrieved in this session; retain the manifest and confirm their original licenses before release. Terrarium's loop edits are used as delivered. Stone is a temporary surface mapping for interiors, not a wood recording. Wood, gravel and door foley need distinct recordings before final acceptance.

Upstream credits: https://github.com/BrenoBertucci/Terrarium/blob/aadc04b5cba78c555f367887a6ecfddae8224f93/assets/audio/CREDITS.md
Footstep mirror: https://github.com/petroulacl/fps-asset-kit/tree/a19b7458a593598211c95ec46ef4eb4b6d1f94d7/sfx/footsteps/Fantozzi-footsteps
