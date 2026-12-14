# AF01 EXTRACT / E03 audio

Status PARTIAL. Independent listening remains open.

The Windows export excludes assets/audio/recordings. Before this change, missing player and threat recordings yielded no footsteps, while gameplay hearing continued to react to the player. Original deterministic procedural footfalls now fill missing soil and stone groups and the threat pool. The initial original fallback used seeded noise and decaying tones. This candidate adds a separately tracked shipping recording bank; optional named recordings retain precedence.

| Cue | Optional recordings installed | No pack |
| --- | --- | --- |
| Player footfalls | Optional named recordings, then shipped material clips | 24 shipped recorded contacts across six materials plus original fallback for remaining surfaces |
| Threat footfalls | Recorded pool | Original lower double-impact contact |
| Door, drawer, search, pickup, warning, injury | Recorded physical cues and original warning/injury | Same field cues |
| Trade and settlement UI | Tracked UI WAV assets | Same UI WAV assets |
| Forest, wind and room beds | Optional recordings or shipped loops | Shipped loops with exposure and indoor transitions |
| Creek | Shipped spatial river loop | Same spatial loop |

The continuous extraction fixture forces ASHFALL_AUDIO_NO_PACK=1, requires zero optional clips, a populated threat pool and over 100 player steps, and retains both route, interruption and settlement checks. This verifies scheduling and stream availability. It does not establish perceived loudness or direction.

## Material and threat parity candidate · 13 December 2026

The building-clearance revision converts the former shop and utility buildings to outdoor caches. Do not record the former shop as an indoor location. Keep its stable scene anchor and source IDs; compare the outdoor shop cache, utility records cache, South Road and retained police reception.

The no-pack material bank now supplies two left and two right contacts for grass, gravel, asphalt, wood, concrete, metal, wet soil and shallow water. The original generic soil and stone fallback remains; optional named and generic recordings retain precedence where installed. The threat uses a separate low double-impact generator with its existing emitter and cadence. The standalone safehouse honors the same no-pack switch. Original synthesis is authored in crossroads_baseline_audio.gd. The initial synthetic contacts are prototypes. This candidate adds 24 byte-identical mono Vorbis recordings (44.1/48 kHz) for grass, gravel, wood, metal, concrete and shallow water. See [field foley credits](../../assets/audio/field_foley/CREDITS.txt). Asphalt, wet soil, generic soil/stone and threat remain synthesized in no-pack mode. The L/R banks are variant slots, not source-verified foot sides. Recordings have not been independently listened to or loudness-matched.

The continuous fixture checks primary group routing, shipped Ogg identity and duration, nonzero/unclipped fallback PCM, distinct synthesized material/side/variant waveforms and distinct threat waveforms. Existing route and settlement gates remain. Headless PCM and route checks cannot establish audible direction or masking.

## Listening acceptance (not run)

Use the same revision for both runs, with a disposable profile, normal threat, unchanged audio sliders, headphones or stereo speakers, and the same walking route. Run the optional pack in the editor and the Windows export without it; an additional editor run with ASHFALL_AUDIO_NO_PACK=1 isolates fallback routing. Record build SHA, output device, volume settings and whether the pack is actually present. Do not use a live save.

| Location | Cue / action | Required observation |
| --- | --- | --- |
| South Road | Walk, crouch, sprint, stop; turn toward and away from a normal threat | Self steps track motion; threat can be distinguished from self steps and localized before contact |
| Former general store outdoor cache | Walk on approach, search and pick up stock | No false indoor assumption; contact and case/pickup cues are readable |
| Utility records outdoor cache | Approach, open case, recover records | Interaction cue remains identifiable in environmental mix |
| Police reception | Enter/exit, door, footsteps, extract | Indoor transition and interaction cues remain readable; settlement feedback is not masked |

For each row note optional-pack vs export as present, absent, masked, misleading or not tested; attach short captures and timecodes. Ask an independent listener to identify source/direction without explaining the answer. If a critical cue is missed, change only its source or mix and repeat. Do not count optional room/forest/wind ambience as required threat feedback. Stop if the cleared map blocks a route or the export fails to start.

Current status: PARTIAL. Candidate implementation and test assertions are committed; CI and actual listening evidence are outstanding. Existing E01/E02 evidence predates the clearance and must not be represented as a pass on this candidate. E04 remains gated by E03 and the current route verification.

## E03.1 — recorded physical interactions (staged)

Ten additional Ogg files route door opening, door closing (two variants), sliding compartments (two variants), case opening, item pickup, switches (two variants) and blocked interaction feedback. Door state selects opening/closing, while multi-clip groups alternate independently. Existing 3D emitters and gain values, AI hearing calls and transactions are unchanged. The previous synthesized warning, injury and distraction remain. Some contacts are source-matched proxies; no listening or remastering is claimed. See the expanded field foley credits.

