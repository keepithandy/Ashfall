# Temporary world text cleanup

Owner-approved asset/building review pass, not a lore or interaction redesign. Revert this PR to restore the hidden notes and labels. All original text, meshes, scene nodes, metadata and story handlers remain in source.

- Hide standalone room/station text, preview notices, recovery and stock labels, and note cards in the police station and legacy safehouse. Hide room-control labels while keeping the controls functional.
- Hide household notes, radio warning, transit evacuation notice and public story notices. Dedicated note-only physics targets use collision layer 0 so hidden paper cannot intercept the player interaction ray. Do not remove general furniture or structural collision.
- Preserve real mounted exterior signage, address numbers, cabinet index labels, public counter/map labels, printed wayfinding and ordinary inventory/mission UI. The actual interaction prompts are unchanged; the standalone police preview has no idle version/help banner.
- Existing smoke assertions for note rays are updated to expect hidden, non-targetable notes while retaining metadata. Windows visual review and Godot execution remain required; connector-side checks are source-only.

Run this check in Crossroads and the [furnished Crossroads station](../dev/reviews/station/police_station_full_review.tscn) (**F6**). The legacy safehouse has been retired. Look away from objects and approach doors, drawers, caches and switches. Check that actions still work, hidden paper cannot intercept the interaction ray, physical signs remain and the mission flow in Crossroads is unchanged.
