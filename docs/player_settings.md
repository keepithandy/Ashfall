# Ashfall player settings

Open **Settings** from the main menu or the **Esc** menu. Choose a category, then select a section under its tab. **Find** or **Ctrl+F** searches all five categories and both binding lists. Type a few words, then press **Enter** to jump to the first match.

Changes stay together when you switch pages. **Apply settings** saves across all categories. **Undo** returns to your last applied values. **Reset defaults** stages the original settings for review. Each binding list has its own reset. You can still cancel before saving.

## Useful starting points

| If you want to… | Try this |
| --- | --- |
| Keep the view still | Choose **Accessibility → Camera motion → Steady view**. Adjust head bob, sideways tilt, breathing, landing dip, sprint field of view and flashlight sway individually. **Visuals → Reduce interface motion** also shortens hand movements. |
| Keep a clear view, with a little guidance | **Accessibility → Field HUD → Survival icons** shows six small indicators at the lower right by default. Turn them off for an empty view, or add **Interaction prompts**, **Objective and directions** or a **Center marker** independently. |
| Read messages more easily | Choose **Display → Interface → UI scale** to resize menus, text and the HUD. **Accessibility → Captions** adjusts field text size, its dark background and how long action messages stay up. Enable the messages themselves under **Field HUD**. |
| Play with reduced sound | Enable **Contact and injury captions** for immediate attacks and injuries. These captions do not locate hidden threats. In **Audio → Listening**, choose mono for single-ear listening or night mode to soften loud peaks. |
| Make individual sounds easier to hear | In **Audio → Sound levels**, adjust world ambience, your own footsteps and gear, threat sounds, interactions and menus. Quiet ambience takes another 6 dB off the world mix. Headphone or speaker output and a sample of the applied mix are in **Output**. |
| Adjust the menu music | Set **Audio → Sound levels → Music** and choose **Apply settings**. **Menu sounds** controls buttons and inventory separately. “Dead Air” plays once after 10 seconds on the intro or 90 seconds on the **Esc** menu. Leaving fades the music out and resets the wait. |
| Avoid dragging items | Choose **Display → Interface → Inventory view → List**. Set a starting sort order there too. You can switch views while the pack is open. |
| Avoid holding several keys | In **Controls → Movement**, try toggle sprint, toggle watch or auto-walk. Auto-walk starts with **Z** by default. Tap it again, use movement input or open a menu to stop. Crouch is a toggle by default. |
| Play without mouse look | Enable **Look with keys** under **Controls → Look speed**. Start with the arrow keys. Adjust the turning speed or reassign the directions under **Key bindings**. |
| Reduce GPU load | Start with **Graphics → Quality → Fast**. Raise 3D resolution scale incrementally. Interface text keeps its own resolution. Check performance in the field using **Graphics → Performance**. |
| Limit background activity | Set a frame rate cap or pause on focus loss under **Display → Frame rate**. **Audio → Output** can mute the game in the background. Returning to the game leaves a paused expedition paused. |

## Inventory

Press **Tab** to open your pack on the right. The world keeps moving while you manage the pack, search a container or stage supplies in storage. Enemies can attack, hunger and thirst progress, and a lit flashlight keeps using charge. The mouse controls the inventory while movement and weapons are locked.

Press **Esc** to cancel a drag or close the panel. Press **Esc** in the field to pause.

## Controls

Hold the **middle mouse button** for 4× zoom. Turning slows as the view narrows. Release to return to your selected field of view. To choose another button or key, search for **Zoom (hold)** in **Controls → Key bindings**.

Select an action, then press a physical key or mouse button 2–5. If another action already uses that input, press it a second time to swap. **Esc** cancels capture. Left-click remains available to operate menus. Rebinding a field action updates its on-screen prompt. Menu navigation, grid rotation with **R** and text editing shortcuts remain separate.

