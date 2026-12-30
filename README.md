<div align="center">

# A S H F A L L

### N O R T H L I N E &nbsp; / &nbsp; G A M E &nbsp; D E V E L O P M E N T

**ENTER THE QUIET. FIND WHAT REMAINS. MAKE IT HOME.**

![Godot 4.7.2](https://img.shields.io/badge/GODOT-4.7.2-478cbf?style=for-the-badge&logo=godotengine&logoColor=white)
![Single-player PC](https://img.shields.io/badge/PC-SINGLE%20PLAYER-344238?style=for-the-badge)
![Playable alpha](https://img.shields.io/badge/STAGE-PLAYABLE%20ALPHA-b79a61?style=for-the-badge)

[**Survival update**](docs/ASHFALL_SURVIVAL_UPDATE.md) · [Play Verbove](#play-verbove) · [Crossroads lab](#play-crossroads) · [Controls](#controls) · [Station walkthrough](#station-walkthrough) · [Roadmap](ROADMAP.md) · [Crossroads archive](docs/archive/crossroads/README.md)

</div>

Ashfall is a first-person extraction survival horror game. Search the houses of Verbove or Crossroads for sealed service records, carry what you can and get back to the police station on foot. Each expedition moves the records to a different house and changes which cupboards and drawers contain supplies.

![Looking down South Road with the flashlight on and six survival indicators at lower right](docs/screenshots/survival/road.png)

## Survival starts on the road

Food and water start dropping as soon as you enter the village. Sprinting doubles both costs. The flashlight runs on the same battery before and after you accept a job. A fresh battery gives you ten minutes of light.

At reception, look between the 1911 and the paperwork and press **E** on the batteries. A new save starts with three sealed packs. The first one fits automatically if your light is dead. With any charge left, pickups go into your inventory as spares. Before a job, **Tab** shows them staged for the next trip. **F** toggles the beam. When the light runs out, it uses one unprotected spare automatically. The desk never restocks. Once the packs are gone, look for batteries in the houses.

Read the six icons in the lower right from left to right — **health, food, water, stamina, pack load and battery**. A full pack bar means you’re out of space. If you want a clear view, turn off **Survival icons** under **Settings → Accessibility → Field HUD**. You can enable directions and interaction prompts separately.

Hold **middle mouse** for [a 4× look down the same road](docs/screenshots/survival/zoom.png). Your hands lower and turning slows. Release to return to your usual field of view.

[Read the update with screenshots of the lobby, kitchen and rear wind chimes →](docs/ASHFALL_SURVIVAL_UPDATE.md)

## Play Verbove

Open [Play Verbove.cmd](Play%20Verbove.cmd), [Play Ashfall.cmd](Play%20Ashfall.cmd) or press **F5** in Godot. Choose **New Game** to start at the market. Click the location above New Game or press **F2** to switch between Verbove and the Crossroads test range. Each keeps its own save selection.

Use **M** to open the village map, select **D** for the station, then close the map and follow the bearing. Zoom in to see farm numbers and entrances. **F4** opens the developer Post Lab in the editor and the playtest. The [field guide](docs/VERBOVE.md) covers the map, controls, survey and rebuild steps.

## Play Crossroads

For the **Ashfall Windows playtest**, double-click [Play Crossroads Playtest.cmd](Play%20Crossroads%20Playtest.cmd) in this checkout or open **Ashfall.exe** in the Crossroads Playtest export. Choose **New Game** to start at police reception at 08:30. This build has a separate save slot. You can also pass `-- --desk-playtest` after the Godot project arguments.

1. Look down to the left of the paperwork. Press **E** on the 1911 to take it. Aim at its spot on the desk and use **E** again to return it. Pick up the double barrel and hunting rifle on the rear dispatch table if you want to try all three.
2. Aim at the paperwork and press **E**. Choose **Briefing → Accept** to activate the patrol and searchable field supplies. Gunfire draws the patrol. Hits interrupt attacks. A downed patrol stays down until that expedition ends.
3. Return to **Records & Evidence** through the staff hall. Press **E** at the storage desk to unload supplies or **File & store** to finish the job.

The shooting kit lasts for this session, has unlimited spare ammunition and uses timed reloads. Returning from a trip leaves the guns where you put them. Restarting the game puts the loan weapons back on their tables.

For the original **Crossroads campaign**, run `Play Ashfall.cmd --campaign` or add `-- --campaign` to the Godot command line to start on South Road with your campaign saves. The same movement and station weapons are available there.

Open [project.godot](project.godot) with **Godot 4.7.2 stable** using the Compatibility renderer. Let the first import finish, press **F5** and choose **New Game** or **Load Game**.

On Windows, double-click [Play Ashfall.cmd](Play%20Ashfall.cmd) to open the main menu with Verbove selected. The launcher uses Godot 4.7.2 from `GODOT_EXE` or the default install folder.

You can also start from PowerShell with Git and Godot installed.

```powershell
git clone https://github.com/keepithandy/Ashfall.git
Set-Location Ashfall
.\tools\Play-Ashfall.ps1
```

The [launcher](tools/Play-Ashfall.ps1) accepts a full path via `-GodotExe` or the `GODOT_EXE` environment variable. Use `-PlaytestProfile` for a separate persistent save. Use `-Update` to fast-forward a clean `main` checkout before playing. Launch logs go to `%LOCALAPPDATA%\Ashfall\Logs`.

### Operation 01 · Service records

1. **Take the job.** At reception, press **E** and choose **Briefing**. The South Road field board also opens the briefing. Select a loadout and choose **Accept**.
2. **Search the houses.** Leave **0.90 kg** free in the **8 kg** pack for the records. Press **E** on cupboards, wardrobes, chests or drawers. Reopening one during a trip shows only what you left behind.
3. **Store supplies.** Walk through the police lobby to the staff hall and turn left into **Records & Evidence**. Press **E** at the desk. **Store 1** and **Store all** let you unload and keep searching. Goods already stored are safe if you abandon the job or quit.
4. **File the records.** At that same desk, choose **File & store** and keep looking at the desk for **three seconds**. This stores the rest of your pack, archives one file and pays **60 credits**. Turning away stops filing so you can try again.

All 30 [residential plots](docs/masterplan/MP04_RESIDENTIAL_RESET.md) in Crossroads now have homes. Crossroads has 186 searchable locations and [Verbove](docs/VERBOVE.md) has 419. New trips change the contents while leaving the map, reception stock and secured supplies in place.

For treatment or dressings, open **First aid** at the equipment preparation desk. Between trips, **Rest** at the hotplate restores food energy and water. Aim at the counter below it to replace the flashlight battery with a spare from storage. Walk behind the station to find the wind chimes beside the rear door. Their sound fades out within ten metres.

## Controls

| Input | Action | Input | Action |
| --- | --- | --- | --- |
| **W A S D** | Move | **Mouse** | Look |
| **Shift** | Sprint | **C** | Crouch |
| **J** | Toggle jog | **X** | Stow or draw |
| **Space** | Jump | **Hold middle mouse** | Zoom 4× with firearm stowed |
| **F** | Toggle flashlight | **Hold T** | Read the watch |
| **E** | Interact, search or store supplies | **Tab** | Open the pack |
| **Q** | Cycle held items | **1 / 2 / 3** | Draw collected 1911 / shotgun / rifle |
| **Left mouse** | Fire | **Hold right mouse** | Aim down sights |
| **R** | Reload | **B** | Cycle the rifle bolt |
| **F2** | Show shot group | **F3** | Clear shot marks and group |
| **H** | Inspect the held item | **G** | Throw a stone |
| **Backspace** | Return or request abandonment | **Esc** | Pause or close a menu |

With a gun drawn, **F** swaps to the flashlight and back. Use **H** to toggle inspection or hold **V** for a quick look. Amber crosshairs mean the weapon is still settling. When moving a stack in the inventory grid, **R** rotates it. Right-click or press **Esc** to cancel the move. **Settings → Controls** lets you rebind field actions, including **Zoom (hold)**. See the [settings guide](docs/player_settings.md) for gamepad controls, motion options, audio and display recovery.

## Station walkthrough

![The staff kitchen with a single cooking counter](docs/screenshots/survival/kitchen.png)

Double-click [Open Ashfall Station.cmd](Open%20Ashfall%20Station.cmd) on Windows with Godot on your PATH or `GODOT_EXE` set. In the editor, open the [standalone station](dev/reviews/station/police_station_full_review.tscn) and press **F6**. This loads only the building and its immediate surroundings.

Use **E** for fixtures, **N** for night and **P** to cycle repairs. For live cooking, saved supplies and expedition progress, press **F5** and select Crossroads with **F2**. To explore the other [development scenes](dev/README.md), open [Ashfall Labs](Open%20Ashfall%20Labs.cmd) or run [labs.tscn](dev/labs.tscn) with **F6**.

## Development

Press **F4** in either village or choose **Post Lab** from the pause menu in the editor, debug builds and the Windows playtest. Compare the daylight grades, inspect depth and lighting, and save looks or paired screenshots and settings. See the [Post Lab guide](docs/POST_LAB.md) for camera controls, shortcuts and the temporary preview session.

[![Development labs](https://github.com/keepithandy/Ashfall/actions/workflows/labs.yml/badge.svg?branch=main)](https://github.com/keepithandy/Ashfall/actions/workflows/labs.yml)
[![Main whitespace check](https://github.com/keepithandy/Ashfall/actions/workflows/main-whitespace.yml/badge.svg?branch=main)](https://github.com/keepithandy/Ashfall/actions/workflows/main-whitespace.yml)

From the repository root with `GODOT_EXE` set, run the resource audit and import the project for headless checks.

```powershell
python tests/audit_environment.py
.\tools\Check-Labs.ps1 -Import
& $env:GODOT_EXE --headless --path . --fixed-fps 60 --script res://tests/smoke_field_kit.gd
```

| Area | Reference |
| --- | --- |
| Station and field | [Mission walkthrough](docs/ASHFALL_POLICE_MISSION_START.md) · [Station tests](tests/smoke_police_station_asset.gd) · [Kitchen tests](tests/smoke_field_kitchen.gd) |
| Audio | [Shipped recordings and optional pack](assets/audio/CREDITS.md) · [Source manifest](assets/audio/sources.json) |
| Project | [Developer guide](docs/CROSSROADS_DEVELOPER_GUIDE.md) · [Roadmap](ROADMAP.md) · [Environment checks](.github/workflows/environment-foundation.yml) |
