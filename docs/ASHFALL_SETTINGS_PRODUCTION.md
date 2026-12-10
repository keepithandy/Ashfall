# Ashfall settings production update

A shared settings screen is available before deployment on the title screen and from Esc → Settings during Crossroads. The game loads saved display preferences on startup; the ordinary launcher now gets a separate persistent playtest preferences file. Ephemeral/headless sessions do not write preferences. Settings never touch progression saves.

## Display
- Windowed, borderless fullscreen (desktop resolution), maximized.
- 13 common resolution presets and custom integer width/height (960×540 through 7680×4320). Windowed sizes are fitted to the current usable desktop; fullscreen/maximized retain the requested windowed size for later. This is a window resolution control, not a monitor refresh/timing change.
- VSync and 8 frame rate cap choices.
- Apply previews display changes for 15 seconds; Keep saves, Revert or timeout restores previous committed settings. Esc backs out or reverts.
- Startup restores the last confirmed preference. To reset manually with the game closed, rename or remove crossroads_options_v1.cfg or crossroads_playtest_options_v1.cfg under Godot's Ashfall user data folder.

## Graphics, audio, controls and accessibility
- 3D MSAA off/2x/4x/8x, meadow distance, performance overlay.
- Master volume and mute; mouse sensitivity, vertical inversion and FOV.
- Reduced injury flash and field control reference.
- Reset defaults is a draft operation; Apply commits. A failed config write is reported. Settings do not claim unsupported renderer features, audio buses or rebind functionality.

## Acceptance
Run Godot headless with --path . --script res://tests/smoke_settings.gd. Existing Crossroads option/movement checks remain applicable. On Windows, open the title settings, test 1280×720, 1920×1080 and a custom size that fits the monitor; allow one preview to time out, keep another, restart using the launcher, confirm the last kept window and non-display preferences. Repeat from Esc in the field; verify simulation remains locked and resumes after closing the pause menu. Check ultrawide, high DPI, audio, MSAA, inventory, extraction and old config migration. Godot runtime and Windows acceptance not executed through the connector.