In Crossroads, **J** toggles jogging and **R** reloads. Older keyboard profiles move the standard stow and return actions to **X** and **Backspace**. Custom bindings take priority. Check the bindings list if a preferred key was already occupied.

Aim with **right mouse** and fire with **left mouse**. **Weapon crosshair** controls the hip-fire spread indicator and hit feedback. Amber means the gun is still settling. Holster it for 4× zoom. The station guns use keyboard and mouse.

Enable **Controls → Gamepad** for controller input in the field. Movement uses the left stick and look uses the right. You can swap them, invert either look axis, set both dead zones, and adjust speed and response under **Look speed**. Use **Pad buttons** to remap the field actions below. Button names follow the Xbox layout.

| Default gamepad input | Action | Default gamepad input | Action |
| --- | --- | --- | --- |
| A | Jump | B | Crouch |
| X | Interact | Y | Swap held item |
| Left bumper | Watch | Right bumper | Flashlight |
| Left stick click | Sprint | Right stick click | Inspect |
| D-pad up | Auto-walk when enabled | D-pad down | Stow |
| D-pad left | Distraction | View | Inventory |
| Menu | Pause | B in a menu | Back |

**Menu** cancels gamepad binding capture. In the inventory grid **Y** rotates a stack. A keyboard is still useful for names and search text. If a controller disconnects while you are using it in the field, the game opens the pause menu.

## Display and recovery

Under **Display → Interface**, pick **1**, **2**, **3** or **4** to preview a UI size. **1** is smallest, **2** is the default and **4** is largest. **Apply settings** saves your choice. **Undo** restores your saved settings. If an older size falls between two choices, its percentage stays visible until you choose a number.

Under **Display → Window → Scene resolution**, choose **Match window**, a preset or **Custom**. Set **Graphics → Quality → 3D resolution scale** to **100%** for the selected pixel count. Choose **Apply settings**, check **3D scene** alongside **Window**, then choose **Keep changes**. Press **Esc** or wait 15 seconds to revert. Other edits stay pending.

In Godot, open the **⋮** menu beside the resolution in the top-right corner of the Game view. Choose **Stretch to Fit** under **Embedded Window Sizing**. Maximizing the game window will now enlarge the preview. The editor toolbar and taskbar still take up space. For the full monitor area, launch `Play Ashfall.cmd` and choose **Borderless fullscreen**.

In windowed mode a preset also sizes the game window to fit the desktop. The scene can render at a different size from the window. Different aspect ratios can add black bars. To see the live dimensions during play, enable the performance overlay with **Compact overlay** off.

Settings are separate from expedition saves. The normal profile uses `user://crossroads_options_v1.cfg` and a playtest profile uses `user://crossroads_playtest_options_v1.cfg`. Older profiles keep saved preferences and get defaults for new ones.

## Design and testing notes

- The control choices draw on [Xbox input guidance](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/107) and [Godot input mapping](https://docs.godotengine.org/en/stable/classes/class_inputmap.html). The analog controls use [Godot’s circular dead zones](https://docs.godotengine.org/en/stable/tutorials/inputs/controllers_gamepads_joysticks.html).
- [Motion guidance](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/117) informed the independent sliders. [Caption guidance](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/104) and [audio guidance](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/105) informed field text, mono and the channel mix. These are targeted aids for the current playtest. A complete sound-caption track is still future work.
- The graphics choices follow [Godot’s renderer feature table](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html) and [viewport controls](https://docs.godotengine.org/en/stable/classes/class_viewport.html). Ashfall uses Compatibility. Grass distance is retained for compatibility with grass-enabled maps. Crossroads currently has grass disabled.
- Automated checks cover the settings model and navigation in `tests/smoke_settings.gd`, movement and stick inputs in `tests/smoke_player_movement.gd`, and the live field in `tests/smoke_field_kit.gd`. For hardware testing, switch between actual monitors, speakers and headphones. Check the controller mapping and stick dead zones on the device you play with.
