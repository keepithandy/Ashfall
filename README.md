<div align="center">

# A S H F A L L

### N O R T H L I N E &nbsp; / &nbsp; G A M E &nbsp; D E V E L O P M E N T

**ENTER THE QUIET. FIND WHAT REMAINS. MAKE IT HOME.**

![Godot 4.7.2](https://img.shields.io/badge/GODOT-4.7.2-478cbf?style=for-the-badge&logo=godotengine&logoColor=white)
![Single-player PC](https://img.shields.io/badge/PC-SINGLE%20PLAYER-344238?style=for-the-badge)
![Playable alpha](https://img.shields.io/badge/STAGE-PLAYABLE%20ALPHA-b79a61?style=for-the-badge)

[**Survival update**](docs/ASHFALL_SURVIVAL_UPDATE.md) · [Play Crossroads](#play-crossroads) · [Controls](#controls) · [Station walkthrough](#station-walkthrough) · [Roadmap](ROADMAP.md)

</div>

Ashfall is a first-person extraction survival horror game. You arrive on South Road with a flashlight, an empty pack and a police station up ahead. Somewhere north of the old repair site is a case of sealed service records. You have to get them home on foot.

![Looking down South Road with the flashlight on and six survival indicators at lower right](docs/screenshots/survival/road.png)

## Survival starts on the road

Food and water start dropping as soon as you enter Crossroads. Sprinting doubles both costs. The flashlight runs on the same battery before and after you accept a job. A fresh battery gives you ten minutes of light.

Read the six icons in the lower right from left to right — **health, food, water, stamina, pack load and battery**. A full pack bar means you’re out of space. If you want a clear view, turn off **Survival icons** under **Settings → Accessibility → Field HUD**. You can enable directions and interaction prompts separately.

Hold **middle mouse** for [a 4× look down the same road](docs/screenshots/survival/zoom.png). Your hands lower and turning slows. Release to return to your usual field of view.

[Read the update with screenshots of the lobby, kitchen and rear wind chimes →](docs/ASHFALL_SURVIVAL_UPDATE.md)

## Play Crossroads

Open [project.godot](project.godot) with **Godot 4.7.2 stable** using the Compatibility renderer. Let the first import finish, press **F5** and choose **New Game** or **Load Game**.

On Windows, double-click [Play Ashfall.cmd](Play%20Ashfall.cmd) to open the main menu with your regular saves. The launcher uses Godot 4.7.2 from `GODOT_EXE` or the default install folder.

You can also start from PowerShell with Git and Godot installed.

```powershell
git clone https://github.com/keepithandy/Ashfall.git
Set-Location Ashfall
.\tools\Play-Ashfall.ps1
```

The [launcher](tools/Play-Ashfall.ps1) accepts a full path via `-GodotExe` or the `GODOT_EXE` environment variable. Use `-PlaytestProfile` for a separate persistent save. Use `-Update` to fast-forward a clean `main` checkout before playing. Launch logs go to `%LOCALAPPDATA%\Ashfall\Logs`.

### Operation 01 · Service records

1. **Get the job.** Walk north to police reception, press **E** and choose **Briefing**. You can also press **E** at the South Road field board to open the briefing directly. Review your loadout and select **Accept**.
2. **Pack for the return.** The field pack holds **8 kg**. Leave **0.90 kg** free for the records. Look for the outdoor utility case north of the former repair site. Crouch to move quietly or throw a stone to draw attention elsewhere.
3. **Get out.** Bring the records back to reception or the field board. Press **E** and keep looking at the same target for **three seconds**. Wait for extraction to finish before leaving the game. An abandoned run costs you the supplies you carried.

The [current map](docs/masterplan/MP04_RESIDENTIAL_RESET.md) has six mission cases and 30 reserved residential plots. The cases are outdoors. Earlier walkthroughs show houses that have since been removed.

### Try the field kit

- **On the way out**, look for the supply case at the former store counter. Take canned beans and the small saucepan. Drag items into the pack or select **More** to choose a quantity.
- **Back at the station**, take the recovered supplies to the staff kitchen. Press **E** at the hotplate and choose **Warm canned beans**. You can walk away for the 12 seconds it takes. The pan stays in storage.
- **Before the next trip**, choose **Stage** on the meal. Once hungry in the field, choose **Eat half** to save a portion for later. Fill empty bottles at the working washroom tap and boil the water at the hotplate.

Between trips, **Rest** at the hotplate restores food energy and water. Aim at the counter below it to replace the flashlight battery with a spare from storage. Walk behind the station to find the wind chimes beside the rear door. Their sound fades out within ten metres.

## Controls

| Input | Action | Input | Action |
| --- | --- | --- | --- |
| **W A S D** | Move | **Mouse** | Look |
| **Shift** | Sprint | **C** | Crouch |
| **Space** | Jump | **Hold middle mouse** | Zoom 4× |
| **F** | Toggle flashlight | **Hold T** | Read the watch |
| **E** | Interact, search or extract | **Tab** | Open the pack |
| **Q** | Cycle held items | **J** | Stow or draw |
| **H** | Inspect the held item | **G** | Throw a stone |
| **R** | Return or request abandonment | **Esc** | Pause or close a menu |

When moving a stack in the inventory grid, **R** rotates it. Right-click or press **Esc** to cancel the move. **Settings → Controls** lets you rebind field actions, including **Zoom (hold)**. See the [settings guide](docs/player_settings.md) for gamepad controls, motion options, audio and display recovery.

## Station walkthrough

![The staff kitchen with a single cooking counter](docs/screenshots/survival/kitchen.png)

Double-click [Open Ashfall Station.cmd](Open%20Ashfall%20Station.cmd) on Windows with Godot on your PATH or `GODOT_EXE` set. In the editor, open the [standalone station](dev/reviews/station/police_station_full_review.tscn) and press **F6**. This loads only the building and its immediate surroundings.

Use **E** for fixtures, **N** for night and **P** to cycle repairs. For live cooking, saved supplies and expedition progress, use **F5** to play Crossroads. To explore the other [development scenes](dev/README.md), open [Ashfall Labs](Open%20Ashfall%20Labs.cmd) or run [labs.tscn](dev/labs.tscn) with **F6**.

## Development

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
