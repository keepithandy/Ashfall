# Northline intro redesign

A dedicated original **Northline Signal** uppercase display bitmap face is used for the studio and title. It is a project-authored geometric glyph set, not a redistributed third-party font; the body keeps Godot's default readable UI typeface. The original vector Crossroads backdrop evokes the rural night setting without adding large external textures or new 3D assets. All new artwork is intended for use under the repository's project license.

The existing node paths, version label, loading status, progress bar, Enter confirmation, Quit button and asynchronous scene loading script remain unchanged. Focus, hover, disabled, and pressed styles are distinct. No changes to gameplay, the movement controller, persistence or launcher.

Acceptance: existing real-renderer startup test must show the intro, confirm version and wait for Enter, capture 00-intro.png, then render the actual Crossroads scene. Inspect the screenshot and test window resizing on target Windows before declaring visual acceptance. No manual playtest has been performed by this commit.
