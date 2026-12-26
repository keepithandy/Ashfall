# Ashfall • Crossroads in 1980

**Start with a five-step staircase and a shelf.** Make it possible to approach the shelf, stop, inspect the beans and descend with an 8 kg pack without an unintended landing sound. The existing controller already supplies movement, load, stamina and collisions. The missing link is making the camera, hands, sounds and eventual legs agree about what happened.

[Measured results](measurements.md) · [Developer guide](../../CROSSROADS_DEVELOPER_GUIDE.md) · [Project controls](../../../README.md)

## This playtest

Use **New Game** and follow South Road to the field board or police reception. **F** switches the flashlight, **T** shows the watch while held, **H** inspects, **J** stows and **Q** cycles owned provisions. **Tab** opens the pack. Drag a stack and use **R** in the pack to rotate it. Outside the pack R can start abandonment.

Accept the assignment. Search the former store with **E**. Take the beans and saucepan. Leave 900 g free for service records, recover them and extract. In the staff kitchen, aim at the hotplate, warm the beans and stage the meal for the next run. Test leaving the burner during its 12-second job. The pan should remain in storage. Quantities persist between runs. Grid positions are session-local. The campaign shows arms only and excludes the eating animation.

## Recommended production order

| Order | Work | Evidence to move on |
| --- | --- | --- |
| 1 | Compare current walk and a deliberate 1.8 m/s approach in the movement lab. Keep travel speed unchanged. | Ten approaches per load at 0, 4 and 8 kg. Record first-stop error, extra taps and time. Test the 20 cm rise with a 32 cm tread. |
| 2 | Use achieved grounded travel for a common footfall phase. Keep a single gameplay noise event. | The empty walk currently gives 224 camera vs 329 lab phase steps/min. Require stable contacts through starts, blocked movement, a reversal and a crouch. |
| 3 | Fit one shoulder, twisting forearm, wrist, cuff and glove. Use one skinned armature with separate camera and full-body exports. | Check switch contact, elbow silhouette and sleeve continuity with the flashlight, beans and carton. Evaluate one two-step walk in the lab before authoring more clips. |
| 4 | Reuse the existing records folder and seal, latch, desk and hotplate. Compare a wider station sign on the canopy. | Find the entrance and records case unaided, recognize the pan, complete a meal and return with accounted stock. |
| 5 | Give South Road a time and place through the shelter, poles, parked vehicles and a worked field edge. | Check each from the walking camera at dawn, noon and night. Keep existing paths, hiding places, interaction rays and sightlines. |
| 6 | Decide whether the body is ready for the campaign. | Zero knee flips, less than 2 cm planted drift, no duplicate arms, unchanged battery and detection rules. Check an actual threat-enabled trip with new players. |

The movement, body, signage and scenery proposals are future work. The [measurements](measurements.md) distinguish current behaviour from suggested acceptance thresholds.

## Setting and model direction

Use a fictional Ukrainian SSR settlement in 1980. A late-summer study of the Cherkasy forest-steppe is a useful first comparison for the current rolling farmland, road and creek. Keep northern Chernihiv as the wetter alternative. The district, month, protagonist and reason for the empty roads are open. Avoid importing the 1986 disaster or later military events into the brief. [Regional evidence and alternatives](place.md#study-17)

- **Character.** Test a civilian jacket with a visible cuff and the existing gloves. Read fabric motion from work portraits, leaving colours and occupation open. [April 1980 regional newspaper](https://library.kr.ua/wp-content/elib/molkom/1980/MK2779-19800426.pdf#page=1)
- **Station.** Trial `МІЛІЦІЯ` as a short identifier. The term is documented. Exact district plaque artwork needs a dated local source. Keep English navigation separate. [Regional newspaper, 1976](https://library.kr.ua/wp-content/elib/molkom/1976/MK2238-19761110.pdf#page=3)
- **Store.** Use exhibit 17 for a dated grocery reference from Chervona Sloboda. The caption establishes place and year. Check the image before specifying fixture details. Prioritize the cup noodles, drinks packaging and bottle construction for period review. [Cherkasy State Archive, 62-1-137](https://ck.archives.gov.ua/?id=30&type=vystavka)
- **Road.** Compare compact cars against the ZAZ-968A, saloons against the Moskvich-2140 and the van against the Izh-2715. Check dimensions before changing silhouettes. Keep the existing unbranded vehicles and defer any new fleet. [Vehicle evidence](place.md#study-21)

The studies distinguish local records, wider analogies and design experiments. Reference links support research. Reproduction or redistribution of media requires a separate rights check. The scenarios in individual studies are comparison cases. No additional art was commissioned.

## Research library


### [Movement, hands and character](player.md)

- [01 · First-person movement and stopping accuracy](player.md#study-01)
- [02 · Steps, slopes and headroom in Crossroads](player.md#study-02)
- [03 · First-person camera, hands and motion comfort](player.md#study-03)
- [04 · A character rig that holds up at arm’s length](player.md#study-04)
- [05 · Full-body locomotion and foot contact](player.md#study-05)
- [06 · First-person hands and prop contact](player.md#study-06)

### [Godot, world and production](engine.md)

- [07 · Keep Crossroads responsible for assembling the game](engine.md#study-07)
- [08 · Measure Crossroads before changing renderers](engine.md#study-08)
- [09 · Lighting the road, sky and station together](engine.md#study-09)
- [10 · Crossroads terrain and streaming](engine.md#study-10)
- [11 · Bringing hard-surface models from Blender into Godot](engine.md#study-11)

### [Sound, survival and playtesting](systems.md)

- [12 · Hearing the ground, the kitchen and the threat](systems.md#study-12)
- [13 · Inventory controls and save ownership](systems.md#study-13)
- [14 · Is the saucepan worth carrying?](systems.md#study-14)
- [15 · Make one Crossroads pursuit readable](systems.md#study-15)
- [16 · Proving the Crossroads playtest build](systems.md#study-16)

### [Village, roads and public life](place.md)

- [17 · A rural reference for Crossroads in 1980](place.md#study-17)
- [18 · One working household yard for Crossroads](place.md#study-18)
- [19 · A readable civic entrance for Crossroads](place.md#study-19)
- [20 · The south junction and village bus stop](place.md#study-20)
- [21 · Parked vehicles in 1980 Soviet Ukraine](place.md#study-21)
- [22 · Village power lines, lamps and desk equipment](place.md#study-22)

### [Clothing, equipment and model priorities](models.md)

- [23 · Civilian clothing for Crossroads in 1980](models.md#study-23)
- [24 · Food packs and drink vessels in 1980 Ukraine](models.md#study-24)
- [25 · The staff hotplate and the household kitchen in 1980](models.md#study-25)
- [26 · A working field edge for Crossroads](models.md#study-26)
- [27 · Lettering for Crossroads in 1980](models.md#study-27)
- [28 · Field equipment for 1980 Ukraine](models.md#study-28)
- [29 · From Ukrainian archives to a playable bus stop](models.md#study-29)
- [30 · Which Crossroads models to build first](models.md#study-30)
