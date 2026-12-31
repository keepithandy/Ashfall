# Ashfall | Survival starts on the road

*Crossroads playtest notes · December 26, 2026*

Leave the station assignment on the desk for a minute. Walk up the road, sprint to the first bend, then stop and look back. Your stamina comes back. The water and energy you spent getting there stay spent. Take the assignment now and you start with what you have left.

![The flashlight beam on the road after accepting the assignment, with the six indicators at lower right](screenshots/survival/road.png)

## Six things to watch

Read the icons from left to right. The short bars turn amber and then red as you approach trouble. The pack works in the opposite direction from the other five. A full bar means a full bag.

| Icon | What it tells you |
| --- | --- |
| Heart | Remaining health. Running out of food or water starts costing health. |
| Loaf | Food energy. Sprinting uses it twice as fast as walking. |
| Drop | Hydration. Water runs out faster than food. |
| Bolt | Stamina. Poor condition slows recovery. |
| Backpack | How much of your 8 kg field pack is in use. |
| Battery | Remaining flashlight charge. The center lights up when the beam is on. |

Press **F** before accepting the job and leave the light on. The brighter beam stays on through acceptance and uses the same battery throughout. A full battery gives you ten minutes of light. To fit a spare between trips, aim at the counter below the hotplate and press **E**.

**Tab** opens the pack. The **Survival icons** setting hides just the new row. The larger condition panel remains optional. Survival drain continues in the pack, containers and storage. The pause menu stops it.

## A closer look

Hold **middle mouse** to zoom 4×. The held item drops out of view and turns slow down for finer aim. Release to return to your chosen field of view. You can rebind **Zoom (hold)** in Settings.

![The same road at four times magnification, with a clear line of sight](screenshots/survival/zoom.png)

## Back at the station

The two gaps beside the lobby entrance are closed. The rest of the inspection turned up another narrow opening above the partitions. The walls and doorway headers now reach the ceiling, with matching collision shapes.

[See the lobby from the entrance](screenshots/survival/lobby.png)

The staff room now has one work area. The refrigerator, lockers, microwave, kettle, noticeboard, discarded coat and loose debris are gone. The counter still has its hotplate, service lamp and breaker. Use **Rest** at the hotplate between trips to recover food energy and hydration. You can leave the light on while dinner cooks without losing the meal when the game saves your battery level.

![The cleared staff kitchen and its single work counter](screenshots/survival/kitchen.png)

## That ringing in the woods

The bell sound was part of the forest recording. The original file is intact. The outdoor loop now plays the birds and air, while six hanging tubes beside the rear door play the isolated ringing. Walk ten metres away and the chimes fall silent.

![Wind chimes mounted beside the station’s rear door](screenshots/survival/chimes.png)

## Open just the station

Double-click [Open Ashfall Station.cmd](../Open%20Ashfall%20Station.cmd) on Windows, or open the [station walkthrough](../dev/reviews/station/police_station_full_review.tscn) in Godot and press **F6**. Use **E** for fixtures, **N** for night and **P** to cycle repair stages. The walkthrough loads the station on its own. Use Crossroads for live inventory, cooking and quest progress.

### Checked in Godot

The station walkthrough, doors, utility controls, field kitchen, field equipment, settings and crafting tests passed. All 336 collision rays across the two former lobby gaps hit solid walls. The field test checks food and water before the assignment, flashlight continuity through acceptance, and the zoom ratio and release.

Two automated walks brought the records home with the hostile disabled. The reception route covered 884 metres from New Game. The field board route covered 563 metres from the South Road test start. Each walk interrupted extraction, retried it and received a single 60-credit payout.
