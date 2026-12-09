# Crossroads — house flashlight artifact correction

Owner screenshot: sharply bounded black diagonal bands at the far end of a lit corridor. Exact house and root cause are not verified by a renderer. Source audit identified a shared duplicate-shadow risk: production plaster face overlays are offset 14 mm from the original boxes, but both previously cast shadows. The same pass runs for all 12 homes across five house kinds.

- Original structural wall and ceiling meshes retain the complete photographic skim material. Remove unnecessary interior overlays from the original cottage, longhouse, workers house and Blue Sill. Lane Brick retains its interior overlay to preserve exposed brick outdoors.
- Fitted plaster batches are finish-only and cannot cast shadows. Roof/gable geometry and the original shell/door/furniture casters are untouched. No changes to collision, doors, loot, flashlight power, sky or saves.
- Extend the structural smoke check to require shadow isolation for every house. Optional startup screenshot output now includes a flashlight hallway view for each of the twelve sites. It is a visual review aid, not a completed Windows validation.

Manual CI policy retained; static source review only. If the symptom persists after pulling, compare a still view with flashlight shadows enabled/disabled in the editor to isolate remaining shadow-map or geometry issues before further changes.
