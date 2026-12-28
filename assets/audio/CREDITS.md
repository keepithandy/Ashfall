# Crossroads audio

## Shipped recordings

Crossroads includes environmental loops, surface footsteps, interaction sounds, equipment and threat audio. The [field foley credits](field_foley/CREDITS.txt) list authors, licenses, original sources, pinned revisions and file identities. The 24 mono surface clips come from the upstream masters. Keep the original license records with any distribution.

### Menu music

[Dead Air](music/dead_air.ogg) is an original piece for Ashfall created with OpenAI Sound. The game uses a 48 kHz stereo Vorbis encode of the approved master.

### Station wind chimes

The outdoor ambience and the station chimes come from the same recording, [Forest Ambience by TinyWorlds](https://opengameart.org/content/forest-ambience), credited as CC0 by [Terrarium](https://github.com/BrenoBertucci/Terrarium/blob/aadc04b5cba78c555f367887a6ecfddae8224f93/assets/audio/CREDITS.md). The original [forest_bed.ogg](field_foley/forest_bed.ogg) is unchanged.

- [forest_air.ogg](station/forest_air.ogg) keeps the birds and air for the outdoor loop.
- [rear_chimes.ogg](station/rear_chimes.ogg) holds the separated ringing. The hanging tubes beside the station’s rear door play it within ten metres.

Both edits use complementary frequency bands. Crossroads uses the edited outdoor loop even when the optional review pack is installed.

## Optional review pack

Run `python tools/install_crossroads_audio.py` from the repository root before importing in Godot. The installer checks the size and Git blob identity of each of the eleven recordings against the [pinned manifest](sources.json). The game works offline with the shipped sounds and downloads nothing during play.

The pack includes forest ambience by TinyWorlds, wind by Luke.RUSTLTD, room tone by Littleboot and sand and stone steps by Fantozzi. See the [Terrarium credits](https://github.com/BrenoBertucci/Terrarium/blob/aadc04b5cba78c555f367887a6ecfddae8224f93/assets/audio/CREDITS.md) and [Fantozzi footstep mirror](https://github.com/petroulacl/fps-asset-kit/tree/a19b7458a593598211c95ec46ef4eb4b6d1f94d7/sfx/footsteps/Fantozzi-footsteps). Upstream credits report CC0. Littleboot’s [original recording](https://freesound.org/people/Littleboot/sounds/147300/) also lists CC0. Recheck the original source licenses and audition the mix before release.

For additional local surface takes, use names such as `grass_L1.ogg`, `grass_L2.ogg`, `grass_R1.ogg` and `grass_R2.ogg` in `assets/audio/recordings/`. The same pattern works for gravel, asphalt, wood, concrete, metal, wet soil and shallow water. Record the authors, sources, licenses and checksums before distributing additional clips.