Previous candidate 2ad752c: [ANCHOR 49155704501](https://github.com/keepithandy/Ashfall/actions/runs/49155704501) passed A01/A02, import, plot/ledger and live registry. Both extraction route assertions passed with one payment each, but board shutdown leaked two WAV streams and two playback instances; A03 failed and A04/A05 were skipped. This update explicitly stops and releases field/threat voices and drains the real-time mixer before and after scene teardown. Retain all strict leak checks; exact-head CI must establish whether the fix works. E03.1 fixture verifies recorded cue identity, variant count and actual playback selection. Windows listening remains untested.

## E03.2 — environmental ambience (staged)

Four shipped audio loops: forest, wind, room tone and river. Optional named beds override the shipped forest/wind/room beds; no-pack still plays the tracked files. Crossroads fades exterior/room beds by location with restrained candidate gains; the independent safehouse also has room tone. Creek voices reuse a single loop with distinct playback offsets, existing reach locations, distance fades and indoor attenuation. Original creek generator retained and tested; procedural local canopy/creak layers retained. No weather, threat, loot or hearing changes. Wind is synthesized upstream and the Vistula recording is a creek proxy, so do not claim these are local field recordings. Forest nighttime suitability, loop seams, layering and loudness require human review. Existing extraction checks and A01 optional-recording guard remain intact. Exact-head CI and Windows listening outstanding.

## E03.2a — player audio polish (next; owner feedback)

Owner playtest reports that player footsteps are too loud and unpolished. Treat this as a quality blocker, not a request to lower the master volume. Keep the existing movement, stride scheduling, explicit AI hearing radii and noise events independent of presentation. The following is planned work, not completed acceptance.

- Audit the actual 24 tracked footstep recordings and all synthetic/optional fallback contacts. Decode and measure duration, peak, short-window RMS and silence; audition attacks, tails, clicks, excessive bass/treble and material authenticity. Retain the original provenance and document edits. Remaster with conservative gain, trimming, de-clicking, fades and EQ where justified; replace poor takes instead of masking them with effects. Avoid indiscriminate peak normalization of short transients.
- Establish a consistent perceived loudness across grass, gravel, asphalt, wood, concrete, metal, soil, wet soil and water. Use matched listening captures and per-material gain rather than one gain for every source. Add distinct variants only where they improve natural repetition. Preserve material recognition.
- Tune first-person walk, crouch and sprint levels, pitch variation, transitions, and rapid stop/start behavior. Crouch should be noticeably quieter without disappearing; sprint should convey weight without harsh repetitive impacts. Inspect transient overlap and clipping/restarts. Do not add new audio on idle, teleport or airborne motion. Evaluate the existing head-relative emitter and stereo presentation rather than inventing left/right source provenance.
- Audit standalone safehouse concrete, tile and rubber steps as well as the live police station. Evaluate clothing/gear movement and exertion breathing as restrained optional layers; no distracting constant breathing or new gameplay noise events. Do not let player foley drown out directional threat, creek or interaction cues.
- Record repeatable before/after samples at the same master setting and device on South Road, grass/gravel, creek crossing, police reception and safehouse. Include walk/crouch/sprint, surface changes, start/stop, threat nearby and door/loot interactions. Record file metrics and per-material/movement gain choices. Check quiet speakers and headphones, optional review pack and default Windows export. Retain strict CI, route assertions and clean audio teardown. Independent listener and owner review are necessary before claiming audible polish.

Sequence: E03.2a player audio polish before E03.3 monster audio, then E03.4 indoor acoustics/obstruction, E03.5 production mix. All remain staged under E03; E04 and merge remain gated by current CI and listening acceptance.

### E03.2a implementation candidate — first-person mix and audition assets

The owner reports loud footsteps. Crossroads previously used -8 dB walk, -15 dB crouch and -4 dB sprint before jitter. Shared player-only profile now uses -22/-27/-18 dB plus 0 to -3 dB per recorded material and up to -1 dB jitter. The dedicated PlayerFoley bus uses a 70 Hz high-pass and restrained EQ cuts, sends to Master and leaves threat/environment/UI unchanged. Crossroads emitter now follows the player's feet (0.12 m above controller origin), not the camera; safehouse shares the profile and keeps its ground position. Pitch variation is narrower. Gain choices are provisional, not listening-derived. Movement and explicit AI hearing radius remain unchanged.

The new tools/audit_player_foley.py decodes the 24 actual shipped Ogg clips, reports duration, peak, maximum nonoverlapping 50 ms RMS, active duration and clipped samples, and writes separate mono WAV audition masters with 70 Hz high-pass, 10 kHz low-pass, attenuation-only -9 dBFS peak/-23 dBFS window RMS bounds and 5 ms edge fades. A01 publishes the metrics and WAVs in its existing receipts artifact. These are candidate audition masters, not replacement shipped recordings. Original Ogg bytes remain intact. Compare before and after in game; promote only after audition, per-clip review and updated credits. No playback or decoding executed locally here; CI and owner review remain open. Clothing/breathing deferred to avoid introducing layers before the footstep mix is accepted.

## E03.2b — player physical presence (staged)

Five tracked CC0 clothing/belt handling sounds, separate quiet body emitters on the PlayerFoley bus. Clothing follows existing stride events (every 2/3/4 sprint/walk/crouch contacts); gear only on sprint or sufficiently loaded movement, suppressed while crouched. Two original unvoiced airflow prototypes activate below 35 stamina during actual movement; recovery tail limited to five seconds, no healthy idle breathing. Existing landed signal selects surface contact at reduced pitch and impact-dependent gain; no duplicate gameplay noise events. Crossroads and standalone safehouse share the component; arrival, locked input, teleport and shutdown reset the layers. Tests exercise recorded bank, gain/cadence policy, healthy idle, winded recovery and stream cleanup. Source clips and prior master audition files remain unchanged pending independent listening. Prior A01 run 49157302094 generated all 24 audition masters successfully; they are not promoted. All new layers and levels require owner listening and exact-head CI. No movement, stamina or threat rules changed.

## E03.3 — monster audio (staged; owner approved implementation)

Eight additional Ogg assets: four bone-contact textures, two breaths and two grunts. Existing low double-impact fallback remains as the base footfall; contact accents follow actual travel, with stronger but restrained pursuit gain. Separate creature-local foot and chest emitters stay off the PlayerFoley bus. Vocal events require proximity and movement, an initial nine-second interval and subsequent six-to-nine/further twelve-to-fifteen-second cadence; no automatic detection sting, no vocal loop, no new cue during attack windup. Existing attack warning, injury, movement, AI hearing, sight and damage rules remain intact. Modal opening and patrol stop silence all creature voices. Candidate fixture checks asset identity, policy, spatial ownership and silence, not perceived audio. A normal-threat playtest and independent localization remain mandatory; E03.4 next after review. Original footstep audition masters still await promotion.

## CI repair — E03.3 closeout candidate

Audit of prior failures: A04 jobs 151219679283, 151217560073 and 151216371358 reported exactly two unreviewed scenes (mature_woodland_review and woodland_story_review), 89 rather than 87; the scene loader had already instantiated both successfully. Both authored review scenes and scripts were inspected and explicitly included in the exact inventory; the workflow still demands the exact count, and the existing scan still rejects missing/unreviewed scenes. Woodland job 151219306037 reported three resources still in use at exit after the live physics receipt. The earlier editor timeout has passed in subsequent runs. The woodland live fixture previously shut down only EnvironmentalAudio and quit after two process frames. It now freezes all producers, stops field/creature/interface voices, releases streams and drains real mixer time before/after freeing the level, following the passing E01 fixture. Adds orphan check and verbose leak reporting; no error filter relaxed. The leaked resource identities were not printed by the old nonverbose job, so the teardown diagnosis remains a candidate until a fresh run passes. A05 was skipped downstream, not a demonstrated packaging failure. E03.3 head 3716dfc passed A01/A02 and A03 including both extraction routes. Fresh exact-head CI required; no merge approval.

## E03.4 — Indoor acoustics and obstruction (new draft)

Base: PR #78 merge c7ebc3a; exact-head ANCHOR A01–A05 and Woodland gates passed before integration. Owner approved E03.4. No changes to terrain, doors, movement, perception, stamina or settlement. PlayerFoley retains its existing high-pass and EQ and adds short, low-wet room reflections (13% maximum, dry 100%). The existing indoor classifier drives a smooth 0–1 blend over approximately one third of a second; standalone safehouse enables the same room effect. Interaction voices route through independent obstruction buses into a shared room effect; warning and injury retain direct Master routing. Threat base footfall, texture and vocal emitters share a distinct obstruction bus, sampled every 120 ms at three lateral offsets, excluding player and threat bodies, with endpoint trimming. A blocked path targets -12 dB and 1.8 kHz low-pass; partial coverage interpolates logarithmic cutoff and linear dB, and a clear path restores unity gain. Voice distance limits remain unchanged. Ray sampling uses solid world collision layer 1; this is not material transmission or sound propagation through connected rooms. Near-self cues and out-of-range sources skip rays. CI adds a controlled closed/edge/open wall fixture and extends existing E01 bus checks without removing route or resource gates.

Listening: use police reception, corridor, closed and open doors, exterior road, and a normal-threat run; confirm clarity of attack warning, no abrupt gain jumps, no excessive reverb or false blockage by furniture. Standalone safehouse is a separate fixture. No new recordings; previous 24 audition masters still require listening and promotion. Parameters are candidate values, not independently auditioned. E03.5 remains next after acceptance. E04 remains gated by independent human playtest. No merge without owner decision.
