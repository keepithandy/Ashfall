# Ashfall Post Lab

Open **Post Lab** from either village’s pause menu or press **F4** in the field. The game pauses. Press **F4** again to walk with the look applied. Use **Shift+F4** to clear all overrides during play.

Verbove starts with **Cold Hearth**. The editor and playtest have 17 camera positions including the player view. Use **Mill fields / Aerial** and **Barley rise / Aerial** for the boundaries. Switch to **Pear orchard**, **Rye bank** or **West hay** to see them at walking height. The three aerial views extend the tree range and lighten the fog while active. Choose Player camera or close the lab to restore the normal sight distance.

Search the Lab for wet ground, road wear, track grass, grass height, grass wind, dry foliage, river ripples, river sheen, street lamps and window bounce. These affect the village surfaces and respect the motion options. Run `-- --verbove --post-lab` for a temporary session over Barley Rise, or open **Open Verbove Post Lab.cmd** in the checkout.

**Open Post Lab.cmd** in the Crossroads Windows playtest starts a temporary game and opens the W03 courtyard with **Dead Air** beside the original. Look slots and images can be saved. Expedition progress in this session is temporary. Use **Ashfall.exe** for a normal game. In the editor, the direct launch arguments are `-- --desk-playtest --post-lab`.

## First comparison

1. Frame the house entrance at W03 or the wires along South Road. Set the time and keep the camera fixed.
2. Select **V1**, **V2**, then **V3**. V1 uses 0.90 saturation. V2 also uses 0.95 exposure. V3 adds 1.03 contrast. **Pale Signal** is a restrained daylight look. **Dead Air** adds a cold sky, low mist and ash.
3. Use **Split** to see the original on the left. Drag the divider. **Pin A** replaces the reference with your current frame. Use **Tools → Original A** to recapture the baseline after moving. **B** bypasses overrides at the current camera and time.
4. Check **E01** at night with **L** for the preview light. Try **Night Watch**. By default, **Grade → Night protection** fades color and lighting overrides back toward the scene after dusk. Reduce it to grade dark hours. Grain, lens effects, AO, explicit sky and flashlight controls remain adjustable.
5. Open **Tools** to sample RGB, compare frame times or save one of six local slots. **P** captures a clean PNG and matching JSON. Capture files omit the interface, guide lines and split overlay. Use **Tools → Folder** to find them.

| Input | Action |
|---|---|
| Right mouse + WASD | Look around and move the inspection camera. Q and E change height. Shift increases speed. |
| Wheel over the world | Change inspection field of view. **Recenter** restores the camera. |
| H / L / B / P | Hide controls, preview light, bypass, capture. |
| Ctrl+F | Find a control across all pages. |
| Right-click a label or slider | Reset one value. Click a number to type it. |
| Ctrl+Z / Ctrl+Y | Undo / redo, with one undo step per drag. |
| F4 / Escape | Return to the player's position, HUD, light and clock. Escape also cancels picking and timing. |

The preview light does not draw battery power. Camera presets never move the player. The normal game starts with player settings. Looks remain local to this run until saved and recalled. **Save** replaces the selected slot. The star beside a factory preset indicates edits.

## What to tune

| Page | Controls |
|---|---|
| Grade | Exposure, contrast, saturation, temperature, tint, vibrance, tone mapper, white point, 3D LUTs, lift, gamma, gain, shadow detail, highlight roll-off, split toning, local and metered exposure, selective color, bleach bypass and night protection. |
| Light | Sun and moon intensity, sky fill, specular, cloud cover, fog color and density, low mist, light shafts, airborne ash, stars, moon radius and flashlight optics. |
| Depth | Native or custom SSAO, short contact shadows, diffuse color bleed, experimental wet reflections and near/far depth of field. Try **Tools → Pick focus**, then click a solid surface. Center AF samples rendered depth. |
| Lens | MSAA, resolution scaling including supersampling, FXAA-style smoothing, sharpening, clarity, chromatic aberration, distortion, radial and camera motion blur, vignette, bloom, halation, streaks, lens ghosts and dirt. |
| Film | Grain, dithering, fade, sepia, gate weave, aspect masks, scanlines, chroma bleed, tape drift and print dust. |
| Tools | Slots, copy/paste JSON, comparison, focus, framing guides, effect freeze, RGB and luminance histogram, clipping statistics, camera transform, render counters and paired timing. |

The view menu includes depth, reconstructed normals, SSAO, focus, contact shadows, indirect light, reflection hits, luminance, clipping, false color, edge contrast, bloom mask and camera vectors. Focus uses green for sharp, orange for near and blue for far. Clipping shows blue below 2.2% display luminance and red when a channel reaches 98.5%. False color highlights the band around 18% display luminance in green. The histogram is sampled on demand to avoid a continuous GPU readback.

## Reusing a grade

**Tools → Copy JSON** exports all settings. **Paste JSON** accepts the same object or the contents of a capture sidecar. It validates numeric ranges and restores only the look. The camera and clock metadata are for matching shots. Invalid data leaves the current look in place.

**Grade → Export LUT** writes an identity table for None or the selected built-in color table. This excludes other grade and lighting controls. To try a custom color grade, put `custom.cube` in the folder opened by **Tools → Folder**, then select **Reload custom**. Use a 3D RGB cube with red varying fastest, a 0–1 input domain and 2–65 entries per axis. The size limit is 16 MB. Keep the file with any slots that reference it.

## Renderer notes

The editor, debug builds and designated Crossroads playtest expose the dashboard. Normal release builds do not create it. Neutral settings keep the two full-screen passes and particle volume inactive. The native environment handles the three POST-01 experiments. Full-screen grading runs beneath the HUD. The scene clock, field brightness, color preferences and reduced motion / flash settings remain in effect.

The spatial pass reads opaque scene color and depth. Transparent overlays can remain sharper than the scene. Reflections use upward-facing geometry as a wetness approximation. They cannot show off-screen detail. Indirect light is a local estimate. The SSAO diagnostic shows the custom method at a minimum strength of one. Native SSAO uses the engine's own falloff. Motion blur follows camera movement. The exposure meter responds immediately. Full-scene temporal AA and hardware ray tracing are outside this Compatibility pipeline.

**Tools → Time original and current look** hides the dashboard for two 20-frame warm-ups and two 100-frame samples. It reports p95 elapsed frame times in ms. VSync and frame limits can hide small differences. The test measures a paused scene on the current machine. Use a moving playthrough to judge streaming and input latency.

### Engineering references

The effect families follow [Unreal Engine post processing](https://dev.epicgames.com/documentation/unreal-engine/post-process-effects-in-unreal-engine) and [Unity HDRP post-processing effects](https://docs.unity3d.com/Packages/com.unity.render-pipelines.high-definition@10.4/manual/post-processing-effect-list.html). Implementation follows [Godot's depth reconstruction](https://docs.godotengine.org/en/4.7/tutorials/shaders/advanced_postprocessing.html), the [Compatibility rendering path](https://github.com/godotengine/godot/blob/4.7/drivers/gles3/rasterizer_scene_gles3.cpp) and [camera limits](https://docs.godotengine.org/en/4.7/classes/class_cameraattributespractical.html).

The entry point is `scripts/post_lab/post_lab.gd`. The inspector schema and factory looks live in `looks.gd`. The render path lives in `render_rig.gd` and `assets/shaders/post_*.gdshader`. Run `godot --path . --fixed-fps 60 --script res://tests/smoke_post_lab.gd -- --desk-playtest` to exercise input, settings, graphics, isolation and restoration on the actual map.
