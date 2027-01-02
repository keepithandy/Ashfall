# Ashfall settings production update

A shared settings screen is available before deployment on the title screen and from Esc → Settings during Crossroads. The game loads saved display preferences on startup; the ordinary launcher now gets a separate persistent playtest preferences file. Ephemeral/headless sessions do not write preferences. Settings never touch progression saves.

## Display
- Windowed, borderless fullscreen (desktop resolution), maximized.
- Match window follows the active viewport and preserves the behavior of existing profiles. The 13 presets and custom dimensions (960×540 through 7680×4320) set a fixed scene target in all modes. Windowed sizes also fit to the usable desktop. Godot controls the window when embedded.
- The root viewport maintains the selected aspect ratio. Graphics scale multiplies the scene target independently of UI scale. The preview shows the effective pixel dimensions and warns when the window is too small. Changing resolution or scale in Settings returns the F4 Lens scale to Player.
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
