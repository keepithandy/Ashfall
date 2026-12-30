> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads — house flashlight artifact correction

Owner screenshot: sharply bounded black diagonal bands at the far end of a lit corridor. Exact house and root cause are not verified by a renderer. Source audit identified a shared duplicate-shadow risk: production plaster face overlays are offset 14 mm from the original boxes, but both previously cast shadows. The same pass runs for all 12 homes across five house kinds.

- Original structural wall and ceiling meshes retain the complete photographic skim material. Remove unnecessary interior overlays from the original cottage, longhouse, workers house and Blue Sill. Lane Brick retains its interior overlay to preserve exposed brick outdoors.
- Fitted plaster batches are finish-only and cannot cast shadows. Roof/gable geometry and the original shell/door/furniture casters are untouched. No changes to collision, doors, loot, flashlight power, sky or saves.
- Extend the structural smoke check to require shadow isolation for every house. Optional startup screenshot output now includes a flashlight hallway view for each of the twelve sites. It is a visual review aid, not a completed Windows validation.

Manual CI policy retained; static source review only. If the symptom persists after pulling, compare a still view with flashlight shadows enabled/disabled in the editor to isolate remaining shadow-map or geometry issues before further changes.

## Follow-up: distant shadow precision
Owner reported reduced but persistent distant artifacts after the first correction. The GL Compatibility project had no explicit positional shadow atlas configuration. Apply a minimum 4096-pixel runtime atlas, disable 16-bit depth, and leave a full quadrant available to large on-screen lights. Increase flashlight normal bias from 2 to 3 and depth bias from 0.35 to 0.40; keep the 27 m range, cone, light energy and full shadow opacity. Godot references: https://docs.godotengine.org/en/latest/tutorials/3d/lights_and_shadows.html and https://docs.godotengine.org/en/stable/classes/class_viewport.html. A larger/deeper atlas costs GPU memory and may cost frame time; bias may cause light leaks at thin surfaces. Actual atlas allocation and rendered improvement must be checked on Windows. No project.godot edits, renderer switch or ambient lighting change. Startup checks inspect the applied preset; optional hallway screenshots now include a paired shadow-disabled diagnostic image to help distinguish remaining geometry from shadow artifacts (Compatibility may change light appearance between passes). No Godot execution or CI performed.
